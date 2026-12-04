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




local here,objectiveMap,side,ready=1449,1449,"Horde",true
local held,combat,indoors={},false,false
local native,manual,pin,writes=0,0,nil,0
local mapOpen,mapChanges,mapReads=0,0,0
local pending={}
C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
local function flush()
 local callbacks=pending;pending={}
 for _,f in ipairs(callbacks) do f() end
 assert(#pending==0)
end
function UnitLevel()return 46 end
function UnitRace()return "Orc","Orc",2 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return side end
function UnitGUID()return "Player-123-5210" end
function GetLocale()return "enUS" end
function IsInInstance()return false end
function IsIndoors()return indoors end
function InCombatLockdown()return combat end
function AcceptQuest()writes=writes+1 end
C_Map.GetBestMapForUnit=function()return here end
C_Map.GetMapInfo=function(m)
 local n={[1449]="Un'Goro Crater",[1446]="Tanaris",[1434]="Stranglethorn Vale"}
 if n[m] then return {name=n[m],mapType=3} end
end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function()writes=writes+1 end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end,
 IsOnQuest=function(q)return held[q]~=nil end,
 ReadyForTurnIn=function(q)return held[q]~=nil and ready end,
 GetQuestUiMapID=function()return objectiveMap end,
 GetLogIndexForQuestID=function(q)if held[q] then return 1 end end,
 GetNumQuestLogEntries=function()local n=next(held) and 1 or 0;return n,n end,
 GetInfo=function()local _,v=next(held);return v end,
 GetMaxNumQuests=function()return 25 end,
 GetQuestRewardXP=function()return 4000 end,
 GetQuestsOnMap=function()mapReads=mapReads+1;return {} end,
 GetNextWaypointForMap=function(q,m)if q==8366 and not ready and m==1446 then return .71,.46 end end,
 AddQuestWatch=function()writes=writes+1 end,
}
WorldMapFrame.SetMapID=function(_,m)mapOpen,mapChanges=m,mapChanges+1 end
WorldMapFrame.GetMapID=function()return mapOpen end
AT.db={enabled=true,questHUDEnabled=true}
for _,f in ipairs({"ForeverVerifiedEndpoints","DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","Quests","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
AT.HasPriorityWaypoint=function()return pin~=nil end
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual>0 and manual or native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
-- Simulate the Rank Quest adapter supplying the previous rendered objective
-- zone for a held quest, which is not evidence of its hand-in location.
AT.GetLevelGuideQuestLog=function()
 local projected={}
 for id,v in pairs(held) do projected[id]={title=v.title,level=v.level,destination=objectiveMap,complete=ready} end
 return projected
end
local function row(q)local d=AT.ForeverLevelGuideQuests[q];return {questID=q,title=d[9],level=d[2]}end
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick);o.scripts.OnClick(o,"LeftButton")end

assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
local home,other=1429,1412
local b=C_Map.GetMapInfo
C_Map.GetMapInfo=function(i)
 if i==home or i==other then return {name=i==home and "Elwynn Forest" or "Mulgore",mapType=3} end
 return b(i)
end
AT.db.autoFocus=false
local fixed={uiMapID=1446,position={GetXY=function()return .4,.45 end}}
pin=fixed
local active
local elwynn,mulgore
local function envMap()return mapOpen end
C_QuestLog.GetQuestsOnMap=function(m)mapReads=mapReads+1;return m==home and elwynn or m==other and mulgore or {} end
local function poi(id,map,x,y)
 return {questID=id,uiMapID=map,x=x,y=y,isQuestStart=false,inProgress=false}
end
local function cold(q)
 assert(not AT.GetReadyQuestTurnInPoint(q,other),"cold Guide resolver used historical site")
 assert(not AT.GetQuestTurnInPoint(q,other),"cold auto route used historical NPC point")
end
for _,case in ipairs({{7905,"Alliance"},{7926,"Horde"}})do
 local q=case[1]
 side=case[2];here,objectiveMap=other,home
 held={[q]=row(q)};ready=true;native=q;manual=q
 elwynn,mulgore=nil,nil
 assert(AT.IsQuestTurnInNavigation(q),"held voucher not native-ready")
 cold(q)
 local foreign=side=="Horde" and "Alliance" or "Horde"
 side=foreign;mulgore={poi(q,other,.39,.42)};cold(q);side=case[2]
 local truePoi=poi(q,other,.39,.42)
 mulgore={truePoi}
 local m,x,y,name=AT.GetReadyQuestTurnInPoint(q,home)
 assert(m==other and x==.39 and y==.42 and name=="Gelvas Grimegate","valid Mulgore POI ignored")
 assert(AT.GetQuestTurnInPoint(q,home)==other and not AT.HasReplacedNativeQuestTurnInPoint(q,other,x,y))
 elwynn={poi(q,home,.4157,.6892)};cold(q)
 assert(AT.HasReplacedNativeQuestTurnInPoint(q,other,x,y),"stale drawn seasonal route must retire")
 elwynn=nil
 mulgore={poi(q,other,.39,.42),poi(q,other,.41,.44)};cold(q)
 local masked={}
 issecretvalue=function(v)return v==masked end
 truePoi.isHidden=masked;mulgore={truePoi};cold(q)
 truePoi.isHidden=nil;truePoi.inProgress=true;cold(q)
 truePoi.inProgress=false;truePoi.isQuestStart=true;cold(q)
 issecretvalue=nil;mulgore=nil;here=home
 elwynn={poi(q,home,.4157,.6892)}
 assert(AT.GetQuestTurnInPoint(q,other)==home,"genuine Elwynn ready POI lost")
 assert(pin==fixed and writes==0)
end
-- Confirm the actual visible Guide map action points at the native site and
-- does not disturb the user pin, even when the stale objective chart is Elwynn.
local q=7926
side,here,objectiveMap,native,manual="Horde",other,home,q,q
held={[q]=row(q)};ready=true;elwynn,mulgore=nil,nil
AT.ToggleLevelGuide();local w=assert(env.NQTLevelGuide);local view=w.batchView
assert(view.nextQuest~=q or view.nextStatus=="turn_in")
assert(not view.mapNext:IsShown() and not view.trackNext:IsShown())
mulgore={poi(q,other,.39,.42)}
w.scripts.OnEvent(w,"QUEST_POI_UPDATE");flush()
assert(view.nextQuest==q and view.mapNext:IsShown() and not view.trackNext:IsShown(),"native ready in Guide: "..tostring(view.nextQuest).." "..tostring(view.mapNext:IsShown()).." "..tostring(view.trackNext:IsShown()))
click(view.mapNext)
assert(mapOpen==other and writes==0 and pin==fixed)
local stale=view.mapNext.scripts.OnClick
mulgore=nil
local before=mapChanges
stale(view.mapNext,"LeftButton")
assert(before==mapChanges,"expired native marker still opened a seasonal chart")
local pos=AT.TownServiceData
local ordinaryVendor=false
for _,r in ipairs(pos)do
 assert(not (r.map==home and (r.id==14828 or r.id==14844 or r.id==14845)),"permanent vendor rows still include the travelling faire")
 if r.map==home and r.id==2046 then ordinaryVendor=true end
end
assert(ordinaryVendor and pin==fixed and writes==0 and not AT.char.levelGuideBatchPilotRecords)
print("PASS both voucher IDs, native Mulgore and Elwynn markers, stale/conflicting points, pin priority and permanent vendors")
