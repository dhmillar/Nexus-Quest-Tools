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
local function load(f) assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
for _,f in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","Quests","Walking","LevelGuide"}) do load(f) end
local realBuild=AT.BuildLevelGuide
local region,level,faction=1436,13,"Alliance"
local source={
 [1436]={{questID=12,isQuestStart=true,x=.5629,y=.476,questGiverName="Gryan Stoutmantle"}},
 [1420]={{questID=380,isQuestStart=true,x=.3213,y=.6606,questGiverName="Executor Arren"}},
}
local pin,super,changes=nil,0,0
UnitLevel=function() return level end
UnitFactionGroup=function()return faction end
UnitRace=function()if faction=="Alliance" then return "Human","Human",1 end return "Undead","Scourge",5 end
UnitGUID=function()return faction=="Alliance" and "Player-123-1010" or "Player-123-2020" end
IsInInstance=function()return false end
IsIndoors=function()return false end
C_Map.GetBestMapForUnit=function()return region end
C_Map.GetMapInfo=function(m)
 if m==1436 or m==1420 then return {mapType=3,name=m==1436 and "Westfall" or "Tirisfal Glades"} end
end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()changes=changes+1 end
C_Map.ClearUserWaypoint=function()changes=changes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return super end,SetSuperTrackedQuestID=function(q)super=q end}
C_QuestLog.IsOnQuest=function()return false end
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
C_QuestLog.GetNumQuestLogEntries=function()return 0,0 end
C_QuestLog.GetMaxNumQuestsCanAccept=function()return 20 end
C_QuestLog.GetQuestsOnMap=function(m)return source[m] or {} end
C_QuestLog.GetQuestRewardXP=function(q)return q==380 and 370 or q==12 and 850 or nil end
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide)
local f=assert(w.batchView)
assert(AT.BuildLevelGuide==realBuild)

local function event(e) w.scripts.OnEvent(w,e) end
local function verify(qid,name,expectedXp)
 event("PLAYER_ENTERING_WORLD")
 assert(w.result and #w.result.places>10)
 assert(f.nextQuest==qid and f.rows[1].info.id==qid and f.rows[1].info.status=="pick_up",tostring(f.nextQuest))
 for _,size in ipairs({{750,526},{870,642},{1200,790}}) do
   w:SetSize(size[1],size[2]);w.scripts.OnSizeChanged(w)
   f.bestAreas.scripts.OnClick(f.bestAreas)
   assert(f.areaPicker:IsShown())
   local match
   for _,r in ipairs(f.areaPicker.rows) do
    if r:IsShown() and r.item and r.item.id=="zone:"..region then match=r end
   end
   assert(match,"live ranked region missing")
   assert(match.name:GetText():find(name,1,true))
   assert(match.item.verified==expectedXp,"live area reward "..tostring(match.item.verified))
   f.areaPicker:Hide();f:Update()
 end
 assert(changes==0 and super==0 and not AT.char.levelGuideBatchPilotRecords)
end
verify(12,"Westfall",850)
region,level,faction=1420,4,"Horde"
verify(380,"Tirisfal Glades",370)
for _,r in ipairs(f.rows)do
 if r:IsShown() and r.info and r.info.id>=381 and r.info.id<=383 then
  assert(not r.info.actionable and not r.track:IsShown())
 end
end
source[1420]={};event("QUEST_POI_UPDATE")
assert(f.nextQuest~=380 and changes==0 and super==0 and not AT.char.levelGuideBatchPilotRecords)
print("PASS Westfall and Tirisfal: exact low-level ranked offers and XP, three viewport sizes, faction swap, withdrawn POI and no writes")
