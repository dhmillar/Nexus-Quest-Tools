local AT={db={enabled=true,questHUDEnabled=true,questHUDWidth=414,questHUDHeight=395,
    questHUDX=-276,questHUDY=-255,questHUDTheme=1,questHUDRailOpen=false},char={zoneQuestOrigins={ [12]=1 }}}
local entries={
 {isHeader=true,title="Stranglethorn Vale"},
 {questID=11,title="A flight to Duskwood"}, {questID=15,title="No NPC metadata"},
 {isHeader=true,title="Trade Skills"},
 {questID=12,title="Acquired in Stranglethorn"},{questID=13,title="Only in Duskwood"},
 {questID=14,title="Uncertain"},{questID=16,title="Only local POI"},{questID=17,title="Hidden",isHidden=true}
}
local xpRewards={[12]=1200,[15]=999,[16]=1000,[11]=0}
function GetQuestLogRewardXP(q) assert(type(q)=="number");return xpRewards[q] end
local dest={[11]=2,[12]=2,[13]=2,[17]=1}
local map=1
local names={"Stranglethorn Vale","Duskwood"}
C_Map={
 GetBestMapForUnit=function() return map end,
 GetMapInfo=function(i)
    if names[i] then return {mapType=3,name=names[i]} end
    if i==88 then return {mapType=5,parentMapID=1,name="Cave floor"} end
 end
}
C_QuestLog={
 GetNumQuestLogEntries=function() return #entries end,GetInfo=function(i) return entries[i] end,
 ReadyForTurnIn=function(q) return q==16 end,
 GetNextWaypoint=function(q) return dest[q],.5,.5 end,
 GetQuestsOnMap=function(z) return z==1 and {{questID=16,x=.3,y=.4}} or {} end,
 GetQuestObjectives=function(q)
   if q==12 then return {{text="Collect evidence: 2/5",finished=false},{text="Defias slain: 3/3",finished=true}} end
   return {{text="Collect evidence: 2/5",finished=false}}
 end,
}
function GetQuestLogSpecialItemInfo(index)
 if entries[index].questID==12 then return "|Hitem:123|h[Quest Flare]|h",987,3 end
