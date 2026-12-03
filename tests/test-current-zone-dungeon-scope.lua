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
do
    local item=assert(find("Acquired in Stranglethorn"))
    assert(item.xp.text=="1.2k XP" and item.xp.shown and item.item.shown)
    assert(item.title.w+item.xp:GetUnboundedStringWidth()+8==item.w-item.title.anchor[2]-12)
    assert(find("No NPC metadata").xp.text=="999 XP")
    assert(not find("A flight to Duskwood").xp.shown,"do not invent XP for a zero reward")
    xpRewards[12]=850
    startupWatcher.scripts.OnEvent(startupWatcher,"PLAYER_LEVEL_UP")
    assert(item.xp.text=="850 XP","refresh character-adjusted XP on level up")
    xpRewards[12]=nil
    C_QuestLog.GetQuestRewardXP=function(q) if q==12 then return 12349 end end
    startupWatcher.scripts.OnEvent(startupWatcher,"QUEST_DATA_LOAD_RESULT",12,true)
    assert(item.xp.text=="12.3k XP","alternate native reward API")
    C_QuestLog.GetQuestRewardXP=nil
    AT.RefreshQuestHUD()
    assert(not item.xp.shown and item.xp.text=="","reused rows must clear unavailable values")
end
print("PASS startup events coalesce into one laid-out HUD, late quest data still refreshes")
for _,o in ipairs(objs) do if o.scripts.OnDragStart and o.scripts.OnMouseUp then header=o;break end end
local function clickButton(label)
    local b=assert(find(label),label);assert(b.kind=="Button");b.scripts.OnClick(b)
end
local feralas=1444
local oldMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(m)
    if m==feralas then return {mapType=3,name="Feralas"} end
    if m==995 then return {mapType=4,name="The Drowned City",parentMapID=feralas} end
    if m==998 then return {mapType=5,name="Cave",parentMapID=feralas} end
    return oldMap(m)
end
function IsInInstance() return false,"none" end
map=998
do
    -- A held dungeon quest can have an outdoor header, local pickup,
    -- projected entrance POI and even an instance floor under this zone.
    -- None proves the current stage has outdoor work.
    local savedNav,savedSpots=AT.GetQuestNavigationID,AT.GetObservedQuestObjectiveSpots
    local stageMap,ready,automatic,verifiedObjective=995,false,false,false
    local testQuest=95789
    entries={{isHeader=true,title="Feralas"},{questID=testQuest,title="Rank scope dungeon check"}}
    AT.char.zoneQuestOrigins={[testQuest]=feralas}
    C_QuestLog.GetQuestUiMapID=function() return feralas end
    C_QuestLog.GetQuestsOnMap=function(m)
        if m==feralas then return {{questID=testQuest,x=.1,y=.2,inProgress=true,uiMapID=feralas}} end
        return {}
    end
    C_QuestLog.GetNextWaypoint=function() return stageMap,.4,.5 end
    AT.IsQuestReadyForTurnIn=function() return ready end
    AT.GetReadyQuestTurnInPoint=function() if ready then return stageMap,.4,.5 end end
    AT.GetQuestNavigationID=function() if automatic then return testQuest,"nearby-turn-in" end end
    AT.GetObservedQuestObjectiveSpots=function(q,m)
        if verifiedObjective and q==testQuest and m==feralas then return {{feralas,.45,.55}} end
    end
    local function scope()
        return AT.BuildQuestHUDModel(feralas,"Feralas",998)
    end
    local function update()
        startupWatcher.scripts.OnEvent(startupWatcher,"QUEST_LOG_UPDATE")
        AT.RefreshQuestHUD();AT.BrowseQuestHUD(nil)
    end
    local disputed=scope()
    assert(disputed.dungeons["The Drowned City"].rows[testQuest])
    assert(not disputed.currentOutdoor.rows[testQuest],"dungeon work must not fill an empty outdoor Current Zone")
    update()
    assert(find("Feralas") and not find("Rank scope dungeon check"),"empty Current must hide dungeon row")
    stageMap=nil
    assert(not scope().currentOutdoor.rows[testQuest],"pickup, outdoor header and entrance POI alone do not prove outdoor work")
    stageMap=feralas
    assert(not scope().currentOutdoor.rows[testQuest],"a generic outdoor waypoint can just be the dungeon entrance")
    verifiedObjective=true
    assert(scope().currentOutdoor.rows[testQuest],"verified outdoor work remains visible")
    verifiedObjective=false
    stageMap=995;ready=true;automatic=true
    assert(not scope().currentOutdoor.rows[testQuest],"dungeon turn-in floor cannot inherit its parent outdoor zone")
    update()
    assert(not find("Rank scope dungeon check"),"nearby turn-in must not reinsert dungeon hand-in into Current")
    stageMap=feralas
    assert(scope().currentOutdoor.rows[testQuest],"real outdoor turn-in of a dungeon quest belongs here")
    update()
    assert(find("Rank scope dungeon check"),"real outdoor hand-in keeps automatic Completed")
    stageMap=995;ready=false;automatic=false
    update()
    if not find("Zones") then header.mouseOver=true;clickHeader() end
    clickButton("Zones");clickButton("All Dungeons")
    assert(find("Rank scope dungeon check"),"explicit dungeon filter retains the held dungeon quest")
    AT.BrowseQuestHUD(nil)
end
print("PASS Current Zone scope, verified outdoor objectives and hand-ins, and explicit dungeon view")
