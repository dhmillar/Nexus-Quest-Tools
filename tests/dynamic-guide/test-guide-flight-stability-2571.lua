local AT={char={}}
C_Map={}
local env={}
local function object()
 local obj={shown=true,scripts={},events={},texture=nil}
 for _,k in ipairs({"SetSize","SetPoint","SetAllPoints","SetColorTexture","SetTexCoord","SetJustifyH","SetJustifyV","SetClipsChildren","SetHitRectInsets","SetMaxLines","SetTextInsets","SetMultiLine","SetIndentedWordWrap","SetCursorPosition","SetFontObject","SetSpacing","SetShadowOffset","SetShadowColor","SetHorizTile","SetVertTile","SetFormattedText","SetRotation","SetDesaturated","SetGradientAlpha","SetMask","SetColorTexture","SetDrawLayer","SetAlpha",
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
 function obj:GetStringHeight() return self.fontSize or 14 end
 function obj:GetStringWidth() return self:GetUnboundedStringWidth() end
 function obj:GetTextHeight() return self:GetStringHeight() end
 function obj:Disable() self.enabled=false end
 function obj:Enable() self.enabled=true end
 function obj:IsEnabled() return self.enabled~=false end
 function obj:HasFocus() return false end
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
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
 function obj:IsShown() return self.shown end
 function obj:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() return object() end
 function obj:CreateFontString()
  local font=object()
  self.fonts=self.fonts or {};self.fonts[#self.fonts+1]=font
  return font
 end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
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
local inFlight=false;UnitOnTaxi=function()return inFlight end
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
 "GuidedBatch","JourneyRecommendations","GuidedSequence","DungeonReadiness","LevelingActivityPlanner","LevelGuidePlanBoard","LevelGuideSuggestedAtlas","LevelGuideRewardUpgrades","LevelGuideOptimalQuest","LevelGuideXPProjection","LevelGuideSuggestedDashboard","LevelGuideArrival","LevelGuideBatchView","LevelGuideQuestSearchData","LevelGuideQuestSearch","LevelGuide"}) do load(f) end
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

local questMap={[4504]=1446,[2877]=1425,[3063]=1444,[5155]=1448,[5082]=1452,[3883]=1449,[6024]=1423}
local names={[1446]="Tanaris",[1425]="The Hinterlands",[1444]="Feralas",[1448]="Felwood",[1452]="Winterspring",[1449]="Un'Goro Crater",[1423]="Eastern Plaguelands"}
local ids={4504,2877,3063,5155,5082,3883,6024}
local base=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)if names[id] then return {name=names[id],mapType=3} end return base(id) end
C_QuestLog.GetQuestUiMapID=function(id)return questMap[id] end
C_QuestLog.GetNextWaypointForMap=function(id,m)if m==questMap[id] and C_QuestLog.IsOnQuest(id) then return .45,.57 end end
side,level,race,area,guid="Horde",55,2,1446,"Player-123-8921"
UnitRace=function()return "Orc","Orc",2 end
for i,id in ipairs(ids) do
 held[i]=row(id);rewards[id]=2000+i*450
 progress[id]={{type="item",numRequired=1,numFulfilled=0,finished=false,text="Current native objective"}}
end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
w:SetSize(1340,880);w.scalePercent=70;w.layout()

local now,seq,callbacks=0,0,{}
local function timers()
 C_Timer={After=function(delay,fn) seq=seq+1;callbacks[#callbacks+1]={at=now+math.max(delay,.01),seq=seq,fn=fn} end}
 debugprofilestop=function()return now*1000 end
end
local function pump(duration)
 local untilTime=now+duration
 while true do
  table.sort(callbacks,function(a,b)return a.at<b.at or a.at==b.at and a.seq<b.seq end)
  local ticket=callbacks[1]
  if not ticket or ticket.at>untilTime then now=untilTime;break end
  table.remove(callbacks,1);now=ticket.at;ticket.fn()
  if w.censusCover and w.censusCover:IsShown() and (w.censusCover.alpha or 1)>0 then
   coverFrames=(coverFrames or 0)+1
   if coverFrames==1 then print("COVER",w.censusCover.note:GetText(),now) end
  end
 end
end
local function nextArea(i)
 area=({1423,1444,1425,1446,1448,1452,1449})[(i-1)%7+1]
 for _,e in ipairs({"ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS","QUEST_POI_UPDATE","QUEST_LOG_UPDATE"}) do observe(e) end
 pump(.3)
end
if arg[1]=="search" then click(w.searchTab);assert(w.questSearchPanel:IsShown())
elseif arg[1]=="rank" then click(f.bestAreas);assert(f:IsTopZonesShown())
else assert(f:IsShown() and f.areaMode=="leveling") end
print("view",arg[1],w.mode,f.areaMode)
local builds=0;local build=AT.BuildLevelGuide
AT.BuildLevelGuide=function(...) builds=builds+1;return build(...) end
local prior=w.result
timers();inFlight=true
for i=1,10 do
 nextArea(i)
 if arg[1]~="search" then AT.FollowLevelingLocation(w) end
 if i==3 and arg[1]=="search" then
  w.questSearchPanel.search:SetText("#4504")
  pump(.1)
  assert(w.questSearchPanel.search:GetText()=="#4504","Search input was reset during the flight")
 end
end
assert((coverFrames or 0)==0,"visible Preparing quest and zone rankings cover during flight: "..(coverFrames or 0).." frames")
assert(builds==0,"unnecessary quest census during flight: "..builds)
assert(w.result==prior,"prior coherent results discarded during flight")
inFlight=false;area=1449
pump(5)
assert(builds==1,"expected exactly one landing census: "..builds)
assert(w.result~=prior,"landing result not published")
assert((coverFrames or 0)==0,"landing cover flashed")
assert(w.result.rawPlayerMap==area,"landing result chart was not refreshed")
local landing=w.result
-- Real quest data still refreshes while grounded, but retains the old
-- visible pane until the async census commits.
rewards[held[1].questID]=rewards[held[1].questID]+100
observe("QUEST_LOG_UPDATE");pump(.24)
assert(w:HasQueuedGuideCensus() and w.result==landing,"genuine quest update did not preserve the prior result until commit")
pump(5)
assert(w.result~=landing and builds==2,"genuine quest change was lost or duplicated")
assert((coverFrames or 0)==0,"foreground cover flashed on real quest update")
if arg[1]=="search" then assert(w.questSearchPanel.search:GetText()=="#4504","Search query lost after landing or quest update") end
-- Normal client arrival events may race the timer. They must merge
-- with the same refresh rather than restart a replacement.
inFlight=true;area=1444;observe("ZONE_CHANGED_NEW_AREA");observe("QUEST_LOG_UPDATE");pump(.3)
inFlight=false;area=1423;observe("ZONE_CHANGED_NEW_AREA");observe("QUEST_LOG_UPDATE");pump(5)
assert(builds==3 and w.result.rawPlayerMap==1423,"arrival event and polling duplicated or lost the replacement: "..builds.."/"..tostring(w.result.rawPlayerMap))
assert((coverFrames or 0)==0,"arrival event exposed loading cover")
-- Closing the pane cancels the scoped taxi refresh, no offscreen census.
inFlight=true;area=1444;observe("ZONE_CHANGED_NEW_AREA");pump(.3)
assert(w.result~=prior and builds==3)
w:Hide();inFlight=false;pump(2);assert(builds==3,"closed window ran a landing census")
assert(writes==0,"native write")
print("PASS",arg[1], "zero opaque cover, no in-flight census, one replacement at landing, genuine quest data updated, closed timer canceled")