end
function AT.GetQuestOrderPosition(q) if q==12 then return 1 end end
local objs,textures={},{}
local function object()
    local o={shown=true,w=250,h=100,child={},scripts={}}
    function o:Show() self.shown=true end
    function o:Hide() self.shown=false end
    function o:SetShown(v) self.shown=v end
    function o:IsShown() return self.shown end
    function o:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function o:SetScript(k,v) self.scripts[k]=v end
    function o:SetText(v)
        self.text=v
        if self.kind=="EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end
    function o:GetText() return self.text end
    function o:SetPoint(...) self.anchor={...}; self.points=self.points or {}; self.points[self.anchor[1]]=self.anchor end
    function o:SetTexture(v) self.texture=v end
    function o:SetFrameLevel(v) self.level=v end
    function o:GetFrameLevel() return self.level or 2 end
    function o:SetTextColor(...) self.textColor={...} end
    function o:SetFont(...) self.appliedFont={...} end
    function o:SetSize(w,h) self.w,self.h=w,h end
    function o:GetWidth() return self.w end
    function o:SetWidth(w) self.w=w end
    function o:GetUnboundedStringWidth() return #(self.text or "")*((self.appliedFont and self.appliedFont[2]) or 10)*.57 end
    function o:GetHeight() return self.h end
    function o:SetHeight(h) self.h=h end
    function o:GetFont() return unpack(self.appliedFont or {}) end
    function o:SetVerticalScroll(v) self.scroll=v end
    function o:GetVerticalScroll() return self.scroll or 0 end
    function o:EnableMouseWheel(v) self.wheel=v end
    local noop=function() end
    for _,k in ipairs({"SetAllPoints","SetFrameStrata","SetMovable","SetResizable","SetClampedToScreen","SetResizeBounds",
       "RegisterForClicks","RegisterForDrag","RegisterEvent","EnableMouse","SetColorTexture","SetJustifyH",
       "SetWordWrap","SetTexCoord","ClearAllPoints","SetAlpha","SetScrollChild","SetAutoFocus","SetMaxLetters","SetFontObject","SetTextInsets","SetVertexColor"}) do o[k]=noop end
    -- Record actual subscriptions so tests address the same listener WoW would.
    function o:RegisterEvent(event)
        self.registeredEvents=self.registeredEvents or {}
        self.registeredEvents[event]=true
    end
    function o:SetVertexColor(...) self.vertexColor={...} end
    function o:ClearFocus() self.focused=false end
    function o:HasFocus() return self.focused==true end
    function o:GetParent() return self.parent end
    function o:IsMouseOver() return self.mouseOver==true or (self.mouseOver==nil and self.kind~="EditBox" and self.kind~="Frame") end
    function o:SetFocus() self.focused=true end
    function o:CreateTexture() local a=object();a.parent=self;textures[#textures+1]=a;return a end
    function o:SetAtlas(atlas) self.atlas=atlas end
    function o:CreateFontString() local f=object();self.child[#self.child+1]=f;return f end
    return o
end
UIParent=object()
function CreateFrame(kind,_,parent,template)
 local o=object(); o.kind=kind;o.parent=parent;o.template=template;objs[#objs+1]=o;return o
end
local header
local function clickHeader()
    header.scripts.OnMouseDown(header,"LeftButton")
    header.scripts.OnMouseUp(header,"LeftButton")
end
local toolbarLabels={Map=true,Minimal=true,["In Progress"]=true,Completed=true,Zones=true,["+"]=true,["-"]=true}
local function find(value)
 if header and toolbarLabels[value] then
    for _,o in ipairs(objs) do
        if o.parent==header.parent and o.label and o.label.text==value and not o.shown then clickHeader();break end
    end
 end
 for _,o in ipairs(objs) do for _,label in ipairs(o.child) do if label.text==value and o.shown then return o end end end
end
local queued,selected,excluded,ctrl,opened
function AT.ToggleQuestTrackingOrder(q) queued=q;return true end
function AT.ToggleQuestExcluded(q) excluded=q;return true end
C_SuperTrack={SetSuperTrackedQuestID=function(q) selected=q end,GetSuperTrackedQuestID=function() return selected end}
function QuestMapFrame_OpenToQuestDetails(q) opened=q end
function IsControlKeyDown() return ctrl end
assert(loadfile("NQT/DungeonCatalog.lua"))("NQT",AT)
assert(loadfile("NQT/QuestHUD.lua"))("NQT",AT)
do
    local fresh,savedMap,invalid={},{questHUDTheme=1,questHUDThemeSchema=2},{questHUDTheme=99,questHUDThemeSchema=2}
    AT.NormalizeQuestHUDTheme(fresh);AT.NormalizeQuestHUDTheme(savedMap);AT.NormalizeQuestHUDTheme(invalid)
    assert(fresh.questHUDTheme==2 and fresh.questHUDThemeSchema==2 and savedMap.questHUDTheme==1 and invalid.questHUDTheme==2)
end
for i=1,6 do
    local migrated={questHUDTheme=i}
    AT.NormalizeQuestHUDTheme(migrated)
    assert(migrated.questHUDTheme==(i==6 and 2 or 1) and migrated.questHUDThemeSchema==2)
    migrated.questHUDTheme=2
    AT.NormalizeQuestHUDTheme(migrated)
    assert(migrated.questHUDTheme==2,"new Questie preference must persist")
end
local result=AT.BuildQuestHUDModel(1,names[1])
assert(result.zones[1].rows[11].kind=="category" and result.zones[1].rows[12].kind=="recorded")
assert(result.zones[1].rows[15] and result.zones[1].rows[16] and not result.zones[1].rows[13])
assert(result.zones[2].rows[11] and result.zones[2].rows[12] and result.zones[2].rows[13])
assert(not result.rows[17] and not result.zones[1].rows[14])
local copiedTargets,verifiedLink
AT.SetRankQuestItemTargets=function(rows,scroll,verification)
    copiedTargets=rows
    if rows and find("Acquired in Stranglethorn") then
        local row=find("Acquired in Stranglethorn")
        if row.item.link then verifiedLink=verification(row.qid,row.item.rankQuestIndex) end
    end
end
local areaTick
local boot={}
C_Timer={NewTicker=function(_,fn) areaTick=fn end,After=function(delay,fn)
    boot[#boot+1]={delay,fn}
end}
AT.InitQuestHUD()
local startupWatcher
for _,f in ipairs(objs) do if f.scripts.OnEvent and f.registeredEvents and f.registeredEvents.QUEST_ACCEPTED then startupWatcher=f end end
assert(startupWatcher and not objs[1]:IsShown() and #boot==1)
startupWatcher.scripts.OnEvent(startupWatcher,"PLAYER_ENTERING_WORLD")
startupWatcher.scripts.OnEvent(startupWatcher,"QUEST_LOG_UPDATE")
AT.RefreshQuestHUD()
assert(not objs[1]:IsShown() and #boot==1,"login calls must not show partial layout or add redundant redraws")
local first=table.remove(boot,1)
first[2]()
assert(objs[1]:IsShown() and #boot==0,"one initial publication, no delayed repeat flashes")
startupWatcher.scripts.OnEvent(startupWatcher,"QUEST_DATA_LOAD_RESULT")
assert(#boot==1)
local later=table.remove(boot,1)
later[2]()
assert(objs[1]:IsShown() and #boot==0,"late data still refreshes")
C_Timer.After=nil
local function branch(text)
 local o=find(text)
 assert(o and o.kind=="Button" and o.branchKey, text)
 return o
end
for _,v in ipairs(objs) do
 assert(not(v.kind=="Button" and not v.branchKey and v.label and (v.label.text=="In Progress" or v.label.text=="Completed")),"old toolbar toggle still exists")
end
local p,c=branch("-  In Progress"),branch("-  Completed")
local i,t=assert(find("No NPC metadata")),assert(find("Only local POI"))
assert(p.anchor[4]==0 and c.anchor[4]==0)
assert(p.anchor[5]>i.anchor[5] and i.anchor[5]>c.anchor[5] and c.anchor[5]>t.anchor[5])
assert(i.anchor[4]>p.anchor[4] and t.anchor[4]>c.anchor[4] and p.total.text=="3" and c.total.text=="1")
assert(find("4/6 Quests") and not find("Only in Duskwood") and not find("Hidden"))
c.scripts.OnClick(c)
assert(find("No NPC metadata") and not find("Only local POI") and find("4/6 Quests"))
AT.RefreshQuestHUD();branch("+  Completed").scripts.OnClick(branch("+  Completed"))
p=branch("-  In Progress");p.scripts.OnClick(p)
assert(not find("No NPC metadata") and find("Only local POI"))
branch("+  In Progress").scripts.OnClick(branch("+  In Progress"))
local was=C_QuestLog.ReadyForTurnIn
C_QuestLog.ReadyForTurnIn=function(q)return q==15 or was(q) end
AT.RefreshQuestHUD()
local n=0
for _,r in ipairs(objs)do if r.qid==15 and r.shown then n=n+1 end end
assert(n==1 and branch("-  Completed").anchor[5]>find("No NPC metadata").anchor[5])
assert(branch("-  In Progress").total.text=="2" and branch("-  Completed").total.text=="2")
AT.BrowseQuestHUD(2)
assert(find("Only in Duskwood") and not find("Only local POI"))
C_QuestLog.ReadyForTurnIn=function(q)return q==13 or was(q) end;AT.RefreshQuestHUD()
assert(find("Only in Duskwood") and branch("-  Completed").anchor[5]>find("Only in Duskwood").anchor[5])
local search
for _,o in ipairs(objs) do if o.kind=="EditBox" then search=o;break end end
assert(search):SetText("completed")
assert(find("Search Results") and not find("-  In Progress") and find("-  Completed"))
search.scripts.OnEscapePressed(search)
assert(not selected and not queued and not excluded and not opened,"view changes must not change navigation, order, or selection")
print("PASS Rank Quest includes independently expandable in-progress and completed trees, reclassification, scope, search and navigation guards")
