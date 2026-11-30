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




local child,zone,level,held,offers,cap=40199,1425,50,{}, {},nil
local writes=0
local texts={}
local create=object
function CreateFrame(kind,name,parent,template)
 local o=create();o.kind,o.parent,o.template=kind,parent,template
 frames[#frames+1]=o
 if name then env[name]=o;_G[name]=o end
 function o:CreateFontString()
  local f=create();f.parent=self;texts[#texts+1]=f;return f
 end
 return o
end
function UnitLevel()return level end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return "Alliance" end
function UnitGUID()return "Player-123-5201" end
function IsInInstance()return false end
function IsIndoors()return false end
function AcceptQuest()writes=writes+1 end
C_Map.GetBestMapForUnit=function()return child end
C_Map.GetMapInfo=function(m)
 if m==40199 then return {name="Aerie Peak",mapType=5,parentMapID=1425} end
 if m==1425 then return {name="The Hinterlands",mapType=3} end
 if m==1446 then return {name="Tanaris",mapType=3} end
end
C_Map.GetMapWorldSize=function()return 5000,4300 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return 0 end,SetSuperTrackedQuestID=function()writes=writes+1 end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end,
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held end, -- single return; cold Classic contract
 GetInfo=function(i)return held[i] end,
 GetMaxNumQuests=function()return cap end,
 GetQuestsOnMap=function(q)return offers[q] or {} end,
 GetQuestUiMapID=function(q)return q==1878 and 1446 or zone end,
 GetNextWaypointForMap=function(q,m)if C_QuestLog.IsOnQuest(q) and m==zone then return .54,.62 end end,
 GetQuestObjectives=function(q)
  if q==81826 then return {{type="item",itemID=219488,numFulfilled=0,numRequired=1,finished=false}} end
 end,
 GetQuestRewardXP=function(q)if q==81826 then return 4900 elseif q==2877 then return 4350 end end,
 AddQuestWatch=function()writes=writes+1 end,
}
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return false end
AT.GetWalkingNavigationID=function()return 0 end
AT.GetQuestHUDManualFocus=function()return 0 end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
for _,s in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local H,Q=81826,2877
local function logRow(id,ready)local d=AT.ForeverLevelGuideQuests[id];return {questID=id,level=d[2],title=d[9],isComplete=ready and 1 or nil}end
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick,"missing shown button");o.scripts.OnClick(o,"LeftButton") end
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide)
local f=assert(w.batchView)
local p=assert(f.areaPicker)
local function event(e)w.scripts.OnEvent(w,e)end
local function findText(parent,needle)
 for _,x in ipairs(texts)do if x.parent==parent and x:IsShown() and x:GetText():find(needle,1,true)then return x end end
