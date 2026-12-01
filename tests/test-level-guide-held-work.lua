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

held,offered,completed=false,false,false
held=true
AT.ToggleLevelGuide()
local g=assert(env.NQTLevelGuide)
if not g.tabs.forYou then g.selection="zone:1436";AT.RefreshLevelGuide() end
assert(g:IsShown() and g.heroName.text=="Westfall")
assert(g.inQuestLog:GetChecked() and not g.quests[1].record)
assert(g.heroAction.text:find("Uncheck In Quest Log",1,true))
g.inQuestLog:SetChecked(false);g.inQuestLog.scripts.OnClick(g.inQuestLog)
local q=g.quests[1]
assert(q.record and q.record.id==501 and q.record.held and q.record.lowXP)
assert(q.detail.text:find("not an XP recommendation",1,true))
assert(q.heldTrack=="unavailable" and not q.record.exactXP and not q.record.estimatedXP)
local gray=west(); assert(gray.score==0 and gray.total==0 and gray.available==0 and gray.progressCount==1)
local summary=AT.SummarizeLevelGuideArea(gray,{q.record},"forYou");assert(summary.availableXP==0 and summary.unknown==0 and summary.starts==0 and summary.confirmed==1)
q.scripts.OnClick(q,"LeftButton")
assert(g.heroAction.text=="Next objective: Boars slain: 1/4",tostring(g.heroAction.text).." / "..tostring(g.selectedQuest))
completed=true
g.scripts.OnEvent(g,"QUEST_LOG_UPDATE")
assert(g.quests[1].record.status=="Turn in" and g.heroAction.text=="Turn in this quest.")
assert(g.quests[1].heldTrack=="unavailable")
g.inQuestLog:SetChecked(true);g.inQuestLog.scripts.OnClick(g.inQuestLog);assert(AT.char.levelGuideHideHeld==true and not g.quests[1].record)
g.inQuestLog:SetChecked(false);g.inQuestLog.scripts.OnClick(g.inQuestLog);assert(AT.char.levelGuideHideHeld==false and g.quests[1].record)
turned=true;held=false
g.scripts.OnEvent(g,"QUEST_TURNED_IN",501)
assert(not g.quests[1].record)
print("Guide browse: gray held row, action, update to turnkey, removal; no starter waypoint or XP estimate.")



