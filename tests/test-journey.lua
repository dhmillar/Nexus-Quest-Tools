local AT={char={}}
local held, completed, turned, offered=false,false,false,false
UnitLevel=function()return 40 end
UnitRace=function()return "Human","Human",1 end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return "Alliance"end
C_Map={GetBestMapForUnit=function()return 1436 end,GetMapInfo=function(i)if i==1436 then return {name="Westfall",mapType=3} end end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return turned end,
 IsQuestTrivial=function()return true end,
 IsOnQuest=function()return held end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function()return {questID=501,title="Report home",isComplete=completed and 1 or nil} end,
 GetQuestObjectives=function()return {{type="monster",finished=false,text="Boars slain: 1/4"}}end,
 GetQuestsOnMap=function()return offered and {{questID=501,isQuestStart=true}} or {} end,
}
AT.ForeverLevelGuideQuests={[501]={1,15,40,0,"ffffffffffffffff",5,1,0,"Report home",{{1,502,4}}}}
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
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



AT.db={enabled=true,questHUDEnabled=true}
assert(loadfile("NQT/GuidedBatch.lua"))("NQT",AT)
assert(loadfile("NQT/JourneyRecommendations.lua"))("NQT",AT)
assert(loadfile("NQT/GuidedSequence.lua"))("NQT",AT)
assert(loadfile("NQT/LevelGuideBatchView.lua"))("NQT",AT)
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
local currentChar="Player-123-ABCD"
function UnitGUID()return currentChar end
function IsIndoors()return false end
function IsInInstance()return false end
local pin,super,combat,accepts,turns,clears,sets,focuses=nil,0,false,0,0,0,0,0
function InCombatLockdown()return combat end
UiMapPoint={CreateFromCoordinates=function(m,x,y)return {uiMapID=m,position={GetXY=function()return x,y end}}end}
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()sets=sets+1 end
C_Map.ClearUserWaypoint=function()clears=clears+1;pin=nil end
C_SuperTrack={GetSuperTrackedQuestID=function()return super end,SetSuperTrackedQuestID=function(q)super=q end}
local status={{held=false,ready=false,done=false},{held=false,ready=false,done=false},{held=false,ready=true,done=false}}
local offers={{questID=1,isQuestStart=true}}
local watch={}
C_QuestLog.IsOnQuest=function(q)return status[q] and status[q].held or q==999 end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return status[q] and status[q].done end
C_QuestLog.ReadyForTurnIn=function(q)return status[q] and status[q].ready end
local function heldRows()
 local r={}
 for q=1,3 do if status[q].held then r[#r+1]={questID=q,title="Fixture quest "..q,level=20,isComplete=status[q].ready and 1 or nil} end end
 return r
end
C_QuestLog.GetNumQuestLogEntries=function()local n=#heldRows();return n,n end
C_QuestLog.GetInfo=function(i)return heldRows()[i] end
C_QuestLog.GetMaxNumQuestsCanAccept=function()return 20 end
C_QuestLog.GetQuestsOnMap=function()return offers end
C_QuestLog.GetQuestWatchType=function(q)return watch[q]end
C_QuestLog.AddQuestWatch=function(q)watch[q]=1;return true end
C_QuestLog.RemoveQuestWatch=function(q)watch[q]=nil;return true end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==2 then return .45,.5 end end
AT.GetReadyQuestTurnInPoint=function(q,m)if q==3 then return m,.6,.7 end end
local focus=AT.FocusQuestFromWorldMap
AT.FocusQuestFromWorldMap=function(q)focuses=focuses+1;return focus(q)end
local HERE,REMOTE="zone:1436","zone:1431"
local fixture={level=UnitLevel("player"),currentMap=1436,currentPlaceID=HERE,places={{name="Westfall",id=HERE,map=1436,kind="zone",total=3,quests={}}}}
local pickup={id=1,name="A local pickup",status="Pick up",fits=true,confirmed=true,kind="other",journeyOffers={[HERE]="map_offer"},
   giver={map=1436,x=.45,y=.52,npc=true,entity=25,name="Verifier"}}
local obj={id=2,name="Do task now",status="In log",held=true,fits=true,confirmed=true,kind="kill"}
local hand={id=3,name="Report now",status="Turn in",held=true,fits=true,confirmed=true,kind="other"}
local realBuild=AT.BuildLevelGuide
AT.BuildLevelGuide=function()
 local rows={}
 if offers[1] and not status[1].held then rows[#rows+1]=pickup end
 if status[2].held and not status[2].done then rows[#rows+1]=obj end
 if status[3].held and not status[3].done then rows[#rows+1]=hand end
 fixture.places[1].quests=rows
 return fixture
end
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide)
local f=assert(w.batchView)
assert(f:IsShown() and not AT.char.levelGuideBatchPilotRecords and not AT.GetLevelGuideRoutePoint())
assert(f.trackNext:IsShown() and f.nextQuest==1 and f.rows[1].info.status=="pick_up")
local external={uiMapID=1436,position={GetXY=function()return .3,.4 end}}
pin=external;f:Update();assert(not f.trackNext:IsShown())
f.trackNext.scripts.OnClick()
assert(pin==external and not AT.GetLevelGuideRoutePoint() and sets==0 and clears==0)
pin=nil;offers={};f.trackNext.scripts.OnClick()
assert(not AT.GetLevelGuideRoutePoint() and sets==0 and clears==0)
offers={{questID=1,isQuestStart=true}};w.scripts.OnEvent(w,"QUEST_POI_UPDATE");combat=true
f.trackNext.scripts.OnClick();assert(not AT.GetLevelGuideRoutePoint())
combat=false;super=999;f.trackNext.scripts.OnClick()
assert(not AT.GetLevelGuideRoutePoint() and super==999)
super=0;f.trackNext.scripts.OnClick()
assert(AT.GetLevelGuideRoutePoint()==1 and sets==0 and clears==0)
f.trackNext.scripts.OnClick();assert(AT.GetLevelGuideRoutePoint()==1)
pin=external;status[1].held=true;status[2].held=true;offers={}
AT.RefreshQuests()
w.scripts.OnEvent(w,"QUEST_ACCEPTED",1)
assert(pin==external and not AT.GetLevelGuideRoutePoint() and sets==0 and clears==0)
pin=nil
w.hideHeld=false;f:Update()
local route
for _,r in ipairs(f.rows)do if r.info and r.info.id==2 then route=r end end
assert(route and route.track:IsShown())
route.track.scripts.OnClick()
assert(focuses==1 and AT.GetQuestHUDManualFocus()==2)
route.track.scripts.OnClick();assert(focuses==1)
status[2].held=false;status[2].done=true;status[3].held=true;AT.RefreshQuests();super=0;w.scripts.OnEvent(w,"QUEST_LOG_UPDATE")
local finish
for _,r in ipairs(f.rows)do if r.info and r.info.id==3 then finish=r end end
assert(finish and finish.info.status=="turn_in" and finish.track:IsShown())
AT.GetReadyQuestTurnInPoint=function()end;f:Update()
assert(not finish.track:IsShown());finish.track.scripts.OnClick();assert(focuses==1)
AT.GetReadyQuestTurnInPoint=function(q,m)return m,.6,.7 end;f:Update()
finish.track.scripts.OnClick();assert(focuses==2 and AT.GetQuestHUDManualFocus()==3)
f.start.scripts.OnClick()
local saved=AT.char.levelGuideBatchPilotRecords[currentChar]
assert(saved and saved.map==1436)
f.finish.scripts.OnClick()
assert(not AT.char.levelGuideBatchPilotRecords[currentChar] and AT.GetQuestHUDManualFocus()==3)
assert(sets==0 and clears==0 and accepts==0 and turns==0)
AT.BuildLevelGuide=realBuild
w.result=realBuild()
w.tabs.zones.scripts.OnClick();assert(not f:IsShown() and w.mode=="zones")
w.tabs.dungeons.scripts.OnClick();assert(not f:IsShown() and w.mode=="dungeons")
w.batchTab.scripts.OnClick();assert(f:IsShown())
print("PASS Journey default UI: Next Action; pickup, objective & turn-in routes; missing evidence/combat/foreign pin/foreign focus; no native pin mutations; explicit plan build/end and Browse/Dungeons")

-- Compare current and remote areas; counts and XP attribution are independent.
status[11]={held=false,ready=false,done=false}
status[12]={held=false,ready=false,done=false}
local remoteOffers={{questID=11,isQuestStart=true}}
C_Map.GetMapInfo=function(q)return {name=q==1436 and "Westfall" or "Duskwood",mapType=3}end
C_QuestLog.GetQuestsOnMap=function(q)return q==1431 and remoteOffers or offers end
local remoteLive={id=11,name="Remote live quest",status="Pick up",fits=true,confirmed=true,kind="other",exactXP=550,journeyOffers={[REMOTE]="map_offer"}}
local later={kind="zone",id=REMOTE,map=1431,name="Duskwood",total=1,quests={
 remoteLive,
 {id=12,name="Catalog only",status="Recorded start",fits=true,confirmed=false,kind="other",estimatedXP=999},
}}
fixture.places[2]=later
w.result=fixture
f.bestAreas.scripts.OnClick()
assert(f.areaPicker:IsShown())
local remote
for _,row in ipairs(f.areaPicker.rows) do if row.area and row.area.id==REMOTE then remote=row end end
assert(remote and remote.name.text=="Duskwood")
assert(remote.item.confirmed==1 and #remote.item.rows==1 and remote.item.verified==550 and remote.item.estimated==0)
assert(remote.detail.text:find("1 ready",1,true) and remote.detail.text:find("550 XP",1,true))
assert(remote.detail.text:find("1 recorded",1,true))
remote.preview.scripts.OnClick()
assert(f.areaPicker.rows[1].name.text=="Remote live quest" and f.areaPicker.rows[1].detail.text:find("550 XP",1,true))
assert(f.areaPicker.rows[1].track==nil)
remoteOffers={};table.remove(later.quests,1);f:Update()
assert(not f.areaPicker.rows[1]:IsShown())
assert(sets==0 and clears==0 and focuses==2)
remoteOffers={{questID=11,isQuestStart=true}};table.insert(later.quests,1,remoteLive);f:Update()
-- Intentionally replace the synthetic catalog just before activating its
-- ranked row. The real census no longer has this exact actionable step.
local toc=assert(io.open("NQT/NQT.toc","r"))
local version=assert(tonumber(toc:read("*a"):match("## Version:%s*1%.5%.(%d+)")))
toc:close()
w.result=realBuild()
f.areaPicker.rows[1].browse.scripts.OnClick()
if version>=734 then
 assert(f:IsShown() and f.areaPicker:IsShown(),"disappeared exact quest must not navigate to the stale area")
else
 assert(not f:IsShown() and w.mode=="zones" and w.selection==REMOTE,"historical area-only Browse baseline")
end
assert(sets==0 and clears==0)
print("PASS Best areas confirms remote offer counts and XP independently; preview refresh drops withdrawn offer; Browse preserves native pins.")
