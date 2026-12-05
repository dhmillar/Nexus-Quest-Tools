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

local SHONI,BREADCRUMB,OCCUPIED,MESH=2040,2041,83,50002
guid,map,level="Player-123-8371",1453,20
maps[1453]={name="Stormwind City",mapType=3}
maps[1436]={name="Westfall",mapType=3}
maps[MESH]={name="The Deadmines",mapType=4,parentMapID=1436}
C_Map.GetMapChildrenInfo=function(m,kind)
 if m==1415 and kind==4 then return {{name="The Deadmines",mapID=MESH}} end
 return {}
end
C_QuestLog.GetMaxNumQuestsCanAccept=function()return 1 end
C_QuestLog.GetQuestUiMapID=function(q)if q==SHONI then return MESH end end
C_QuestLog.GetLogIndexForQuestID=function(id)
 for i,r in ipairs(held)do if r.questID==id then return i end end
end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==BREADCRUMB end
local g=assert(AT.LevelGuideQuestGivers[SHONI][1])
assert(g[1]==1453 and g[6]=="Shoni the Shilent")
local kept={uiMapID=1453,position={GetXY=function()return .53,.55 end}}
pin,native=kept,266
local occupied=assert(AT.ForeverLevelGuideQuests[OCCUPIED])
held={{questID=OCCUPIED,title=occupied[9],level=occupied[2],isHeader=false,isComplete=false}}
offers={[1453]={{questID=SHONI,isQuestStart=true,startMapID=1453,x=g[2],y=g[3],questGiverName=g[6]}}}
rewards={[SHONI]=3700}
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide)
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
click(w.tabs.dungeons)
w.search:SetText("Deadmines")
for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name=="Deadmines" then click(a);break end end
local function row()
 for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==SHONI then return r.record end end
end
assert(row() and row().waitingForSpace and w.result.pickupCapacity=="full","fixture needs real Shoni offer blocked by the active quest")
local function visibleCard()
 for _,r in ipairs(w.quests) do if r:IsShown() and r.record and r.record.id==SHONI then return r end end
end
assert(visibleCard().detail:GetText():find("Quest log full",1,true),"full dungeon quest row lost its capacity warning to the giver")
local q=row()
local steps=AT.GetDungeonGuideWalkthrough(q,{kind="dungeon",name="Deadmines"})
assert(steps[1].text:find("Free a quest-log slot",1,true) and steps[2].text:find("Once there is room",1,true)
 and steps[2].text:find("Shoni the Shilent",1,true),"walkthrough must still name the giver without telling the player to pick up immediately")
local before=w.result
local function reopen()click(w.batchTab);click(w.tabs.dungeons)end
reopen();assert(w.result==before and row().waitingForSpace)
held={}
local actual=C_QuestLog.IsOnQuest
C_QuestLog.IsOnQuest=function(q)if q==OCCUPIED then return true end return actual(q) end
reopen();assert(w.result==before and row().waitingForSpace,"a missing row still reported held must not clear occupancy")
C_QuestLog.IsOnQuest=function(q)if q==OCCUPIED then return nil end return actual(q) end
reopen();assert(w.result==before and row().waitingForSpace,"uncertain occupancy must keep the full-log guard")
C_QuestLog.IsOnQuest=actual
reopen()
assert(w.result~=before and row() and not row().waitingForSpace and row().status=="Pick up"
 and row().exactXP==3700,"Dungeons keeps an exact eligible Shoni pickup waiting after confirmed space opens")
assert(not visibleCard().detail:GetText():find("Quest log full",1,true)
 and visibleCard().detail:GetText():find("Shoni the Shilent",1,true),"freed slot must restore the live pickup name")
local refreshed=w.result
reopen();assert(w.result==refreshed,"stable native log must not recensus")
assert(pin==kept and native==266 and writes==0,"Dungeons must not track, accept or write a waypoint while refreshing")
print("PASS Dungeons exact Shoni offer and verified quest-log space re-entry, completion/uncertainty/no-write checks")