end
local function area(id)
 for _,r in ipairs(p.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function quest(id)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==id then return r end end
end
local function button(parent,name)
 for _,o in ipairs(frames)do if o.parent==parent and o:IsShown() and o.caption and o.caption:GetText()==name then return o end end
end
-- Cold chart: no C_QuestLog offers or character holdings. There are actual
-- recorded leads available for Browse, but no server-confirmed ranking.
assert(not f.nextQuest and not f.start:IsShown() and findText(f,"No local quest action confirmed"))
click(f.bestAreas)
local cold=p.hint:GetText()
assert(#w.result.places>60)
click(button(p,"Journey"))
-- A genuine held objective and route remain usable with no offers and
-- unreadable log capacity. The same must hold when native cap is full.
held={logRow(H,false)};event("QUEST_LOG_UPDATE")
assert(f.nextQuest==H and quest(H).info.status=="objectives" and f.trackNext:IsShown())
click(f.start)
assert(AT.char.levelGuideBatchPilotRecords["Player-123-5201"].ids[1]==H)
cap=1;offers[zone]={{questID=Q,isQuestStart=true,startMapID=zone,x=.42,y=.46}}
event("QUEST_POI_UPDATE")
assert(f.nextQuest==H and quest(H).info.actionable)
click(f.start) -- deliberate rebuild now carries both the existing and blocked quest
assert(f.nextQuest==H and quest(Q).info.status=="waiting_for_space")
assert(not quest(Q).track:IsShown() and quest(H).track:IsShown() and quest(H).skip:IsShown())
click(f.bestAreas)
local hi=assert(area("zone:1425"))
assert(hi.item.verified==4900 and #hi.item.rows==1 and hi.item.confirmed==2 and #hi.item.blocked==1)
assert(p.hint:GetText():find("Ranked by XP",1,true))
click(button(p,"Journey"))
-- Measure bounds on normal, compact, and enlarged layouts with long actual
-- quest text plus all three hitboxes. The bounds are logical UI units.
local safest=1e9
for _,s in ipairs({{750,526,70},{750,526,160},{870,642,100},{1600,900,100}})do
 w:SetSize(s[1],s[2]);w.scripts.OnSizeChanged(w);w.scaleSlider:SetValue(s[3])
 local r=assert(quest(H));assert(r.map:IsShown() and r.track:IsShown() and r.skip:IsShown())
 assert(r.text:GetText():find("Hinterlands Mission VII",1,true))
 local rowWidth=w.canvas:GetWidth()-58
 local mapLeft=rowWidth+r.map.point[4]-r.map:GetWidth()
 local textRight=4+r.text:GetWidth()
 local right=textRight
 if r.status then
  right=rowWidth+r.status.point[4]
  assert(right-r.status:GetWidth()>textRight and r.status:GetText()=="Do objectives")
  assert(r.status:GetWidth()>=r.status:GetUnboundedStringWidth(),"status is visible at resized width")
 end
 safest=math.min(safest,mapLeft-right)
end
-- Remove the valid objective while retaining a real zero-XP held repeat that
-- occupies the sole slot. Best Areas has no actionable XP anywhere.
held={logRow(1878,true)};event("QUEST_LOG_UPDATE")
assert(not f.nextQuest and quest(Q).info.status=="waiting_for_space" and findText(f,"Free a quest-log slot"))
click(f.bestAreas);hi=assert(area("zone:1425"))
assert(#hi.item.rows==0 and hi.item.confirmed==1 and hi.item.verified==0)
local full=p.hint:GetText()
click(hi.preview)
local fullPreview=p.hint:GetText()
cap=nil;event("QUEST_LOG_UPDATE")
local unknownPreview=p.hint:GetText()
assert(area(Q).item.blockedReason=="capacity_unknown")
click(button(p,"All areas"));local unknown=p.hint:GetText()
click(button(p,"Journey"))
assert(not f.nextQuest and quest(Q).info.status=="capacity_unknown" and findText(f,"Check your quest-log space"))
-- The longest disabled stages are not hidden by a quest title at any scale.
if quest(Q).status then
 assert(quest(Q).status:GetText()=="Quest-log space unknown")
 assert(quest(Q).status:GetWidth()>=quest(Q).status:GetUnboundedStringWidth())
end
-- Below-cap no-XP rows are distinct from the hard cap messaging. Legitimate
-- held quest work remains in Journey even when Best Areas has no ranking.
level=60;held={logRow(H,true)};offers={};event("PLAYER_LEVEL_UP")
assert(quest(H).info.status=="turn_in" and f.nextQuest==H and not quest(H).record.estimatedXP)
click(f.bestAreas);assert(not p.rows[1]:IsShown() and p.hint:GetText():find("Level cap",1,true))
assert(writes==0)
print(("MEASURE cold label=%s | full=%s | unknown=%s | minimum button gap=%g"):format(cold,full,unknown,safest))
assert(cold:find("No confirmed quest actions",1,true) and cold:find("recorded",1,true),"cold hint cannot present a list of unverified leads as ranked")
assert(full:find("Quest log is full",1,true) and fullPreview:find("Quest log is full",1,true),"full capacity must explain why no pickup is ready")
assert(unknown:find("Quest-log space unknown",1,true) and unknownPreview:find("Quest-log space unknown",1,true),"unknown capacity is distinct from a full log")
assert(safest>=6,"quest labels cross the Map button hitbox")
print("PASS cold Journey / Best Areas, legitimate held vs unavailable/full/unknown, cap, and non-overlapping status/Map hitboxes")
