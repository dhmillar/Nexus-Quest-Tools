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
local function west()
 local result=AT.BuildLevelGuide()
 for _,p in ipairs(result.places)do if p.name=="Westfall"then return p,result end end
 error("no Westfall")
end
held=true
local p,result=west()
assert(#AT.FilterLevelGuide(result,"forYou","",1,60)>0,"confirmed held quest disappeared because no XP")
assert(p.quests[1].status=="In log" and not p.quests[1].giver)
assert(AT.GetLevelGuideActionText(p.quests[1])=="Next objective: Boars slain: 1/4")
completed=true
p=west()
assert(p.quests[1].status=="Turn in","native log marked quest complete but Guide did not show turn-in")
assert(AT.GetLevelGuideActionText(p.quests[1])=="Turn in this quest.")
turned=true;held=false
p=west()
assert(#p.quests==0,"already turned-in quest still listed")
turned=false; completed=false; offered=true
p,result=west()
assert(#AT.FilterLevelGuide(result,"forYou","",1,60)==0,"gray unaccepted offer should remain filtered")
assert(p.quests[1].status=="Pick up" and not p.quests[1].fits)
print("Level Guide: held gray -> objective -> native ready -> turn-in -> removed; unaccepted grey still excluded.")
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


local pin, native, writes, clears, watches, combat
native,writes,clears,watches,combat=0,0,0,{},false
C_Map.HasUserWaypoint=function() return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()clears=clears+1;pin=nil end
C_SuperTrack={
 GetSuperTrackedQuestID=function()return native end,
 SetSuperTrackedQuestID=function(q)native=q end,
}
C_QuestLog.GetQuestWatchType=function(q)return watches[q] end
C_QuestLog.AddQuestWatch=function(q)watches[q]=1;return true end
C_QuestLog.RemoveQuestWatch=function(q)watches[q]=nil;return true end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.IsOnQuest=function(q)return held and q==501 or q==999 end
InCombatLockdown=function() return combat end
AT.db={enabled=true,questHUDEnabled=true}
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
local focus=AT.FocusQuestFromWorldMap
local clicks=0
AT.FocusQuestFromWorldMap=function(...)clicks=clicks+1;return focus(...)end
held,offered,completed,turned=true,false,false,false
AT.ToggleLevelGuide()
local g=assert(env.NQTLevelGuide)
g.inQuestLog:SetChecked(false);g.inQuestLog.scripts.OnClick(g.inQuestLog)
local q=g.quests[1]
assert(q.record and q.waypoint:IsShown() and q.heldTrack=="available")
local p={uiMapID=1436,position={GetXY=function()return .4,.45 end}}
pin=p
g.scripts.OnEvent(g,"USER_WAYPOINT_UPDATED")
assert(q.heldTrack=="waypoint")
q.waypoint.scripts.OnClick()
assert(pin==p and not AT.GetQuestHUDManualFocus() and clicks==0 and clears==0 and writes==0)
pin=nil;native=999
g.scripts.OnEvent(g,"SUPER_TRACKING_CHANGED")
assert(q.heldTrack=="other")
q.waypoint.scripts.OnClick()
assert(native==999 and not AT.GetQuestHUDManualFocus() and clicks==0)
local secret={}
issecretvalue=function(v)return v==secret end
local hasPin=C_Map.HasUserWaypoint
C_Map.HasUserWaypoint=function()return secret end
q.waypoint.scripts.OnClick()
assert(clicks==0)
C_Map.HasUserWaypoint=hasPin
native=secret
q.waypoint.scripts.OnClick()
assert(clicks==0)
native=0;combat=true
g.scripts.OnEvent(g,"QUEST_LOG_UPDATE")
q.waypoint.scripts.OnClick()
assert(clicks==0)
combat=false
g.scripts.OnEvent(g,"QUEST_LOG_UPDATE")
q.waypoint.scripts.OnClick()
assert(clicks==1 and AT.GetQuestHUDManualFocus()==501 and q.heldTrack=="active" and q.waypoint.caption.text=="Active")
q.waypoint.scripts.OnClick()
assert(clicks==1 and AT.GetQuestHUDManualFocus()==501)
completed=true
C_QuestLog.ReadyForTurnIn=function(id)return id==501 end
-- Actual world-map focus deliberately retires at objective completion.
-- Do not reacquire automatically: the ready row is an explicit new step.
AT.RefreshQuests()
g.scripts.OnEvent(g,"QUEST_LOG_UPDATE")
assert(q.record.status=="Turn in" and clicks==1)
native=0
q.waypoint.scripts.OnClick()
assert(clicks==2 and AT.GetQuestHUDManualFocus()==501)
held=false;turned=true;AT.RefreshQuests();g.scripts.OnEvent(g,"QUEST_TURNED_IN",501)
assert(not q.record and not AT.GetQuestHUDManualFocus())
assert(clears==0 and writes==0)
print("Real guide row + Quests/Walking: explicit objective/turn-in track, native pin priority, independent focus, combat, no automatic finish retarget or native pin writes")

