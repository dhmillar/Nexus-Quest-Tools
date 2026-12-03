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
do
    local initialEntries=entries
    local initialNavigation,initialSample=AT.GetQuestNavigationID,AT.SampleQuestAreas
    local active,near=105,{[102]="near",[104]="inside"}
    entries={
        {isHeader=true,title="Stranglethorn Vale"},
        {questID=101,title="General low",level=6},{questID=102,title="Near high",level=28},
        {questID=103,title="General high",level=31},{questID=104,title="Near low",level=18},
        {questID=105,title="Tracked high",level=50},{questID=106,title="Unknown level"}
    }
    AT.GetQuestNavigationID=function()return active end
    AT.SampleQuestAreas=function(ids)
        local r={}
        for q in pairs(ids) do r[q]=near[q] or "outside" end
        return r
    end
    local function order(...)
        local shown={}
        for _,b in ipairs(objs) do
            if b.shown and b.qid and b.circle and b.anchor and b.anchor[5] and b.qid>=101 then shown[#shown+1]=b end
        end
        table.sort(shown,function(a,b)return a.anchor[5]>b.anchor[5] end)
        local ids={}
        for i,b in ipairs(shown) do ids[i]=b.qid end
        assert(table.concat(ids,",")==table.concat({...},","),table.concat(ids,","))
    end
    AT.RefreshQuestHUD()
    order(105,104,102,101,103,106)
    near={[103]="near"};areaTick()
    order(105,103,101,104,102,106)
    active=102;AT.RefreshQuestHUD()
    order(102,103,101,104,105,106)
    entries=initialEntries
    AT.GetQuestNavigationID,AT.SampleQuestAreas=initialNavigation,initialSample
    AT.RefreshQuestHUD()
    print("PASS Rank Quest tracked first, nearby leveled next, remote level order, unknown last and movement reshuffle")
end
for _,o in ipairs(objs) do if o.scripts.OnDragStart and o.scripts.OnMouseUp then header=o;break end end
do
    AT.RefreshQuestHUD()
    local body=assert(header).parent
    local panel=body.parent
    local watcher,search,glass,widgets,party=nil,nil,nil,{},nil
    for _,o in ipairs(objs) do
        if o.scripts.OnEvent and o.registeredEvents and o.registeredEvents.GLOBAL_MOUSE_DOWN then watcher=o end
        if o.parent==body and o.kind=="EditBox" then search=o end
        if o.parent==body and o.icon and o.icon.texture and o.icon.texture:find("PartyPerson",1,true) then party=o end
        if o.parent==body and o.icon and o.points and o.points.TOPRIGHT and o.points.TOPRIGHT[5]==-35 then glass=o end
        if o.parent==body and o.label and (toolbarLabels[o.label.text] ) then widgets[#widgets+1]=o end
    end
    assert(watcher and search and glass and party and #widgets>=5)
    local oldTheme,oldFont=AT.db.questHUDTheme,AT.db.questHUDFontOffset
    local title=header.child[1]
    local minimize=assert(find("−"))
    local function state(open)
        assert(minimize.shown,"minimize stays visible")
        assert(title:GetText()=="Rank Quest")
        assert(title.appliedFont[2]==(open and 10 or 18)+AT.db.questHUDFontOffset)
        for _,o in ipairs(widgets) do assert(o.shown==open) end
        assert(party.shown==open)
        assert(search.points.TOPLEFT[5]==(open and -82 or -60))
    end
    local function mouse(target)
        GetMouseFoci=function() return {target} end
        watcher.scripts.OnEvent(watcher,"GLOBAL_MOUSE_DOWN","LeftButton")
    end
    header.mouseOver=true
    local priorTip=GameTooltip
    GameTooltip={
        SetOwner=function(self,owner) self.owner=owner end,
        SetText=function(self,caption) self.caption=caption end,
        IsOwned=function(self,owner) return self.owner==owner end,
        Show=function(self) self.shown=true end,
        Hide=function(self) self.shown=false;self.owner=nil end,
    }
    for _,theme in ipairs({1,2}) do
        AT.db.questHUDTheme=theme;AT.db.questHUDFontOffset=5;AT.RefreshQuestHUD()
        state(false)
        header.scripts.OnEnter(header)
        assert(GameTooltip.shown and GameTooltip.caption=="Click to show Settings")
        header.scripts.OnLeave(header);assert(not GameTooltip.shown)
        header.scripts.OnEnter(header)
        clickHeader(); state(true)
        assert(not GameTooltip.shown)
        header.scripts.OnEnter(header);assert(not GameTooltip.shown)
        assert(header:GetWidth()<panel:GetWidth(),"expanded title hit area must leave toolbar space")
        for _,button in ipairs(widgets) do
            assert(button:GetFrameLevel()>header:GetFrameLevel(),"every toolbar control must be above the header")
            mouse(button); state(true)
        end
        mouse(party); state(true)
        header.scripts.OnMouseUp(header,"LeftButton");state(true)
        body.mouseOver=true
        mouse(UIParent);state(true)
        mouse(nil);state(true)
        -- Exercise an actual font-control click after a world/root focus result.
        local smaller
        for _,button in ipairs(widgets) do
            if button.label.text=="-" and button:GetWidth()==22 then smaller=button;break end
        end
        assert(smaller)
        smaller.scripts.OnClick(smaller)
        assert(AT.db.questHUDFontOffset==4)
        state(true)
        body.mouseOver=false
        mouse(find("Acquired in Stranglethorn"));state(true)
        glass.scripts.OnClick(glass)
        search:SetText("dusk")
        mouse(CreateFrame("Button",nil,UIParent))
        state(false)
        assert(search.shown and not search.focused and search:GetText()=="dusk")
        search.scripts.OnEscapePressed(search)
        assert(glass.shown and not search.shown)
        clickHeader(); state(true); mouse(nil); state(false)
        clickHeader(); state(true); clickHeader(); state(false)
        AT.db.rankQuestLocked=true
        header.scripts.OnMouseDown(header,"LeftButton")
        header.scripts.OnDragStart(header)
        header.scripts.OnMouseUp(header,"LeftButton")
        state(false)
        AT.db.rankQuestLocked=nil
    end
    state(false)
    minimize.scripts.OnClick(minimize)
    assert(AT.db.questHUDCollapsed and not body.shown)
    assert(find("Rank Quest  +")).scripts.OnClick(assert(find("Rank Quest  +")))
    assert(not AT.db.questHUDCollapsed and body.shown)
    state(false)
    GetMouseFoci=nil
    GameTooltip=priorTip
    header.mouseOver=true
    AT.db.questHUDTheme,AT.db.questHUDFontOffset=oldTheme,oldFont
    AT.RefreshQuestHUD()
    print("PASS compact title and toolbar in both themes, title click, click inside, outside/world dismissal, drag and search preservation")
end
do
    local getObjectives=C_QuestLog.GetQuestObjectives
    local originalPack=AT.ObservedQuestDrops
    AT.ObservedQuestDrops={items={[70]={{20,1,8},{21,3,10}},[71]={{23,1,1}}}}
    C_QuestLog.GetQuestObjectives=function(q)
        if q==12 then return {
            {type="item",itemID=70,text="Evidence: 2/5"},
            {type="item",text="Gather |Hitem:71:0|h[Cloth]|h 1/5"},
            {type="item",text="Duplicate: 0/2"},
            {type="monster",text="Evidence: 0/1"},
            {type="item",itemID=700,text="Unknown: 0/1"},
        } end
        return getObjectives(q)
    end
    for style=1,2 do
        AT.db.questHUDTheme=style
        AT.db.rankQuestDropRates=nil
        AT.RefreshQuestHUD()
        local row=assert(find("Acquired in Stranglethorn"))
        assert(row.objectives[1].text:find("13%\226\128\14730%",1,true))
        assert(row.objectives[2].text:find("(100%)",1,true))
        for i=3,5 do assert(not row.objectives[i].text:find("%%%)")) end
        AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find("%%%)"))
        AT.db.rankQuestDropRates=true;AT.RefreshQuestHUD()
        assert(row.objectives[1].text:find("%%%)"))
    end
    AT.ObservedQuestDrops=originalPack
    AT.RefreshQuestHUD()
    assert(not find("Acquired in Stranglethorn").objectives[1].text:find("%%%)"))
    assert(loadfile("NQT/EverlootDrops.lua"))("NQT",AT)
    assert(AT.ObservedQuestDrops.items[783][1][6]==1,"standalone pack includes object loot")
    local fresh=assert(AT.ObservedQuestDrops.items[729][1])
    assert(fresh[1]==4154 and fresh[2]==11 and fresh[3]==23 and fresh[4]>=3 and fresh[5]==3)
    AT.ObservedQuestDrops.items[990001]={{88,3,7,3,2,1}}
    local oldItem,oldFacts=C_Item,AT.ForeverQuestFacts
    AT.ForeverQuestFacts={[12]={0,0,{730,3}}}
    local itemNameCalls=0
    C_Item={GetItemNameByID=function(x) itemNameCalls=itemNameCalls+1;if x==730 then return "Murloc Eye" end end}
    C_QuestLog.GetQuestObjectives=function(q)
        if q==12 then return {
            {type="item",itemID=730,text="Eye with id: 0/3"},
            {type="item",text="0/3: Murloc Eye"},
            {type="item",text="Missing: 0/3"},
            {type="monster",text="Murloc Eye: 0/3"}, {type="item",itemID=990001,text="Object fixture: 0/3"}
        } end
        return getObjectives(q)
    end
    AT.RefreshQuestHUD()
    assert(itemNameCalls<30,"unknown labels must not trigger a catalog-wide native API loop")
    local offline=assert(find("Acquired in Stranglethorn"))
    assert(offline.objectives[1].text:find("(46%)",1,true))
    assert(offline.objectives[2].text:find("(46%)",1,true))
    assert(offline.objectives[5].text:find("(43%)",1,true) and not offline.objectives[5].text:find("~",1,true))
    assert(not offline.objectives[3].text:find("%%%)") and not offline.objectives[4].text:find("%%%)"))
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(not offline.objectives[1].text:find("%%%)"))
    do
        local packed={}
        assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",packed)
        local sample=assert(packed.ForeverQuestDropSamples[99130][286215])
        assert(sample[1][1]==113 and sample[1][2]==4248)
        local previous=AT.ForeverQuestDropSamples
        local previousWindow=AT.ForeverSoloQuestWindowSamples
        local windowSample=assert(packed.ForeverSoloQuestWindowSamples[83][1019])
        assert(windowSample[1][1]==474 and windowSample[1][2]==13 and windowSample[1][3]==21)
        AT.ForeverSoloQuestWindowSamples={[12]={[286215]=windowSample}}
        AT.ForeverQuestDropSamples={[12]={[286215]=sample}}
        local priorObjectives=C_QuestLog.GetQuestObjectives
        C_QuestLog.GetQuestObjectives=function(q)
            if q==11 or q==12 then return {{type="item",itemID=286215,text="Fixture item: 0/1"}} end
            return priorObjectives(q)
        end
        AT.db.rankQuestDropRates=true;AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1 (43%)", tostring(find("Acquired in Stranglethorn").objectives[1].text))
        assert(find("A flight to Duskwood").objectives[1].text=="Fixture item: 0/1",
            "never borrow a sample from another quest that uses the same item")
        local priorGroup=IsInGroup
        local priorGroupPack=AT.ForeverGroupedQuestDropSamples
        local intermediate=assert(packed.ForeverGroupedQuestDropSamples[654])
        assert(intermediate[9437][1][1]==5419 and intermediate[9437][1][2]==17 and intermediate[9437][1][3]==20)
        assert(intermediate[9439][1][1]==5426 and intermediate[9442][1][1]==5423)
        assert(not intermediate[9438] and not intermediate[9440] and not intermediate[9441],
            "do not transfer raw Tanaris sample odds to a different processed item ID")
        local groupedSample=assert(packed.ForeverGroupedQuestDropSamples[447][3254])
        AT.ForeverGroupedQuestDropSamples={[12]={[286215]=groupedSample}}
        IsInGroup=function() return true end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1 (35%)")
        assert(find("A flight to Duskwood").objectives[1].text=="Fixture item: 0/1")
        IsInGroup=function() return false end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1 (43%)")
        AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1")
        IsInGroup=priorGroup
        AT.ForeverGroupedQuestDropSamples=priorGroupPack
        AT.db.rankQuestDropRates=true
        AT.ForeverQuestDropSamples=nil
        IsInGroup=function() return false end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1 (62%)")
        assert(find("A flight to Duskwood").objectives[1].text=="Fixture item: 0/1")
        IsInGroup=function() return true end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text=="Fixture item: 0/1","solo window sample is not group odds")
        IsInGroup=priorGroup
        AT.ForeverSoloQuestWindowSamples=previousWindow
        AT.ForeverQuestDropSamples=previous
        C_QuestLog.GetQuestObjectives=priorObjectives
    end
    print("PASS Questie-off objective renders observed drop estimates for numeric IDs and exact client names; toggle and unknowns")
    AT.db.rankQuestDropRates=true
    AT.ObservedQuestDrops.items[990002]={{89,2,5,3,2,0}}
    local reads=0
    LibQuestieDB=setmetatable({},{__index=function() reads=reads+1; error("QuestieDB read") end})
    C_QuestLog.GetQuestObjectives=function(q)
        if q==12 then return {{type="item",text="Only Provider Knows: 0/1"}} end
        return getObjectives(q)
    end
    AT.RefreshQuestHUD()
    assert(not find("Acquired in Stranglethorn").objectives[1].text:find("%%%)") and reads==0)
    LibQuestieDB=nil
    do
        local packed={}
        assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",packed)
        assert(packed.ForeverQuestItemNames[1019]=="Red Linen Bandana")
        local facts,names,windows,oldLocale,group=AT.ForeverQuestFacts,AT.ForeverQuestItemNames,AT.ForeverSoloQuestWindowSamples,GetLocale,IsInGroup
        AT.ForeverQuestFacts={[12]={0,0,{1019,6},{730,6}}}
        AT.ForeverQuestItemNames=packed.ForeverQuestItemNames
        AT.ForeverSoloQuestWindowSamples={[12]={[1019]=packed.ForeverSoloQuestWindowSamples[83][1019]}}
        C_Item={GetItemNameByID=function() return nil end}
        GetLocale=function()return "enUS" end
        IsInGroup=function()return false end
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 then return {{type="item",numRequired=6,text="Red Linen Bandana: 0/6"},
                {type="item",numRequired=6,text="Different Item: 0/6"}} end
            return getObjectives(q)
        end
        AT.RefreshQuestHUD()
        local row=find("Acquired in Stranglethorn")
        assert(row.objectives[1].text:find("(62%)",1,true),"actual published sample works with cold cache and two same-count item objectives")
        assert(not row.objectives[2].text:find("%%"),"never borrow a percentage for a different item")
        GetLocale=function()return "frFR" end
        AT.RefreshQuestHUD()
        assert(not find("Acquired in Stranglethorn").objectives[1].text:find("%%"),"English fallback cannot match another locale")
        AT.ForeverQuestFacts,AT.ForeverQuestItemNames,AT.ForeverSoloQuestWindowSamples,GetLocale,IsInGroup=facts,names,windows,oldLocale,group
    end
    do
        local packed={}
        assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",packed)
        local early=packed.ForeverEarlyDropSamples
        assert(early[94680][1][1]==265745 and early[94680][1][3]==6 and early[94680][1][4]==15)
        assert(not early[95121],"no mixed hotfix data")
        local expected={{596,3915,595,5,19},{2418,8009,4844,3,15},{2862,9237,5249,8,16},{2862,9237,5253,5,15}}
        for _,record in ipairs(expected) do
            local q,item,npc,drops,loots=unpack(record)
            local matched,typed
            for _,r in ipairs(early[q] or {}) do
                if r[1]==item and r[2]==npc then matched=r[3]==drops and r[4]==loots and r[5]==2 and r[7]==1 end
            end
            for i=3,#packed.ForeverQuestFacts[q] do if packed.ForeverQuestFacts[q][i][1]==item then typed=true end end
            assert(matched and typed,"verified party sample stays with its typed quest item")
        end
        for _,r in ipairs({{2822,8973,5292,8,27,2,71091},{2822,8973,5295,7,16,2,71091},{2973,9369,5278,16,32,2,71037},{2974,9460,7725,12,26,2,71037},{2974,9460,7726,13,24,2,71037},{7730,18961,5247,22,22,2,71037},{1419,6166,2729,58,92,2,70959},{2258,7846,2729,14,92,2,70959},{572,3863,687,20,58,2,70959},{95773,270305,262397,20,57,2,70959},{1108,5797,2893,13,45,2,70959},{2258,7848,2735,7,33,2,70959},{710,4626,2735,6,22,2,70959},{1108,5797,2894,7,19,2,70959},{47,773,475,11,23,3,70938},{60,772,475,6,19,2,70938},{47,773,40,6,18,3,70938},{60,772,40,4,14,2,70938},{91775,248001,40,4,11,2,70938},{556,3714,2271,17,47,2,70888},{557,3715,2359,10,22,2,70888},{556,3714,2272,5,16,2,70888},{189,1519,588,3,11,2,70888},{189,1519,701,4,11,2,70888}}) do
            local q,item,npc,drops,loots,contributors,build=unpack(r)
            local found,typed
            for _,x in ipairs(early[q] or {}) do
                if x[1]==item and x[2]==npc then
                    found=x[3]==drops and x[4]==loots and x[5]==contributors and x[6]==build and x[7]==1
                end
            end
            for i=3,#packed.ForeverQuestFacts[q] do if packed.ForeverQuestFacts[q][i][1]==item then typed=true end end
            assert(found and typed,"exact quest and item, correctly scoped sample")
        end
        local prevEarly,comp,solo,group=AT.ForeverEarlyDropSamples,AT.ForeverRivergladesDropComparison,AT.ForeverQuestDropSamples,IsInGroup
        AT.ForeverEarlyDropSamples={[12]=early[94680]}
        AT.ForeverRivergladesDropComparison={[12]=true}
        AT.ForeverQuestDropSamples={[12]=packed.ForeverQuestDropSamples[93788]}
        IsInGroup=function()return true end
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 then return {
                {type="item",itemID=265745,text="Twilight Missive: 0/3"},
                {type="item",itemID=263972,text="Woodworker's Axe: 0/10"},
            } end
            return getObjectives(q)
        end
        AT.RefreshQuestHUD()
        local r=find("Acquired in Stranglethorn")
        assert(r.objectives[1].text=="Twilight Missive: 0/3 (40%)","current mode inline shows percentage only")
        assert(r.objectives[2].text:find("solo: 30%",1,true),"party must not mislabel solo rate")
        IsInGroup=function()return false end
        AT.RefreshQuestHUD()
        r=find("Acquired in Stranglethorn")
        assert(r.objectives[1].text:find("40%, party sample: 15 loots",1,true),"show the comparison as a party sample, not solo odds")
        assert(r.objectives[2].text:find("(30%)",1,true))
        local refs=AT.ForeverReportedQuestDropReferences
        AT.ForeverReportedQuestDropReferences={[12]=packed.ForeverReportedQuestDropReferences[94829]}
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 or q==11 then return {{type="item",itemID=266148,text="Farmers' Mementos: 0/5"}} end
            return getObjectives(q)
        end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text:find("(9%)",1,true))
        assert(not find("A flight to Duskwood").objectives[1].text:find("reported",1,true))
        AT.ForeverReportedQuestDropReferences=refs

        local windows=packed.ForeverPublicDropWindows
        assert(windows and windows[96109] and windows[96109][266888])
        local oldPublic=AT.ForeverPublicDropWindows
        AT.ForeverPublicDropWindows={[12]={[266888]={[0]={.625,.7272727272}}}}
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 or q==11 then return {{type="item",itemID=266888,text="Collection: 0/5"}} end
            return getObjectives(q)
        end
        IsInGroup=function()return false end
        AT.RefreshQuestHUD()
        assert(find("Acquired in Stranglethorn").objectives[1].text:find("63%",1,true))
        assert(find("Acquired in Stranglethorn").objectives[1].text:find("73%",1,true))
        assert(not find("A flight to Duskwood").objectives[1].text:find("63%",1,true))
        IsInGroup=function()return true end
        AT.RefreshQuestHUD()
        assert(not find("Acquired in Stranglethorn").objectives[1].text:find("63%",1,true),"do not show solo samples as party rates")
        AT.ForeverPublicDropWindows=oldPublic

        local classic={}
        assert(loadfile("NQT/ClassicQuestDropReferences.lua"))("NQT",classic)
        assert(classic.ClassicQuestDropReferences[2870][9248][1]==100)
        assert(classic.ClassicQuestDropReferences[22][723][2]>37)
        local prevClassic=AT.ClassicQuestDropReferences
        AT.ClassicQuestDropReferences={[12]={[990005]={42.9,42.9}}}
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 or q==11 then return {{type="item",itemID=990005,text="Test sample "..q..": 0/5"}} end
            return getObjectives(q)
        end
        local function text12()
            AT.RefreshQuestHUD()
            return find("Acquired in Stranglethorn").objectives[1].text
        end
        assert(text12():find("(43%)",1,true),"unconfigured users see Classic fallback")
        assert(not find("A flight to Duskwood").objectives[1].text:find("43%",1,true),"do not cross quest IDs")
        AT.db.rankQuestLegacyDropRates=false
        assert(not text12():find("43%",1,true),"Classic setting off")
        local dbPack,priorDB,mode={},AT.NQTDB,IsInGroup
        assert(loadfile("NQT/NQTDB.lua"))("NQT",dbPack)
        local row=assert(dbPack.NQTDB.ExactQuestCorpseRates[92551][252760])
        AT.NQTDB={ExactQuestCorpseRates={[12]={[990005]=row}}}
        IsInGroup=function()return false end
        assert(text12():find("(63%)",1,true),"measured Forever rate visible with Classic disabled")
        AT.db.rankQuestDropRates=false
        assert(not text12():find("63%",1,true),"master switch hides true Forever rates")
        AT.db.rankQuestDropRates=nil
        IsInGroup,AT.NQTDB=mode,priorDB
        AT.db.rankQuestLegacyDropRates=true
        AT.db.rankQuestDropRates=false
        assert(not text12():find("43%",1,true),"master off")
        AT.db.rankQuestDropRates=nil
        AT.ForeverPublicDropWindows={[12]={[990005]={[1]={.19,.19}}}}
        assert(text12():find("(19%)",1,true),"Forever measurement wins")
        AT.ForeverPublicDropWindows=oldPublic
        AT.ClassicQuestDropReferences=prevClassic
        AT.db.rankQuestLegacyDropRates=nil


        AT.ForeverEarlyDropSamples={[12]=early[596]}
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 or q==11 then return {{type="item",itemID=3915,text="Bloody Bone Necklace: 0/25"}} end
            return getObjectives(q)
        end
        for _,grouped in ipairs({true,false}) do
            IsInGroup=function() return grouped end
            AT.RefreshQuestHUD()
            local suffix=grouped and " (27%)" or " (27%, party sample: 19 loots)"
            assert(find("Acquired in Stranglethorn").objectives[1].text=="Bloody Bone Necklace: 0/25"..suffix,"same-mode compact, comparison remains marked")
            assert(not find("A flight to Duskwood").objectives[1].text:find("27%",1,true))
        end
        AT.ForeverEarlyDropSamples,AT.ForeverRivergladesDropComparison,AT.ForeverQuestDropSamples,IsInGroup=prevEarly,comp,solo,group
    end
    C_Item,AT.ForeverQuestFacts=oldItem,oldFacts
    C_QuestLog.GetQuestObjectives=getObjectives
    AT.db.questHUDTheme=1;AT.db.rankQuestDropRates=nil;AT.RefreshQuestHUD()
    local testRow=find("Acquired in Stranglethorn"); for i=#testRow.objectives,3,-1 do testRow.objectives[i]=nil end
    print("PASS actual Rank Quest rows both themes, current amount kept, bundled rates, range/partial coverage, exact linked item, ambiguous/non-item/absent excluded, toggle")
end
do
    local priorDB,priorLocale,priorObjectives=AT.NQTDB,GetLocale,C_QuestLog.GetQuestObjectives
    local priorObject=AT.GetQuestLootObjectName
    GetLocale=function()return "enUS" end
    local source={NQTDB={NamedObjectPickups={[12]={[999371]={{629472,"Admiral's Treasure Chest"},{629473,"Admiral's Treasure Chest"}}}}}}
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",source)
    AT.GetQuestLootObjectName=source.GetQuestLootObjectName
    C_QuestLog.GetQuestObjectives=function(q)
        if q==12 or q==11 then return {{type="item",itemID=999371,text="Lamora's Loot: 0/1"}} end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local a,other=find("Acquired in Stranglethorn"),find("A flight to Duskwood")
    assert(a.objectives[1].text:find("Loot: Admiral's Treasure Chest",1,true))
    assert(not a.objectives[1].text:find("%%") and not other.objectives[1].text:find("Treasure Chest",1,true),
        "no inferred rate or cross-quest label: "..a.objectives[1].text.." / "..other.objectives[1].text)
    GetLocale=function()return "koKR" end
    AT.RefreshQuestHUD()
    assert(not a.objectives[1].text:find("Treasure Chest",1,true),"no unlocalized source label")

    -- Test the published catalog and the real HUD branch with adjacent,
    -- explicitly identified objectives; object windows are not drop odds.
    assert(loadfile("NQT/NQTDB.lua"))("NQT",source)
    GetLocale=function()return "enUS" end
    local visited=entries[5]
    assert(visited.questID==12)
    entries[5]={questID=99130,title="An Enticing Offer"}
    dest[99130]=1
    C_QuestLog.GetQuestObjectives=function(q)
        if q==99130 then return {
            {type="item",itemID=286215,numRequired=6,text="Vial of Animal Blood: 0/6"},
            {type="item",itemID=286214,numRequired=18,text="Duskweed Petal: 4/18"}
        } end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local offer=assert(find("An Enticing Offer"))
    assert(offer.objectives[2].text:find("Duskweed Petal: 4/18",1,true))
    assert(offer.objectives[2].text:find("Loot: Overgrown Duskweed",1,true))
    assert(not offer.objectives[2].text:find("%%") and not offer.objectives[1].text:find("Overgrown Duskweed",1,true))
    entries[5]={questID=4290,title="The Fare of Lar'korwi"}
    dest[4290]=1
    C_QuestLog.GetQuestObjectives=function(q)
        if q==4290 then return {{type="item",itemID=11504,numRequired=1,text="Piece of Threshadon Carcass: 0/1"}} end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local carcass=assert(find("The Fare of Lar'korwi"))
    assert(carcass.objectives[1].text:find("Loot: Fresh Threshadon Carcass",1,true))
    assert(not carcass.objectives[1].text:find("%%"))
    assert(not carcass.objectiveMobHits[1] or not carcass.objectiveMobHits[1].shown)
    dest[4290]=nil
    entries[5]={questID=1667,title="Dead-tooth Jack"}
    dest[1667]=1
    C_QuestLog.GetQuestObjectives=function(q)
        if q==1667 then return {
            {type="item",objectiveID=381721,itemID=6782,numRequired=1,text="Marshal Haggard's Badge: 0/1"},
            {type="item",itemID=6783,numRequired=1,text="Dead-tooth's Key: 0/1"}
        } end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local badge=assert(find("Dead-tooth Jack"))
    assert(badge.objectives[1].text:find("Loot: Dead-tooth's Strongbox",1,true),"Badge must identify the true chest source")
    assert(not badge.objectives[1].text:find("%%"))
    assert(not badge.objectives[2].text:find("Strongbox",1,true),"Do not assign chest source to the prerequisite key")
    local name,object=source.GetQuestLootObjectName(1667,6782)
    assert(name=="Dead-tooth's Strongbox" and object==85563)
    assert(not source.GetQuestLootObjectName(1666,6782))
    assert(not source.GetQuestLootObjectName(1667,6783))
    dest[1667]=nil
    entries[5]={questID=75,title="The Legend of Stalvan"}
    dest[75]=1
    C_QuestLog.GetQuestObjectives=function(q)
        if q==75 then return {{type="item",objectiveID=380108,itemID=921,numRequired=1,text="A Faded Journal Page: 0/1"}} end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local stalvan=assert(find("The Legend of Stalvan"))
    assert(stalvan.objectives[1].text:find("Loot: Marshal Haggard's Chest",1,true),"A Faded Journal Page must identify the actual chest")
    assert(not stalvan.objectives[1].text:find("%%"))
    assert(not stalvan.objectiveMobHits[1] or not stalvan.objectiveMobHits[1].shown)
    local name,object=source.GetQuestLootObjectName(75,921)
    assert(name=="Marshal Haggard's Chest" and object==1562)
    assert(not source.GetQuestLootObjectName(78,921),"Later supplied-page delivery is not another pickup")
    assert(not source.GetQuestLootObjectName(75,6782),"The warrior badge belongs to a different container")
    dest[75]=nil
    entries[5]={questID=97029,title="Eluvi'ana"}
    dest[97029]=1
    C_QuestLog.GetQuestObjectives=function(q)
        if q==97029 then return {{type="item",objectiveID=474836,itemID=264501,numRequired=1,text="Ancient Skyborne Blade: 0/1",finished=false}} end
        return priorObjectives(q)
    end
    AT.RefreshQuestHUD()
    local eluvi=assert(find("Eluvi'ana"))
    assert(eluvi.objectives[1].text:find("Loot: Ancient Sword",1,true),"Actual Ancient Sword source must display")
    assert(not eluvi.objectives[1].text:find("%%"),"Do not report a game-object pickup as a combat drop chance")
    assert(not eluvi.objectiveMobHits[1] or not eluvi.objectiveMobHits[1].shown,"Hand-in NPC is not a combat target")
    local ename,oid=source.GetQuestLootObjectName(97029,264501)
    assert(ename=="Ancient Sword" and oid==618822)
    assert(not source.GetQuestLootObjectName(97029,276188),"Reward must not inherit the pickup")
    dest[97029]=nil
    entries[5]=visited;dest[99130]=nil

    -- Replay exact 71139 item counters with neither inventory names nor links ready.
    local originalItem, originalItemInfo=C_Item,GetItemInfo
    C_Item={};GetItemInfo=nil
    for _,r in ipairs({
        {93737,"The Broken Construct",467281,260881,"Obtain Crystallized lightning from the Shriekling Cave","Construct Parts",616468},
        {93737,"The Broken Construct",467282,260883,"Obtain Enchanted Gyrozephyr from Windsong Lake","Construct Parts",616466},
        {93927,"A Last Request",467962,263415,"Raani's Favorite Feather","Raani Windgazer",617675},
    }) do
        local q,title,record,item,caption,objectName,objectID=unpack(r)
        local oldDest=dest[q]
        entries[5]={questID=q,title=title}
        dest[q]=1
        local objective={type="item",text=caption..": 0/1",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)
            if id==q then return {objective} end
            return priorObjectives(id)
        end
        AT.RefreshQuestHUD()
        local row=assert(find(title))
        assert(row.objectives[1].text:find("Loot: "..objectName,1,true),
            "cold object source missing: "..q..":"..item.." "..row.objectives[1].text)
        assert(not row.objectives[1].text:find("%%"))
        assert(not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown)
        local name,oid=source.GetQuestLootObjectName(q,item)
        assert(name==objectName and oid==objectID)
        objective.objectiveID=record
        assert(AT.ResolveRankQuestObjectiveItem(q,objective,objective.text)==item)
        objective.objectID=objectID  -- This ID names the container, not the item.
        assert(not AT.ResolveRankQuestObjectiveItem(q,objective,objective.text))
        objective.objectID=nil
        assert(not AT.ResolveRankQuestObjectiveItem(q,objective,caption..": 0/2"))
        entries[5],dest[q]=visited,oldDest
    end
    C_Item,GetItemInfo=originalItem,originalItemInfo
    AT.NQTDB,GetLocale,C_QuestLog.GetQuestObjectives=priorDB,priorLocale,priorObjectives
    AT.GetQuestLootObjectName=priorObject
    AT.RefreshQuestHUD()
    print("PASS exact named object loot sources on matching Rank Quest rows without percentages")
end
do
    local q,item=96873,247884
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="A Pain in the Neck"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=474447,itemID=item,numRequired=3,finished=done,text="Luminous Residue: 0/3"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("A Pain in the Neck"))
    local label=row.objectives[1].text
    assert(label:find("Disenchant Hexed Pendant",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Disenchant Hexed Pendant" and reagent==275724)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,275724) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Disenchant",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact Luminous Residue hints to disenchant the pendant and never targets a corpse")
end

do
    local q,item=2879,9306
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="The Stave of Equinex"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=382181,itemID=item,numRequired=1,finished=done,text="Stave of Equinex: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("The Stave of Equinex"))
    local label=row.objectives[1].text
    assert(label:find("Gather all four flames, then use Troyas' Stave at the Equinex Monolith",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Gather all four flames, then use Troyas' Stave at the Equinex Monolith" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,9263) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"The energized stave is not creature loot")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"The result is never sold")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(2942,item),"Do not repeat the action on the already energized stave hand-in")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Gather all four flames",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Equinex tells players to energize the stave without changing targeting")
end


do
    local q,item=6027,15803
    local entry,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local prep,drops,display,target=AT.GetQuestLootPreparationHint,AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget
    local db={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    GetLocale=function()return "enUS"end
    AT.GetQuestLootPreparationHint=db.GetQuestLootPreparationHint
    AT.GetQuestDropMobNames=db.GetQuestDropMobNames
    AT.GetQuestMobDisplayID=db.GetQuestMobDisplayID
    local selected
    AT.SetQuestMobTarget=function(n)selected=n;return true end
    entries[5]={questID=q,title="Book of the Ancients"};dest[q]=1
    local book={type="item",objectiveID=383451,itemID=item,numRequired=1,text="Book of the Ancients: 0/1",finished=false}
    local gem={type="item",objectiveID=383452,itemID=15766,numRequired=1,text="Gem of the Serpent: 1/1",finished=true}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {book,gem} end return orig(id) end
    AT.RefreshQuestHUD()
    local row=assert(find("Book of the Ancients"))
    assert(row.objectives[1].text:find("Place the Gem of the Serpent on the Serpent Statue at Ranazjar Isle",1,true),"Missing pre-fight summoning step")
    assert(not row.objectives[2].text:find("Serpent Statue",1,true))
    local icon=row.objectiveMobIcons[1]
    assert(icon.shown and icon.mobName=="Lord Kragaru")
    icon.scripts.OnClick(icon,"LeftButton");assert(selected=="Lord Kragaru")
    assert(not db.GetQuestLootPreparationHint(q,15766) and not db.GetQuestLootPreparationHint(5741,item))
    GetLocale=function()return "deDE"end;assert(not db.GetQuestLootPreparationHint(q,item))
    GetLocale=function()return "enUS"end;book.finished=true;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Serpent Statue",1,true))
    AT.GetQuestLootPreparationHint,AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget=prep,drops,display,target
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=entry,orig,locale,d
    AT.RefreshQuestHUD()
    print("PASS Book of the Ancients explains the summon and preserves clickable Kragaru")
end

do
    local q,item=7003,18956
    local entry,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestLootPreparationHint","GetQuestDropMobNames","GetQuestMobDisplayID","SetQuestMobTarget"}
    local previous,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do previous[k],AT[k]=AT[k],s[k] end
    local selected
    AT.SetQuestMobTarget=function(n)selected=n;return true end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Zapped Giants"},1
    local residue={type="item",objectiveID=383268,itemID=item,finished=false,text="Miniaturization Residue: 0/15"}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {residue} end return orig(id) end
    AT.RefreshQuestHUD()
    local row=assert(find("Zapped Giants"))
    local hint="Use Zorbin's Ultra-Shrinker on a giant before looting its zapped form"
    assert(row.objectives[1].text:find(hint,1,true),"missing exact Zorbin shrinking prerequisite")
    local found,n=false,0
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown and icon.mobName then
            n=n+1
            assert(icon.mobName:match("^Zapped ") and icon.npcID~=5359)
            icon.scripts.OnClick(icon,"LeftButton")
            assert(selected==icon.mobName)
            if icon.mobName=="Zapped Shore Strider" then found=true end
        end
    end
    assert(n==5 and found,"preserve all five transformed targets")
    assert(not row.objectives[1].text:find("%%"))
    assert(not s.GetQuestLootPreparationHint(7721,item) and not s.GetQuestLootPreparationHint(q,18904))
    GetLocale=function()return "deDE" end
    assert(not s.GetQuestLootPreparationHint(q,item))
    GetLocale=function()return "enUS" end
    residue.finished=true;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find(hint,1,true))
    for _,k in ipairs(keys)do AT[k]=previous[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=entry,orig,locale,d
    AT.RefreshQuestHUD()
    print("PASS Zapped Giants shows required Ultra-Shrinker step, preserves all five transformed macros, rejects unzapped actor")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootPreparationHint","GetQuestCaptureCombatSources","GetQuestMobDisplayID","SetQuestMobTarget"}
    local previous,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do previous[k],AT[k]=AT[k],s[k] end
    local picked
    AT.SetQuestMobTarget=function(n)picked=n;return true end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {3123,9594,381982,"Testing the Vessel","Wildkin Muisek: 0/10",9618,"Use the Muisek Vessel on a slain owlbeast","Savage Owlbeast",2929},
        {3124,9595,381834,"Hippogryph Muisek","Hippogryph Muisek: 0/10",9619,"Use the Muisek Vessel on a slain Frayfeather hippogryph","Frayfeather Hippogryph",5300},
        {3125,9596,382211,"Faerie Dragon Muisek","Faerie Dragon Muisek: 0/8",9620,"Use the Muisek Vessel on a slain Sprite Darter or Sprite Dragon","Sprite Darter",5278},
    }) do
        local q,item,record,title,label,tool,hint,name,npc=unpack(f)
        local prevDest=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local progress={type="item",objectiveID=record,itemID=item,text=label,finished=false}
        local vessel={type="item",itemID=tool,text="Muisek Vessel: 1/1",finished=true}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {progress,vessel} end return orig(id) end
        AT.RefreshQuestHUD()
        local row=assert(find(title))
        assert(row.objectives[1].text:find(hint,1,true),"missing exact Muisek corpse-use step "..q)
        assert(not row.objectives[1].text:find("%%") and not row.objectives[2].text:find("slain",1,true))
        local found
        for _,icon in ipairs(row.objectiveMobIcons)do
            if icon.shown and icon.npcID==npc then
                found=true
                icon.scripts.OnClick(icon,"LeftButton");assert(picked==name)
            end
        end
        assert(found)
        progress.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(hint,1,true))
        assert(not s.GetQuestLootPreparationHint(q,tool))
        dest[q]=prevDest
    end
    GetLocale=function()return "deDE" end
    assert(not s.GetQuestLootPreparationHint(3123,9594))
    for _,k in ipairs(keys)do AT[k]=previous[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS three Muisek steps show exact post-kill vessel instructions, retain live target macros, and no drop rate")
end

do
    local q=96082
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","SetQuestMobTarget"}
    local saved,data={},{}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",data) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],data[k] end
    AT.SetQuestMobTarget=function()error("Bandaging must not configure a kill macro")end
    GetLocale=function()return "enUS"end
    entries[5],dest[q]={questID=q,title="Doctor's Orderly"},1
    local o={type="monster",text="0/3 Wounded Soldier treated",finished=false}
    local tool={type="item",itemID=272126,text="Bandages: 1/1",finished=true}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o,tool} end return orig(id) end
    AT.RefreshQuestHUD()
    local row=assert(find("Doctor's Orderly"))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==263614 and icon.displayID==140907,"missing exact Wounded Soldier treatment portrait")
    assert(hit and hit.shown and hit.objectiveAction=="heal" and hit.npcObjective==1 and not hit.vendorItem)
    icon.scripts.OnClick(icon,"LeftButton");hit.scripts.OnClick(hit,"LeftButton")
    assert(not row.objectives[1].text:find("%%"))
    o.objectiveID,o.npcID=472119,263614
    assert(data.GetQuestObjectiveNPC(q,o,o.text)=="Wounded Soldier" and not data.GetQuestKillMobName(q,o,o.text) and not data.GetQuestCombatSources(q,o,o.text))
    o.npcID=263615;assert(not data.GetQuestObjectiveNPC(q,o,o.text))
    o.npcID=263614;o.objectiveID=472120;assert(not data.GetQuestObjectiveNPC(q,o,o.text))
    o.objectiveID=472119;o.finished=true;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    GetLocale=function()return "deDE"end;assert(not data.GetQuestObjectiveNPC(q,o,o.text))
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.RefreshQuestHUD()
    print("PASS Doctor's Orderly exact Wounded Soldier heal portrait, no kill macro, exact ID and completion guards")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {1861,"Mirror Lake",381655,7206,"Mirror Lake Water Sample","Fill the supplied flask at the base of the Mirror Lake waterfall",7207},
        {6122,"The Principal Source",383464,15845,"Filled Cliffspring Falls Sampler","Fill the sampler at the cave mouth by Cliffspring Falls in Darkshore",15844},
        {96084,"Something's in the Water",472121,281228,"Filled Freshwater Phial","Fill the supplied phial at the pools in the plains north of Farholde Keep",281229},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/1",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing exact water sampling step "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==tool)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS three independently observed water sampler workflows on exact cold Rank Quest result rows")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","SetQuestMobTarget"}
    local saved,data={},{}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",data) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],data[k] end
    AT.SetQuestMobTarget=function()error("Applying salve must not configure a combat macro")end
    GetLocale=function()return "enUS"end
    for _,f in ipairs({
        {6124,383497,12299,12298,10091,"Sickly Deer cured","Sickly Deer",6129},
        {6129,383980,12297,12296,14951,"Sickly Gazelle cured","Sickly Gazelle",6124},
    }) do
        local q,record,credit,npc,display,caption,name,other=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title="Curing the Sick"},1
        local o={type="monster",text="0/10 "..caption,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local row=assert(find("Curing the Sick"))
        local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display,"missing exact sick-animal healing portrait "..q)
        assert(hit and hit.shown and hit.objectiveAction=="heal" and hit.npcObjective==1)
        icon.scripts.OnClick(icon,"LeftButton");hit.scripts.OnClick(hit,"LeftButton")
        o.objectiveID,o.npcID=record,credit
        assert(data.GetQuestObjectiveNPC(q,o,o.text)==name,"show sick animal, not cured credit actor")
        assert(not data.GetQuestKillMobName(q,o,o.text) and not data.GetQuestCombatSources(q,o,o.text))
        assert(not data.GetQuestObjectiveNPC(other,o,o.text))
        o.npcID=credit+2000;assert(not data.GetQuestObjectiveNPC(q,o,o.text))
        o.npcID=npc;assert(data.GetQuestObjectiveNPC(q,o,o.text)==name)
        o.finished=true;AT.RefreshQuestHUD()
        assert(not icon.shown and not hit.shown)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS both exact Curing the Sick variants show the living healing target, not the cured credit or a combat macro")
end

do
    local q,item=92743,254392
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="A Conqueror's Crown"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=465538,itemID=item,numRequired=1,finished=done,text="Conqueror's Crown: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("A Conqueror's Crown"))
    local label=row.objectives[1].text
    assert(label:find("Loot Conqueror's Helm in the Badlands crypt",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Loot Conqueror's Helm in the Badlands crypt" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,255878) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Badlands crypt",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Conqueror Crown uses the witnessed crypt object label, no corpse, ID guess or rate")
end

-- Presentation fixtures use the exact dungeon list for known dungeon rows;
-- the synthetic outdoor chart is not evidence that an unrelated quest is local.
local function selectPresentationScope(q)
    local dungeon=AT.ForeverDungeonForQuest(q)
    if dungeon then objs[1].selectDungeon(dungeon) else AT.BrowseQuestHUD(1) end
end

do
    local q,item=96087,272025
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="In Demand - Plague Records"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=472149,itemID=item,numRequired=1,finished=done,text="Dathrohan's Correspondence: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    selectPresentationScope(q)
    local row=assert(find("In Demand - Plague Records"))
    local label=row.objectives[1].text
    assert(label:find("Stratholme: loot Balnazzar after Dathrohan transforms",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Stratholme: loot Balnazzar after Dathrohan transforms" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,272024) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Do not create a name-only target for the other Balnazzar")
    assert(not resolved.GetQuestMobDisplayID("Balnazzar",true,q,item,235843),"Do not claim the outdoor NPC")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Dathrohan transforms",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.BrowseQuestHUD(nil)
    AT.RefreshQuestHUD()
    print("PASS exact Plague Records transformation is described without a same-name macro")
end

do
    local q,item=94897,266434
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="The Fate of a Loved One"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=469317,itemID=item,numRequired=1,finished=done,text="Resaan's Heirloom: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("The Fate of a Loved One"))
    local label=row.objectives[1].text
    assert(label:find("Search Resaan Nimbuswalker's body in Ban'aethal",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Search Resaan Nimbuswalker's body in Ban'aethal" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,272024) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"A pre-existing NPC corpse is not a kill objective")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Resaan Nimbuswalker",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact Resaan corpse interaction is described without a combat target")
end

for _,fixture in ipairs({{89013,459525},{91608,463106}})do
    local q,record=unpack(fixture)
    local item=238503
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Gettin' Buzzed"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=record,itemID=item,numRequired=5,finished=done,text="Wild Honey: 0/5"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Gettin' Buzzed"))
    local label=row.objectives[1].text
    assert(label:find("Use the Pellet Gun on Wasp Nests",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Use the Pellet Gun on Wasp Nests" and reagent==238501)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,238501) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Do not add an attack target from an incidental tagged source")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Wasp Nests",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact Gettin Buzzed variant describes the supplied tool without a kill macro")
end

do
    local q,item=3909,11243
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="The Videre Elixir"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=382928,itemID=item,numRequired=1,finished=done,text="Videre Elixir: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("The Videre Elixir"))
    local label=row.objectives[1].text
    assert(label:find("Trade Evoroot to Gregan Brewspewer in Feralas",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Trade Evoroot to Gregan Brewspewer in Feralas" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,267454) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Exchange is not a creature drop")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"Do not confuse selling bait with selling Elixir")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(4041,item),"Do not attach the elixir hint to the Evoroot counter")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Trade Evoroot",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Feralas elixir exchange is described without fake loot or direct merchant")
end

do
    local q,item=99162,286360
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Treacherous Cold"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=479527,itemID=item,numRequired=1,finished=done,text="Stoneanvil's Rifle: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Treacherous Cold"))
    local label=row.objectives[1].text
    assert(label:find("Recover beside Mountaineer Stoneanvil",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Recover beside Mountaineer Stoneanvil" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,286357) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Rifle recovery is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"Rifle recovery is not a sale")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(99161,item),"Other quest must not gain this hint")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,286359)=="Recover beside Mountaineer Sunhammer")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,286358)=="Recover beside Mountaineer Coalbeard")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Recover beside",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Dun Morogh rifle recovery never sets a combat target")
end

do
    local q,item=95615,269997
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="In Memoriam"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="gameObject",objectiveID=471055,numRequired=3,finished=done,text="Candles replaced: 0/3"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("In Memoriam"))
    local label=row.objectives[1].text
    assert(label:find("Click memorial candles in the Farholde chapel graveyard",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,nil,{type="gameObject",objectiveID=471055})
    assert(hint=="Click memorial candles in the Farholde chapel graveyard" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,269998) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Supplied candle bundle is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"Supplied candle bundle is not a sale")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(95613,item),"Other quest must not gain this hint")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Click memorial candles",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,nil,{type="gameObject",objectiveID=471055}))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS In Memoriam shows actual graveyard interaction instead of a kill")
end


do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {93830,"Water of Hyjal",467551,263030,"Waterskin filled","Fill Fennar's supplied waterskin at the pond outside the Deadwood Furbolg den",263029},
        {95293,"Smuggler's Special",470286,268824,"Friz's Package delivered","Deliver The Friz Special to Captain Bentcoin in Eastwind Shore",268824},
    }) do
        local q,title,record,result,caption,detail,reagent=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local objective={type="item",text=caption..": 0/1"}
        C_QuestLog.GetQuestObjectives=function(id) if id==q then return {objective} end;return orig(id) end
        AT.RefreshQuestHUD()
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing supplied-step hint "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        objective.objectiveID,objective.objectId=record,result
        local hint,item=data.GetQuestObjectiveAcquisitionHint(q,result,objective)
        assert(hint==detail and item==reagent)
        objective.objectId=result+1
        assert(not data.GetQuestObjectiveAcquisitionHint(q,result,objective))
        objective.objectId=nil;objective.numRequired=2
        assert(not data.GetQuestObjectiveAcquisitionHint(q,result,objective))
        objective.numRequired=nil;objective.finished=true
        AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact supplied waterskin and package workflows in cold Rank Quest without fake corpse targets")
end

do
    local q=95036
    local old,loc,d,api,resolve,has=entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems
    local s={}
    for _,f in ipairs({"QuestMobData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    AT.HasQuestDialogueItems,AT.GetQuestObjectiveNPC=s.HasQuestDialogueItems,s.GetQuestObjectiveNPC
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="A Moon-Kissed Blade"},1
    local o={type="item",finished=false,text="0/1 Collect the note from Trevan"}
    C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o} end return api(id) end
    AT.RefreshQuestHUD()
    local row=assert(find("A Moon-Kissed Blade"))
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==248840 and icon.displayID==129405,"missing exact Trevan dialogue portrait")
    local hit=row.objectiveMobHits[1]
    assert(hit and hit.shown and hit.objectiveAction=="exact" and not hit.vendorItem)
    local oldMacro=AT.SetQuestMobTarget
    AT.SetQuestMobTarget=function()error("Trevan dialogue must never set a kill macro")end
    hit.scripts.OnClick(hit,"LeftButton")
    AT.SetQuestMobTarget=oldMacro
    assert(not row.objectives[1].text:find("%%"))
    o.objectiveID,o.itemID=469963,267454
    assert(s.GetQuestObjectiveNPC(q,o,o.text)=="Trevan Rol")
    o.objectId=267361
    assert(not s.GetQuestObjectiveNPC(q,o,o.text))
    o.objectId=nil
    assert(not s.GetQuestObjectiveNPC(q,o,"0/1 Collect another note"))
    assert(not s.GetQuestObjectiveNPC(q,o,"0/2 Collect the note from Trevan"))
    o.finished=true
    AT.RefreshQuestHUD()
    assert(not icon.shown and not hit.shown)
    entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems=old,loc,d,api,resolve,has
    AT.RefreshQuestHUD()
    print("PASS Moon-Kissed Blade: exact Trevan note dialogue portrait, valid target action, no percentage, native conflict/completion guards")
end

do
    local q,item=592,3913
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Saving Yenniku"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=380402,itemID=item,numRequired=1,finished=done,text="Filled Soul Gem: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Saving Yenniku"))
    local label=row.objectives[1].text
    assert(label:find("Use the Soul Gem on living Yenniku, then collect his soul",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Use the Soul Gem on living Yenniku, then collect his soul" and reagent==3912)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,3912) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Capturing Yenniku is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"The result is never sold")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(581,item),"Do not attach rescue behavior to Hunt for Yenniku")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Use the Soul Gem",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Saving Yenniku preserves the supplied gem and does not set a kill macro")
end


do
    local q,item=1166,5834
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Overlord Mok'Morokk's Concern"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=380929,itemID=item,numRequired=1,finished=done,text="Mok'Morokk's Snuff: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Overlord Mok'Morokk's Concern"))
    local label=row.objectives[1].text
    assert(label:find("Recover in Stonemaul Ruins",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Recover in Stonemaul Ruins" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,5837) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Supplies recovery is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"Supplies recovery is not a sale")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(1167,item),"Other quest must not gain this hint")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,5835)=="Recover near the Den of Flame entrance")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,5836)=="Recover inside the Den of Flame")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Recover in",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Dustwallow supplies recovery never sets a combat target")
end

do
    local q,item=3602,10714
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Azsharite"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=382803,itemID=item,numRequired=1,finished=done,text="Crystallized Azsharite: 0/20"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Azsharite"))
    local label=row.objectives[1].text
    assert(label:find("Collect deposits in southern Azshara. The Felhound Tracker Kit can help",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Collect deposits in southern Azshara. The Felhound Tracker Kit can help" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,10834) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"The crystals are not creature loot")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"The result is never sold")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(3621,item),"Only the Azsharite quest gets this hint")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Collect deposits",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Azsharite shows the actual deposit workflow without blocking optional tracking")
end


do
    local q,item=2203,7867
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="Badlands Reagent Run II"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=381959,itemID=item,numRequired=1,finished=done,text="Vessel of Dragon's Blood: 0/3"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Badlands Reagent Run II"))
    local label=row.objectives[1].text
    assert(label:find("Open the lockbox, then use a vessel on a living scorched guardian dragon",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Open the lockbox, then use a vessel on a living scorched guardian dragon" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,7870) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Filling the vessel is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"The result is never sold")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(2202,item),"Do not attach this action to the preceding quest")
    assert(resolved.GetQuestObjectiveAcquisitionHint(2501,7867)==hint,"Alliance counterpart uses the same proven action")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Open the lockbox",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Badlands Reagent Run II shows both faction-specific vessel objectives without a kill macro")
end


do
    local q,item=3361,10438
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestObjectiveAcquisitionHint=resolved.GetQuestObjectiveAcquisitionHint
    entries[5]={questID=q,title="A Refugee's Quandary"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=382442,itemID=item,numRequired=1,finished=done,text="Felix's Box: 0/1"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("A Refugee's Quandary"))
    local label=row.objectives[1].text
    assert(label:find("Recover in the northwestern troll camp",1,true),"Native acquisition not shown on held objective")
    assert(not label:find("%%"))
    local hint,reagent=resolved.GetQuestObjectiveAcquisitionHint(q,item)
    assert(hint=="Recover in the northwestern troll camp" and reagent==nil)
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,16312) and not resolved.GetQuestObjectiveAcquisitionHint(585,item))
    assert(not resolved.GetQuestDropMobNames(item,q),"Supplies recovery is not a creature kill")
    assert(not resolved.GetQuestObjectiveVendor(q,item),"Supplies recovery is not a sale")
    assert(not resolved.GetQuestObjectiveAcquisitionHint(3360,item),"Other quest must not gain this hint")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,16313)=="Recover in the middle troll camp")
    assert(resolved.GetQuestObjectiveAcquisitionHint(q,16314)=="Recover outside the troll cave")
    local icons=row.objectiveMobIcons or {}
    assert(not (icons[1] and icons[1].shown))
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Recover in",1,true))
    GetLocale=function()return "deDE" end
    assert(not resolved.GetQuestObjectiveAcquisitionHint(q,item))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Coldridge belongings never sets a combat target")
end

do
    local q,item=86616,279225
    local old,orig,locale,d=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local drop,display,object,target=AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID,AT.GetQuestLootObjectName,AT.SetQuestMobTarget
    local resolved={}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",resolved) end
    GetLocale=function()return "enUS" end
    AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID,AT.GetQuestLootObjectName=resolved.GetQuestDropMobNames,resolved.GetQuestMobDisplayID,resolved.GetQuestLootObjectName
    local name
    AT.SetQuestMobTarget=function(t) name=t;return true end
    entries[5]={questID=q,title="Repurposed Totems"};dest[q]=1
    local done=false
    C_QuestLog.GetQuestObjectives=function(id)
        if id==q then return {{type="item",objectiveID=476742,itemID=item,numRequired=12,finished=done,text="Vilebranch Totem: 3/12"}} end
        return orig(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Repurposed Totems"))
    local lhs=row.objectives[1].text
    local icons=row.objectiveMobIcons or {}
    assert(lhs:find("Vilebranch Totem: 3/12",1,true) and not lhs:find("%%"))
    if NQT_TEST_VILE_BEFORE then assert(not lhs:find("Also loot",1,true) and not (icons[1] and icons[1].shown))
    else
        assert(lhs:find("Also loot object",1,true))
        local id
        name,id=resolved.GetQuestLootObjectName(q,item);assert(name=="Vilebranch Totem" and id==669105);name=nil
        assert(icons[1].shown and icons[1].displayID==6535 and icons[1].mobName=="Vilebranch Soothsayer")
        icons[1].scripts.OnClick(icons[1],"LeftButton");assert(name=="Vilebranch Soothsayer")
    end
    done=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find("Also loot",1,true))
    assert(not resolved.GetQuestLootObjectName(q,9472) and not resolved.GetQuestDropMobNames(item,2994))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,d
    AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID,AT.GetQuestLootObjectName,AT.SetQuestMobTarget=drop,display,object,target
    AT.RefreshQuestHUD()
    print("PASS Repurposed Totems renders both verified sources, only actor clickable, no rate")
end

do
    local orig,loc,click=C_QuestLog.GetQuestObjectives,GetLocale,AT.SetQuestMobTarget
    local itemInfo=GetQuestLogSpecialItemInfo
    local used=entries[5]
    local origCombat,origDisplay=AT.GetQuestCombatSources,AT.GetQuestMobDisplayID
    local current={}
    assert(loadfile("NQT/QuestMobData.lua"))("NQT",current)
    assert(loadfile("NQT/NQTDB.lua"))("NQT",current)
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",current)
    AT.GetQuestCombatSources,AT.GetQuestMobDisplayID=current.GetQuestCombatSources,current.GetQuestMobDisplayID
    GetLocale=function()return "enUS" end
    local chosen
    AT.SetQuestMobTarget=function(name) chosen=name;return true end
    entries[5]={questID=3520,title="Screecher Spirits"}
    dest[3520]=1
    GetQuestLogSpecialItemInfo=function(index)
        if entries[index].questID==3520 then return "|Hitem:10699|h[Yeh'kinya's Bramble]|h",987,0 end
        return itemInfo(index)
    end
    local objectiveID=382468
    C_QuestLog.GetQuestObjectives=function(q)
       if q==3520 then
           return {{type="monster",objectiveID=objectiveID,npcID=8612,text="0/3 Screecher Spirits collected",finished=false}}
       end
       return orig(q)
    end
    AT.RefreshQuestHUD()
    local view=assert(find("Screecher Spirits"))
    local icons=assert(view.objectiveMobIcons)
    assert(icons[1].mobName=="Vale Screecher" and icons[1].npcID==5307 and icons[1].displayID==2699)
    assert(icons[2].mobName=="Rogue Vale Screecher" and icons[2].npcID==5308 and icons[2].displayID==3204)
    assert(view.objectives[1].text=="0/3 Screecher Spirits collected","keep the native objective label")
    icons[1].scripts.OnClick(icons[1],"LeftButton");assert(chosen=="Vale Screecher")
    icons[2].scripts.OnClick(icons[2],"LeftButton");assert(chosen=="Rogue Vale Screecher")
    view.objectiveMobHits[1].scripts.OnClick(view.objectiveMobHits[1],"LeftButton");assert(chosen=="Vale Screecher")
    objectiveID=382469; AT.RefreshQuestHUD()
    assert(not icons[1].shown and not icons[2].shown,"conflicting native objective must hide preparation targets")
    local names,ids=current.GetQuestCombatSources(9015,{type="monster",objectiveID=381116,npcID=16166},"Theldren's Team Defeated: 0/1")
    assert(names[1]=="Theldren" and ids.Theldren==16059 and current.GetQuestMobDisplayID("Theldren",true,9015,nil,16059)==15981)
    names,ids=current.GetQuestCombatSources(93949,{type="monster",objectiveID=468000,npcID=257066},"Enchanted Skyhopper Exterminated: 0/8")
    assert(#names==1 and names[1]=="Skyhopper" and ids.Skyhopper==false,"one macro name, no falsely precise creature ID")
    assert(current.GetQuestMobDisplayID("Skyhopper",true,93949,nil,ids.Skyhopper)==139940)
    assert(not current.GetQuestCombatSources(93949,{type="event",objectiveID=468001},"Enchanted Skyhopper Exterminated: 0/8"))
    assert(current.GetQuestKillMobName(86814,{type="monster",npcID=235892},"Prince Halanox slain: 0/1")=="Prince Halanox")
    assert(current.GetQuestKillMobName(95924,{type="monster",npcID=261786},"Ironhide Ravasaurs slain: 0/9")=="Ironhide Ravasaur")
    assert(current.GetQuestMobDisplayID("Ironhide Ravasaur",true,95924,nil,261786)==1337,"use the verified exact creature model")
    C_QuestLog.GetQuestObjectives,GetLocale,AT.SetQuestMobTarget,GetQuestLogSpecialItemInfo=orig,loc,click,itemInfo
    entries[5],AT.GetQuestCombatSources,AT.GetQuestMobDisplayID=used,origCombat,origDisplay
    dest[3520]=nil
    AT.RefreshQuestHUD()
    print("PASS Screecher Spirits sets either exact living creature from clickable Rank Quest portraits; conflicting credit rejected")
end
do
    local savedEntry,oldAPI,oldLocale,oldKill,oldDisplay,oldClick=entries[5],C_QuestLog.GetQuestObjectives,
        GetLocale,AT.GetQuestKillMobName,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget
    local current={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do
        assert(loadfile("NQT/"..f..".lua"))("NQT",current)
    end
    GetLocale=function()return "enUS" end
    AT.GetQuestKillMobName,AT.GetQuestMobDisplayID=current.GetQuestKillMobName,current.GetQuestMobDisplayID
    local selected
    AT.SetQuestMobTarget=function(name)selected=name;return true end
    entries[5]={questID=96003,title="Drawing Down the Malevolent"}
    dest[96003]=1
    local npc=263427
    C_QuestLog.GetQuestObjectives=function(q)
        if q~=96003 then return oldAPI(q) end
        return {
            {type="monster",objectiveID=471800,npcID=npc,text="Bethra'zel slain: 0/1"},
            {type="monster",objectiveID=471805,npcID=263426,text="Mazzogore slain: 0/1"},
        }
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Drawing Down the Malevolent"))
    local icons=row.objectiveMobIcons
    assert(icons[1].mobName=="Bethra'zel the Feeble" and icons[1].displayID==4426)
    assert(icons[2].mobName=="Mazzogore the Weak" and icons[2].displayID==137433)
    icons[1].scripts.OnClick(icons[1],"LeftButton");assert(selected=="Bethra'zel the Feeble")
    icons[2].scripts.OnClick(icons[2],"LeftButton");assert(selected=="Mazzogore the Weak")
    npc=263426;AT.RefreshQuestHUD()
    assert(icons[1].mobName=="Mazzogore the Weak" and not icons[2].shown)
    assert(not current.GetQuestKillMobName(96003,{type="monster",npcID=263427,creatureID=263426},"Bethra'zel slain: 0/1"))
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=savedEntry,oldAPI,oldLocale
    AT.GetQuestKillMobName,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget=oldKill,oldDisplay,oldClick
    dest[96003]=nil
    AT.RefreshQuestHUD()
    print("PASS exact abbreviated kill labels, real portraits and click targets; contradictory native identities rejected")
end
do
  local q=2118
  local old,oldLocale,oldTarget,oldResolver,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  GetLocale=function()return "enUS"end
  AT.SetQuestMobTarget=function()error("Capture cannot set an attack macro")end
  AT.GetQuestObjectiveNPC=db.GetQuestObjectiveNPC
  entries[5]={questID=q,title="Plagued Lands"}
  dest[q]=1
  local credit=11836
  C_QuestLog.GetQuestObjectives=function(quest)
    if quest==q then return {{type="monster",objectiveID=381874,npcID=credit,text="Rabid Thistle Bear captured: 0/1",finished=false}} end
    return orig(quest)
  end
  AT.RefreshQuestHUD()
  local r=assert(find("Plagued Lands"))
  local icon=r.objectiveMobIcons[1]
  local hit=r.objectiveMobHits[1]
  assert(r.objectives[1].text=="(Capture)  Rabid Thistle Bear captured: 0/1")
  assert(icon.displayID==8840 and icon.npcID==2164 and icon.objectiveAction=="capture")
  assert(hit.npcObjective==1 and hit.objectiveAction=="capture" and hit.shown)
  hit.scripts.OnClick(hit,"LeftButton")
  credit=2165;AT.RefreshQuestHUD()
  assert(not hit.shown and not hit.objectiveAction and not icon.shown,"hide and reset recycled capture action on contradictory live ID")
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,dest[q]=old,oldLocale,oldTarget,oldResolver,d
  C_QuestLog.GetQuestObjectives=orig
  AT.RefreshQuestHUD()
  print("PASS actual Rank Quest renders Capture portrait/text and never configures the kill macro")
end

do
  local q=93176
  local saved,locale,oldTarget,oldResolver,oldTargetItems,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  local language="enUS"
  GetLocale=function()return language end
  AT.SetQuestMobTarget=function()error("Specimen must never set an attack macro")end
  AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems=db.GetQuestObjectiveNPC,db.HasQuestDialogueItems
  entries[5]={questID=q,title="My Little Friends"}
  dest[q]=1
  local proof={{466283,213566,"Arbor Tarantula",217588,117131},{466284,213568,"Hay Weevil",217589,117132},{466285,213567,"Flesh Picker",217590,5905}}
  local case=proof[1]
  local wrongItem,wrongID,done=false,false,false
  C_QuestLog.GetQuestObjectives=function(quest)
    if quest==q then return {{type="item",objectiveID=wrongID and 466200 or case[1],itemID=wrongItem and 213565 or case[2],text=case[3].." Specimen: 0/1",finished=done}} end
    return orig(quest)
  end
  local function row() AT.RefreshQuestHUD();return assert(find("My Little Friends")) end
  local function shown(r) return r.objectiveMobIcons and r.objectiveMobIcons[1] and r.objectiveMobIcons[1].shown end
  for _,r in ipairs(proof) do
    case=r
    local hud=row()
    if NQT_TEST_BUGS_BASELINE then assert(not shown(hud),"Expected baseline to have no capture portrait") else
      assert(shown(hud),"Expected capture portrait")
      local icon,hit=hud.objectiveMobIcons[1],hud.objectiveMobHits[1]
      assert(icon.npcID==r[4] and icon.displayID==r[5] and icon.objectiveAction=="capture")
      assert(hit.npcObjective==1 and hit.objectiveAction=="capture" and hit.shown)
      hit.scripts.OnClick(hit,"LeftButton")
      assert(not hud.objectives[1].text:find("%%"))
    end
  end
  wrongID=true;assert(not shown(row()));wrongID=false
  wrongItem=true;assert(not shown(row()));wrongItem=false
  done=true;assert(not shown(row()));done=false
  language="deDE";assert(not shown(row()))
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems,dest[q]=saved,locale,oldTarget,oldResolver,oldTargetItems,d
  C_QuestLog.GetQuestObjectives=orig
  AT.RefreshQuestHUD()
  print("PASS exact specimen capture targets, no attack macro, and ID, locale, completed guards")
end

do
  local q=2944
  local saved,locale,oldTarget,oldResolver,oldTargetItems,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  local language="enUS"
  GetLocale=function()return language end
  AT.SetQuestMobTarget=function()error("Photograph must never set an attack macro")end
  AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems=db.GetQuestObjectiveNPC,db.HasQuestDialogueItems
  entries[5]={questID=q,title="The Super Snapper FX"}
  dest[q]=1
  local proof={{382300,9330,"Snapshot of Gammerita",7977,7114}}
  local case=proof[1]
  local wrongItem,wrongID,done=false,false,false
  C_QuestLog.GetQuestObjectives=function(quest)
    if quest==q then return {{type="item",objectiveID=wrongID and 382301 or case[1],itemID=wrongItem and 9328 or case[2],text=case[3]..": 0/1",finished=done}} end
    return orig(quest)
  end
  local function row() AT.RefreshQuestHUD();return assert(find("The Super Snapper FX")) end
  local function shown(r) return r.objectiveMobIcons and r.objectiveMobIcons[1] and r.objectiveMobIcons[1].shown end
  for _,r in ipairs(proof) do
    case=r
    local hud=row()
    if NQT_TEST_GAMMERITA_BASELINE then assert(not shown(hud),"Expected baseline to have no capture portrait") else
      assert(shown(hud),"Expected capture portrait")
      local icon,hit=hud.objectiveMobIcons[1],hud.objectiveMobHits[1]
      assert(icon.npcID==r[4] and icon.displayID==r[5] and icon.objectiveAction=="photo")
      assert(hit.npcObjective==1 and hit.objectiveAction=="photo" and hit.shown)
      hit.scripts.OnClick(hit,"LeftButton")
      assert(not hud.objectives[1].text:find("%%"))
    end
  end
  wrongID=true;assert(not shown(row()));wrongID=false
  wrongItem=true;assert(not shown(row()));wrongItem=false
  done=true;assert(not shown(row()));done=false
  language="deDE";assert(not shown(row()))
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveNPC,AT.HasQuestDialogueItems,dest[q]=saved,locale,oldTarget,oldResolver,oldTargetItems,d
  C_QuestLog.GetQuestObjectives=orig
  AT.RefreshQuestHUD()
  print("PASS exact Gammerita photo target, no attack macro, and ID, locale, completed guards")
end


do
  local q=95508
  local old,oldLocale,oldTarget,oldCombat,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local oldDisplay=AT.GetQuestMobDisplayID
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  GetLocale=function()return "enUS"end
  local target
  AT.SetQuestMobTarget=function(n)target=n;return true end
  AT.GetQuestCombatSources=db.GetQuestCombatSources
  AT.GetQuestMobDisplayID=db.GetQuestMobDisplayID
  entries[5]={questID=q,title="Unwelcome Guests"}
  dest[q]=1
  local o={type="monster",objectiveID=470749,text="Assist Walton: 0/1",finished=false}
  C_QuestLog.GetQuestObjectives=function(quest)if quest==q then return {o} end return orig(quest) end
  AT.RefreshQuestHUD()
  local row=assert(find("Unwelcome Guests"))
  local icon=assert((row.objectiveMobIcons or {})[1],"missing combat portrait on Assist Walton")
  assert(icon.shown and icon.npcID==261367 and icon.displayID==142854 and icon.mobName=="Terry Longdrink")
  assert(row.objectives[1].text==o.text)
  icon.scripts.OnClick(icon,"LeftButton")
  assert(target=="Terry Longdrink")
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=470750},o.text))
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=470749,npcID=261368},o.text))
  assert(not db.GetQuestCombatSources(q,{type="talkTo",objectiveID=470749},o.text))
  assert(not db.GetQuestCombatSources(95509,o,o.text))
  o.finished=true;AT.RefreshQuestHUD();assert(not icon.shown)
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,AT.GetQuestMobDisplayID,dest[q]=old,oldLocale,oldTarget,oldCombat,oldDisplay,d
  C_QuestLog.GetQuestObjectives=orig
  AT.RefreshQuestHUD()
  print("PASS Assist Walton targets Terry Longdrink from the exact combat row")
end

do
  local q=95309
  local old,oldLocale,oldTarget,oldCombat,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local oldDisplay=AT.GetQuestMobDisplayID
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  GetLocale=function()return "enUS"end
  local target
  AT.SetQuestMobTarget=function(n)target=n;return true end
  AT.GetQuestCombatSources=db.GetQuestCombatSources
  AT.GetQuestMobDisplayID=db.GetQuestMobDisplayID
  entries[5]={questID=q,title="No Orc Left Behind"}
  dest[q]=1
  local o={type="monster",objectiveID=472860,text="Find Commander Folkar: 0/1",finished=false}
  C_QuestLog.GetQuestObjectives=function(quest)if quest==q then return {o} end return orig(quest) end
  AT.RefreshQuestHUD()
  selectPresentationScope(q)
  local row=assert(find("No Orc Left Behind"))
  local icon=assert((row.objectiveMobIcons or {})[1],"missing combat portrait on Find Commander Folkar")
  assert(icon.shown and icon.npcID==257016 and icon.displayID==2317 and icon.mobName=="Katerina the Cleaner")
  assert(row.objectives[1].text==o.text)
  icon.scripts.OnClick(icon,"LeftButton")
  assert(target=="Katerina the Cleaner")
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=472861},o.text))
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=472860,npcID=257017},o.text))
  assert(not db.GetQuestCombatSources(q,{type="talkTo",objectiveID=472860},o.text))
  assert(not db.GetQuestCombatSources(95454,o,o.text))
  o.finished=true;AT.RefreshQuestHUD();assert(not icon.shown)
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,AT.GetQuestMobDisplayID,dest[q]=old,oldLocale,oldTarget,oldCombat,oldDisplay,d
  C_QuestLog.GetQuestObjectives=orig
  AT.BrowseQuestHUD(nil)
  AT.RefreshQuestHUD()
  print("PASS Find Commander Folkar targets Katerina the Cleaner from the exact combat row")
end

do
  local q=2681
  local old,oldLocale,oldTarget,oldCombat,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local oldDisplay=AT.GetQuestMobDisplayID
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
  GetLocale=function()return "enUS"end
  local target
  AT.SetQuestMobTarget=function(n)target=n;return true end
  AT.GetQuestCombatSources=db.GetQuestCombatSources
  AT.GetQuestMobDisplayID=db.GetQuestMobDisplayID
  entries[5]={questID=q,title="The Stones That Bind Us"}
  dest[q]=1
  local targets={
    {382016,7668,"Razelikh",9},{382017,7669,"Grol",3},{382018,7670,"Allistarj",3},{382019,7671,"Sevine",3},
  }
  local lines={}
  for i,t in ipairs(targets) do lines[i]={type="monster",objectiveID=t[1],npcID=t[2],text=("Servants of %s Freed: 0/%d"):format(t[3],t[4]),finished=false} end
  C_QuestLog.GetQuestObjectives=function(quest)if quest==q then return lines end return orig(quest) end
  AT.RefreshQuestHUD()
  local r=assert(find("The Stones That Bind Us"))
  for i,t in ipairs(targets)do
    local icon=r.objectiveMobIcons[i]
    assert(icon.npcID==t[2] and icon.mobName=="Servant of "..t[3])
    assert(r.objectives[i].text==lines[i].text)
    icon.scripts.OnClick(icon,"LeftButton")
    assert(target==icon.mobName)
  end
  assert(r.objectiveMobIcons[4].displayID==6869, "exact Forever Servant of Sevine display")
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=382016,npcID=7669},lines[1].text))
  assert(not db.GetQuestCombatSources(q,{type="monster",objectiveID=382017,npcID=7668},lines[1].text))
  local names,ids=db.GetQuestCombatSources(5211,{type="monster",objectiveID=382881,npcID=11064},"0/15 Darrowshire Spirits Freed")
  assert(#names==3 and ids["Cannibal Ghoul"]==8530 and ids["Gibbering Ghoul"]==8531 and ids["Diseased Flayer"]==8532)
  assert(not db.GetQuestCombatSources(5211,{type="monster",objectiveID=382881,npcID=8532},"0/15 Darrowshire Spirits Freed"))
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,AT.GetQuestMobDisplayID,dest[q]=old,oldLocale,oldTarget,oldCombat,oldDisplay,d
  C_QuestLog.GetQuestObjectives=orig
  AT.RefreshQuestHUD()
  print("PASS Servant preparation and Darrowshire liberation resolve exact necessary combat without replacing native objective text")
end

do
    local q=93172
    local old,oldDest,oldLocale,orig=entries[5],dest[q],GetLocale,C_QuestLog.GetQuestObjectives
    local oldKill,oldCombat,oldNPC,oldDisplay,oldTarget=AT.GetQuestKillMobName,AT.GetQuestCombatSources,
        AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget
    local data={char={}}
    for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
        assert(loadfile("NQT/"..f..".lua"))("NQT",data)
    end
    AT.GetQuestKillMobName,AT.GetQuestCombatSources,AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID=
        data.GetQuestKillMobName,data.GetQuestCombatSources,data.GetQuestObjectiveNPC,data.GetQuestMobDisplayID
    local chosen
    AT.SetQuestMobTarget=function(name)chosen=name;return true end
    GetLocale=function()return "enUS" end
    dest[q]=1;entries[5]={questID=q,title="Free the Hollows"}
    local objective={type="monster",objectiveID=466278,objectId=251676,text="Wind Hollow freed: 3/10",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end;return orig(id) end
    AT.RefreshQuestHUD()
    local row=assert(find("Free the Hollows"))
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==251676 and icon.mobName=="Wind Hollow" and icon.displayID==137164,
        "Rank Quest failed to expose verified Wind Hollow on the native freed caption")
    icon.scripts.OnClick(icon,"LeftButton")
    assert(chosen=="Wind Hollow","macro selection should use actual actor, not the caption")
    local guide,active=data.GetLevelGuideObjectiveRows(q)
    assert(active and guide[1].text==objective.text and guide[1].kind=="kill" and guide[1].npc==251676 and guide[1].display==137164)

    assert(data.GetQuestCombatSources(q,{type="monster"},"0/10 Wind Hollow freed"))
    assert(data.GetQuestCombatSources(q,{type="monster",objectiveId=466278,objectID=251676},"Wind Hollow freed."))
    assert(not data.GetQuestCombatSources(94898,objective,objective.text))
    assert(not data.GetQuestCombatSources(q,{type="item",objectId=251676},objective.text))
    assert(not data.GetQuestCombatSources(q,{type="monster",objectiveID=466279,objectId=251676},objective.text))
    assert(not data.GetQuestCombatSources(q,{type="monster",npcID=251676,objectID=251677},objective.text))
    -- Unrelated exact branches keep their old public contract: arbitrary
    -- object fields do not override their separately verified creature IDs.
    local caveNames,caveIds=data.GetQuestCombatSources(95262,{type="monster",objectiveID=470212,npcID=255702,
        objectId=264861,objectID=264861},"Explore Alcaz Prison: 0/1")
    assert(caveNames and caveNames[1]=="Blazeroar" and caveIds.Blazeroar==255702)
    assert(not data.GetQuestCombatSources(q,{type="monster",npcID=251676},"Other spirits freed: 3/10"))
    GetLocale=function()return "frFR" end
    assert(not data.GetQuestCombatSources(q,objective,objective.text))
    GetLocale=function()return "enUS" end
    objective.objectId=251677
    AT.RefreshQuestHUD()
    assert(not icon.shown and not row.objectiveMobHits[1].shown,"wrong entity hides stale macro")
    objective.objectId=251676;objective.finished=true;objective.text="Wind Hollow freed: 10/10"
    AT.RefreshQuestHUD()
    assert(not row.objectiveMobHits[1].shown,"finished counter must not create an active hitbox")
    assert(row.objectives[1].text:find(objective.text,1,true))
    entries[5],dest[q],GetLocale,C_QuestLog.GetQuestObjectives=old,oldDest,oldLocale,orig
    AT.GetQuestKillMobName,AT.GetQuestCombatSources,AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID,AT.SetQuestMobTarget=
        oldKill,oldCombat,oldNPC,oldDisplay,oldTarget
    AT.RefreshQuestHUD()
    print("PASS actual Rank Quest Free the Hollows click and live Guide exact Wind Hollow, conflicting IDs/completed/localized controls")
end

do
  local old,oldLocale,oldTarget,oldCombat=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources
  local orig=C_QuestLog.GetQuestObjectives
  local oldDisplay=AT.GetQuestMobDisplayID
  local data={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
  GetLocale=function()return "enUS"end
  local target
  AT.SetQuestMobTarget=function(n)target=n;return true end
  AT.GetQuestCombatSources=data.GetQuestCombatSources
  AT.GetQuestMobDisplayID=data.GetQuestMobDisplayID
  for _,r in ipairs({
     {95454,472986,"The Honor of the Kor'kron","Find Varian Wrynn",472990,"Read the note on the ground"},
     {95262,470212,"The Secret Prison","Explore Alcaz Prison",470213,"Learn what became of Varian Wrynn"},
  }) do
    local q,oid,title,label,note,noteText=unpack(r)
    local oldDest=dest[q];dest[q]=1;entries[5]={questID=q,title=title}
    local objective={type="monster",objectiveID=oid,npcID=255702,text=label..": 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)
      if id==q then return {objective,{type="monster",objectiveID=note,npcID=264861,text=noteText..": 0/1",finished=false}} end
      return orig(id)
    end
    AT.RefreshQuestHUD()
    selectPresentationScope(q)
    local r=assert(find(title))
    local icon=r.objectiveMobIcons[1]
    assert(icon.npcID==255702 and icon.mobName=="Blazeroar" and icon.displayID==149885)
    assert(r.objectives[1].text==objective.text)
    icon.scripts.OnClick(icon,"LeftButton")
    assert(target=="Blazeroar")
    assert(not data.GetQuestCombatSources(q,{type="monster",objectiveID=note,npcID=264861},noteText))
    objective.npcID=264861
    AT.RefreshQuestHUD()
    assert(not icon.shown,"contradictory target hides boss icon")
    dest[q]=oldDest
  end
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestCombatSources,AT.GetQuestMobDisplayID=old,oldLocale,oldTarget,oldCombat,oldDisplay
  C_QuestLog.GetQuestObjectives=orig
  AT.BrowseQuestHUD(nil)
  AT.RefreshQuestHUD()
  print("PASS both Alcaz Prison story branches resolve Blazeroar's combat and keep note separate")
end

do
    local saved={}
    local rankKeys={"ForeverQuestFacts","ForeverQuestItemNames","GetQuestDropMobNames","GetQuestMobDisplayID","SetQuestMobTarget"}
    for _,k in ipairs(rankKeys)do saved[k]=AT[k] end
    local old,oldLocale,orig,oldItem,oldGetItem=entries[5],GetLocale,C_QuestLog.GetQuestObjectives,C_Item,GetItemInfo
    local data={}
    for _,f in ipairs({"ForeverQuestFacts","LevelGuideData","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
        assert(loadfile("NQT/"..f..".lua"))("NQT",data)
    end
    for _,k in ipairs(rankKeys)do AT[k]=data[k] end
    GetLocale=function()return "enUS" end
    C_Item={};GetItemInfo=nil
    local selected={}
    AT.SetQuestMobTarget=function(n)selected[#selected+1]=n;return true end
    local group={
      {90702,"Disturbed Grave",{{472705,273642,1,"Object recovered","Fleshflay Ravener",249228}}},
      {95621,"Trouble in the Valley",{{471121,270151,1,"Learn why the Kul Tirans are here","Corporal Adamore",262119}}},
      {96772,"The Dragon's Journal",{{475392,276890,1,"Recover the Journal","Blazeroar",255702}}},
      {94486,"Feathers for Binding",{{468817,265140,20,"Pristine Shriekling Feathers","Shadowgale Shriekling",256092,142400}}},
      {4282,"A Shred of Hope",{
        {383461,11464,1,"Marshal Windsor's Lost Information from General Angerforge","General Angerforge",9033},
        {383462,11465,1,"Marshal Windsor's Lost Information from Golem Lord Argelmach","Golem Lord Argelmach",8983}}},
      {93406,"Unfrozen Deliveries",{{466500,258323,4,"Pieces of Missing Mail","Ice Thistle Yeti",7458}}},
    }
    for _,fixture in ipairs(group)do
        local q,title,hits=unpack(fixture)
        local oldD=dest[q]
        dest[q]=1;entries[5]={questID=q,title=title}
        local live={}
        for k,row in ipairs(hits)do
            local _,_,need,caption=unpack(row)
            live[k]={type="item",text=caption..": 0/"..need,numRequired=need,finished=false}
        end
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return live end;return orig(id) end
        AT.RefreshQuestHUD()
        selectPresentationScope(q)
        local row=assert(find(title) or find("["..data.ForeverQuestFacts[q][2].."] "..title))
        for k,fact in ipairs(hits)do
            local oid,item,need,caption,name,npc,display=unpack(fact)
            assert(AT.ResolveRankQuestObjectiveItem(q,live[k],live[k].text)==item, "stock cold caption does not resolve: "..q..":"..item)
            local icon=row.objectiveMobIcons[k]
            assert(icon.shown and icon.mobName==name and icon.npcID==npc and (not display or icon.displayID==display),"wrong corpse portrait for "..q..":"..item)
            icon.scripts.OnClick(icon,"LeftButton")
            assert(selected[#selected]==name)
            assert(AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid,objectId=item,numRequired=need},live[k].text)==item)
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid+100,objectId=item,numRequired=need},live[k].text))
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid,itemID=item+100,numRequired=need},live[k].text))
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid,objectID=item+100,numRequired=need},live[k].text))
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid,numRequired=need+100},live[k].text))
            assert(AT.ResolveRankQuestObjectiveItem(q,{type="item"},"0/"..need.." "..caption)==item)
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",numRequired=need},caption..": 0/"..(need+1)))
            local prior,protected=issecretvalue,{}
            issecretvalue=function(v)return v==protected or prior and prior(v) end
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=protected,numRequired=need},live[k].text))
            issecretvalue=prior
            assert(not AT.ResolveRankQuestObjectiveItem(q,{type="monster",objectiveID=oid,objectId=item,numRequired=need},live[k].text))
            assert(not AT.ResolveRankQuestObjectiveItem(99700,{type="item",numRequired=need},live[k].text))
            GetLocale=function()return "frFR" end
            if q==4282 then assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=oid,numRequired=need},live[k].text)) end
            GetLocale=function()return "enUS" end
        end
        dest[q]=oldD
    end
    for _,k in ipairs(rankKeys)do AT[k]=saved[k] end
    entries[5],GetLocale,C_QuestLog.GetQuestObjectives,C_Item,GetItemInfo=old,oldLocale,orig,oldItem,oldGetItem
    AT.BrowseQuestHUD(nil)
    AT.RefreshQuestHUD()
    print("PASS cold native collection aliases in Rank Quest: real corpse icons/clicks, duplicate item count, conflict and locale guards")
end

do
    local q=92328
    local old,oldDest,oldLocale,orig,oldKill,oldCombat,oldNPC,oldDisplay=entries[5],dest[q],GetLocale,
        C_QuestLog.GetQuestObjectives,AT.GetQuestKillMobName,AT.GetQuestCombatSources,AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID
    local data={}
    for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs"})do
        assert(loadfile("NQT/"..f..".lua"))("NQT",data)
    end
    AT.GetQuestKillMobName,AT.GetQuestCombatSources,AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID=
        data.GetQuestKillMobName,data.GetQuestCombatSources,data.GetQuestObjectiveNPC,data.GetQuestMobDisplayID
    GetLocale=function()return "enUS" end
    dest[q]=1;entries[5]={questID=q,title="Siegecraft"}
    local charge={type="monster",objectiveID=464410,npcID=251340,text="Battery cables connected: 0/1",finished=false}
    local gears={type="monster",objectiveID=475063,npcID=267917,text="Left and right gears adjusted: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {charge,gears} end;return orig(id) end
    for n=0,1 do
        charge.finished=n==1;charge.text="Battery cables connected: "..n.."/1"
        AT.RefreshQuestHUD()
        local row=assert(find("Siegecraft"))
        assert(row.objectives[1].text:find(charge.text,1,true) and row.objectives[2].text:find(gears.text,1,true))
        for _,hit in ipairs(row.objectiveMobHits)do assert(not hit.shown,"Siegecraft offered a false Stalker macro button") end
        for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"Siegecraft offered a false portrait") end
    end
    entries[5],dest[q],GetLocale,C_QuestLog.GetQuestObjectives=old,oldDest,oldLocale,orig
    AT.GetQuestKillMobName,AT.GetQuestCombatSources,AT.GetQuestObjectiveNPC,AT.GetQuestMobDisplayID=oldKill,oldCombat,oldNPC,oldDisplay
    AT.RefreshQuestHUD()
    print("PASS Rank Quest Siegecraft never offers a Stalker macro; keeps native unfinished and finished captions")
end

do
  local q=5282
  local old,oldLocale,oldTarget,oldChoices,d=entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveTargetChoices,dest[q]
  local orig=C_QuestLog.GetQuestObjectives
  local db={}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db)end
  GetLocale=function()return "enUS"end
  AT.SetQuestMobTarget=function()error("Soul-stage rows never set an attack macro")end
  AT.GetQuestObjectiveTargetChoices=db.GetQuestObjectiveTargetChoices
  entries[5]={questID=q,title="The Restless Souls"};dest[q]=1
  local o={type="monster",objectiveID=382541,npcID=11122,text="0/15 Souls Freed",finished=false}
  C_QuestLog.GetQuestObjectives=function(quest)if quest==q then return {o} end return orig(quest) end
  AT.RefreshQuestHUD()
  selectPresentationScope(q)
  local r=assert(find("The Restless Souls"))
  assert(r.objectives[1].text==o.text,"native progress stays intact")
  local expected={"Ghostly Citizen","Spectral Citizen","Restless Soul"}
  for i,name in ipairs(expected) do
    local icon,hit=r.objectiveMobIcons[i],r.objectiveMobHits[i]
    assert(icon.mobName==name and hit.mobName==name and hit.npcObjective==1 and hit.objectiveAction=="soul")
    assert(r.objectives[i+1].text:find(name,1,true))
    hit.scripts.OnClick(hit,"LeftButton")
  end
  o.finished=true;AT.RefreshQuestHUD()
  for _,h in ipairs(r.objectiveMobHits)do assert(not h.shown and not h.objectiveAction)end
  entries[5],GetLocale,AT.SetQuestMobTarget,AT.GetQuestObjectiveTargetChoices,dest[q]=old,oldLocale,oldTarget,oldChoices,d
  C_QuestLog.GetQuestObjectives=orig;AT.RefreshQuestHUD()
  AT.BrowseQuestHUD(nil)
  print("PASS real Rank Quest Restless Souls shows native progress and all three exact, non-attacking stage buttons")
end

do
  local q=96334
  local old,oldLocale,d=entries[5],GetLocale,dest[q]
  local oldApi,oldNames,oldDisp=C_QuestLog.GetQuestObjectives,AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID
  local usualName,usualPortrait=UnitName,SetPortraitTexture
  local s={}
  for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",s)
  end
  GetLocale=function()return "enUS"end
  AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID=s.GetQuestDropMobNames,s.GetQuestMobDisplayID
  entries[5]={questID=q,title="Blood Red Bandanas"};dest[q]=1
  C_QuestLog.GetQuestObjectives=function(id)
    if id==q then return {{type="item",itemID=274028,text="0/8 Blood Red Bandana",finished=false}} end
    return oldApi(id)
  end
  UnitName=function()return "Alcaz Jailer"end
  SetPortraitTexture=function()error("must not borrow live art from any same-name NPC")end
  AT.RefreshQuestHUD()
  selectPresentationScope(q)
  local row=assert(find("Blood Red Bandanas"))
  local jailer
  for _,i in ipairs(row.objectiveMobIcons)do if i.shown and i.mobName=="Alcaz Jailer" then jailer=i end end
  assert(jailer and jailer.displayID==138843 and jailer.npcID==nil and jailer.sharedDropPortrait)
  jailer.scripts.OnEnter(jailer)
  jailer.scripts.OnLeave(jailer)
  entries[5],GetLocale,dest[q]=old,oldLocale,d
  C_QuestLog.GetQuestObjectives,AT.GetQuestDropMobNames,AT.GetQuestMobDisplayID=oldApi,oldNames,oldDisp
  UnitName,SetPortraitTexture=usualName,usualPortrait
  AT.RefreshQuestHUD()
  assert(not jailer.sharedDropPortrait,"row recycling clears shared portrait flag")
  AT.BrowseQuestHUD(nil)
  print("PASS actual Rank Quest shows shared Alcaz Jailer art but does not claim a creature ID")
end

do
  local q=97485
  local previous,locale,faction,oldItem,d=entries[5],GetLocale,UnitFactionGroup,C_Item,dest[q]
  local previousObjectives,oldHeld=C_QuestLog.GetQuestObjectives,C_QuestLog.IsOnQuest
  local oldReady,oldParts,oldVendor=AT.IsQuestReadyForTurnIn,AT.GetMissingQuestVendorComponents,AT.GetQuestObjectiveVendor
  local s={}
  for _,n in ipairs({"QuestMobData","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..n..".lua"))("NQT",s)end
  GetLocale=function()return "enUS"end
  UnitFactionGroup=function()return "Horde"end
  C_QuestLog.IsOnQuest=function(id)if id==q then return true end return oldHeld and oldHeld(id)end
  AT.IsQuestReadyForTurnIn=function(id)if id==q then return false end return oldReady and oldReady(id)end
  AT.GetMissingQuestVendorComponents,AT.GetQuestObjectiveVendor=s.GetMissingQuestVendorComponents,s.GetQuestObjectiveVendor
  entries[5]={questID=q,title="Traditions of the Bluff"};dest[q]=1
  local inv={[278078]=0,[278079]=0,[278080]=0,[278081]=0,[278083]=0}
  C_Item={GetItemCount=function(item)return inv[item] end}
  local objective={type="item",finished=false,objectiveID=476015,itemID=278078,text="0/1 Incense created"}
  C_QuestLog.GetQuestObjectives=function(id)
    if id==q then return {objective} end
    return previousObjectives(id)
  end
  AT.RefreshQuestHUD()
  local row=assert(find("Traditions of the Bluff"))
  assert(row.objectives[1].text:find("Incense created",1,true))
  assert(row.objectiveMobIcons[1].mobName=="Nida Winterhoof")
  assert(row.objectiveMobIcons[2].mobName=="Nata Dawnstrider")
  assert(row.objectiveMobIcons[3].mobName=="Mahu")
  assert(row.objectiveMobIcons[4].mobName=="Naal Mistrunner")
  assert(row.objectives[2].text=="(NPC)  Buy Bundle of Herbs")
  assert(row.objectiveMobHits[1].vendorItem==278079 and row.objectiveMobHits[4].vendorItem==278083)
  inv[278079]=1;AT.RefreshQuestHUD()
  assert(row.objectiveMobIcons[1].mobName=="Nata Dawnstrider" and not row.objectiveMobIcons[4].shown)
  inv[278078]=1;AT.RefreshQuestHUD()
  assert(not row.objectiveMobHits[1].shown and not row.objectiveMobHits[1].vendorItem and not row.objectiveMobIcons[1].shown)
  entries[5],GetLocale,UnitFactionGroup,C_Item,dest[q]=previous,locale,faction,oldItem,d
  C_QuestLog.GetQuestObjectives,C_QuestLog.IsOnQuest=previousObjectives,oldHeld
  AT.IsQuestReadyForTurnIn,AT.GetMissingQuestVendorComponents,AT.GetQuestObjectiveVendor=oldReady,oldParts,oldVendor
  AT.RefreshQuestHUD()
  print("PASS actual Rank Quest only displays missing verified incense ingredients and keeps the native quest progress")
end
do
  local q,item=3128,9589
  local old,loc,d,api,oldGroup=entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,IsInGroup
  local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","ForeverGroupedQuestDropSamples","SetQuestMobTarget"}
  local saved,s={},{}
  for _,f in ipairs({"ForeverQuestFacts","QuestMobData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
  for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
  local picked
  AT.SetQuestMobTarget=function(n)picked=n;return true end
  GetLocale=function()return "enUS" end
  entries[5],dest[q]={questID=q,title="Natural Materials"},1
  C_QuestLog.GetQuestObjectives=function(id)
    if id==q then return {{type="item",itemID=item,objectiveID=382281,numRequired=6,finished=false,text="Encrusted Minerals: 0/6"}} end
    return api(id)
  end
  IsInGroup=function()return true end
  AT.RefreshQuestHUD()
  local row=assert(find("Natural Materials"))
  assert(row.objectives[1].text:find("(53%)",1,true),"missing exact 71139 party sample for Encrusted Minerals")
  local actual,older
  for i,icon in ipairs(row.objectiveMobIcons)do
    if icon.shown and icon.npcID==5278 then actual=i;assert(icon.displayID==2158) end
    if icon.shown and icon.npcID==5276 then older=i end
  end
  assert(actual and older,"verified Sprite Darter needed alongside Sprite Dragon")
  local hit=row.objectiveMobHits[actual]
  hit.scripts.OnClick(hit,"LeftButton"); assert(picked=="Sprite Darter")
  IsInGroup=function()return false end
  AT.RefreshQuestHUD()
  assert(not row.objectives[1].text:find("53%",1,true),"no party percent for solo")
  for _,k in ipairs(keys)do AT[k]=saved[k] end
  entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,IsInGroup=old,loc,d,api,oldGroup
  AT.RefreshQuestHUD()
  print("PASS Natural Materials exact party loot observation plus both creature portraits and Sprite Darter macro")
end

do
  local old,loc,api=entries[5],GetLocale,C_QuestLog.GetQuestObjectives
  local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","SetQuestMobTarget"}
  local saved,s={},{}
  for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
  for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
  local picked
  AT.SetQuestMobTarget=function(n)picked=n;return true end
  GetLocale=function()return "enUS" end
  for _,f in ipairs({
    {821,"Chen's Empty Keg",4894,381057,"Plainstrider Kidney: 0/5",{
      [3244]={"Greater Plainstrider",178},[3245]=true,[3246]=true}},
    {7734,"Improved Quality",18947,384157,"Rage Scar Yeti Hide: 0/10",{
      [5297]={"Elder Rage Scar",3209},[5299]={"Ferocious Rage Scar",3208},[5296]=true,[7848]={"Lurking Feral Scar",3207}}},
  }) do
    local q,title,item,objective,label,expected=unpack(f)
    local oldDest=dest[q]
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)
      if id==q then return {{type="item",itemID=item,objectiveID=objective,finished=false,text=label}} end
      return api(id)
    end
    AT.RefreshQuestHUD()
    local row=assert(find(title))
    local seen={}
    for i,icon in ipairs(row.objectiveMobIcons)do
      local unit=icon.shown and expected[icon.npcID]
      if unit then
        seen[icon.npcID]=true
        if type(unit)=="table" then
          assert(icon.displayID==unit[2]);picked=nil
          icon.scripts.OnClick(icon,"LeftButton");assert(picked==unit[1])
        end
      end
    end
    for npc in pairs(expected)do assert(seen[npc],"missing exact observed corpse target "..q..":"..npc) end
    dest[q]=oldDest
  end
  for _,k in ipairs(keys)do AT[k]=saved[k] end
  entries[5],GetLocale,C_QuestLog.GetQuestObjectives=old,loc,api
  AT.RefreshQuestHUD()
  print("PASS exact observed Greater Plainstrider and both Rage Scar macros preserve existing quest sources")
end

do
  local q,item=3128,9592
  local old,loc,d,api,oldMenu=entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,MenuUtil
  local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","SetQuestMobTarget"}
  local saved,s={},{}
  for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
  for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
  local picked
  AT.SetQuestMobTarget=function(n)picked=n;return true end
  GetLocale=function()return "enUS" end
  entries[5],dest[q]={questID=q,title="Natural Materials"},1
  C_QuestLog.GetQuestObjectives=function(id)
    if id==q then return {{type="item",itemID=item,objectiveID=382283,finished=false,text="Metallic Fragments: 0/40"}} end
    return api(id)
  end
  MenuUtil=nil
  AT.RefreshQuestHUD()
  local row=assert(find("Natural Materials"))
  local expected={[5300]={"Frayfeather Hippogryph",3210},[5304]={"Frayfeather Stagwing",10890},[5305]={"Frayfeather Skystormer",3211},[7808]={"Marauding Owlbeast",12238}}
  local found,oldCount={},0
  for _,icon in ipairs(row.objectiveMobIcons)do
    if icon.shown and icon.npcID then
      local r=expected[icon.npcID]
      if r then
        found[icon.npcID]=true
        assert(icon.displayID==r[2]);picked=nil
        icon.scripts.OnClick(icon,"LeftButton");assert(picked==r[1])
      else oldCount=oldCount+1 end
    end
  end
  assert(found[5300] and found[5304] and found[5305] and found[7808],"missing specific native Metallic Fragments targets")
  assert(oldCount==4 and not row.objectives[1].text:find("%%"))
  local menu={}
  MenuUtil={CreateContextMenu=function(owner,build)
    build(owner,{CreateButton=function(_,name,select)menu[name]=select end})
  end}
  AT.RefreshQuestHUD()
  local visible={}
  for _,icon in ipairs(row.objectiveMobIcons)do
    if icon.shown and icon.overflow then icon.scripts.OnClick(icon,"LeftButton")
    elseif icon.shown and icon.mobName then visible[icon.mobName]=true end
  end
  for _,r in pairs(expected)do
    assert(visible[r[1]] or menu[r[1]],"no ability to select "..r[1])
    if menu[r[1]] then picked=nil;menu[r[1]]();assert(picked==r[1]) end
  end
  for _,k in ipairs(keys)do AT[k]=saved[k] end
  entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,MenuUtil=old,loc,d,api,oldMenu
  AT.RefreshQuestHUD()
  print("PASS Natural Materials Metallic Fragments: actual both Frayfeather target portraits plus compact overflow")
end

do
  local q=81790
  local old,loc,d,api,resolve=entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveVendor
  local s={}
  for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
  AT.GetQuestObjectiveVendor=s.GetQuestObjectiveVendor
  GetLocale=function()return "enUS" end
  entries[5],dest[q]={questID=q,title="Materials of Significance"},1
  local adjacent={type="item",finished=false,text="Grave dust of one betrayed...: 0/1"}
  local o={type="item",finished=false,text="An elixir of fire...: 0/1"}
  C_QuestLog.GetQuestObjectives=function(id) if id==q then return {adjacent,o} end return api(id) end
  AT.RefreshQuestHUD()
  selectPresentationScope(q)
  local row=assert(find("Materials of Significance"))
  local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
  assert(icon and icon.shown and icon.npcID==9499 and icon.displayID==8652,"missing Plugger portrait for cold fire-elixir caption")
  assert(hit and hit.shown and hit.vendorItem==220168 and hit.mobName=="Plugger Spazzring")
  assert(row.objectives[1].text==adjacent.text and row.objectives[2].text:find("An elixir of fire",1,true))
  assert(not row.objectives[2].text:find("%%"))
  assert(AT.ResolveRankQuestObjectiveItem(q,o,o.text)==220168)
  assert(not AT.ResolveRankQuestObjectiveItem(q+1,o,o.text))
  o.objectiveID,o.itemID=448966,220168
  assert(AT.ResolveRankQuestObjectiveItem(q,o,o.text)==220168)
  o.objectId=220167
  assert(not AT.ResolveRankQuestObjectiveItem(q,o,o.text))
  o.objectId=nil
  assert(not AT.ResolveRankQuestObjectiveItem(q,o,"An elixir of fire...: 0/2"))
  GetLocale=function()return "deDE" end
  assert(not AT.ResolveRankQuestObjectiveItem(q,{type="item"},o.text))
  entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveVendor=old,loc,d,api,resolve
  AT.RefreshQuestHUD()
  AT.BrowseQuestHUD(nil)
  print("PASS Materials of Significance cold fire-elixir caption shows exact Plugger vendor portrait and hitbox without changing sibling objective")
end

do
  local q=99141
  local old,loc,d,api,resolve=entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveNPC
  local s={}
  for _,f in ipairs({"QuestMobData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
  local has=AT.HasQuestDialogueItems
  AT.HasQuestDialogueItems=s.HasQuestDialogueItems
  AT.GetQuestObjectiveNPC=s.GetQuestObjectiveNPC
  GetLocale=function()return "enUS" end
  entries[5]={questID=q,title="Patience"};dest[q]=1
  local o={type="item",finished=false,objectiveID=479429,itemID=286200,text="0/1 Dillinger's Report"}
  C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o} end return api(id) end
  AT.RefreshQuestHUD()
  local row=assert(find("Patience"))
  assert(row.objectiveMobIcons[1].npcID==1496 and row.objectiveMobIcons[1].displayID==2855)
  assert(row.objectiveMobHits[1].objectiveAction=="exact" and not row.objectiveMobHits[1].vendorItem)
  assert(row.objectives[1].text=="(NPC)  0/1 Dillinger's Report")
  o.finished=true;o.text="1/1 Dillinger's Report";AT.RefreshQuestHUD()
  assert(not row.objectiveMobHits[1].shown and not row.objectiveMobIcons[1].shown)
  entries[5],GetLocale,dest[q],C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveNPC=old,loc,d,api,resolve
  AT.RefreshQuestHUD()
  AT.HasQuestDialogueItems=has
  print("PASS actual Rank Quest dialogue report shows an exact portrait and removes the hitbox when finished")
end


AT.BrowseQuestHUD(nil)
local hud=objs[1]
assert(hud.shown and find("Acquired in Stranglethorn") and find("A flight to Duskwood") and not find("Only in Duskwood"))
local row=find("Acquired in Stranglethorn")
do
    local objectiveAPI,locale,click= C_QuestLog.GetQuestObjectives,GetLocale,AT.SetQuestMobTarget
    local pack,mobs,enabled=AT.ObservedQuestDrops,AT.QuestMobData,AT.db.rankQuestDropRates
    GetLocale=function() return "enUS" end
    AT.QuestMobData={creatures={[10]={"Test Raptor",20,22,"normal"},[11]={"Second Named Mob",25,25,"elite"}},
        killLabels={},questMobs={[12]={10}},dropMobs={[9001]={10,11}},questItems={[12]={9001}}}
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",AT)
    AT.ObservedQuestDrops={dates={"fixture"},items={[9001]={{10,2,5,3,1,0},{11,2,5,3,1,1}}}}
    local chosen
    AT.SetQuestMobTarget=function(name) chosen=name;return true end
    AT.db.rankQuestDropRates=false
    C_QuestLog.GetQuestObjectives=function(q)
        if q==12 then return {{type="item",itemID=9001,text="Quest item: 0/5"},
            {type="monster",text="Test Raptors slain: 0/2"},
            {type="monster",text="Rescue Test Raptor: 0/1"},
            {type="monster",text="Unknown Beasts slain: 0/3"}} end
        return objectiveAPI(q)
    end
    AT.RefreshQuestHUD()
    local view=assert(find("Acquired in Stranglethorn"))
    assert(view.objectives[1].text:match("^Quest item"),"no leading objective dash")
    assert(view.objectives[2].text:find("Test Raptors slain",1,true))
    local hits=view.objectiveMobHits
    assert(hits[1].mobName=="Second Named Mob" and hits[2].mobName=="Test Raptor" and hits[3].npcObjective==3 and hits[3].npcID==10)
    local itemColor=table.concat(view.objectives[1].textColor,",")
    local killColor=table.concat(view.objectives[2].textColor,",")
    assert(hits[1].anchor[4]==view.objectives[1].anchor[2] and hits[1].anchor[5]==view.objectives[1].anchor[3])
    assert(hits[1].w<view.objectives[1].w,"short labels do not capture clicks across empty space")
    local beforeOpen=opened
    local icons=view.objectiveMobIcons
    assert(icons[1].mobName=="Second Named Mob" and icons[2].mobName=="Test Raptor")
    assert(icons[1]:GetWidth()==18 and icons[2]:GetHeight()==18)
    assert(view.objectives[1].anchor[2]-(icons[2].anchor[4]+18)>=7 and icons[2].anchor[5]==icons[1].anchor[5],"portrait and text are separated")
    local nativePortrait=SetPortraitTextureFromCreatureDisplayID
    SetPortraitTextureFromCreatureDisplayID=function(texture,display) texture:SetTexture("display:"..display) end
    AT.GetQuestMobDisplayID=function(name) if name=="Second Named Mob" then return 42 end end
    AT.RefreshQuestHUD()
    icons[1].scripts.OnEnter(icons[1])
    local tip
    for _,o in ipairs(objs) do if o.owner==icons[1] and o.portrait then tip=o end end
    assert(tip and tip.shown and tip.mob.text=="Second Named Mob")
    assert(tip.portrait.w==48 and tip.portrait.h==48 and tip.portrait.texture=="display:42")
    assert(icons[1].w==18 and tip.portrait.anchor[4]<tip.mob.anchor[4])
    AT.RefreshQuestHUD();assert(tip.shown,"unchanged draw does not dismiss the hover")
    icons[1].scripts.OnLeave(icons[1]);assert(not tip.shown)
    hits[1].scripts.OnEnter(hits[1])
    assert(tip.shown and tip.owner==hits[1] and tip.mob.text=="Second Named Mob" and tip.portrait.texture=="display:42")
    assert(tip.instruction.text=="Click to set Auto Macro")
    local oldLive,oldName,oldCan,oldPlayer=SetPortraitTexture,UnitName,UnitCanAttack,UnitIsPlayer
    local targetName="Second Named Mob"
    UnitName=function(u) if u=="target" then return targetName end end
    UnitCanAttack=function(_,u) return u=="target" end
    UnitIsPlayer=function() return false end
    SetPortraitTexture=function(texture,unit) assert(unit=="target");texture:SetTexture("live:"..targetName) end
    local oldSecret=issecretvalue
    local renders=0
    local liveTexture=SetPortraitTexture
    SetPortraitTexture=function(...) renders=renders+1;return liveTexture(...) end
    issecretvalue=function(v) return v==targetName end
    AT.RefreshRankQuestMobPortraits()
    assert(renders==0 and tip.shown and tip.portrait.texture=="display:42","hidden target name must not reach the portrait API")
    issecretvalue=function(v) return v==false end
    AT.RefreshRankQuestMobPortraits()
    assert(renders==0,"hidden player flag must not reach the portrait API")
    issecretvalue=function(v) return v==true end
    AT.RefreshRankQuestMobPortraits()
    assert(renders==0,"hidden hostility flag must not reach the portrait API")
    issecretvalue=oldSecret
    AT.RefreshRankQuestMobPortraits()
    assert(icons[1].image.texture=="live:Second Named Mob" and tip.portrait.texture=="live:Second Named Mob")
    targetName="Unrelated mob";AT.RefreshRankQuestMobPortraits()
    assert(icons[1].image.texture=="live:Second Named Mob" and not tostring(icons[2].image.texture):find("Unrelated",1,true))
    SetPortraitTexture,UnitName,UnitCanAttack,UnitIsPlayer=oldLive,oldName,oldCan,oldPlayer
    hits[1].scripts.OnClick(hits[1],"LeftButton")
    assert(chosen=="Second Named Mob" and not tip.shown and opened==beforeOpen)
    hits[2].scripts.OnEnter(hits[2])
    assert(tip.shown and tip.owner==hits[2] and tip.mob.text=="Test Raptor")
    hits[2].scripts.OnClick(hits[2],"LeftButton")
    assert(chosen=="Test Raptor" and not tip.shown and opened==beforeOpen)
    assert(table.concat(view.objectives[1].textColor,",")==itemColor and table.concat(view.objectives[2].textColor,",")==killColor)
    SetPortraitTextureFromCreatureDisplayID=nativePortrait
    icons[1].scripts.OnClick(icons[1],"LeftButton")
    assert(chosen=="Second Named Mob" and opened==beforeOpen)
    assert(icons[3].mobName=="Test Raptor" and icons[3]:GetWidth()==18 and view.objectives[2].anchor[2]-(icons[3].anchor[4]+18)>=7);icons[3].scripts.OnClick(icons[3]);assert(chosen=="Test Raptor" and opened==beforeOpen);assert(icons[4].mobName=="Test Raptor" and icons[4].npcObjective==3 and (not icons[5] or not icons[5].shown),"known rescue NPC gets a portrait; unknown kill does not"); chosen=nil; icons[4].scripts.OnClick(icons[4]); hits[3].scripts.OnClick(hits[3],"LeftButton"); assert(not chosen,"NPC actions must not change Auto Macro")
    do
        local oldObjectives,oldVendor=C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveVendor
        AT.GetQuestObjectiveVendor=function(q,item) if q==12 and item==9001 then return "Known Vendor",77,123 end end
        C_QuestLog.GetQuestObjectives=function(q)
            if q==12 then return {{type="item",itemID=9001,text="Quest item: 0/5"}} end
            return oldObjectives(q)
        end
        AT.RefreshQuestHUD()
        assert(view.objectives[1].text=="(NPC)  Quest item: 0/5")
        assert(icons[1].vendorItem==9001 and icons[1].mobName=="Known Vendor" and icons[1].displayID==123)
        assert(hits[1].vendorItem==9001 and hits[1].anchor[4]==icons[1].anchor[4])
        assert(hits[1].w>view.objectives[1].w,"vendor hit covers the portrait, NPC tag and whole objective")
        chosen=nil;icons[1].scripts.OnClick(icons[1]);hits[1].scripts.OnClick(hits[1],"LeftButton")
        assert(not chosen,"vendor fallback never saves into Auto Macro")
        C_QuestLog.GetQuestObjectives,AT.GetQuestObjectiveVendor=oldObjectives,oldVendor
        AT.RefreshQuestHUD()
        assert(not icons[1].vendorItem and not hits[1].vendorItem,"recycled mob row does not keep vendor data")
    end
    local beforeMenu,dropMobNames=MenuUtil,AT.GetQuestDropMobNames
    local menu={}
    MenuUtil={CreateContextMenu=function(owner,f)
        f(owner,{CreateButton=function(_,label,fn) menu[label]=fn end})
    end}
    AT.GetQuestDropMobNames=function(i)
        if i==9001 then return {"Mob A","Mob B","Mob C","Mob D","Mob E","Mob F"} end
        if i==9002 then return {"Second item mob"} end
    end
    local prev=C_QuestLog.GetQuestObjectives
    C_QuestLog.GetQuestObjectives=function(q)
        local objectives=prev(q)
        if q==12 then table.insert(objectives,2,{type="item",itemID=9002,text="Second item: 0/2"}) end
        return objectives
    end
    AT.RefreshQuestHUD()
    local overflow
    for _,icon in ipairs(icons) do if icon.shown and icon.overflow then overflow=icon end end
    assert(overflow and overflow:GetHeight()==18 and #overflow.overflow==3)
    hits[1].scripts.OnClick(hits[1],"LeftButton");assert(chosen=="Mob A")
    hits[2].scripts.OnClick(hits[2],"LeftButton");assert(chosen=="Second item mob")
    hits[3].scripts.OnClick(hits[3],"LeftButton");assert(chosen=="Test Raptor")
    AT.db.questHUDTheme=2;AT.RefreshQuestHUD()
    assert(hits[2].shown and hits[2].mobName=="Second item mob")
    AT.db.questHUDTheme=1;AT.RefreshQuestHUD()
    AT.char.rankQuestMinimized={[12]=true};AT.RefreshQuestHUD()
    assert(not hits[1].shown and hits[1].mobName==nil)
    hits[1].scripts.OnClick(hits[1],"LeftButton");assert(chosen=="Test Raptor")
    AT.char.rankQuestMinimized=nil;AT.RefreshQuestHUD()
    overflow.scripts.OnClick(overflow)
    assert(menu["Mob F"]);menu["Mob F"]();assert(chosen=="Mob F")
    assert(view.objectives[2].text:find("Second item",1,true) and view.objectives[3].text:find("Test Raptors slain",1,true))
    assert(icons[5].mobName=="Second item mob" and icons[5].anchor[5]<icons[1].anchor[5])
    MenuUtil,AT.GetQuestDropMobNames=beforeMenu,dropMobNames
    GetLocale=function()return "frFR" end;AT.RefreshQuestHUD()
    assert(not icons[1].shown and not icons[2].shown and not icons[3].shown)
    assert(not hits[1].shown and not hits[2].shown and not hits[3].shown)
    C_QuestLog.GetQuestObjectives,GetLocale,AT.SetQuestMobTarget=objectiveAPI,locale,click
    AT.ObservedQuestDrops,AT.QuestMobData,AT.db.rankQuestDropRates=pack,mobs,enabled
    AT.GetQuestKillMobName,AT.GetQuestDropMobNames,AT.GetKnownQuestDropItem,AT.GetQuestMobProfile,AT.GetQuestMobDisplayID=nil,nil,nil,nil,nil
    AT.RefreshQuestHUD()
    print("PASS compact clickable portraits for drops and kills, overflow, text and tooltip actions, unchanged color, and no false rescue icons")
end
row.titleHit.scripts.OnClick(row.titleHit,"LeftButton"); assert(opened==12 and not selected)
ctrl=true;row.titleHit.scripts.OnClick(row.titleHit,"LeftButton"); assert(queued==12)

do
    local function node()
        local n={entries={}}
        function n:CreateButton(label,click)
            local b=node();b.click=click
            self.entries[label]=b
            return b
        end
        function n:CreateTitle(t) self.title=t end
        function n:CreateDivider() end
        function n:SetEnabled(v) self.enabled=v end
        return n
    end
    local openedMenu,owner,popup
    MenuUtil={CreateContextMenu=function(o,build) owner=o;openedMenu=node();build(o,openedMenu) end}
    StaticPopupDialogs={}
    StaticPopup_Show=function(key,arg1,_,data)
        popup={key=key,name=arg1,data=data,def=StaticPopupDialogs[key]}
        return popup
    end
    StaticPopup_Hide=function() popup=nil end
    local offered,inCombat,prior,staged=12,false,13,13
    local blockedStage,abandoned,shared,chat,excludedValue,order,pin
    InCombatLockdown=function() return inCombat end
    IsInGroup=function() return true end
    C_QuestLog.GetLogIndexForQuestID=function(id)
        for i,info in ipairs(entries) do if info.questID==id then return i end end
    end
    C_QuestLog.IsOnQuest=function(id) return id==12 or id==13 end
    C_QuestLog.IsPushableQuest=function(id) return id==12 end
    C_QuestLog.GetQuestLink=function(id) return "quest:"..id end
    C_QuestLog.CanAbandonQuest=function(id) return offered==id end
    C_QuestLog.GetSelectedQuest=function() return prior end
    C_QuestLog.SetSelectedQuest=function(id) prior=id end
    C_QuestLog.GetAbandonQuest=function() return staged end
    C_QuestLog.SetAbandonQuest=function() if not blockedStage then staged=prior end end
    C_QuestLog.AbandonQuest=function() abandoned=staged end
    QuestLogPushQuest=function() shared=prior end
    ChatFrame_OpenChat=function(value) chat=value end
    AT.GetTrackingOrderCount=function() return order and 1 or 0 end
    AT.IsQuestExcluded=function() return excludedValue end
    local orderPos=AT.GetQuestOrderPosition
    AT.GetQuestOrderPosition=function(id) return id==12 and order and 1 or nil end
    AT.ToggleQuestTrackingOrder=function(id) assert(id==12);order=not order;return true,order and "added" or "removed",1 end
    AT.ResetTrackingOrder=function() order=nil end
    AT.ToggleQuestExcluded=function(id) excluded=id;excludedValue=not excludedValue end
    AT.GetQuestHUDManualFocus=function() return pin end
    AT.ToggleQuestHUDManualFocus=function(id) if pin==id then pin=nil else pin=id end end
    assert(loadfile("NQT/QuestMenu.lua"))("NQT",AT)
    local function menu()
        row=find("Acquired in Stranglethorn")
        row.scripts.OnClick(row,"RightButton")
        assert(owner==row and openedMenu.title and openedMenu.entries)
        return openedMenu.entries
    end
    local m=menu()
    assert(not excluded and not popup and prior==13 and staged==13)
    m["Focus Quest"].click();assert(pin==12)
    menu()["Unfocus"].click();assert(not pin)
    menu()["Minimize Quest"].click();assert(AT.char.rankQuestMinimized[12])
    menu()["Maximize Quest"].click();assert(not AT.char.rankQuestMinimized[12])
    menu()["Lock Tracker"].click();assert(AT.db.rankQuestLocked)
    menu()["Unlock Tracker"].click();assert(not AT.db.rankQuestLocked)
    menu()["Link Quest to chat"].click();assert(chat=="quest:12")
    menu()["Share Quest"].click();assert(shared==12 and prior==13)
    menu()["Add to Tracking Order"].click()
    assert(menu()["Remove from Tracking Order"])
    menu()["Reset Tracking Order"].click();assert(not order)
    menu()["Nexus Quest Tools: Exclude this quest"].click();assert(excluded==12 and excludedValue)
    menu()["Nexus Quest Tools: Include quest again"].click();assert(not excludedValue)

    menu()["Abandon Quest"].click()
    assert(popup.name=="Acquired in Stranglethorn" and popup.data.id==12 and not abandoned and staged==13)
    popup.def.OnCancel(nil,popup.data);popup.def.OnAccept(nil,popup.data);assert(not abandoned)
    menu()["Abandon Quest"].click()
    local removed=popup
    AT.InvalidateRankQuestAbandon(12)
    removed.def.OnAccept(nil,removed.data);assert(not abandoned)
    menu()["Abandon Quest"].click();inCombat=true
    popup.def.OnAccept(nil,popup.data);assert(not abandoned)
    assert(menu()["Abandon Quest"].enabled==false)
    inCombat=false
    menu()["Abandon Quest"].click()
    blockedStage=true;popup.def.OnAccept(nil,popup.data);assert(not abandoned and prior==13 and staged==13)
    blockedStage=false
    menu()["Abandon Quest"].click()
    popup.def.OnAccept(nil,popup.data);assert(abandoned==12 and prior==13)
    offered=false;assert(not menu()["Abandon Quest"])
    AT.db.questHUDTheme=2;AT.RefreshQuestHUD()
    local minimal=menu()
    assert(minimal["Add to Tracking Order"] and minimal["Untrack Quest"])
    minimal["Untrack Quest"].click();assert(excludedValue)
    menu()["Nexus Quest Tools: Include quest again"].click();assert(not excludedValue)
    AT.db.questHUDTheme=1;AT.RefreshQuestHUD()

    local before=menu()
    assert(before["Show on Map"] and before["Wowhead URL"] and not before["Hide Icons"])
    local openedBefore=opened
    C_QuestLog.IsOnQuest=function() return false end
    before["Show on Map"].click();assert(opened==openedBefore,"stale menu cannot act on a removed quest")
    row.partyOnly=true;openedMenu=nil
    row.scripts.OnClick(row,"RightButton");assert(not openedMenu)
    row.partyOnly=false
    AT.GetQuestOrderPosition=orderPos
    AT.ToggleQuestTrackingOrder=function(q) queued=q;return true end
    AT.ToggleQuestExcluded=function(q) excluded=q;return true end
    AT.GetQuestHUDManualFocus=nil;AT.ToggleQuestHUDManualFocus=nil
    C_QuestLog.GetLogIndexForQuestID=nil;C_QuestLog.IsOnQuest=nil
    C_QuestLog.IsPushableQuest=nil;C_QuestLog.GetQuestLink=nil
    C_QuestLog.CanAbandonQuest=nil;C_QuestLog.GetSelectedQuest=nil;C_QuestLog.SetSelectedQuest=nil
    C_QuestLog.GetAbandonQuest=nil;C_QuestLog.SetAbandonQuest=nil;C_QuestLog.AbandonQuest=nil
    InCombatLockdown=nil;IsInGroup=nil;QuestLogPushQuest=nil;ChatFrame_OpenChat=nil
    MenuUtil=nil;Questie=nil;QuestieLoader=nil
    AT.RefreshQuestHUD(); row=find("Acquired in Stranglethorn")
    print("PASS Rank Quest right-click: native actions, ordering, explicit confirmation, stale target, combat and party-only safety")
end

local function openZones()
    local z=assert(find("Zones"));z.scripts.OnClick(z)
end
openZones()
local rail=find("Duskwood"); assert(rail and rail.kind=="Button")
assert(verifiedLink and verifiedLink:match("item:123") and copiedTargets)
assert(row.item.shown and row.item.link:match("item:123") and row.item.icon.texture==987 and row.item.count.text=="3")
do
    local oldIndex,oldOn,oldSpecial,oldItem=C_QuestLog.GetLogIndexForQuestID,C_QuestLog.IsOnQuest,GetQuestLogSpecialItemInfo,C_Item
    C_QuestLog.GetLogIndexForQuestID=function()return 0 end
    C_QuestLog.IsOnQuest=function(q)return q==12 end
    GetQuestLogSpecialItemInfo=function(i) if entries[i].questID==12 then return "item:123" end end
    AT.ForeverObservedQuestUses={[12]={{1570,100},{1571,101},{1572,102},{1573,103}}}
    C_Item={GetItemIconByID=function(i)return i+10 end,
        GetItemCount=function(i)return i==1573 and 0 or 1 end,
        GetItemSpell=function(i)return "Tool",i==1572 and 999 or (i-1470) end}
    AT.RefreshQuestHUD()
    local qrow=assert(find("Acquired in Stranglethorn"))
    assert(qrow.item.icon.texture==133 and qrow.item.link=="item:123","zero index and uncached icon fallback")
    assert(qrow.itemTiles[2].link=="item:1570" and qrow.itemTiles[3].link=="item:1571")
    assert(not qrow.itemTiles[4],"wrong spell and absent bag item cannot create buttons")
    local usePack={}
    assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",usePack)
    local use=assert(usePack.ForeverProvidedQuestUses[717][1])
    assert(use[1]==4640 and use[2]==4982)
    AT.ForeverProvidedQuestUses={[12]={use,{1570,100}},[11]={use}}
    local nativeSpell=C_Item.GetItemSpell
    C_Item.GetItemSpell=function(i) if i==4640 then return "Quest Use",4982 end return nativeSpell(i) end
    AT.RefreshQuestHUD()
    assert(qrow.itemTiles[4].link=="item:4640" and not qrow.itemTiles[5],"additional supplied item, deduplicated")
    local instruction=assert(usePack.ForeverInstructedQuestUses[4005][1])
    assert(instruction[1]==11169 and instruction[2]==13978)
    AT.ForeverInstructedQuestUses={[12]={instruction}}
    C_Item.GetItemSpell=function(i)
        if i==11169 then return "Quest Use",13978 end
        if i==4640 then return "Quest Use",4982 end
        return nativeSpell(i)
    end
    AT.RefreshQuestHUD()
    assert(qrow.itemTiles[5].shown and qrow.itemTiles[5].link=="item:11169")
    AT.ForeverInstructedQuestUses=nil
    local oldCount=C_Item.GetItemCount
    C_Item.GetItemCount=function(i,...) if i==4640 then return 0 end return oldCount(i,...) end
    AT.RefreshQuestHUD()
    assert(not qrow.itemTiles[4].shown,"supplied item disappears after leaving the bag")
    AT.ForeverProvidedQuestUses=nil
    AT.ForeverObservedQuestUses=nil


    -- Two different Khan gems use the same spell. Reuse real shipped rows
    -- under the fixture's quest ID so this exercises actual tile selection.
    local oldDB,gemDB,priorBags=AT.NQTDB,{},C_Container
    assert(loadfile("NQT/NQTDB.lua"))("NQT",gemDB)
    local primary=assert(usePack.ForeverObservedQuestUses[7067][1])
    local alternate=assert(gemDB.NQTDB.QuestUses[7067][1])
    assert(primary[1]==17765 and alternate[1]==17761 and alternate[2]==21957)
    AT.ForeverObservedQuestUses={[12]={primary}}
    AT.NQTDB={QuestUses={[12]={alternate}}}
    C_Container=nil
    GetQuestLogSpecialItemInfo=function()end
    local havePrimary,haveAlternate,rightSpell=false,true,true
    C_Item={GetItemIconByID=function()return 133 end,
        GetItemCount=function(i) return (i==17765 and havePrimary or i==17761 and haveAlternate) and 1 or 0 end,
        GetItemSpell=function(i) return "Gem",i==17761 and not rightSpell and 999999 or 21957 end}
    AT.RefreshQuestHUD()
    assert(qrow.item.shown and qrow.item.link=="item:17761","alternate exact gem works with no native special item")
    havePrimary=true
    AT.RefreshQuestHUD()
    assert(qrow.item.shown and qrow.item.link=="item:17765" and qrow.itemTiles[2].link=="item:17761")
    rightSpell=false
    AT.RefreshQuestHUD()
    assert(qrow.item.shown and not qrow.itemTiles[2].shown,"unknown alternate runtime spell is not clickable")
    AT.NQTDB,AT.ForeverObservedQuestUses,C_Container=oldDB,nil,priorBags
    print("PASS Rank Quest uses either confirmed possessed Khan gem and rejects a wrong spell")
    -- The quest itself remains the native source of objective progress.
    -- Simulate the character with an uncached/no native special-item button.
    local trackedKit=assert(gemDB.NQTDB.QuestUses[91772][1])
    assert(trackedKit[1]==247970 and trackedKit[2]==1246031)
    local actualEntry,oldDest,savedContainer=entries[5],dest[91772],C_Container
    entries[5]={questID=91772,title="Shhh! We're Hunting Kobolds"};dest[91772]=1
    AT.NQTDB=gemDB.NQTDB
    C_Container=nil
    local oldOnQuest=C_QuestLog.IsOnQuest
    C_QuestLog.IsOnQuest=function(q)if q==91772 then return true end if oldOnQuest then return oldOnQuest(q) end end
    local heldKit,kitSpell=true,1246031
    C_Item={GetItemIconByID=function()return 132995 end,
        GetItemCount=function(i)return i==247970 and heldKit and 1 or 0 end,
        GetItemSpell=function(i)if i==247970 then return "Track Kobolds",kitSpell end end}
    AT.RefreshQuestHUD()
    local kitrow=assert(find("Shhh! We're Hunting Kobolds"))
    assert(kitrow.item.shown and kitrow.item.link=="item:247970")
    kitSpell=1;AT.RefreshQuestHUD();assert(not kitrow.item.shown)
    kitSpell=1246031;heldKit=false;AT.RefreshQuestHUD();assert(not kitrow.item.shown)
    print("PASS real Rank Quest draws the Kobold Tracking Kit only while held with the exact on-use spell")
    entries[5],dest[91772],C_Container,AT.NQTDB,C_QuestLog.IsOnQuest=actualEntry,oldDest,savedContainer,oldDB,oldOnQuest


    do
        -- Exact Forever quest-provided SI:7 disguise item; no native HUD item or bag link.
        local q,item,spell=95198,269000,1284543
        local oldRow,oldDistance,oldDB,oldBags,oldItem=entries[5],dest[q],AT.NQTDB,C_Container,C_Item
        local oldActive,oldReady=C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn
        local held,right,active,ready=true,true,true,false
        Questie=nil
        entries[5]={questID=q,title="The Return of the King?"};dest[q]=1
        AT.NQTDB=gemDB.NQTDB
        C_Container=nil
        GetQuestLogSpecialItemInfo=function()end
        C_QuestLog.IsOnQuest=function(id)if id==q then return active end if oldActive then return oldActive(id) end end
        AT.IsQuestReadyForTurnIn=function(id)if id==q then return ready end if oldReady then return oldReady(id) end end
        C_Item={GetItemIconByID=function()return 133 end,
            GetItemCount=function(i)return i==item and held and 1 or 0 end,
            GetItemSpell=function(i)if i==item then return "Theramore Marine Disguise",right and spell or 1 end end}
        AT.RefreshQuestHUD()
        local row=assert(find("The Return of the King?"))
        if NQT_TEST_BASELINE then
            assert(not row.item.shown,"unpatched exact use item does not display")
        else
            assert(row.item.shown and row.item.link=="item:269000","show exact owned kit for active quest")
        end
        held=false;AT.RefreshQuestHUD();assert(not row.item.shown,"no item after removal")
        held=true;right=false;AT.RefreshQuestHUD();assert(not row.item.shown,"wrong spell")
        right=true;ready=true;AT.RefreshQuestHUD();assert(not row.item.shown,"already ready to turn in")
        active=false;ready=false;AT.RefreshQuestHUD()
        assert(not row.item.shown,"cannot use an inactive quest's kit")
        entries[5],dest[q],AT.NQTDB,C_Container,C_Item=oldRow,oldDistance,oldDB,oldBags,oldItem
        C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn=oldActive,oldReady
        print("PASS SI:7 Disguise Kit exact held active quest fallback")
    end
    for _,r in ipairs({
        {92840,254584,1258483,"Catching Wind"},
        {92872,278543,1305116,"Dutiful Steps"},
    })do
        local q,item,spell,title=unpack(r)
        local oldRow,oldDistance,oldDB,oldBags,oldItem=entries[5],dest[q],AT.NQTDB,C_Container,C_Item
        local oldActive,oldReady=C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn
        local held,right,active,ready=true,true,true,false
        Questie=nil
        entries[5]={questID=q,title=title};dest[q]=1
        AT.NQTDB=gemDB.NQTDB
        C_Container=nil
        GetQuestLogSpecialItemInfo=function()end
        C_QuestLog.IsOnQuest=function(id)if id==q then return active end if oldActive then return oldActive(id) end end
        AT.IsQuestReadyForTurnIn=function(id)if id==q then return ready end if oldReady then return oldReady(id) end end
        C_Item={GetItemIconByID=function()return 133 end,
            GetItemCount=function(i)return i==item and held and 1 or 0 end,
            GetItemSpell=function(i)if i==item then return "Verified use",right and spell or 1 end end}
        AT.RefreshQuestHUD()
        local row=assert(find(title))
        if NQT_TEST_NEW_TOOLS_BASELINE then
            assert(not row.item.shown,"missing before scoped fallback")
        else
            assert(row.item.shown and row.item.link=="item:"..item,"show exact possessed tool only")
        end
        held=false;AT.RefreshQuestHUD();assert(not row.item.shown,"no removed tool")
        held=true;right=false;AT.RefreshQuestHUD();assert(not row.item.shown,"wrong live spell")
        right=true;ready=true;AT.RefreshQuestHUD();assert(not row.item.shown,"already ready to turn in")
        active=false;ready=false;AT.RefreshQuestHUD()
        assert(not row.item.shown,"no fallback for inactive quest")
        entries[5],dest[q],AT.NQTDB,C_Container,C_Item=oldRow,oldDistance,oldDB,oldBags,oldItem
        C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn=oldActive,oldReady
    end
    print("PASS Catching Wind and Dutiful Steps exact cold tool fallbacks")
    do
        local q=93045
        local oldRow,oldDistance,oldDB,oldBags,oldItem=entries[5],dest[q],AT.NQTDB,C_Container,C_Item
        local oldActive,oldReady=C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn
        local held,verifiedSpell,active,ready=256058,1259904,true,false
        Questie=nil
        entries[5]={questID=q,title="Test Your Theory"};dest[q]=1
        AT.NQTDB=gemDB.NQTDB
        C_Container=nil
        GetQuestLogSpecialItemInfo=function()end
        C_QuestLog.IsOnQuest=function(id)if id==q then return active end if oldActive then return oldActive(id) end end
        AT.IsQuestReadyForTurnIn=function(id)if id==q then return ready end if oldReady then return oldReady(id) end end
        C_Item={GetItemIconByID=function()return 133 end,
            GetItemCount=function(i)return i==held and 1 or 0 end,
            GetItemSpell=function(i)if i==held then return "Verified use",verifiedSpell end end}
        AT.RefreshQuestHUD()
        local row=assert(find("Test Your Theory"))
        if NQT_TEST_STAFF_BASELINE then assert(not row.item.shown)
        else assert(row.item.shown and row.item.link=="item:256058") end
        held=256061;verifiedSpell=1260031;AT.RefreshQuestHUD()
        if NQT_TEST_STAFF_BASELINE then assert(not row.item.shown)
        else assert(row.item.shown and row.item.link=="item:256061") end
        verifiedSpell=1259904;AT.RefreshQuestHUD();assert(not row.item.shown,"do not reuse crafting cast for transformed tool")
        held=256057;AT.RefreshQuestHUD();assert(not row.item.shown,"crystal reagent is not the cast item")
        held=258661;verifiedSpell=1260031;AT.RefreshQuestHUD();assert(not row.item.shown,"same-name later staff is not this quest's action")
        held=256061;ready=true;AT.RefreshQuestHUD();assert(not row.item.shown,"already ready to turn in")
        ready=false;active=false;AT.RefreshQuestHUD();assert(not row.item.shown,"no inactive action")
        entries[5],dest[q],AT.NQTDB,C_Container,C_Item=oldRow,oldDistance,oldDB,oldBags,oldItem
        C_QuestLog.IsOnQuest,AT.IsQuestReadyForTurnIn=oldActive,oldReady
        print("PASS Test Your Theory exact staff transitions and reagent/variant guards")
    end
    -- Another character has no native special-item button or bundled entry.
    -- Repair cold spell metadata and show only a game-linked, usable held item.
    local oldBags=C_Container
    local warm,held,requests,scans=false,true,0,0
    GetQuestLogSpecialItemInfo=function()end
    C_QuestLog.IsOnQuest=nil
    C_Container={
        GetContainerNumSlots=function(b) scans=scans+1; return b==0 and 4 or 0 end,
        GetContainerItemQuestInfo=function(_,s) return {
            questID=s==4 and 11 or 12,isQuestItem=true,isActive=s~=3,
        } end,
        GetContainerItemID=function(_,s) if s~=1 or held then return 9100+s end end,
    }
    C_Item={
        GetItemCount=function()return 1 end,
        GetItemSpell=function(i) if i==9101 and warm or i==9103 or i==9104 then return "Use",501 end end,
        RequestLoadItemDataByID=function(i) if i==9101 then requests=requests+1 end end,
    }
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD()
    assert(not qrow.item.shown and requests==1)
    local before=scans
    AT.RefreshQuestHUD()
    assert(scans==before,"one live inventory scan per invalidation")
    warm=true
    startupWatcher.scripts.OnEvent(startupWatcher,"ITEM_DATA_LOAD_RESULT",9101,true)
    AT.RefreshQuestHUD()
    assert(qrow.item.shown and qrow.item.link=="item:9101")
    assert(not qrow.itemTiles[2].shown,"do not show ordinary collection loot, unaccepted starters, or another quest's item")
    held=false
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD()
    assert(not qrow.item.shown and requests==1)
    C_Container=oldBags
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    print("PASS live quest item fallback, cold-cache redraw, ownership and one scan per bag invalidation")

    C_QuestLog.GetLogIndexForQuestID,C_QuestLog.IsOnQuest,GetQuestLogSpecialItemInfo,C_Item=oldIndex,oldOn,oldSpecial,oldItem
    AT.RefreshQuestHUD()
end
assert(row.objectives[1].text:find("2/5",1,true) and row.objectives[2].text:find("3/3",1,true))
for i=3,#row.objectives do assert(not row.objectives[i].shown) end

rail.scripts.OnClick(rail)
assert(find("Only in Duskwood"))
map=88;AT.RefreshQuestHUD()
assert(find("Only in Duskwood"),"same parent zone preserves browse")
map=2; AT.RefreshQuestHUD()
assert(find("Only in Duskwood"))
openZones()
local stv=find("Stranglethorn Vale")
assert(stv and stv.kind=="Button");stv.scripts.OnClick(stv)
assert(not find("Only in Duskwood"))
map=1;AT.RefreshQuestHUD(); assert(not find("Only in Duskwood"))
AT.db.questHUDFontOffset=0
local plus,minus=find("+"),find("-");assert(plus and minus)
local qrow=find("Acquired in Stranglethorn")
local before=qrow.h
plus.scripts.OnClick(plus)
assert(AT.db.questHUDFontOffset==1 and qrow.child[1].appliedFont[2]==11 and qrow.item.count.appliedFont[2]==11 and qrow.objectives[2].appliedFont[2]==11)
assert(qrow.h>before and plus.label.appliedFont[2]==11)
minus.scripts.OnClick(minus)
assert(AT.db.questHUDFontOffset==0 and qrow.child[1].appliedFont[2]==10)
-- Direct Rank Quest component tests keep its listener even when another
-- module also subscribes; lifecycle events are dispatched as WoW broadcasts them.
local watch=assert(startupWatcher)
do
local function dispatchQuestEvent(event,...)
    local listeners={}
    for _,frame in ipairs(objs)do
        local callback=frame.scripts.OnEvent
        if callback and frame.registeredEvents and frame.registeredEvents[event] then
            listeners[#listeners+1]={frame,callback}
        end
    end
    for _,listener in ipairs(listeners)do listener[2](listener[1],event,...) end
end
local acceptedByOther=false
local otherWatcher=CreateFrame("Frame")
otherWatcher:RegisterEvent("QUEST_ACCEPTED")
otherWatcher:SetScript("OnEvent",function(_,event,logIndex,questID)
    acceptedByOther=event=="QUEST_ACCEPTED" and logIndex==7 and questID==90
end)
dispatchQuestEvent("QUEST_ACCEPTED",7,90)
assert(acceptedByOther and AT.char.zoneQuestOrigins[90]==1)
dispatchQuestEvent("QUEST_TURNED_IN",90)
assert(not AT.char.zoneQuestOrigins[90])
end
local color=find("Map"); assert(color)
entries[5].level=26
function GetQuestDifficultyColor(n) assert(n==26+math.max(0,AT.db.questHUDFontOffset or 0));return {r=1,g=.82,b=.05} end
Enum={RelativeContentDifficulty={Difficult=3}}
C_PlayerInfo={GetContentDifficultyQuestForPlayer=function(q) assert(q==12);return 3 end}
function HaveQuestData(q) return q==12 end
AT.RefreshQuestHUD()
for i,theme in ipairs({"Map","Minimal"}) do
    assert(AT.db.questHUDTheme==i and find(theme)==color)
    assert(find("Rank Quest"),"both themes must say Rank Quest")
    local leveled=find("[26] Acquired in Stranglethorn")
    assert(leveled and leveled.child[1].textColor[2]==.49)
    assert(leveled.badge.text=="#1" and leveled.badge.anchor[1]=="TOPLEFT"
        and leveled.badge.anchor[2]<leveled.title.anchor[2],"order must appear left of title on both themes")
    local atlas={}
    for _,tex in ipairs(textures) do if tex.shown and tex.atlas and tex.atlas~="common-search-magnifyingglass" then atlas[tex.atlas]=true end end
    if theme=="Map" then
        assert(atlas["QuestLog-main-background"] and atlas["questlog-frame"] and atlas["questlog-frame-filigree"])
    else
        assert(not next(atlas),"Questie uses its transparent look, not the native atlas")
      assert(leveled.child[1].appliedFont[2]==10)
      local menu=find("Zones");assert(menu)
      local railFrame=rail.parent.parent.parent
      assert(not railFrame.shown)
      menu.scripts.OnClick(menu)
      assert(railFrame.shown and railFrame.anchor[2]==menu,"popup must originate at top Zones button")
      rail.scripts.OnClick(rail)
      assert(not railFrame.shown and find("Only in Duskwood"))
      AT.BrowseQuestHUD(nil)
    end
    color.scripts.OnClick(color)
end
assert(AT.db.questHUDTheme==1)
function HaveQuestData() return false end
AT.RefreshQuestHUD()
assert(find("[26] Acquired in Stranglethorn").child[1].textColor[2]==.82,"fallback is only used without native cached quest difficulty")
local status=find("In Progress");assert(status and not find("Roomy") and not find("Compact"))
local compactHeight=row.h
AT.db.questHUDCompact=false;AT.RefreshQuestHUD()
assert(row.h==compactHeight,"legacy Roomy setting cannot change density")
row=find("[26] Acquired in Stranglethorn");assert(row.objectives[2].shown)

AT.db.questHUDEnabled=false;AT.RefreshQuestHUD();assert(not hud.shown)
watch.scripts.OnEvent(watch,"QUEST_ACCEPTED",91);assert(not AT.char.zoneQuestOrigins[91])
print("PASS HUD model and real entry points: local/origin/outgoing/destination/POI/unknown, tabs, zone reset, submap, clicks, theme/density, opt-out")


-- All Zones is a real rail control in both themes and reads unique quest IDs.
AT.db.questHUDEnabled=true
AT.RefreshQuestHUD()
local oldReady=C_QuestLog.ReadyForTurnIn
C_QuestLog.ReadyForTurnIn=function(id) return id==13 or oldReady(id) end
AT.RefreshQuestHUD()
local navBefore=AT.GetQuestNavigationID and AT.GetQuestNavigationID()
for _,style in ipairs({"Map","Minimal"}) do
    openZones()
    local here,all=find("Current Zone"),find("All Zones")
    assert(here and all and here.parent==all.parent and here.anchor[5]-all.anchor[5]==26+math.max(0,AT.db.questHUDFontOffset or 0))
    assert(all.parent.shown)
    all.scripts.OnClick(all)
    assert(find("All Zones") and find("Uncertain") and not find("Only in Duskwood") and not find("Hidden"),style.." title:"..tostring((find("All Zones"))).." uncertain:"..tostring((find("Uncertain"))).." dusk:"..tostring((find("Only in Duskwood"))).." hidden:"..tostring((find("Hidden"))))
    local duplicates=0
    for _,o in ipairs(objs) do if o.shown and o.qid==11 then duplicates=duplicates+1 end end
    assert(duplicates==1,"one quest across multiple zones must render once")
    local status=find("In Progress");status.scripts.OnClick(status)
    assert(find("Only in Duskwood") and not find("Uncertain"),"All Zones honors Completed")
    status.scripts.OnClick(status)
    map=2;AT.RefreshQuestHUD();assert(find("All Zones") and find("Uncertain"))
    openZones()
    here.scripts.OnClick(here)
    assert(not find("All Zones") and not find("Uncertain"))
    map=1;AT.RefreshQuestHUD()
    local theme=find(style);theme.scripts.OnClick(theme)
end
C_QuestLog.ReadyForTurnIn=oldReady
AT.RefreshQuestHUD()
assert(not AT.GetQuestNavigationID or AT.GetQuestNavigationID()==navBefore)
AT.db.questHUDEnabled=false;AT.RefreshQuestHUD()
print("PASS All Zones sits below Current Zone, shows deduplicated cross-zone and unassigned rows, respects status and stays selected while traveling")
do
    local search
    for _,o in ipairs(objs) do if o.kind=="EditBox" then search=o;break end end
    find("Zones")
    assert(search and search.points.TOPLEFT[4]==13 and search.points.TOPRIGHT[4]==-13)
    assert(search.points.TOPLEFT[5]==-82 and search.points.TOPRIGHT[5]==-82)
    local oldTheme,oldFont=AT.db.questHUDTheme,AT.db.questHUDFontOffset
    local wasEnabled=AT.db.questHUDEnabled;AT.db.questHUDEnabled=true
    GameFontNormalLarge={GetFont=function() return "Test Map Font",16,"" end}
    -- Force a different cached style before checking both themes.
    AT.db.questHUDFontOffset=4;AT.RefreshQuestHUD()
    for _,theme in ipairs({1,2}) do
        for _,offset in ipairs({-2,0,5}) do
            AT.db.questHUDTheme=theme;AT.db.questHUDFontOffset=offset;AT.RefreshQuestHUD()
            local points=(theme==1 and 16 or 12)+offset
            assert(search.appliedFont[2]==points and search.child[1].appliedFont[2]==points,table.concat({theme,offset,points,search.appliedFont[2],search.child[1].appliedFont[2],tostring(AT.db.questHUDCollapsed),AT.db.questHUDTheme,AT.db.questHUDFontOffset,search.autoTrackFontStyle,tostring(AT.db.questHUDEnabled),tostring(AT.db.enabled)},","))
            assert(search.h>=28 and search.h>=points+12)
        end
    end
    GameFontNormalLarge=nil
    AT.db.questHUDTheme=oldTheme;AT.db.questHUDFontOffset=oldFont;AT.db.questHUDEnabled=wasEnabled;AT.RefreshQuestHUD()
    print("PASS search field and hint match the section title in both themes across the font-size range")
    -- Ensure a case-insensitive partial search can find remote/log-wide rows,
    -- while matching multiple keywords across the title and the zone bucket.
    local originalEnabled=AT.db.questHUDEnabled; AT.db.questHUDEnabled=true
    AT.RefreshQuestHUD()
    AT.BrowseQuestHUD(nil)
    local nav=C_SuperTrack.GetSuperTrackedQuestID()
    find("Zones")
    local toggle,clear,reset
    for _,o in ipairs(objs) do
        if o.icon and o.anchor and o.anchor[5]==-57 then toggle=o end
        if o.kind=="Button" and o.parent==search then clear=o end
        if o.icon and type(o.icon.texture)=="string" and o.icon.texture:find("ResumeAuto.tga",1,true) then reset=o end
    end
    assert(toggle and clear and reset and reset.shown and toggle.shown and not search.shown and not clear.shown)
    assert(reset.points.RIGHT[2]==toggle and reset.points.RIGHT[3]=="LEFT" and reset.points.RIGHT[4]==-4)
    assert(reset.h==toggle.h and reset.icon.w==18 and reset.icon.h==18)
    local priorResume,priorTooltip=AT.ResumeNearestQuestTracking,GameTooltip
    local clicked=0
    AT.ResumeNearestQuestTracking=function()clicked=clicked+1;return true end
    GameTooltip={
        SetOwner=function(self,owner)self.owner=owner end,
        SetText=function(self,caption)self.caption=caption end,
        AddLine=function(self,detail)self.detail=detail end,
        IsOwned=function(self,owner)return self.owner==owner end,
        Show=function(self)self.shown=true end,
        Hide=function(self)self.shown=false;self.owner=nil end,
    }
    reset.scripts.OnEnter(reset)
    assert(GameTooltip.shown and GameTooltip.caption=="Resume automatic tracking" and GameTooltip.detail:find("Map pins",1,true))
    reset.scripts.OnClick(reset,"LeftButton")
    assert(clicked==1 and not GameTooltip.shown and not search.shown)
    AT.ResumeNearestQuestTracking,GameTooltip=priorResume,priorTooltip
    local heading=find("Stranglethorn Vale")
    local title; for _, f in ipairs(assert(heading).child) do if f:GetText()=="Stranglethorn Vale" then title=f end end; assert(title)
    local body=search.parent
    local panel=body.parent
    local count,scroll
    for _,f in ipairs(body.child) do
        if f.points and f.points.TOPRIGHT and type(f:GetText())=="string" and f:GetText():match("^%d+/%d+ Quests$") then count=f end
    end
    for _,o in ipairs(objs) do
        if o.parent==body and o.kind=="ScrollFrame" and o.points and o.points.BOTTOMRIGHT then scroll=o end
    end
    assert(count and scroll)
    local originalWidth,originalTheme,originalFont=panel:GetWidth(),AT.db.questHUDTheme,AT.db.questHUDFontOffset
    for _,theme in ipairs({1,2}) do
        AT.db.questHUDTheme=theme
        AT.db.questHUDFontOffset=5
        for _,width in ipairs({358,414,630}) do
            panel:SetWidth(width); AT.RefreshQuestHUD()
            local r,g,b=unpack(reset.icon.vertexColor)
            assert(g>r and g>b and g>.9,"reset arrow stays bright green across themes")
            assert(title:GetWidth()==width-26-toggle:GetWidth()-reset:GetWidth()-10)
            assert(13+title:GetWidth()+6==width-13-toggle:GetWidth()-reset:GetWidth()-4)
            assert(title:GetUnboundedStringWidth()<=title:GetWidth(),"Stranglethorn Vale must fit at minimum width and largest test font")
            toggle.scripts.OnClick(toggle)
            assert(search.shown and search.focused and not toggle.shown and not reset.shown and not clear.shown)
            assert(title:GetText()=="Stranglethorn Vale" and title:GetWidth()==width-26)
            assert(82+search:GetHeight()+6 == -count.points.TOPRIGHT[5])
            assert(-scroll.points.TOPLEFT[5] == 102+search:GetHeight()+6)
            search.scripts.OnEscapePressed(search)
            assert(not search.shown and toggle.shown)
            local closedGap=toggle.points.TOPRIGHT[5]-toggle:GetHeight()-count.points.TOPRIGHT[5]
            assert(closedGap>=6 and count.points.TOPRIGHT[5]-scroll.points.TOPLEFT[5]==20,
                "the collapsed refresh/search buttons must clear the quest count and list")
        end
    end
    panel:SetWidth(originalWidth)
    AT.db.questHUDTheme,AT.db.questHUDFontOffset=originalTheme,originalFont
    AT.RefreshQuestHUD()
    AT.db.questHUDEnabled=originalEnabled
    print("PASS area heading uses available width; search and quest rows never overlap at minimum, default, or maximum HUD width")
    toggle.scripts.OnClick(toggle)
    assert(search.shown and search.focused and not toggle.shown and not clear.shown)
    AT.db.questHUDEnabled=true
    local nativeGetCount=C_QuestLog.GetNumQuestLogEntries
    C_QuestLog.GetNumQuestLogEntries=function() return #entries,20 end
    AT.RefreshQuestHUD()
    search:SetText("never-matches-any-quest")
    assert(find("0/20 Quests"),"no matches should keep the full native quest count")
    search:SetText("dusk")
    assert(search.shown and clear.shown and find("Search Results"))
    search:SetText("only in duskwood")
    assert(count:GetText()=="1/20 Quests",count:GetText())
    local branch=assert(find("-  Duskwood"))
    branch.scripts.OnClick(branch)
    assert(count:GetText()=="0/20 Quests",count:GetText())
    branch.scripts.OnClick(branch)
    assert(count:GetText()=="1/20 Quests",count:GetText())
    search:SetText("dusk")
    C_QuestLog.GetNumQuestLogEntries=nativeGetCount
    AT.RefreshQuestHUD()
    GetMouseFoci=function() return {search} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(search.focused,"click on the search box must retain focus")
    GetMouseFoci=function() return {clear} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(search.focused,"click on the clear child is not an outside click (its own action clears)")
    GetMouseFoci=function() return {find("Only in Duskwood")} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","RightButton")
    assert(not search.focused and search.shown and search:GetText()=="dusk" and find("Search Results"))
    search:SetFocus()
    GetMouseFoci=function() return {} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(not search.focused and search.shown and search:GetText()=="dusk" and find("Search Results"),
        "even a click on the world (no UI focus) releases the typing focus, not the filtered result")
    search:SetFocus()
    assert(search.focused and search:GetText()=="dusk","clicking back may refocus without replacing the query")
    GetMouseFoci=nil
    search.scripts.OnEnterPressed(search)
    AT.RefreshQuestHUD()
    assert(search.shown and not search.focused and clear.shown)
    AT.BrowseQuestHUD(nil)
    assert(search.shown and search:GetText()=="dusk" and find("Search Results"))
    clear.scripts.OnClick(clear)
    assert(not search.shown and toggle.shown and not clear.shown and not find("Search Results"))
    toggle.scripts.OnClick(toggle)
    search:SetText("d"); search:SetText("")
    assert(not search.shown and toggle.shown and not clear.shown and not search.focused)
    toggle.scripts.OnClick(toggle)
    GetMouseFoci=function() return {} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(not search.focused and not search.shown and toggle.shown,"click-away collapses only empty search")
    GetMouseFoci=nil
    -- Some clicks remove focus before the global mouse event arrives.
    toggle.scripts.OnClick(toggle)
    search.focused=false
    GetMouseFoci=function() return {} end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(not search.shown and toggle.shown,"outside click must close even when focus has already gone")
    GetMouseFoci=nil
    toggle.scripts.OnClick(toggle)
    GetMouseFocus=function() return search end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(search.shown and search.focused,"legacy focus API preserves clicks in the box")
    GetMouseFocus=function() return toggle end
    watch.scripts.OnEvent(watch,"GLOBAL_MOUSE_DOWN","LeftButton")
    assert(not search.shown and toggle.shown,"legacy focus API detects outside clicks")
    GetMouseFocus=nil
    toggle.scripts.OnClick(toggle)
    search.focused=false
    search.scripts.OnEditFocusLost(search)
    assert(not search.shown and toggle.shown,"native focus loss must close empty search")
    toggle.scripts.OnClick(toggle)
    search:SetText("dusk")
    search.focused=false
    search.scripts.OnEditFocusLost(search)
    assert(search.shown and search:GetText()=="dusk" and find("Search Results"),"native focus loss must preserve the query")
    clear.scripts.OnClick(clear)
    toggle.scripts.OnClick(toggle)
    search.scripts.OnEnterPressed(search)
    assert(not search.shown and toggle.shown,"Enter on a blank field also closes it")
    print("PASS search click-away (before/after blur, modern/legacy), native focus loss, text preservation, inside/clear child and refocus")
    toggle.scripts.OnClick(toggle)
    search:SetText("dUsK")
    assert(find("Search Results") and find("Only in Duskwood"))
    local dusk=assert(find("-  Duskwood"))
    assert(tonumber(dusk.total.text)>=2,"search uses matching area for cross-zone quests")
    dusk.scripts.OnClick(dusk)
    assert(find("+  Duskwood") and not find("Only in Duskwood"))
    AT.RefreshQuestHUD()
    assert(find("+  Duskwood") and not find("A flight to Duskwood"),"collapse persists through refresh")
    dusk.scripts.OnClick(dusk)
    assert(find("-  Duskwood") and find("Only in Duskwood"))
    search:SetText("duskwood ONLY")
    assert(find("Only in Duskwood") and not find("A flight to Duskwood"))
    search:SetText("Unknown phrase that is not held")
    assert(find("No matching quests."))
    search.scripts.OnEscapePressed(search)
    assert(not find("Search Results") and not find("Only in Duskwood"))
    assert(C_SuperTrack.GetSuperTrackedQuestID()==nav)
    print("PASS live whole-log search: partial words, case, tokens, remote quests, empty state, Escape and no tracking changes")
    AT.db.questHUDEnabled=true
    AT.db.questHUDCollapsed=true
    AT.RefreshQuestHUD()
    assert(AT.SearchRankQuestItem(13))
    assert(search:GetText()=="Only in Duskwood" and search.shown and not search.focused)
    assert(not AT.db.questHUDCollapsed and find("Only in Duskwood") and not find("A flight to Duskwood"))
    local exactBranch=assert(find("-  Duskwood"))
    exactBranch.scripts.OnClick(exactBranch)
    assert(not find("Only in Duskwood") and find("+  Duskwood"))
    assert(AT.SearchRankQuestItem(13) and find("Only in Duskwood"))
    local flightID
    for _,q in ipairs(entries) do if q.title=="A flight to Duskwood" then flightID=q.questID end end
    assert(flightID and AT.SearchRankQuestItem({[13]=true,[flightID]=true,[99999]=true},"Test shared quest item"))
    assert(search:GetText()=="Test shared quest item" and not search.focused)
    assert(find("Only in Duskwood") and find("A flight to Duskwood") and not find("Quest #99999"))
    search:SetText("dusk")
    assert(find("A flight to Duskwood"),"typing replaces the exact bag-item filter")
    clear.scripts.OnClick(clear)
    assert(not search.shown and C_SuperTrack.GetSuperTrackedQuestID()==nav)
    AT.db.questHUDEnabled=false
    assert(not AT.SearchRankQuestItem(13),"never enable a disabled HUD")
    AT.db.questHUDEnabled=true
    AT.RefreshQuestHUD()
    print("PASS item lookup expands Rank Quest, filters exact quest across zones, releases focus and allows normal search afterward")
end

AT.db.questHUDEnabled=true
for i=1,18 do
    entries[#entries+1]={questID=100+i,title="Overflow quest "..i}
    dest[100+i]=1
    entries[#entries+1]={questID=200+i,title="Remote quest "..i}
    dest[200+i]=i+2
    names[i+2]="Remote zone "..i
end
AT.RefreshQuestHUD()
do
local qscroll,rscroll
for _,o in ipairs(objs) do
    if o.kind=="ScrollFrame" then
        assert(o.template==nil and o.wheel and o.scripts.OnMouseWheel and not o.ScrollBar)
        if not rscroll then rscroll=o else qscroll=o end
    end
end
assert(qscroll and rscroll)
local function checkWheel(scroll)
    scroll.h=95
    assert(scroll.contentHeight>scroll.h)
    scroll.scripts.OnMouseWheel(scroll,-1)
    assert(scroll:GetVerticalScroll()>0)
    scroll.scripts.OnMouseWheel(scroll,-100)
    assert(scroll:GetVerticalScroll()==scroll.contentHeight-scroll.h,"can reach the last row")
    scroll.scripts.OnMouseWheel(scroll,100)
    assert(scroll:GetVerticalScroll()==0)
end
AT.IsRankQuestItemLayoutLocked=function() return true end
qscroll:SetVerticalScroll(12)
qscroll.scripts.OnMouseWheel(qscroll,-1)
assert(qscroll:GetVerticalScroll()==12,"combat cannot scroll out from under a bound item")
AT.BrowseQuestHUD(nil)
assert(qscroll:GetVerticalScroll()==12,"scope changes cannot move the combat layout")
assert(not AT.SearchRankQuestItem(12),"bag search cannot recycle combat quest rows")
AT.IsRankQuestItemLayoutLocked=nil
checkWheel(qscroll)
openZones()
local popup=rscroll.parent
local dropdownBaseHeight=hud:GetHeight()
local dropdownInset=-popup.anchor[5]+popup.anchor[2]:GetHeight()-popup.anchor[2].anchor[5]
assert(rscroll.contentHeight>rscroll:GetHeight())
assert(dropdownInset+popup:GetHeight()==dropdownBaseHeight-3,"overflow reaches the bottom of the log")
local tallHeight=rscroll:GetHeight()
hud:SetHeight(700);hud.scripts.OnSizeChanged();AT.RefreshQuestHUD()
assert(rscroll:GetHeight()>tallHeight and dropdownInset+popup:GetHeight()==697)
checkWheel(rscroll)
hud:SetHeight(dropdownBaseHeight);AT.RefreshQuestHUD()
color.scripts.OnClick(color)
local menu=find("Zones");menu.scripts.OnClick(menu)
checkWheel(rscroll)
qscroll.scripts.OnMouseWheel(qscroll,-100)
for i=#entries,9,-1 do entries[i]=nil end
AT.RefreshQuestHUD()
assert(qscroll:GetVerticalScroll()==math.max(0,qscroll.contentHeight-qscroll.h))
assert(rscroll:GetHeight()==rscroll.contentHeight and rscroll:GetVerticalScroll()==0)
rscroll.scripts.OnMouseWheel(rscroll,-100)
assert(rscroll:GetVerticalScroll()==0 and dropdownInset+popup:GetHeight()<hud:GetHeight()-3,"short list ends after its last row")
print("PASS scrollbar-free list and dropdown; dropdown grows with a resized log, stops at last row, and clamps when content shrinks")
end
-- Exercise the real tracker/HUD interaction, not a stubbed hide predicate.
AT.db.autoFocus=false
AT.db.hideCompleted=true
AT.char.excludedQuests={}
local ready,gameComplete={[16]=true},{}
local nativeWatch={[16]=true,[12]=true,[11]=true}
local removeCount={}
C_QuestLog.ReadyForTurnIn=function(q) return ready[q] end
C_QuestLog.IsComplete=function(q) return gameComplete[q] end
C_QuestLog.IsOnQuest=function(q)
    for _,entry in ipairs(entries) do if entry.questID==q then return true end end
    return false
end
C_QuestLog.GetQuestWatchType=function(q) return nativeWatch[q] and 1 end
C_QuestLog.GetNumQuestWatches=function()
    local n=0;for _ in pairs(nativeWatch) do n=n+1 end;return n
end
C_QuestLog.GetQuestIDForQuestWatchIndex=function(index)
    local ids={};for q in pairs(nativeWatch) do ids[#ids+1]=q end;table.sort(ids);return ids[index]
end
C_QuestLog.RemoveQuestWatch=function(q)
    nativeWatch[q]=nil; removeCount[q]=(removeCount[q] or 0)+1
end
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
AT.RefreshQuests()
AT.BrowseQuestHUD(nil)
AT.RefreshQuestHUD()
assert(not nativeWatch[16] and removeCount[16]==1,"stock watch filtered by native ReadyForTurnIn")
assert(not find("Only local POI"),"ready-to-turn-in HUD row hidden even though it remains in quest log")
assert(find("No NPC metadata") and not nativeWatch[15],"unfinished and unwatched quests still appear")
ready[12]=true; AT.char.excludedQuests[12]=true
gameComplete[11]=1
AT.RefreshQuests()
watch.scripts.OnEvent(watch,"QUEST_COMPLETE")
assert(nativeWatch[12] and not find("[26] Acquired in Stranglethorn"),"completion exclusion keeps watch; status still separates rows")
assert(not nativeWatch[11] and not find("A flight to Duskwood"),"legacy completion signal also hides outgoing quest")
AT.db.hideCompleted=false;AT.RefreshQuestHUD()
assert(not find("Only local POI") and not find("A flight to Duskwood"),"status view is independent of native watch suppression")
status.scripts.OnClick(status)
assert(find("Completed")==status and find("Only local POI") and find("A flight to Duskwood"))
assert(find("Only local POI").xp.text=="1k XP","turn-ins display XP too")
assert(find("[26] Acquired in Stranglethorn") and not find("No NPC metadata"))
status.scripts.OnClick(status)
print("PASS actual tracking/HUD completion: watch removed, HUD visibility, opt-out/exclusions and legacy completion; queue left")
-- Mock the Forever stock per-module topology and its post-layout show.
AT.db.enabled=true
AT.db.questHUDEnabled=true
AT.db.questHUDCollapsed=false
local inCombat,inEdit=false,false
function InCombatLockdown() return inCombat end
EditModeManagerFrame={IsEditModeActive=function() return inEdit end}
local function stock(height,shown)
    local w={height=height,shown=shown,hooks={},alpha=.78}
    function w:IsShown() return self.shown end
    function w:GetAlpha() return self.alpha end
    function w:SetAlpha(a) self.alpha=a end
    function w:Hide() assert(not inCombat,"must defer in combat");self.shown=false end
    function w:Show()
        assert(not inCombat,"must defer in combat")
        self.shown=true
        if self.hooks.OnShow then self.hooks.OnShow() end
    end
    function w:GetContentsHeight() return self.height end
    function w:HookScript(e,f) self.hooks[e]=f end
    return w
end
local scheduled={}
C_Timer={After=function(_,f) scheduled[#scheduled+1]=f end}
local function drain()
    local turns=0
    while #scheduled>0 and turns<20 do local f=table.remove(scheduled,1);f();turns=turns+1 end
    assert(#scheduled==0,"avoid native update loops")
end
function hooksecurefunc(o,key,fn)
    local orig=o[key];o[key]=function(...) orig(...); fn(...) end
end
QuestObjectiveTracker=stock(140,true)
ObjectiveTrackerFrame=stock(160,true)
local achievement=stock(0,false)
ObjectiveTrackerFrame.modules={QuestObjectiveTracker,achievement}
function ObjectiveTrackerFrame:Update()
    if QuestObjectiveTracker.height>0 then
        QuestObjectiveTracker.shown=true
        if QuestObjectiveTracker.hooks.OnShow then QuestObjectiveTracker.hooks.OnShow() end
    end
    self.shown=true
    if self.hooks.OnShow then self.hooks.OnShow() end
end
local bQuestie=stock(200,true)
AT.RefreshQuestHUD()
assert(not ObjectiveTrackerFrame.shown and not QuestObjectiveTracker.shown and bQuestie.shown)
assert(ObjectiveTrackerFrame:GetAlpha()==0 and QuestObjectiveTracker:GetAlpha()==0 and bQuestie:GetAlpha()==.78)
ObjectiveTrackerFrame:Update()
assert(QuestObjectiveTracker:GetAlpha()==0 and ObjectiveTrackerFrame:GetAlpha()==0,"the same layout frame must stay transparent before callbacks")
QuestObjectiveTracker:SetAlpha(.57)
assert(QuestObjectiveTracker:GetAlpha()==0,"native fade requests cannot reintroduce a flash")
drain()
ObjectiveTrackerFrame:Update();drain()
assert(not ObjectiveTrackerFrame.shown and not QuestObjectiveTracker.shown)
achievement.height=40
ObjectiveTrackerFrame:Update();drain()
assert(ObjectiveTrackerFrame.shown and not QuestObjectiveTracker.shown and ObjectiveTrackerFrame:GetAlpha()==.78,"other native content keeps its container")
AT.db.questHUDCollapsed=true;AT.RefreshQuestHUD()
assert(not QuestObjectiveTracker.shown,"collapsed AT HUD remains active")
inCombat=true;AT.db.questHUDEnabled=false;AT.RefreshQuestHUD()
assert(not QuestObjectiveTracker.shown)
inCombat=false;watch.scripts.OnEvent(watch,"PLAYER_REGEN_ENABLED");drain()
assert(QuestObjectiveTracker.shown and ObjectiveTrackerFrame.shown and QuestObjectiveTracker:GetAlpha()==.57,"turning HUD off restores only owned native visibility and latest native alpha")
AT.db.questHUDEnabled=true;inEdit=true;AT.RefreshQuestHUD()
assert(QuestObjectiveTracker.shown)
inEdit=false;AT.RefreshQuestHUD()
assert(not QuestObjectiveTracker.shown)
AT.db.questHUDEnabled=false;QuestObjectiveTracker.height=0;AT.RefreshQuestHUD()
assert(not QuestObjectiveTracker.shown,"do not force display of obsolete stock modules")
print("PASS native quest HUD hide/restore: quest-only plus other objectives, relayout, collapse/combat/edit mode, no foreign changes")

-- Repeated normal HUD Ctrl-clicks enqueue/dequeue three times while native
-- layout shows the stock frame immediately (and before timer callbacks).
AT.db.questHUDEnabled=true
AT.db.questHUDCollapsed=false
AT.db.hideCompleted=false
QuestObjectiveTracker.height=140
AT.RefreshQuestHUD()
local base=AT.ToggleQuestTrackingOrder
AT.ToggleQuestTrackingOrder=function(q)
    local ok,reason=base(q)
    ObjectiveTrackerFrame:Update()
    assert(QuestObjectiveTracker:GetAlpha()==0,"native update triggered by Ctrl-click must not flash")
    return ok,reason
end
for i=1,6 do
    inCombat=i==3 or i==4
    local click=find("No NPC metadata")
    assert(click and click.qid==15)
    click.titleHit.scripts.OnClick(click.titleHit,"LeftButton")
    assert(AT.GetQuestOrderPosition(15)==(i%2==1 and 1 or nil), "real tracking order should alternate correctly")
    assert(QuestObjectiveTracker:GetAlpha()==0 and ObjectiveTrackerFrame:GetAlpha()==.78)
    if inCombat then
        QuestObjectiveTracker:SetAlpha(1)
        assert(QuestObjectiveTracker:GetAlpha()==0,"native alpha update during combat must not flash")
    end
    drain()
end
print("PASS repeated Ctrl-click tracking order, same-frame suppression before timers, combat alpha and unrelated wrapper visibility")
AT.db.questHUDCollapsed=true;AT.RefreshQuestHUD()
assert(find("Rank Quest  +"),"the closed tab must say Rank Quest")
local src=assert(io.open("NQT/Options.lua")):read("*all")
assert(src:find("Enable Rank Quest",1,true) and not src:find("Enable Quest HUD",1,true))
assert(AT.db.questHUDEnabled,"do not rename or reset saved variables")
print("PASS Rank Quest labels in both layouts, collapsed tab and existing setting preservation")
-- Progress and area highlights use real state, safe evidence, and ticker movement.
AT.db.questHUDCollapsed=false
AT.db.hideCompleted=false
ready[15]=nil;gameComplete[11]=nil
local distances={[15]=100,[11]=10000}; local task={}
C_QuestLog.GetDistanceSqToQuest=function(q)
    local v=distances[q]; return v and v*v or nil,v and true or nil
end
GetTaskInfo=function(q) return task[q] end
local count=2
C_QuestLog.GetQuestObjectives=function(q)
    if q==15 then return {{text="Aged Troll Tooth: "..count.."/5",numFulfilled=count,numRequired=5,finished=false}} end
    if q==11 then return {{text="Defias slain: 1/5",numFulfilled=1,numRequired=5,finished=false}} end
end
local ordering=AT.GetQuestOrderPosition(15)
AT.db.questHUDEnabled=false;AT.RefreshQuestHUD()
AT.db.questHUDEnabled=true;AT.RefreshQuestHUD()
local area,progress=AT.GetRankQuestHighlight(15)
assert(area=="near" and not progress,"initial objective read is not a progress update")
assert(find("No NPC metadata").detail.text=="Near an objective")
assert(not AT.GetRankQuestHighlight(11))
-- Quest in another journal zone with a local objective, including under a roof.
local oldIndoors,oldInstance=IsIndoors,IsInInstance
IsIndoors=function() return true end
IsInInstance=function() return false,"none" end
distances[13]=100;areaTick()
assert(AT.GetRankQuestHighlight(13)=="near","movement samples objectives even if journal grouped them elsewhere")
distances[13]=240;areaTick()
assert(not AT.GetRankQuestHighlight(13),"movement clears newly distant objective")
IsInInstance=function() return true,"party" end
distances[13]=100;areaTick()
assert(not AT.GetRankQuestHighlight(13),"a dungeon must not reuse outdoor distances")
local oldSize,oldPos,oldWP=C_Map.GetMapWorldSize,C_Map.GetPlayerMapPosition,C_QuestLog.GetNextWaypoint
IsInInstance=function() return false,"none" end
C_Map.GetMapWorldSize=function(z) if z==1 then return 1000,1000 end end
C_Map.GetPlayerMapPosition=function(z) if z==1 then return { GetXY=function() return .5,.5 end } end end
C_QuestLog.GetNextWaypoint=function(q) if q==13 then return 1,.51,.5 elseif oldWP then return oldWP(q) end end
distances[13]=nil;map=88;areaTick()
assert(AT.GetRankQuestHighlight(13)=="near","micro map uses verified parent-zone waypoint geometry")
C_Map.GetMapWorldSize,C_Map.GetPlayerMapPosition,C_QuestLog.GetNextWaypoint=oldSize,oldPos,oldWP
map=1;AT.RefreshQuestHUD()
IsIndoors,IsInInstance=oldIndoors,oldInstance;distances[13]=nil
task[11]=true;areaTick()
assert(AT.GetRankQuestHighlight(11)=="inside" and find("A flight to Duskwood").detail.text~="In quest area")
count=3; AT.RefreshQuestHUD()
assert(select(2,AT.GetRankQuestHighlight(15)) and find("No NPC metadata").detail.text:match("Progress updated"))
distances[15]=115;areaTick()
assert(select(2,AT.GetRankQuestHighlight(15)),"nearby hysteresis preserves progress just beyond entry")
distances[15]=nil;areaTick()
assert(select(2,AT.GetRankQuestHighlight(15)),"brief unreadable location does not clear progress")
distances[15]=240;areaTick()
assert(not AT.GetRankQuestHighlight(15) and not select(2,AT.GetRankQuestHighlight(15)),"known departure clears highlight")
distances[15]=99;areaTick()
assert(AT.GetRankQuestHighlight(15)=="near" and not select(2,AT.GetRankQuestHighlight(15)),"re-entry restores area but not old progress")
ready[15]=true;AT.RefreshQuestHUD()
assert(AT.GetRankQuestHighlight(15)=="near" and not find("No NPC metadata"),"a ready quest leaves In Progress but keeps native proximity for Completed")
status.scripts.OnClick(status)
assert(find("No NPC metadata").detail.text:find("Ready to turn in",1,true),find("No NPC metadata").detail.text)
status.scripts.OnClick(status)
assert(AT.GetQuestOrderPosition(15)==ordering,"visual state never changes order")
distances[11]=nil;task[11]=false;areaTick()
assert(AT.GetRankQuestHighlight(11)=="inside","one lost native area flag is not confirmed departure")
areaTick();assert(not AT.GetRankQuestHighlight(11),"repeated negative after native positive clears area")
distances[11]=0;areaTick();assert(not AT.GetRankQuestHighlight(11),"unknown native zero is not area membership")
print("PASS quest log highlights: true progress, overlapping verified quests, movement/uncertainty, departure/re-entry and completion; leaves queue untouched")
-- The real same display controls in both themes must retain the browsed zone
-- and show untracked objective-complete quests, not turned-in history.
ready[15]=nil; gameComplete[11]=true; ready[12]=true; ready[16]=true
AT.db.hideCompleted=true
AT.ResetTrackingOrder()
AT.RefreshQuests()
AT.RefreshQuestHUD()
local function clickButton(label)
    local b=find(label);assert(b and b.kind=="Button",label);b.scripts.OnClick(b)
end
AT.db.questHUDTheme=1
AT.db.questHUDFontOffset=5
hud.w=358
AT.RefreshQuestHUD()
entries[3].suggestedGroup=3
Enum.QuestTag={Group=1}
C_QuestLog.GetQuestTagInfo=function(q) if q==11 then return {tagID=1} end end
AT.RefreshQuestHUD()
local selection=selected
local watch16=removeCount[16]
for _,theme in ipairs({"Map","Minimal"}) do
    assert(find(theme))
    local filter=find("In Progress")
    assert(filter.w>=filter.label:GetUnboundedStringWidth()+14 and filter.label.appliedFont[2]==15)
    assert(find("In Progress") and find("No NPC metadata") and not find("Only local POI"))
    local areaQuest=find("No NPC metadata")
    assert(areaQuest.groupIcon.shown and areaQuest.groupIcon.texture:match("_8$") and areaQuest.groupSize==3)
    AT.ToggleQuestTrackingOrder(15);AT.RefreshQuestHUD()
    areaQuest=find("No NPC metadata")
    assert(areaQuest.badge.shown and areaQuest.badge.anchor[2]<areaQuest.groupIcon.anchor[4]
        and areaQuest.groupIcon.anchor[4]<areaQuest.title.anchor[2],"group icon must not overwrite number")
    AT.ToggleQuestTrackingOrder(15);AT.RefreshQuestHUD()
    AT.BrowseQuestHUD(2)
    assert(find("Only in Duskwood") and not find("Only local POI"))
    clickButton("In Progress")
    assert(filter.w>=filter.label:GetUnboundedStringWidth()+14)
    assert(find("Completed") and find("A flight to Duskwood") and not find("Only local POI"))
    assert(find("A flight to Duskwood").groupIcon.shown,"explicit group tag survives transition to Completed")
    assert(not find("[26] Acquired in Stranglethorn").groupIcon.shown,"difficulty is not a group flag")
    assert(find("2/6 Quests"),"count is scoped to completed rows in the browsed zone")
    AT.BrowseQuestHUD(nil)
    assert(find("Only local POI") and find("3/6 Quests"),"native-untracked completed row appears by origin zone")
    clickButton("Completed")
    assert(find("No NPC metadata"))
    clickButton(theme)
end
assert(selected==selection and removeCount[16]==watch16)
-- A turned-in quest is absent from both views.
for i,entry in ipairs(entries) do if entry.questID==16 then table.remove(entries,i);break end end
AT.RefreshQuestHUD(); clickButton("In Progress")
assert(not find("Only local POI") and find("2/5 Quests"))
print("PASS actual status toggle in Map/Minimal, selected zones/count, preserves spacing/watch selection, completed untracked and turned-in excluded")
clickButton("Completed")
gameComplete[11]=nil
distances[15]=10000
AT.LevelGuideQuestGivers={[11]={{1,.50,.50,0,77,"Starter",0}},[15]={{1,.50,.50,0,77,"Starter",0}}}
AT.db.questHUDTheme=1;AT.db.questHUDFontOffset=0
AT.RefreshQuestHUD()
for _,theme in ipairs({"Map","Minimal"}) do
    assert(find(theme))
    local localQuest=find("No NPC metadata")
    assert(localQuest and not localQuest.detail.shown and localQuest.detail.text=="")
    assert(localQuest.objectives[1].anchor[3]==-24,"objectives move up without an empty subtitle")
    assert(find("A flight to Duskwood").detail.text=="Leads to Duskwood","cross-zone origin grouping and useful detail remain")
    local remote=AT.BuildQuestHUDModel(2,"Duskwood")
    assert(remote.zones[1].rows[15].kind=="origin","origin remains assigned to its zone")
    clickButton(theme)
end
print("PASS Starts here removed and row reflowed in Map/Minimal, with original grouping and outgoing labels retained")
distances[15]=100
count=count+1
AT.RefreshQuestHUD()
assert(find("No NPC metadata").detail.text=="Progress updated","no trailing separator when origin subtitle removed")

ready[12]=nil
local originalObjectives=C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives=function(q)
    if q==12 then return {{text="Test objective: 1/2",numFulfilled=1,numRequired=2,finished=false}} end
    return originalObjectives(q)
end
dest[12]=1
AT.RefreshQuestHUD()
for _,theme in ipairs({"Map","Minimal"}) do
    assert(find(theme))
    local localQuest=find("[26] Acquired in Stranglethorn")
    assert(localQuest and not localQuest.detail.shown and localQuest.detail.text=="")
    assert(localQuest.objectives[1].anchor[3]==-24,"recorded origin no longer adds an empty row")
    local record=AT.BuildQuestHUDModel(2,"Duskwood")
    assert(record.zones[1].rows[12].kind=="recorded","hide a label without losing recorded origin")
    clickButton(theme)
end
dest[12]=2;AT.RefreshQuestHUD()
assert(find("[26] Acquired in Stranglethorn").detail.text=="Leads to Duskwood","recorded origins still show relevant destination")
print("PASS Accepted here removed with no blank line in Map/Minimal; recorded origins and departure text retained")

-- Circle is a separate click target. Actual nav selection sticks over queue
-- head without mutating queue numbering; plain title opens the map only.
AT.ResetTrackingOrder()
AT.db.questHUDEnabled=true;AT.db.hideCompleted=true
gameComplete[11]=nil; ready[15]=nil;ready[12]=nil
AT.char.excludedQuests={}
local refreshedRoute
AT.RefreshQuestRoute=function() refreshedRoute=AT.GetQuestNavigationID() end
C_QuestLog.AddQuestWatch=function() return false end -- saturated native tracker
assert(AT.ToggleQuestTrackingOrder(11))
assert(AT.GetQuestNavigationID()==11 and AT.GetQuestOrderPosition(11)==1)
AT.db.questHUDTheme=1
for _,theme in ipairs({"Map","Minimal"}) do
    AT.RefreshQuestHUD()
    local qrow=find("No NPC metadata");assert(qrow and qrow.circle.available)
    local priorOpen=opened
    qrow.circle.scripts.OnClick(qrow.circle)
    drain()
    qrow=find("No NPC metadata")
    local active,source=AT.GetQuestNavigationID()
    assert(active==15 and source=="hud" and refreshedRoute==15 and qrow.circle.dot.shown)
    assert(opened==priorOpen and AT.GetQuestOrderPosition(11)==1 and not AT.GetQuestOrderPosition(15))
    AT.RefreshQuests();assert(AT.GetQuestNavigationID()==15)
    ctrl=false
    local queueRow=find("A flight to Duskwood")
    queueRow.titleHit.scripts.OnClick(queueRow.titleHit,"LeftButton")
    assert(opened==11 and AT.GetQuestNavigationID()==15 and not queueRow.circle.dot.shown)
    assert(queueRow.circle.anchor[4]<queueRow.badge.anchor[2] and queueRow.badge.anchor[2]<queueRow.title.anchor[2])
    ctrl=true;qrow.titleHit.scripts.OnClick(qrow.titleHit,"LeftButton");drain()
    assert(AT.GetQuestOrderPosition(15)==2 and AT.GetQuestNavigationID()==15)
    qrow=find("No NPC metadata");qrow.titleHit.scripts.OnClick(qrow.titleHit,"LeftButton");drain()
    assert(not AT.GetQuestOrderPosition(15))
    qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
    assert(AT.GetQuestNavigationID()==11)
    clickButton(theme)
end
local native=C_QuestLog.GetQuestsOnMap
local showFinisher=true
C_QuestLog.GetQuestsOnMap=function(m)
    local rows=native(m) or {}
    if m==1 then
        rows[#rows+1]={questID=15,x=.12,y=.2,isQuestStart=true,inProgress=false}
        rows[#rows+1]={questID=15,x=.32,y=.3,isQuestStart=false,inProgress=true}
        if showFinisher then rows[#rows+1]={questID=15,x=.8,y=.6,isQuestStart=false,inProgress=false} end
    end
    return rows
end
local prevDest=C_QuestLog.GetNextWaypoint
C_QuestLog.GetNextWaypoint=function(q) if q==15 then return 1,.32,.30 end return prevDest(q) end
local qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
ready[15]=true;AT.RefreshQuests();AT.RefreshQuestHUD()
assert(not AT.GetQuestHUDManualFocus() and AT.GetQuestNavigationID()==11,"manual in-progress focus ends when objectives complete")
clickButton("In Progress")
qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
assert(AT.GetQuestHUDManualFocus()==15 and AT.GetQuestNavigationID()==15,"explicit selection of a ready quest still navigates to turn-in")
clickButton("Completed")
local q,m,x,y=AT.GetFocusedQuestRoutePoint()
assert(q==15 and m==1 and x==.8 and y==.6,"finished native POI beats stale objective waypoint and starter")
local _,pins=AT.GetFocusedQuestRouteTargets(1);assert(#pins==1 and pins[1].x==.8)
-- The Completed view resolves destinations without selecting the quest.
do
    local savedObjectives=C_QuestLog.GetQuestObjectives
    C_QuestLog.GetQuestObjectives=function(q)
        if q==15 then return {{text="Old finished checklist",finished=true}} end
        return savedObjectives(q)
    end
    clickButton("In Progress")
    qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
    local previousNavigation=AT.GetQuestNavigationID()
    for _,theme in ipairs({"Map","Minimal"}) do
        local row=find("No NPC metadata")
        assert(row and row.detail.text=="Ready to turn in", "plain ready status")
        assert(row.objectives[1].shown and row.objectives[1].text:find("80.0, 60.0",1,true), "show native map coordinates even when not focused")
        for _,line in ipairs(row.objectives) do
            assert(not line.shown or not line.text:find("Old finished checklist",1,true))
        end
        assert(AT.GetQuestNavigationID()==previousNavigation and not AT.GetQuestHUDManualFocus())
        clickButton(theme)
    end
    showFinisher=false;AT.RefreshQuestHUD()
    local row=find("No NPC metadata")
    assert(row.detail.text=="Ready to turn in" and (not row.objectives[1] or not row.objectives[1].shown),"missing data must not retain old coordinates or reuse objective coordinates")
    showFinisher=true;AT.RefreshQuestHUD()
    qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
    clickButton("Completed")
    C_QuestLog.GetQuestObjectives=savedObjectives
    print("PASS completed view in both themes: no old checklist, uses exact native coordinates without altering tracking, and clears stale data")
end
showFinisher=false
local _,unknown=AT.GetFocusedQuestRoutePoint();assert(not unknown,"without a known finisher do not reuse objective")
local originalTurnIns,originalLocale=AT.ObservedQuestTurnIns,GetLocale
GetLocale=function() return "enUS" end
AT.ObservedQuestTurnIns={[15]={{1,.76,.58,1,12345,0,"Finishing NPC"}}}
local finisherMap,tx,ty=AT.GetQuestTurnInPoint(15)
assert(finisherMap==1 and tx==.76 and ty==.58,"confirmed bundled finisher fallback")
do
    clickButton("In Progress")
    local savedMacroBuilder=AT.GetRankQuestNPCMacro
    AT.GetRankQuestNPCMacro=function(n) return n=="Finishing NPC" and "native macro" end
    AT.RefreshQuestHUD()
    local named=find("No NPC metadata")
    assert(named.objectives[1].shown and named.objectives[1].text=="Stranglethorn Vale  |  76.0, 58.0"
        and named.objectives[2].shown and named.objectives[2].text=="Finishing NPC","area and coords above NPC name")
    local lastOpened=opened
    assert(named.turnInLabel==named.npcHit and named.turnInName=="Finishing NPC","secure binding uses a button, not a text region")
    assert(named.npcHit.shown and named.npcHit.parent==named and named.npcHit.anchor[2]==named)
    assert(named.titleHit.anchor[2]==named and named.npcHit.anchor[5]<named.titleHit.anchor[5])
    named.npcHit.scripts.OnClick(named.npcHit,"LeftButton")
    named.scripts.OnClick(named,"LeftButton")
    assert(opened==lastOpened,"neither NPC nor row background may open map")
    ctrl=false
    named.titleHit.scripts.OnClick(named.titleHit,"LeftButton")
    assert(opened==15,"title still opens quest")
    opened=lastOpened
    showFinisher=true;AT.RefreshQuestHUD()
    named=find("No NPC metadata")
    assert(not named.objectives[2].shown,"never attach a name to a different destination")
    showFinisher=false
    clickButton("Completed")
    AT.GetRankQuestNPCMacro=savedMacroBuilder
    print("PASS named finisher uses dedicated click hitbox and quest title still opens map")
end
AT.ObservedQuestTurnIns,GetLocale=originalTurnIns,originalLocale
do
    local function hasTurnInLine(row,value)
        for _,label in ipairs(row.objectives) do
            if label.shown and label.text==value then return true end
        end
        return false
    end
    local qid=15
    local prev=AT.GetReadyQuestTurnInArea
    local own=C_QuestLog.IsOnQuest
    local readyFor=C_QuestLog.ReadyForTurnIn
    local native=C_QuestLog.GetQuestsOnMap
    C_QuestLog.IsOnQuest=function(q) if q==qid then return true end return own(q) end
    C_QuestLog.ReadyForTurnIn=function(q) return q==qid or readyFor(q) end
    C_QuestLog.GetQuestsOnMap=function() return {} end
    local object=false
    AT.GetReadyQuestTurnInArea=function(q)
        if q==qid then return "An Instance Floor",object and "A Quest Chest" or "A Verified Finisher",not object end
    end
    clickButton("In Progress")
    local row=assert(find("No NPC metadata"),"completed entry visible")
    assert(hasTurnInLine(row,"An Instance Floor") and hasTurnInLine(row,"A Verified Finisher") and row.npcHit.shown)
    object=true;AT.RefreshQuestHUD()
    row=assert(find("No NPC metadata"))
    assert(hasTurnInLine(row,"A Quest Chest") and not row.npcHit.shown,"objects don't get NPC targeting")
    AT.GetReadyQuestTurnInArea=prev
    C_QuestLog.IsOnQuest,C_QuestLog.ReadyForTurnIn,C_QuestLog.GetQuestsOnMap=own,readyFor,native
    clickButton("Completed")
    print("PASS completed Rank Quest row shows instance area and named NPC/object without fake coordinates")
end
showFinisher=true
do
    local oldNav=AT.GetQuestNavigationID
    AT.GetQuestNavigationID=function()return 15,"nearby-turn-in" end
    AT.RefreshQuestHUD()
    assert(find("Completed") and find("No NPC metadata"),"automatic turn-in switches to and renders Completed")
    AT.GetQuestNavigationID=function()return 11,"nearby" end
    AT.RefreshQuestHUD()
    assert(find("In Progress") and not find("No NPC metadata"),"exiting automatic turn-in returns to In Progress")
    AT.GetQuestNavigationID=oldNav
end
clickButton("In Progress")
for _,theme in ipairs({"Map","Minimal"}) do
    qrow=find("No NPC metadata");assert(qrow.circle.available and qrow.circle.dot.shown)
    qrow.circle.scripts.OnClick(qrow.circle);drain()
    assert(AT.GetQuestNavigationID()==11)
    qrow=find("No NPC metadata");qrow.circle.scripts.OnClick(qrow.circle);drain()
    assert(AT.GetQuestNavigationID()==15 and AT.IsQuestTurnInNavigation(15))
    clickButton(theme)
end
local questEngineFrame
local originalQuestTicker=C_Timer.NewTicker
C_Timer.NewTicker=function() end
AT.InitQuests()
C_Timer.NewTicker=originalQuestTicker
for i=#objs,1,-1 do if objs[i].scripts.OnEvent then questEngineFrame=objs[i];break end end
questEngineFrame.scripts.OnEvent(questEngineFrame,"QUEST_TURNED_IN",15);drain()
assert(not AT.GetQuestHUDManualFocus() and AT.GetQuestNavigationID()==11,"turn-in event unpins, returns to existing queue")

-- A Blizzard-focused turn-in can forward to the already loaded Quest POI map.
local savedOrder,savedSelected=AT.char.trackingOrder,selected
local savedOnQuest=C_QuestLog.IsOnQuest
local savedPOIMap=C_QuestLog.GetMapForQuestPOIs
AT.char.trackingOrder={}
selected=13;ready[13]=true
C_QuestLog.IsOnQuest=function(q) if q==13 then return true end return savedOnQuest(q) end
C_QuestLog.GetMapForQuestPOIs=function() return 2 end
C_QuestLog.GetNextWaypoint=function(q) if q==13 then return 1,.3,.3 end return prevDest(q) end
C_QuestLog.GetQuestsOnMap=function(m)
    if m==2 then return {{questID=13,x=.45,y=.55,isQuestStart=false,inProgress=false}} end
    return native(m)
end
local nativeQ,source=AT.GetQuestNavigationID()
assert(nativeQ==13 and source=="turn-in" and AT.IsQuestTurnInNavigation(13))
local nativeID,turnMap,turnX,turnY=AT.GetFocusedQuestRoutePoint()
assert(nativeID==13 and turnMap==2 and turnX==.45 and turnY==.55,
    "stale objective hint must not block the turn-in on the POI map")
AT.char.trackingOrder,selected=savedOrder,savedSelected
ready[13]=nil
C_QuestLog.IsOnQuest=savedOnQuest
C_QuestLog.GetMapForQuestPOIs=savedPOIMap
print("PASS stock-focused ready quest resolves exact turn-in on the loaded POI map")
C_QuestLog.GetQuestsOnMap=native;C_QuestLog.GetNextWaypoint=prevDest
print("PASS sticky manual completed tracking both themes, finished native POI, bundled finisher, no guessed location, queue preserved, turn-in clears")
clickButton("Completed")
ready[15]=nil
local baseMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(i)
    if i==1 or i==2 then local z=baseMap(i);z.parentMapID=999;return z end
    if i==999 then return {mapID=999,mapType=1,name="World"} end
    if i==500 then return {mapID=500,mapType=4,name="Deadmines",parentMapID=1} end
    if i==501 then return {mapID=501,mapType=4,name="West Wing",parentMapID=500} end
    if i==510 then return {mapID=510,mapType=4,name="Stockade",parentMapID=1} end
    if i==520 then return {mapID=520,mapType=4,name="Raid Keep",parentMapID=2} end
    if i==530 then return {mapID=530,mapType=4,name="Empty Dungeon",parentMapID=1} end
    return baseMap(i)
end
C_Map.GetMapChildrenInfo=function(root,t,deep)
    assert(root==999 and t==4 and deep)
    local children={}
    for _,i in ipairs({500,501,510,520,530}) do children[#children+1]=C_Map.GetMapInfo(i) end
    return children
end
Enum.QuestTag.Raid=62;Enum.QuestTag.Dungeon=81
C_QuestLog.GetQuestTagInfo=function(q)
    if q==306 then return {tagID=62} end
    if q==301 or q==302 or q==307 then return {tagID=81} end
end
entries[#entries+1]={isHeader=true,title="Deadmines"}
entries[#entries+1]={questID=301,title="Quest categorized under dungeon"}
dest[301]=1 -- turn-in or destination out of the instance
entries[#entries+1]={isHeader=true,title="Travel"}
entries[#entries+1]={questID=302,title="Quest inside dungeon subfloor"}
dest[302]=501;ready[302]=true
entries[#entries+1]={questID=303,title="Quest in the Stockade"}
dest[303]=510
entries[#entries+1]={questID=305,title="Outdoor elite group",suggestedGroup=5}
dest[305]=1
entries[#entries+1]={questID=306,title="Raid quest"}
dest[306]=520
entries[#entries+1]={questID=307,title="Dungeon with no known name"}
dest[307]=1
AT.RefreshQuestHUD()
local model=AT.BuildQuestHUDModel(1,"Stranglethorn Vale")
assert(model.dungeons.Deadmines.rows[301] and model.dungeons.Deadmines.rows[302])
assert(model.dungeons.Stockade.rows[303] and not model.dungeons["Raid Keep"] and not model.dungeons["Empty Dungeon"])
assert(not model.dungeons.Deadmines.rows[305] and not model.dungeons.Deadmines.rows[307])
local prevNav=AT.GetQuestNavigationID();local priorOpening=opened
for _,style in ipairs({"Map","Minimal"}) do
    assert(find(style))
    local zoneButton=find("Zones")
    assert(not find("Dungeons"),"only one filter control")
    local oldWidth,oldFont=hud:GetWidth(),AT.db.questHUDFontOffset
    hud:SetWidth(358);AT.db.questHUDFontOffset=5;AT.RefreshQuestHUD()
    local abandonButton=plus.anchor[2];local shareButton=abandonButton.anchor[2];local guideButton=shareButton.anchor[2]
    assert(plus.anchor[1]=="RIGHT" and plus.anchor[3]=="LEFT" and plus.anchor[4]<0 and plus.anchor[5]==0)
    assert(guideButton.anchor[2]==zoneButton and guideButton.anchor[3]=="LEFT")
    local openedGuide=false;AT.ToggleLevelGuide=function() openedGuide=true end
    guideButton.scripts.OnClick(guideButton);assert(openedGuide);AT.ToggleLevelGuide=nil
    local openedAbandon=false;AT.ToggleGrayQuestAbandon=function() openedAbandon=true end
    abandonButton.scripts.OnClick(abandonButton);assert(openedAbandon);AT.ToggleGrayQuestAbandon=nil
    assert(minus.anchor[1]=="RIGHT" and minus.anchor[2]==plus and minus.anchor[3]=="LEFT" and minus.anchor[4]<0 and minus.anchor[5]==0)
    assert(zoneButton.anchor[5]==-35)
    for _,b in ipairs({minus,plus,zoneButton,guideButton,shareButton,abandonButton}) do
        assert(b:GetFrameLevel()>2 and b.label:GetUnboundedStringWidth()<b:GetWidth())
    end
    assert(358-13-zoneButton.w-5-guideButton.w-4-shareButton.w-4-abandonButton.w-4-plus.w-4-minus.w>70,"count area stays clear")
    minus.scripts.OnClick(minus);assert(AT.db.questHUDFontOffset==4)
    plus.scripts.OnClick(plus);assert(AT.db.questHUDFontOffset==5)
    hud:SetWidth(oldWidth);AT.db.questHUDFontOffset=oldFont;AT.RefreshQuestHUD()
    clickButton("Zones")
    local menu=find("Deadmines");assert(menu and menu.kind=="Button" and find("Stockade"))
    local first,second,third=find("Current Zone"),find("All Zones"),find("All Dungeons")
    assert(first.parent==second.parent and second.parent==third.parent)
    assert(third.questCount.text=="3" and menu.questCount.text=="2" and find("Stockade").questCount.text=="1")
    assert(second.questCount.text==tostring(model.total))
    local currentCount=0
    for _,entry in pairs(model.currentOutdoor.rows) do if not entry.row.partyOnly then currentCount=currentCount+1 end end
    assert(first.questCount.text==tostring(currentCount))
    local dusk=find("Duskwood")
    if dusk then
        local count=0
        for _,entry in pairs(model.zones[2].rows) do if not entry.row.partyOnly then count=count+1 end end
        assert(dusk.questCount.text==tostring(count))
    end
    assert(menu.questCount.anchor[1]=="RIGHT" and menu.questCount.anchor[2]==menu
        and menu.label:GetWidth()+menu.questCount:GetWidth()<menu:GetWidth())
    assert(first.anchor[5]>second.anchor[5] and second.anchor[5]>third.anchor[5])
    assert(find("ZONES") and find("DUNGEONS") and menu.parent.parent.parent==first.parent)
    assert(not find("Empty Dungeon") and not find("Raid Keep") and not find("West Wing"))
    menu.scripts.OnClick(menu)
    assert(find("Quest categorized under dungeon") and not find("Quest inside dungeon subfloor") and not find("Outdoor elite group"))
    clickButton("In Progress")
    assert(find("Quest inside dungeon subfloor") and not find("Quest categorized under dungeon"))
    clickButton("Zones")
    assert(not find("All zones"))
    clickButton("All Dungeons")
    assert(find("All Dungeons") and not menu.parent.parent.parent.shown and find("Quest inside dungeon subfloor"))
    local branch=assert(find("-  Deadmines"));assert(branch.total.text=="1")
    branch.scripts.OnClick(branch)
    assert(find("+  Deadmines") and not find("Quest inside dungeon subfloor"))
    branch.scripts.OnClick(branch)
    assert(find("-  Deadmines") and find("Quest inside dungeon subfloor"))
    assert(not find("Quest categorized under dungeon") and not find("Outdoor elite group"))
    clickButton("Completed")
    assert(find("Quest categorized under dungeon") and find("Quest in the Stockade") and not find("Outdoor elite group"))
    local stockReady=ready[303]
    ready[303]=true;AT.RefreshQuestHUD()
    clickButton("Zones");clickButton("Stockade")
    assert(find("Completed") and find("Quest in the Stockade") and not find("Quest inside dungeon subfloor"))
    clickButton("Completed");AT.RefreshQuestHUD()
    assert(find("In Progress") and not find("Quest in the Stockade"),"manual status remains even on refresh")
    clickButton("Zones");clickButton("Deadmines")
    assert(find("In Progress") and find("Quest categorized under dungeon"),"mixed dungeon stays in progress")
    ready[303]=stockReady;AT.RefreshQuestHUD()
    AT.BrowseQuestHUD(nil)
    assert(find("Outdoor elite group"))
    clickButton(style)
end
assert(AT.GetQuestNavigationID()==prevNav and opened==priorOpening,"filter only changes displayed rows")
print("PASS both dungeon dropdowns: header and nested floor grouping, exact raid/group exclusions, held instances only, automatic status and All Dungeons")
do
    local oldBags,oldObjectives=C_Container,C_QuestLog.GetQuestObjectives
    local bagItems={[1]=51001,[2]=51002,[3]=51003,[4]=51004}
    C_Container={
        GetContainerNumSlots=function(b) return b==0 and 4 or 0 end,
        GetContainerItemID=function(_,s) return bagItems[s] end,
        GetContainerItemQuestInfo=function(_,s)
            if s==1 then return {questID=301,isQuestItem=true,isActive=true} end
            if s==4 then return {questID=305,isQuestItem=true,isActive=false} end
        end,
    }
    C_QuestLog.GetQuestObjectives=function(q)
        if q==303 then return {{type="item",itemID=51002,text="Collection item: 1/2",numRequired=2}} end
        if q==302 then return {{type="item",itemID=51003,text="Turn-in item: 1/1",numRequired=1}} end
        return oldObjectives(q)
    end
    AT.BrowseQuestHUD(nil)
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD()
    clickButton("Zones")
    local itemRow=assert(find("Quest Items"))
    assert(itemRow.questCount.text=="3" and itemRow.anchor[5]<find("Stockade").anchor[5],"quest item scope below dungeons with unique count")
    clickButton("Quest Items")
    if not find("Quest categorized under dungeon") then clickButton("Completed") end
    assert(find("Quest Items") and find("Quest categorized under dungeon") and find("Quest in the Stockade"))
    assert(not find("Outdoor elite group") and not find("Quest inside dungeon subfloor"),"inactive starter and status are excluded")
    clickButton("In Progress")
    assert(find("Quest inside dungeon subfloor") and not find("Quest in the Stockade"))
    clickButton("Completed")
    bagItems[2]=nil
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD()
    assert(find("Quest categorized under dungeon") and not find("Quest in the Stockade"),"removing last held stack refreshes the actual display")
    bagItems[2]=51002
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD()
    assert(find("Quest in the Stockade"),"a newly acquired collection item restores its quest")
    C_Container,C_QuestLog.GetQuestObjectives=oldBags,oldObjectives
    startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.BrowseQuestHUD(nil)
    print("PASS Quest Items scope: footer order, active bag linkage, held collection objectives, completed view, ignores unaccepted starts, refreshes on bag changes")
end
local savedPOI=C_QuestLog.GetQuestsOnMap
entries[#entries+1]={questID=309,title="Dungeon POI without waypoint"}
C_QuestLog.GetQuestsOnMap=function(query)
    if query==500 then return {{questID=309,x=.4,y=.45}} end
    return savedPOI(query)
end
map=500; IsInInstance=function() return true,"party" end
assert(AT.BuildQuestHUDModel(1,"Stranglethorn Vale").dungeons.Deadmines.rows[309])
IsInInstance=function() return true,"raid" end
assert(not AT.BuildQuestHUDModel(1,"Stranglethorn Vale").dungeons.Deadmines.rows[309])
print("PASS current instance quest POI classification does not treat raid position as dungeon")

do
    local baselineMap,baselineInstance,baselineInfo=map,IsInInstance,GetInstanceInfo
    local function checkDungeon()
        assert(find("Deadmines") and find("Quest categorized under dungeon") and find("Dungeon POI without waypoint"))
        assert(not find("Quest in the Stockade") and not find("Outdoor elite group"))
    end
    for _,style in ipairs({"Map","Minimal"}) do
        IsInInstance=function() return true,"party" end
        map=500
        AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
        checkDungeon()
        clickButton("In Progress")
        assert(find("Quest inside dungeon subfloor") and not find("Quest categorized under dungeon"))
        clickButton("Completed")
        map=501;AT.RefreshQuestHUD();checkDungeon()
        openZones()
        clickButton("All Zones")
        assert(find("All Zones") and find("Outdoor elite group") and find("Quest in the Stockade"))
        local zoneBranch=assert(find("-  Stranglethorn Vale"))
        zoneBranch.scripts.OnClick(zoneBranch)
        assert(find("+  Stranglethorn Vale") and not find("Outdoor elite group"))
        assert(find("Quest categorized under dungeon") and find("Quest in the Stockade"),
            "collapsing pickup zone must not hide dungeon rows")
        zoneBranch.scripts.OnClick(zoneBranch)
        assert(find("-  Stranglethorn Vale") and find("Outdoor elite group"))
        local savedNavigation=AT.GetQuestNavigationID
        AT.GetQuestNavigationID=function() return 301 end
        AT.RefreshQuestHUD()
        local deadmines=assert(find("-  Deadmines"))
        deadmines.scripts.OnClick(deadmines)
        assert(not find("Quest categorized under dungeon") and find("Quest in the Stockade"),
            "a dungeon row only belongs under its own branch")
        deadmines.scripts.OnClick(deadmines)
        assert(find("Quest categorized under dungeon"))
        AT.GetQuestNavigationID=savedNavigation
        clickButton("In Progress")
        assert(find("Quest inside dungeon subfloor") and find("-  Deadmines"),"completed dungeon quest keeps its branch")
        clickButton("Completed")
        IsInInstance=function() return false,"none" end
        map=1;AT.RefreshQuestHUD()
        assert(find("All Zones"))
        openZones()
        clickButton("Current Zone")
        assert(find("Stranglethorn Vale") and find("Outdoor elite group"))
        clickButton(style)
    end
    map=1
    IsInInstance=function() return true,"party" end
    GetInstanceInfo=function() return "Deadmines" end
    AT.RefreshQuestHUD()
    assert(find("Quest categorized under dungeon") and not find("Outdoor elite group"),"exact instance name works before floor API")
    GetInstanceInfo=function() return "No matching dungeon" end
    AT.RefreshQuestHUD()
    assert(find("No quests in progress for this dungeon.") and not find("Outdoor elite group"),"never fall through to outdoor quests")
    map,IsInInstance,GetInstanceInfo=baselineMap,baselineInstance,baselineInfo
    AT.RefreshQuestHUD()
    print("PASS Current Zone tracks exact instanced dungeon and nested floors in both themes, keeps status and All Zones independent, and never leaks outdoor quests")
end


-- Reproduce fresh account: no loaded Questie, current map/quest log arrives
-- after first render, native headers hide two held quests from visible rows.
Questie=nil;QuestieLoader=nil;AT.char.zoneQuestOrigins={}
IsInInstance=function() return false,"none" end
AT.db.questHUDTheme=1;AT.db.questHUDEnabled=false;AT.RefreshQuestHUD()
local sections={
    {name="Elwynn Forest",key=100,collapsed=true,quests={{questID=5010,title="Forest hidden quest"}}},
    {name="Hillsbrad Foothills",key=200,collapsed=true,quests={{questID=5030,title="Hillsbrad hidden quest"}}},
    {name="Trade Skills",key=300,collapsed=false,quests={{questID=5020,title="Unknown held quest"}}}
}
local nativeReady=false
local function getVisible()
    local rows={}
    if not nativeReady then return rows end
    for _,sect in ipairs(sections) do
        rows[#rows+1]={title=sect.name,isHeader=true,headerSortKey=sect.key,isCollapsed=sect.collapsed,questLogIndex=#rows+1,sect=sect}
        if not sect.collapsed then for _,q in ipairs(sect.quests) do rows[#rows+1]=q end end
    end
    return rows
end
C_QuestLog.GetNumQuestLogEntries=function() return #getVisible(),nativeReady and 3 or 0 end
C_QuestLog.GetInfo=function(n) return getVisible()[n] end
C_QuestLog.IsOnQuest=function(q) return nativeReady and (q==5010 or q==5020 or q==5030) end
C_QuestLog.GetNextWaypoint=function() end
C_QuestLog.GetQuestsOnMap=function()return {} end
ready[5030]=true
local mapInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function(i)
    if i==611 then return {mapID=i,mapType=3,name="Elwynn Forest",parentMapID=999} end
    if i==612 then return {mapID=i,mapType=3,name="Hillsbrad Foothills",parentMapID=999} end
    return mapInfo(i)
end
C_Map.GetMapChildrenInfo=function(root,kind)
    if kind==3 and root==999 then return {C_Map.GetMapInfo(611),C_Map.GetMapInfo(612)} end
    return {}
end
local expands,collapses=0,0
QuestMapFrame={ignoreQuestLogUpdate=false}
function ExpandQuestHeader(i)
    assert(not inCombat and QuestMapFrame.ignoreQuestLogUpdate)
    local sect=getVisible()[i].sect;assert(sect.collapsed)
    sect.collapsed=false;expands=expands+1
    watch.scripts.OnEvent(watch,"QUEST_LOG_UPDATE")
end
function CollapseQuestHeader(i)
    assert(not inCombat and QuestMapFrame.ignoreQuestLogUpdate)
    local sect=getVisible()[i].sect;assert(not sect.collapsed)
    sect.collapsed=true;collapses=collapses+1
    watch.scripts.OnEvent(watch,"QUEST_LOG_UPDATE")
end
map=nil
AT.db.questHUDEnabled=true;AT.RefreshQuestHUD()
clickButton("Zones")
assert(not find("Elwynn Forest") and not find("Forest hidden quest"))
nativeReady=true;map=1;inCombat=true
AT.RefreshQuestHUD()
assert(expands==0 and collapses==0,"defer protected native collapse changes in combat")
inCombat=false
watch.scripts.OnEvent(watch,"PLAYER_REGEN_ENABLED");drain()
assert(expands==2 and collapses==2 and not QuestMapFrame.ignoreQuestLogUpdate)
assert(sections[1].collapsed and sections[2].collapsed and not sections[3].collapsed)
local loaded=AT.BuildQuestHUDModel(1,"Stranglethorn Vale")
assert(loaded.zones[611].rows[5010] and loaded.zones[612].rows[5030] and loaded.zones["at-other"].rows[5020])
assert(expands==2,"opening/refreshing the Zones picker must reuse complete read and not create a refresh loop")
for _,theme in ipairs({"Map","Minimal"}) do
    assert(find(theme))
    clickButton("Zones")
    local other=find("Other quests");assert(other and other.kind=="Button");other.scripts.OnClick(other)
    assert(find("Unknown held quest"))
    clickButton("Zones")
    local h=find("Hillsbrad Foothills");assert(h and h.kind=="Button");h.scripts.OnClick(h)
    assert(find("Completed") and find("Hillsbrad hidden quest"),"completed-only named zone auto switches")
    clickButton("Completed");AT.RefreshQuestHUD()
    assert(find("In Progress") and not find("Hillsbrad hidden quest"),"manual status stays through refresh")
    clickButton(theme)
end
assert(expands==2 and collapses==2 and sections[1].collapsed and sections[2].collapsed)
print("PASS first-load held quests: no Questie or saved origin; collapsed native preserved, combat deferred, delayed map/fresh Zones, both themes and statuses, no mutation loop")

do
    local expected={
        [3065]={"Hall of Thanes",{96393,96394,96395,96403,98423}},
        [2999]={"Ruins of Lordaeron",{92401,92415,92421,92422,95189,95195,95204,95216,95250,97288}},
        [2998]={"Excavation Site: Wetlands",{95646,95647,95682,95697,95772,95795,95809,98815,98823,98824}},
        [2959]={"City of Dalaran",{92456,92457,92458,92489,96984,96986,96987,96988}},
        [2970]={"The Drowned City",{95775,95776,95787,95788,95789,95791,95798,95799,96078,96774,97130}},
        [3039]={"Krol'dok Stronghold",{94968,94972,94974,94975,94981,94982,94983,94984,94998,96771}},
        [2994]={"Alcaz Prison",{95262,95263,95309,95454,95483,96332,96334,96335,96337,96376,96377,96381,96772}},
        [2974]={"Blackmaw Hold",{92065,92066,92067,92069,92070,92343,92344,96246,97173,97198,97327,99187}},
        [3001]={"Shaper's Terrace",{95790,95924,95925,95926,95928,97049}},
    }
    local getInfo,getCount,getOnQuest=C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries,C_QuestLog.IsOnQuest
    local getInstance,inInstance,savedMap=GetInstanceInfo,IsInInstance,map
    local rows={{isHeader=true,title="Stranglethorn Vale"}}
    local count=0
    for _,ex in pairs(expected) do
        for _,qid in ipairs(ex[2]) do
            count=count+1
            rows[#rows+1]={questID=qid,title="Audit quest "..qid}
        end
    end
    rows[#rows+1]={questID=95770,title="Locating the Lost City"}
    rows[#rows+1]={questID=95773,title="Enemies in the Water"}
    C_QuestLog.GetInfo=function(i) return rows[i] end
    C_QuestLog.GetNumQuestLogEntries=function() return #rows,#rows-1 end
    C_QuestLog.IsOnQuest=function() return true end
    map=1;IsInInstance=function() return false,"none" end
    for _,item in ipairs(rows) do
        if item.questID==95789 then item.title="Shady Saltseers" end
    end
    local outdoor=AT.BuildQuestHUDModel(1,"Stranglethorn Vale")
    assert(count==85 and not outdoor.currentDungeon)
    assert(outdoor.dungeons["The Drowned City"].rows[95789])
    assert(not (outdoor.zones["at-other"] and outdoor.zones["at-other"].rows[95789]))
    for instance,ex in pairs(expected) do
        local name,ids=ex[1],ex[2]
        local bucket=assert(outdoor.dungeons[name],name)
        for _,qid in ipairs(ids) do assert(bucket.rows[qid] and bucket.rows[qid].row.id==qid) end
        local members=0;for _ in pairs(bucket.rows) do members=members+1 end
        assert(members==#ids)
        IsInInstance=function() return true,"party" end
        GetInstanceInfo=function() return "Localized client label","party",1,nil,5,nil,false,instance end
        local inside=AT.BuildQuestHUDModel(1,"Stranglethorn Vale")
        local here=assert(inside.currentDungeon)
        assert(here.name==name and here.rows[ids[1]] and not here.rows[95770] and not here.rows[95773])
    end
    assert(AT.ForeverDungeonName(nil,"Drowned City")=="The Drowned City")
    assert(AT.ForeverDungeonName(nil,"The Shaper's Terrace")=="Shaper's Terrace")
    IsInInstance=function() return true,"raid" end
    assert(not AT.BuildQuestHUDModel(1,"Stranglethorn Vale").currentDungeon)
    IsInInstance=function() return false,"none" end
    ready[95775]=true
    AT.RefreshQuestHUD()
    local search
    for _,o in ipairs(objs) do if o.kind=="EditBox" then search=o;break end end
    search:SetText("DROWNED city")
    assert(find("Audit quest 95775") and find("Audit quest 95776") and not find("Audit quest 96393"))
    local branch=assert(find("-  The Drowned City"));assert(branch.total.text=="11")
    assert(find("Shady Saltseers") and not find("-  Other quests"))
    branch.scripts.OnClick(branch)
    assert(find("+  The Drowned City") and not find("Audit quest 95775"))
    branch.scripts.OnClick(branch)
    assert(find("Audit quest 95775"))
    assert(not find("Locating the Lost City"),"outdoor breadcrumb must not inherit the dungeon name")
    search:SetText("drowned 95775")
    assert(find("Audit quest 95775") and not find("Audit quest 95776"),"multi-keyword query and completed quest")
    search.scripts.OnEscapePressed(search)
    ready[95775]=nil
    C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries,C_QuestLog.IsOnQuest=getInfo,getCount,getOnQuest
    GetInstanceInfo,IsInInstance,map=getInstance,inInstance,savedMap
    AT.RefreshQuestHUD()
    print("PASS 85 verified dungeon memberships across all nine Forever launch dungeons, exact instance ID scope, outdoor exclusion, log-wide active/completed search")
end

-- Forever native party tooltip data is grouped by public GUID, not names
-- or guessed localized strings; actual required/fulfilled numbers drive status.
local partyOn,memberCount=true,3
local namesByUnit={party1="Kara-A",party2="Mira-B",party3="Kara-C"}
local current={[1]=4,[3]=0}
local offline={}
local now=100
local liveReport=true
function IsInGroup() return partyOn end
function IsInRaid() return false end
function GetNumSubgroupMembers() return memberCount end
function UnitGUID(u) return (namesByUnit[u] or u=="player") and "unit:"..u end
function GetUnitName(u) return namesByUnit[u] end
function UnitIsConnected(u) return not offline[u] end
function UnitIsVisible(u) return u=="party2" end
function GetTime() return now end
C_QuestLog.IsUnitOnQuest=function(u,q) return q==5010 and u~="party2" end
Enum.TooltipDataLineType={QuestTitle=10,QuestPlayer=11,QuestObjective=12}
C_TooltipInfo={GetQuestPartyProgress=function(q,omit,ignore)
    assert(omit==false and ignore==false)
    if not liveReport or q~=5010 then return end
    local lines={{type=10,id=q},{type=11,guid="unit:player"},{type=12,leftText="My credit 3/999"},
        {type=11,guid="unit:party1"},{type=12,leftText="Wolves slain:",rightText="|cffaaaaaa"..current[1].."/7|r"},
        {type=11,leftText="|cffffffffKara-C|r"},{type=12,leftText="Pelts collected ("..current[3].."/7)"},
    }
    if current[3]<7 then lines[#lines+1]={type=12,leftText="Unrelated date 1/2/77"} end
    lines[#lines+1]={type=11,guid="outsider"}
    lines[#lines+1]={type=12,leftText="Other",numFulfilled=0,numRequired=99}
    return {lines=lines}
end}
assert(loadfile("NQT/PartyProgress.lua"))("NQT",AT)
local originalFrame=CreateFrame
local tooltip
CreateFrame=function(kind,name,parent,template)
    local f=originalFrame(kind,name,parent,template)
    if kind=="GameTooltip" then
        tooltip=f;f.lines={}
        function f:SetOwner(o) self.owner=o end
        function f:ClearLines() self.lines={} end
        function f:AddLine(t) self.lines[#self.lines+1]=t end
        function f:SetQuestPartyProgress(q,omit,ignore)
            assert(q==5010 and omit==false and ignore==false)
            if not liveReport then return false end
            self:AddLine("Kara-A stock " .. current[1] .. "/7")
            self:AddLine("Kara-C stock " .. current[3] .. "/7")
            return true
        end
    end
    return f
end
local tooltipTick
C_Timer.NewTicker=function(period,fn)
    if period==1.4 then return {Cancel=function() end} end
    assert(period==.55);tooltipTick=fn;return {Cancel=function() tooltipTick=nil end}
end
local stillHeld=true
local oldIsOn=C_QuestLog.IsOnQuest
C_QuestLog.IsOnQuest=function(q)
    if q==5010 then return stillHeld end
    return oldIsOn(q)
end
AT.db.questHUDTheme=1;AT.db.questPartyProgress=nil -- default-on semantics
ready[5010]=true
AT.BrowseQuestHUD(611)
AT.RefreshQuestHUD()
local function hasLine(part)
    for _,line in ipairs(tooltip.lines) do if line:find(part,1,true) then return true end end
    return false
end
do
    local objectiveAPI=C_QuestLog.GetQuestObjectives
    local tracker,loader,lib=Questie,QuestieLoader,LibQuestieDB
    Questie,QuestieLoader,LibQuestieDB=nil,nil,nil
    local dropPack=assert(AT.ObservedQuestDrops)
    local original=dropPack.items[990099]
    dropPack.items[990099]={{88,3,7,3,2,1}}
    C_QuestLog.GetQuestObjectives=function(q)
        if q==5010 then return {{type="item",itemID=990099,text="Cloud item: 0/3"}} end
        return objectiveAPI(q)
    end
    AT.RefreshQuestHUD()
    local row=assert(find("Forest hidden quest"))
    row.scripts.OnEnter(row)
    assert(not hasLine("Everloot") and not hasLine("CC BY") and not hasLine("opened loot windows"))
    row.scripts.OnLeave(row)
    local oldSetting=AT.db.rankQuestDropRates
    AT.db.rankQuestDropRates=false
    row.scripts.OnEnter(row)
    assert(not hasLine("opened loot windows"),"disabled option hides sample evidence")
    row.scripts.OnLeave(row)
    AT.db.rankQuestDropRates=oldSetting
    C_QuestLog.GetQuestObjectives=objectiveAPI
    Questie,QuestieLoader,LibQuestieDB=tracker,loader,lib
    dropPack.items[990099]=original
    AT.RefreshQuestHUD()
    print("PASS quest tooltip omits research credits and sample counts")
end
for _,theme in ipairs({"Map","Minimal"}) do
    local row=find("Forest hidden quest")
    assert(row and row.detail.text=="Ready to turn in")
    row.scripts.OnEnter(row)
    assert(tooltip.shown and hasLine("4/7") and hasLine("0/7") and hasLine("Mira-B: Not on this quest") and not hasLine("99"))
    current[1]=6;now=now+1;tooltipTick()
    assert(hasLine("6/7") and not hasLine("4/7"),"hover refresh while pointer remains")
    row.scripts.OnLeave(row)
    assert(not tooltip.shown and not tooltipTick)
    current[1]=4;now=now+1
    clickButton("In Progress")
    assert(find("Forest hidden quest"),"personally held objective-complete remains accessible from Completed")
    clickButton("Completed")
    clickButton(theme)
end
AT.db.questPartyProgress=false;if AT.RefreshQuestPartySync then AT.RefreshQuestPartySync() end;AT.RefreshQuestHUD()
assert(find("Forest hidden quest") and find("Completed"),"when party tracking is off, the held ready quest appears in the automatic Completed view")
AT.db.questPartyProgress=true;if AT.RefreshQuestPartySync then AT.RefreshQuestPartySync() end;now=now+1;AT.RefreshQuestHUD()
assert(find("Forest hidden quest"))
sections[1].quests={}
stillHeld=false
watch.scripts.OnEvent(watch,"QUEST_TURNED_IN",5010);drain()
local remote=find("Forest hidden quest")
assert(remote and remote.partyOnly and not remote.circle.available and remote.detail.text:find("Turned in by you",1,true))
do
    local forest=sections[1]
    local oldQuests,oldCollapsed,oldCount=forest.quests,forest.collapsed,C_QuestLog.GetNumQuestLogEntries
    forest.quests={
        {questID=88001,title="Forest own quest 1"}, {questID=88002,title="Forest own quest 2"},
        {questID=88003,title="Forest own quest 3"}, {questID=88004,title="Forest own quest 4"},
    }
    forest.collapsed=false
    C_QuestLog.GetNumQuestLogEntries=function() return #getVisible(),20 end
    AT.RefreshQuestHUD()
    assert(find("Forest hidden quest").partyOnly,"the retained teammate quest stays visible")
    for n=1,4 do assert(find("Forest own quest "..n)) end
    assert(find("4/20 Quests") and not find("5/20 Quests"),"count only player quests even with a visible party-only row")
    forest.quests,forest.collapsed,C_QuestLog.GetNumQuestLogEntries=oldQuests,oldCollapsed,oldCount
    AT.RefreshQuestHUD()
    remote=assert(find("Forest hidden quest"))
    print("PASS Rank Quest 4/20 with four own quests and one extra retained teammate quest visible")
end
local unchangedNav,lastOpen=AT.GetQuestNavigationID(),opened
ctrl=false;remote.titleHit.scripts.OnClick(remote.titleHit,"LeftButton")
assert(AT.GetQuestNavigationID()==unchangedNav and opened==lastOpen)
remote.scripts.OnEnter(remote)
assert(hasLine("4/7") and hasLine("3 remaining") and hasLine("0/7"))
remote.scripts.OnLeave(remote)
liveReport=false;now=now+1;AT.RefreshQuestHUD()
remote=find("Forest hidden quest")
assert(remote); local foundLast;for _,label in ipairs(remote.objectives) do if label.shown and label.text and label.text:find("Kara-A  4/7 (last reported)",1,true) then foundLast=true end end;assert(foundLast)
remote.scripts.OnEnter(remote)
assert(hasLine("Current progress unavailable; last reported:") and hasLine("4/7"))
remote.scripts.OnLeave(remote)
now=now+46;AT.RefreshQuestHUD()
assert(not find("Forest hidden quest"),"expire data if native never returns after turn-in")
print("PASS default-on native party hover, zero vs unavailable/not on quest, exact GUID data/live refresh, local ready+after turn-in retention with limits and no GPS")

do
    local qid=5010
    local oldLocale=GetLocale
    GetLocale=function() return "enUS" end
    local old=AT.ObservedQuestTurnIns
    local oldOn=stillHeld
    stillHeld=true
    local m0,x0,y0=AT.GetReadyQuestTurnInPoint(qid)
    local targetMap=m0 or 611
    local x,y=x0 or .559,y0 or .637
    AT.ObservedQuestTurnIns={[qid]={{targetMap,x,y,1,737,0,"Kebok"}}}
    local m,px,py,npc,isNPC=AT.GetReadyQuestTurnInPoint(qid)
    assert(m==targetMap and px==x and py==y and npc=="Kebok" and isNPC)
    local actions={}
    assert(loadfile("NQT/QuestItems.lua"))("NQT",actions)
    local macro=assert(actions.GetRankQuestNPCMacro(npc))
    assert(macro:find("/targetexact Kebok",1,true) and macro:find("!3",1,true) and macro:find("/ping",1,true))
    GetLocale=function() return "koKR" end
    local localeMap,_,_,wrongName,shouldBind=AT.GetReadyQuestTurnInPoint(qid)
    assert(localeMap==targetMap and wrongName==nil and not shouldBind)
    local oldGUID,oldName=UnitGUID,UnitName
    UnitGUID=function(u) if u=="target" then return "Creature-0-0-1-5-737-ABC" end return oldGUID(u) end
    UnitName=function(u) if u=="target" then return "Localized finisher" end end
    local _,_,_,name,liveBinding=AT.GetReadyQuestTurnInPoint(qid)
    assert(name=="Localized finisher" and liveBinding)
    UnitGUID,UnitName=oldGUID,oldName
    GetLocale=function() return "enUS" end
    AT.ObservedQuestTurnIns[qid][2]={targetMap,x,y,1,738,0,"Another NPC"}
    local _,_,_,ambiguous=AT.GetReadyQuestTurnInPoint(qid)
    assert(not ambiguous,"never bind an ambiguous NPC")
    AT.ObservedQuestTurnIns[qid]={{targetMap,x,y,2,737,0,""}}
    local om,_,_,objectName,objectNPC=AT.GetReadyQuestTurnInPoint(qid)
    assert(om==targetMap and not objectName and not objectNPC)
    AT.ObservedQuestTurnIns,stillHeld,GetLocale=old,oldOn,oldLocale
    do
        local facts={}
        assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",facts)
        local oldReferences=AT.ForeverQuestNPCReferences
        AT.ForeverQuestNPCReferences=facts.ForeverQuestNPCReferences
        local oldATTRefs=AT.ForeverATTQuestNPCReferences
        AT.ForeverATTQuestNPCReferences=facts.ForeverATTQuestNPCReferences
        local oldReady,oldOnQuest=C_QuestLog.ReadyForTurnIn,C_QuestLog.IsOnQuest
        local oldFaction,oldLocale=UnitFactionGroup,GetLocale
        local active,complete=true,true
        C_QuestLog.ReadyForTurnIn=function(q) if q==202 or q==140 or q==152 then return complete end return oldReady(q) end
        C_QuestLog.IsOnQuest=function(q) if q==202 or q==140 or q==152 then return active end return oldOnQuest(q) end
        UnitFactionGroup=function() return "Alliance" end
        GetLocale=function() return "enUS" end
        local m,x,y,name,clickable,reference=AT.GetReadyQuestTurnInPoint(202)
        assert(m==1434 and x==.3802 and y==.0308 and name=="Lieutenant Doren" and clickable and reference)
        local m2,_,_,chest,clickable2,reference2=AT.GetReadyQuestTurnInPoint(140)
        assert(m2==1436 and chest=="Locked Chest" and not clickable2 and reference2)
        local m3,_,_,grayson,npc3,reference3=AT.GetReadyQuestTurnInPoint(152)
        assert(m3==1436 and grayson=="Captain Grayson" and npc3 and reference3)
        local oldNav=AT.IsQuestTurnInNavigation
        AT.IsQuestTurnInNavigation=function(q) return q==202 end
        assert(not AT.GetQuestTurnInPoint(202),"no GPS to an approximate reference")
        AT.IsQuestTurnInNavigation=oldNav
        UnitFactionGroup=function() return "Horde" end
        assert(not AT.GetReadyQuestTurnInPoint(202),"never expose another faction's reference")
        UnitFactionGroup=function() return "Alliance" end
        active=false;assert(not AT.GetReadyQuestTurnInPoint(202))
        active=true;complete=false;assert(not AT.GetReadyQuestTurnInPoint(202))
        C_QuestLog.ReadyForTurnIn,C_QuestLog.IsOnQuest=oldReady,oldOnQuest
        UnitFactionGroup,GetLocale=oldFaction,oldLocale
        AT.ForeverQuestNPCReferences=oldReferences
        AT.ForeverATTQuestNPCReferences=oldATTRefs
    end
    print("PASS Questie-free observed turn-in coordinates and exact clickable NPC, rejects ambiguity and objects")
end

local function resetPartyQuest()
    current[1],current[3]=4,0;liveReport=true
    stillHeld=true;partyOn=true;memberCount=3;offline={}
    sections[1].quests={{questID=5010,title="Forest hidden quest"}}
    watch.scripts.OnEvent(watch,"QUEST_ACCEPTED",5010);drain()
    assert(find("Forest hidden quest"))
    stillHeld=false;sections[1].quests={}
    watch.scripts.OnEvent(watch,"QUEST_TURNED_IN",5010);drain()
    assert(find("Forest hidden quest").partyOnly)
    now=now+1
end
resetPartyQuest()
current[1]=7;AT.RefreshQuestHUD();assert(find("Forest hidden quest"),"other party member still needs credit")
current[3]=7;now=now+1;AT.RefreshQuestHUD();assert(not find("Forest hidden quest"),"all reported members finished")
resetPartyQuest()
offline.party1=true;memberCount=2;AT.RefreshQuestHUD()
assert(not find("Forest hidden quest"),"offline member and a departed member cannot retain a row")
resetPartyQuest()
partyOn=false;AT.RefreshQuestHUD()
assert(not find("Forest hidden quest"),"leaving party clears the transient row")
print("PASS retained party item clears after last member completes, roster leave/offline and entire party exit")
do
    resetPartyQuest()
    local origCreate,origChat=CreateFrame,C_ChatInfo
    local sync
    CreateFrame=function(...) sync=origCreate(...);return sync end
    C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function() return 0 end}
    AT.InitQuestPartySync()
    CreateFrame=origCreate
    local function remoteState(msg,sender)
        sync.scripts.OnEvent(sync,"CHAT_MSG_ADDON","NQTQuestState1",msg,"PARTY",sender)
        drain()
    end
    remoteState("P:5010:01:1/6/7,","Kara-A")
    local counted=assert(find("Forest hidden quest"))
    counted.scripts.OnEnter(counted)
    assert(hasLine("6/7") and hasLine("1 remaining") and not hasLine("4/7"))
    counted.scripts.OnLeave(counted)
    remoteState("D:5010","Kara-A")
    assert(find("Forest hidden quest").partyOnly,"one other member still needs the quest")
    local shown=assert(find("Forest hidden quest"))
    shown.scripts.OnEnter(shown)
    assert(hasLine("Kara-A: Objectives complete") and not hasLine("4/7"))
    shown.scripts.OnLeave(shown)
    remoteState("L:5010","Kara-C")
    assert(not find("Forest hidden quest"),"real HUD should remove retained row on sync despite stale native counts")
    -- Repro: an older shared count survives, then the client reports last teammate complete.
    AT.ClearRankQuestPartyProgress()
    resetPartyQuest()
    remoteState("P:5010:01:1/6/7,","Kara-A")
    remoteState("D:5010","Kara-C")
    assert(find("Forest hidden quest").partyOnly)
    local perfDraws=0
    AT.PerfBegin=function()return 1 end
    AT.PerfEnd=function(label)if label=="Rank Quest redraw" then perfDraws=perfDraws+1 end end
    now=now+1.4
    areaTick()
    assert(perfDraws==0,"unchanged party must not rebuild the full quest HUD")
    current[1]=7
    now=now+1.4
    areaTick()
    assert(perfDraws==1,"confirmed party progress change triggers one full redraw")
    AT.PerfBegin,AT.PerfEnd=nil,nil
    assert(not find("Forest hidden quest"),"native exact completion clears the stale shared row on the regular ticker, no hover")
    liveReport=false
    remoteState("P:5010:01:1/6/7,","Kara-A")
    assert(not find("Forest hidden quest"),"duplicate old progress must not invalidate confirmed completion")
    AT.ClearRankQuestPartyProgress()
    resetPartyQuest()
    remoteState("P:5010:01:1/6/7,","Kara-A")
    remoteState("D:5010","Kara-C")
    local hovering=assert(find("Forest hidden quest"))
    current[1]=7
    hovering.scripts.OnEnter(hovering)
    drain()
    assert(not find("Forest hidden quest"),"hover seeing new completion queues the row refresh, it does not just update its own text")
    C_ChatInfo=origChat
    AT.ClearRankQuestPartyProgress()
    print("PASS completion message clears the real Rank Quest row only after the last teammate finishes")
end
local originalInlineObjectives=C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives=function(q)
    if q==5010 then return {{text="My wolves: 7/7",finished=true}} end
    return originalInlineObjectives(q)
end
local function inlineText(row,part)
    for _,label in ipairs(row.objectives) do
        if label.shown and label.text and label.text:find(part,1,true) then return true end
    end
    return false
end
local person
for _,thing in ipairs(objs) do if thing.icon and thing.icon.texture and tostring(thing.icon.texture):find("PartyPerson.tga",1,true) then person=thing end end
assert(person:GetFrameLevel()>2,"icon must receive clicks above transparent title drag region")
assert(person and person.shown and person.anchor[1]=="RIGHT" and person.anchor[2].child[1].text=="In Progress" and person.anchor[3]=="LEFT")
partyOn=true;memberCount=3;offline={};liveReport=true
current[1],current[3]=4,0;now=now+1
sections[1].quests={{questID=5010,title="Forest hidden quest"}}
stillHeld=true
watch.scripts.OnEvent(watch,"QUEST_ACCEPTED",5010);drain()
hud:SetWidth(358);AT.db.questHUDFontOffset=5;AT.RefreshQuestHUD()
for _,name in ipairs({"Map","Minimal"}) do
    local quest=find("Forest hidden quest")
    assert(quest and quest.scripts.OnEnter)
    assert(not inlineText(quest,"My wolves") and not inlineText(quest,"3 remaining") and inlineText(quest,"Kara-A  4/7"),"finished quests show compact counts by default")
    local owner=person.parent
    local title
    for _,obj in ipairs(objs) do
        if obj.parent==owner then for _,label in ipairs(obj.child) do if label.text=="Rank Quest" then title=label end end end
    end
    assert(title and title.w>=title:GetUnboundedStringWidth() and title.w+13+6+23+4+person.anchor[2].w+person.anchor[2].anchor[2].w+24+8+10<=358)
    local scrollFrame
    for _,obj in ipairs(objs) do if obj.kind=="ScrollFrame" and obj.parent==owner and not scrollFrame then scrollFrame=obj end end
    scrollFrame:SetVerticalScroll(11)
    person.scripts.OnClick(person)
    local offScroll=scrollFrame:GetVerticalScroll()
    assert(offScroll>=0 and offScroll<=11,"hiding lines can clamp a now-overscrolled list")
    assert(not inlineText(quest,"Kara-A") and not inlineText(quest,"Kara-C"),"off means no inline party counts")
    quest.scripts.OnEnter(quest)
    assert(hasLine("4/7") and hasLine("0/7"),"off must not disable hover details")
    quest.scripts.OnLeave(quest)
    person.scripts.OnClick(person)
    assert(scrollFrame:GetVerticalScroll()==offScroll,"showing lines preserves the current scroll")
    assert(inlineText(quest,"Kara-A  4/7") and inlineText(quest,"Kara-C  0/7"))
    assert(not inlineText(quest,"remaining -") and not inlineText(quest,"Party objectives") and not inlineText(quest,"Your objectives"))
    assert(not inlineText(quest,"Mira-B") and not inlineText(quest,"99"))
    current[1]=6;current[3]=7;now=now+1;AT.RefreshQuestHUD()
    assert(inlineText(quest,"Kara-A  6/7") and not inlineText(quest,"Kara-C") and not inlineText(quest,"remaining -"))
    clickButton("In Progress")
    assert(inlineText(find("Forest hidden quest"),"Kara-A  6/7"),"active toggle follows status views")
    clickButton("Completed")
    liveReport=false;now=now+1;AT.RefreshQuestHUD()
    assert(inlineText(find("Forest hidden quest"),"Kara-A  6/7 (last reported)") and not inlineText(find("Forest hidden quest"),"remaining -"))
    AT.db.questPartyProgress=false;if AT.RefreshQuestPartySync then AT.RefreshQuestPartySync() end;AT.RefreshQuestHUD()
    assert(not person.shown and find("Forest hidden quest") and find("Completed"))
    AT.db.questPartyProgress=true;if AT.RefreshQuestPartySync then AT.RefreshQuestPartySync() end;liveReport=true;current[1],current[3]=4,0;now=now+1;AT.RefreshQuestHUD()
    quest=find("Forest hidden quest")
    assert(not inlineText(quest,"My wolves") and inlineText(quest,"Kara-A  4/7"))
    quest.scripts.OnEnter(quest)
    assert(hasLine("4/7") and hasLine("0/7"),"turning off inline must not disable hover")
    quest.scripts.OnLeave(quest)
    clickButton(name)
end
do
    local prior=AT.GetQuestPartySnapshot
    local function compactFixture(q,...)
        if q~=5010 then return prior(q,...) end
        return {pending=true,verifiedPending=true,members={{name="Mira",counts={
          {current=4,total=7,desc="Wolves"},{current=3,total=3,desc="Pelts"}
        }}}}
    end
    AT.GetQuestPartySnapshot=compactFixture
    ready[5010]=false
    AT.RefreshQuestHUD()
    local active=assert(find("Forest hidden quest"))
    assert(inlineText(active,"Mira  7/10") and not inlineText(active,"3 remaining"),"combine objectives before the player is done")
    ready[5010]=true;AT.RefreshQuestHUD()
    local finished=assert(find("Forest hidden quest"))
    assert(inlineText(finished,"Mira  7/10") and not inlineText(finished,"3 remaining - Wolves"))
    person.scripts.OnClick(person)
    assert(find("Forest hidden quest") and not inlineText(finished,"Mira"),"hiding counts does not hide the retained quest")
    ready[5010]=false;AT.RefreshQuestHUD()
    assert(not inlineText(find("Forest hidden quest"),"Mira"),"off also hides counts on active quests")
    person.scripts.OnClick(person)
    ready[5010]=true;AT.RefreshQuestHUD()
    AT.GetQuestPartySnapshot=prior
end
print("PASS person toggle is compact counts only, preserves hover details and retention, live/stale counts, master and scroll position")

-- An abandon removal must win over stale native/collapsed rows and party retention.
do
    current[1],current[3]=4,0;liveReport=true
    stillHeld=true;partyOn=true;memberCount=3;offline={}
    sections[1].quests={{questID=5010,title="Forest hidden quest"}}
    ready[5010]=false
    AT.db.questHUDTheme=2
    watch.scripts.OnEvent(watch,"QUEST_ACCEPTED",5010);drain()
    clickButton("Zones");clickButton("All Zones")
    assert(find("Forest hidden quest") and find("All Zones"))
    local beforeOnQuest=C_QuestLog.IsOnQuest
    C_QuestLog.IsOnQuest=function(id) if id==11 then return true end return beforeOnQuest(id) end
    AT.char.trackingOrder={5010,11}
    assert(AT.ToggleQuestHUDManualFocus(5010))
    questEngineFrame.scripts.OnEvent(questEngineFrame,"QUEST_REMOVED",5010)
    watch.scripts.OnEvent(watch,"QUEST_REMOVED",5010);drain()
    assert(not find("Forest hidden quest"),"ignore stale visible data after confirmed removal")
    assert(not AT.GetQuestOrderPosition(5010) and AT.GetQuestOrderPosition(11)==1 and not AT.GetQuestHUDManualFocus())
    stillHeld=false;sections[1].quests={};AT.RefreshQuestHUD()
    assert(not find("Forest hidden quest"),"party-only retention must not resurrect an abandoned quest")
    sections[1].quests={{questID=5010,title="Forest hidden quest"}}
    stillHeld=true
    watch.scripts.OnEvent(watch,"QUEST_ACCEPTED",5010);drain()
    assert(find("Forest hidden quest"),"accepting it again restores the row")
    -- Rank Quest's own confirmation can reconcile an authoritative absent
    -- response even if a separate quest-removed event has not arrived yet.
    stillHeld=false
    AT.RefreshRankQuestAfterAbandon(5010);drain()
    assert(not find("Forest hidden quest"))
    print("PASS confirmed abandon removes stale and party-retained rows, clears tracking, stays gone, then reaccept restores it")
end
do
    local ids={{isHeader=true,title="Stranglethorn Vale"},{questID=701,title="Zone share"},
        {questID=95789,title="Shady Saltseers"},{questID=95309,title="Alcaz quest"},
        {questID=702,title="Unshareable"},{questID=703,title="Hidden",isHidden=true},
        {isHeader=true,title="Duskwood"},{questID=970004,title="Other zone"}}
    local picked,group,blocked,done=970004,true,nil
    local queue,attempts,notices={},{},{}
    local now=100
    local held={party1={},party2={}}
    local visible={party1=true,party2=true}
    GetTime=function() return now end
    GetNumSubgroupMembers=function() return 2 end
    IsInRaid=function() return false end
    UnitGUID=function(unit) return "Player-"..unit end
    GetUnitName=function(unit) return unit=="party1" and "Kara-A" or "Mira-B" end
    UnitIsVisible=function(unit) return visible[unit]==true end
    UnitIsConnected=function() return true end
    C_QuestLog.IsUnitOnQuest=function(unit,q) return held[unit] and (held[unit][q]==true) end
    partyOn=false
    C_QuestLog.GetNumQuestLogEntries=function() return #ids end
    C_QuestLog.GetInfo=function(i) return ids[i] end
    C_QuestLog.IsOnQuest=function(q)
        for _,entry in ipairs(ids) do if entry.questID==q then return true end end
        return false
    end
    C_QuestLog.IsPushableQuest=function(q) return C_QuestLog.IsOnQuest(q) and q~=702 end
    C_QuestLog.GetSelectedQuest=function() return picked end
    C_QuestLog.SetSelectedQuest=function(q) picked=q end
    QuestLogPushQuest=function()
        if blocked then error("native block") end
        attempts[#attempts+1]=picked
    end
    C_Timer.After=function(seconds,f) if seconds==4 then queue[#queue+1]=f else f() end end
    DEFAULT_CHAT_FRAME={AddMessage=function(_,m) notices[#notices+1]=m end}
    IsInGroup=function() return group end
    IsInInstance=function() return false,"none" end
    AT.db.questHUDEnabled=true;AT.db.questHUDCollapsed=false
    map=1;AT.RefreshQuestHUD()
    local shareArrow
    for _,texture in ipairs(textures) do
        if texture.texture and tostring(texture.texture):find("ShareArrow.tga",1,true) and not (texture.parent.parent and texture.parent.parent.partyShareButtons) then shareArrow=texture.parent end
    end
    assert(shareArrow and shareArrow.anchor[1]=="RIGHT" and shareArrow.anchor[3]=="LEFT")
    if not shareArrow.shown then clickHeader() end
    local function runBatch(label,expected)
        now=now+30
        queue,attempts={},{}
        shareArrow.scripts.OnClick(shareArrow)
        local option=assert(find(label),label)
        assert(option:IsVisible())
        option.scripts.OnClick(option)
        while #queue>0 do local fn=table.remove(queue,1);now=now+4;fn() end
        assert(table.concat(attempts,",")==expected,table.concat(attempts,",").." != "..expected)
        assert(picked==970004,"quest list selection must be restored")
    end
    runBatch("Share All Quests","701,95789,95309,970004")
    AT.BrowseQuestHUD(2)
    runBatch("Share Zone Quests","701")
    runBatch("Share All Dungeon Quests","95789,95309")
    IsInInstance=function() return true,"party" end
    GetInstanceInfo=function() return "The Drowned City","party",1,nil,5,nil,false,2970 end
    AT.RefreshQuestHUD()
    runBatch("Share Zone Quests","95789")
    group=false
    runBatch("Share All Quests","")
    assert(notices[#notices]:find("Join a party",1,true))
    group,blocked=true,true
    runBatch("Share All Quests","")
    assert(notices[#notices]:find("WoW blocked",1,true))
    now=now+30;blocked=nil;queue,attempts={},{}
    shareArrow.scripts.OnClick(shareArrow)
    find("Share All Quests").scripts.OnClick()
    assert(#attempts==1 and #queue==1,"only one quest per native offer interval")
    shareArrow.scripts.OnClick(shareArrow)
    assert(find("Stop Sharing"):IsVisible())
    find("Stop Sharing").scripts.OnClick()
    table.remove(queue,1)()
    assert(#attempts==1,"cancelled batch must not share again")
    now=now+30;attempts={};queue={}
    visible.party2=false;held.party1[701]=true
    held.party1[95309]=true
    shareArrow.scripts.OnClick(shareArrow)
    ids[3].level=41
    AT.GetShareQuestStart=function(q)
        if q==95789 then return "Starts at: Dockmaster  |  Riverglades 35.2, 41.0" end
    end
    AT.char.zoneQuestOrigins[970004]=nil
    local priorWP=C_QuestLog.GetNextWaypoint
    C_QuestLog.GetNextWaypoint=function(q) if q==970004 then return 2,.5,.5 end if priorWP then return priorWP(q) end end
    find("Share Verify").scripts.OnClick()
    local startSeen,unknownSeen
    for _,obj in ipairs(objs) do
        if obj.qid==95789 and obj.source and obj:IsVisible() then
            startSeen=true
            assert(obj.title:GetText()=="[41] Shady Saltseers" and obj.source:GetText():find("Dockmaster",1,true))
            assert(obj.detail:GetText():find("Kara-A",1,true))
        elseif obj.qid==970004 and obj.source and obj:IsVisible() then
            unknownSeen=true
            assert(obj.source:GetText()=="Start location unknown  |  Objective: Duskwood","an objective is not a pickup location")
        end
    end
    assert(startSeen and unknownSeen,"source and unknown rows were rendered")
    local function offer(q)
        for _,obj in ipairs(objs) do
            if obj.qid==q and obj.action and obj.action.label.text=="Share" and obj:IsVisible() then return obj.action end
        end
    end
    assert(not offer(701) and not offer(95309),"known held plus unavailable party member is not a confirmed candidate")
    assert(offer(95789) and offer(970004),"verified missing quest gets its own Share button")
    local b=offer(95789);b.scripts.OnClick()
    assert(attempts[1]==95789 and not offer(95789),"pending offer is not offered twice")
    local function pendingRow(q)
        for _,obj in ipairs(objs) do
            if obj.qid==q and obj.offerPending and obj:IsVisible() then return obj end
        end
    end
    local waiting=assert(pendingRow(95789),"quest remains visible while the offer is pending")
    assert(waiting.detail:GetText():find("Offer pending: Kara-A",1,true) and waiting.action.label.text=="Pending")
    waiting.action.scripts.OnClick(waiting.action);assert(#attempts==1)
    held.party1[95789]=true;now=now+4;areaTick()
    assert(not offer(95789) and not pendingRow(95789),"accepted quest drops from the list on refresh")
    ERR_QUEST_PUSH_INVALID_S="%s is not eligible for that quest."
    ERR_QUEST_PUSH_ALREADY_DONE_S="%1$s has completed that quest."
    b=offer(970004);b.scripts.OnClick()
    assert(attempts[2]==970004)
    watch.scripts.OnEvent(watch,"UI_ERROR_MESSAGE",461,"Kara-A has completed that quest.")
    assert(notices[#notices]:find("Kara-A already completed",1,true))
    now=now+30;areaTick()
    assert(not offer(970004),"reported completed quest stays off the list beyond pending expiry")
    assert(not offer(95789),"accepted quest stays off after pending expiry")
    held.party1[95309]=false
    areaTick();b=assert(offer(95309));b.scripts.OnClick()
    watch.scripts.OnEvent(watch,"CHAT_MSG_SYSTEM","Kara-A is not eligible for that quest.")
    assert(notices[#notices]:find("Kara-A is not eligible",1,true))
    now=now+30;areaTick();assert(not offer(95309))
    assert(picked==970004)
    print("PASS Share Verify buttons: confirmed missing only, live accept, localized completion and ineligibility feedback, suppression, and selection restoration")

    now=now+30
    AT.BrowseQuestHUD(1)
    held.party1[701]=false;held.party2[701]=true
    AT.RefreshQuestHUD()
    local function inlineArrow()
        local row=find("Zone share")
        for _,arrow in ipairs(row and row.partyShareButtons or {}) do
            if arrow.memberGUID=="Player-party1" and arrow:IsVisible() then return arrow,row end
        end
    end
    local arrow,row=inlineArrow()
    assert(arrow and inlineText(row,"Kara-A  -  Not on quest"))
    local red
    for _,o in ipairs(row.objectives) do
        if o.text=="Kara-A  -  Not on quest" then red=o.textColor end
    end
    assert(red and red[1]>red[2] and red[1]>red[3])
    local toggle
    for _,texture in ipairs(textures) do
        if texture.texture and tostring(texture.texture):find("PartyPerson.tga",1,true) then toggle=texture.parent end
    end
    assert(toggle);toggle.scripts.OnClick(toggle)
    assert(not inlineArrow() and not inlineText(row,"Not on quest"),"toggle off hides row sharing")
    toggle.scripts.OnClick(toggle)
    arrow=assert(inlineArrow())
    arrow.scripts.OnClick(arrow)
    assert(attempts[#attempts]==701 and not inlineArrow(),"inline share is a real native offer, not a menu")
    row=find("Zone share");assert(inlineText(row,"Kara-A  -  Offer pending"))
    now=now+21;areaTick();AT.RefreshQuestHUD()
    arrow=assert(inlineArrow(),"an unanswered offer is shareable again after timeout")
    arrow.scripts.OnClick(arrow)
    held.party1[701]=true;now=now+30
    AT.GetQuestPartySnapshot=function(q)
        if q==701 then return {pending=true,members={{guid="Player-party1",name="Kara-A",counts={{current=1,total=3}}}}} end
    end
    partyOn=true;AT.RefreshQuestHUD()
    row=find("Zone share")
    assert(not inlineArrow() and inlineText(row,"Kara-A  1/3"),"accepted party member returns to progress display")
    print("PASS inline party share respects toggle, shows readable red missing status, sends through native share and restores accepted progress")
    print("PASS bulk quest sharing through the green toolbar menu: all scopes, no hidden quests, native eligibility, pacing, selection restore, blocked and cancelled")
end

do
    -- Exact IDs must work outside the instance with outdoor/missing headers,
    -- no native map hints, and no external journal addon loaded.
    local base=entries
    local doneBefore=IsInInstance
    local beforeWP=C_QuestLog.GetNextWaypoint
    local beforeTags=C_QuestLog.GetQuestTagInfo
    local beforeTotal=C_QuestLog.GetNumQuestLogEntries
    local beforeInfo=C_QuestLog.GetInfo
    local idCount,pairCount,groupCount=0,0,0
    local groups={}
    local supported={}
    for q=1,100000 do
        local memberships=AT.ForeverDungeonsForQuest(q)
        if memberships then
            idCount=idCount+1
            supported[#supported+1]=q
            for _,g in ipairs(memberships) do
                if not groups[g] then groups[g]=true;groupCount=groupCount+1 end
                pairCount=pairCount+1
            end
        end
    end
    -- Paired releases predate one or both independently fixture-pinned mappings.
    -- Let them reach the named HUD regression without relaxing this exact census.
    local expectedDelta=0
    for _,q in ipairs({84551,2952,2947,5306,5305,5307,7668,7487,7581,5103,2198,7650,7651,97182,84330,97179,97185,82083}) do
        local memberships=AT.ForeverDungeonsForQuest(q)
        if memberships then assert(#memberships==1);expectedDelta=expectedDelta+1 end
    end
    for _,q in ipairs({79360,96264}) do
        local maps=assert(AT.ForeverDungeonsForQuest(q),"missing Elemental Aid dungeon membership")
        assert(#maps==1 and maps[1]=="Razorfen Kraul")
    end
    local serenity=assert(AT.ForeverDungeonsForQuest(8869))
    assert(#serenity==1 and serenity[1]=="Stratholme")
    local falrin=assert(AT.ForeverDungeonsForQuest(8949))
    assert(#falrin==2 and falrin[1]=="Dire Maul" and falrin[2]=="Blackrock Spire")
    assert(idCount==405+expectedDelta and pairCount==414+expectedDelta and groupCount==28)
    IsInInstance=function()return false,"none"end
    C_QuestLog.GetNextWaypoint=function()return 1 end
    C_QuestLog.GetQuestTagInfo=function()return nil end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    for i=1,#supported,30 do
        entries={{isHeader=true,title="Wrong outdoor section"}}
        for j=i,math.min(i+29,#supported) do
            local q=supported[j];entries[#entries+1]={questID=q,title="Catalog quest "..q}
        end
        local m=AT.BuildQuestHUDModel(1,"Test zone")
        for _,entry in ipairs(entries) do if entry.questID then
            for _,group in ipairs(AT.ForeverDungeonsForQuest(entry.questID)) do
                assert(m.dungeons[group] and m.dungeons[group].rows[entry.questID],"unfiled dungeon quest "..entry.questID)
            end
        end end
    end
    assert(AT.ForeverDungeonForQuest(94973)=="Krol'dok Stronghold")
    assert(AT.ForeverDungeonForQuest(95664)=="Excavation Site: Wetlands")
    assert(AT.ForeverDungeonForQuest(6522)=="Razorfen Kraul")
    assert(AT.ForeverDungeonForQuest(1654,"Blackfathom Deeps")=="Blackfathom Deeps")
    assert(AT.ForeverDungeonForQuest(1654,"Shadowfang Keep")=="Shadowfang Keep")
    assert(AT.ForeverDungeonForQuest(1740,"Shadowfang Keep")=="Shadowfang Keep")
    assert(AT.ForeverDungeonForQuest(81790,"Maraudon")=="Maraudon")
    assert(not AT.ForeverDungeonForQuest(1806) and AT.IsForeverOutdoorQuest(1806))
    assert(not AT.ForeverDungeonForQuest(95140) and AT.IsForeverOutdoorQuest(95140))
    assert(AT.ForeverDungeonName(34,"Localized client label")=="Stockade")
    assert(AT.ForeverDungeonName(nil,"Dire Maul: East")=="Dire Maul")
    assert(AT.ForeverDungeonName(nil,"The Temple of Atal'Hakkar")=="Sunken Temple")
    entries,IsInInstance,C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestTagInfo=base,doneBefore,beforeWP,beforeTags
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo=beforeTotal,beforeInfo
    print("PASS 402 exact quests file in their 28 dungeon families from any zone; 410 memberships, wings, multi-dungeon quests and outdoor exclusions")
end






do
    local oldMap,oldChildren,oldUIMap=C_Map.GetMapInfo,C_Map.GetMapChildrenInfo,C_QuestLog.GetQuestUiMapID
    local oldPOI,oldWaypoint,oldReady=C_QuestLog.GetQuestsOnMap,C_QuestLog.GetNextWaypoint,C_QuestLog.ReadyForTurnIn
    local oldBuildReady=AT.IsQuestReadyForTurnIn
    local oldFinish=AT.GetReadyQuestTurnInPoint
    local nEntries,getEntry=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    local log,origins=entries,AT.char.zoneQuestOrigins
    local feralas,ungoro=1444,1449
    C_Map.GetMapInfo=function(m)
        if m==feralas then return {mapType=3,name="Feralas",parentMapID=1414} end
        if m==ungoro then return {mapType=3,name="Un'Goro Crater",parentMapID=1414} end
        if m==995 then return {mapType=4,name="The Drowned City",parentMapID=feralas} end
        if m==998 then return {mapType=5,name="Cave",parentMapID=feralas} end
        return oldMap(m)
    end
    C_Map.GetMapChildrenInfo=function()
        return {{mapID=feralas,name="Feralas"},{mapID=ungoro,name="Un'Goro Crater"}}
    end
    entries={{isHeader=true,title="Un'Goro Crater"},{questID=700001,title="Remote stale POI"},
        {questID=700002,title="Cross-zone but local work"},{questID=700003,title="Projected transition"},
        {questID=700004,title="Finish only in Un'Goro"},{questID=700005,title="Finish here in Feralas"},
        {isHeader=true,title="Feralas"},{questID=700006,title="Feralas log fallback"},
        {isHeader=true,title="Miscellaneous"},{questID=700007,title="POI only, mismatched chart"}}
    AT.char.zoneQuestOrigins={[700001]=feralas,[700004]=feralas,[700005]=feralas}
    C_QuestLog.GetNextWaypoint=function(q)
        if q==700001 or q==700004 or q==700005 then return ungoro,.42,.61 end
        if q==700002 then return 998,.45,.51 end
    end
    C_QuestLog.GetQuestsOnMap=function(m)
        if m==feralas then
            return {{questID=700001,x=.2,y=.3,inProgress=true},
                {questID=700003,x=.2,y=.3,inProgress=true,isMapTransition=true,uiMapID=feralas},
                {questID=700007,x=.2,y=.3,inProgress=true,uiMapID=ungoro}}
        end
        return {}
    end
    C_QuestLog.GetQuestUiMapID=function(q) if q==700001 or q==700007 then return ungoro end end
    AT.IsQuestReadyForTurnIn=function(q) return q==700004 or q==700005 end
    AT.GetReadyQuestTurnInPoint=function(q)
        if q==700004 then return ungoro,.61,.5 end
        if q==700005 then return feralas,.62,.5 end
    end
    local oldInstance=IsInInstance
    IsInInstance=function()return false,"none" end
    map=998
    local result=AT.BuildQuestHUDModel(feralas,"Feralas",map)
    local here=result.currentOutdoor.rows
    assert(not here[700001] and here[700002] and not here[700003] and not here[700004] and here[700005]
        and here[700006] and not here[700007],"The Current list should honor the actual quest stage and map")
    assert(result.zones[ungoro].rows[700001] and result.zones[ungoro].rows[700003] and result.total==7)
    AT.BrowseQuestHUD(nil)
    AT.RefreshQuestHUD()
    assert(find("Feralas") and find("Cross-zone but local work") and find("Feralas log fallback") and not find("Remote stale POI"))
    map=ungoro
    startupWatcher.scripts.OnEvent(startupWatcher,"ZONE_CHANGED_NEW_AREA")
    AT.RefreshQuestHUD()
    assert(find("Un'Goro Crater") and find("Remote stale POI") and not find("Feralas log fallback"))
    map=998;AT.RefreshQuestHUD()
    assert(find("Feralas") and not find("Remote stale POI"))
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
    clickButton("Zones");clickButton("All Dungeons")
    assert(find("Rank scope dungeon check"),"explicit dungeon filter retains the held dungeon quest")
    AT.BrowseQuestHUD(nil)
    AT.GetQuestNavigationID,AT.GetObservedQuestObjectiveSpots=savedNav,savedSpots
    entries,AT.char.zoneQuestOrigins=log,origins
    C_Map.GetMapInfo,C_Map.GetMapChildrenInfo,C_QuestLog.GetQuestUiMapID=oldMap,oldChildren,oldUIMap
    C_QuestLog.GetQuestsOnMap,C_QuestLog.GetNextWaypoint,C_QuestLog.ReadyForTurnIn=oldPOI,oldWaypoint,oldReady
    AT.GetReadyQuestTurnInPoint,AT.IsQuestReadyForTurnIn=oldFinish,oldBuildReady
    IsInInstance=oldInstance
    print("PASS Current Zone Feralas/Un'Goro: stale POIs, wrong chart, recorded pickup, local cross-zone objective, turn-in and return crossing")
end

do
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldObjectives,oldSpecial=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo
    local oldItem,oldBags,oldReady,oldInstance=C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance
    local oldNQTDB,pack=AT.NQTDB,{}
    assert(loadfile("NQT/NQTDB.lua"))("NQT",pack)
    AT.NQTDB=pack.NQTDB
    local held,ready,active,spell,requests=true,false,true,11402,0
    entries={{isHeader=true,title=names[1]},{questID=2845,title="Wandering Shay"}}
    map=1;IsInInstance=function()return false,"none" end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    C_QuestLog.IsOnQuest=function(q)return q==2845 and active end
    C_QuestLog.GetLogIndexForQuestID=function(q)if q==2845 then return 2 end end
    C_QuestLog.GetNextWaypoint=function(q)if q==2845 then return 1,.5,.5 end end
    C_QuestLog.GetQuestObjectives=function(q)if q==2845 then return {
        {type="item",itemID=9189,text="Shay's Bell: 1/1",numRequired=1,numFulfilled=1,finished=true},
        {type="event",text="Take Shay Leafrunner to Rockbiter's camp",finished=ready}} end end
    AT.IsQuestReadyForTurnIn=function(q)return q==2845 and ready end
    GetQuestLogSpecialItemInfo=function()end
    C_Container=nil
    C_Item={GetItemIconByID=function(i)if i==9189 then return 132996 end end,
        GetItemCount=function(i)return i==9189 and held and 1 or 0 end,
        GetItemSpell=function(i)if i==9189 then return "Bell",spell end end,
        RequestLoadItemDataByID=function(i)if i==9189 then requests=requests+1 end end}
    local verified
    local oldTargets=AT.SetRankQuestItemTargets
    AT.SetRankQuestItemTargets=function(rows,scroll,check)
        if rows then verified=check(2845,2,"item:9189") end
    end
    AT.BrowseQuestHUD(nil)
    AT.RefreshQuestHUD()
    local row=assert(find("Wandering Shay"))
    assert(row.item.shown and row.item.link=="item:9189" and verified=="item:9189")
    spell=1;AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
    spell=nil;AT.RefreshQuestHUD();assert(not row.item.shown and requests==1)
    spell=11402;startupWatcher.scripts.OnEvent(startupWatcher,"ITEM_DATA_LOAD_RESULT",9189,true)
    AT.RefreshQuestHUD();assert(row.item.shown and verified=="item:9189")
    held=false;startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
    AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
    held=true;active=false;AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
    active=true;ready=true;AT.RefreshQuestHUD();AT.BrowseQuestHUD(nil)
    assert(find("Wandering Shay") and not find("Wandering Shay").item.shown and not verified)
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo=oldWP,oldObjectives,oldSpecial
    C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance=oldItem,oldBags,oldReady,oldInstance
    AT.NQTDB,AT.SetRankQuestItemTargets=oldNQTDB,oldTargets
    print("PASS Wandering Shay: clickable owned bell with completed pickup and unfinished escort; no native special item; wrong spell, cold data, item loss and completed quest")
end

do
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldObjectives,oldSpecial=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo
    local oldItem,oldBags,oldReady,oldInstance=C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance
    local oldTargets,oldUses=AT.SetRankQuestItemTargets,AT.ForeverObservedQuestUses
    local pack={}
    assert(loadfile("NQT/ForeverQuestFacts.lua"))("NQT",pack)
    AT.ForeverObservedQuestUses=pack.ForeverObservedQuestUses
    for _,f in ipairs({
        {272,"Trial of the Sea Lion",15883,19720,380044,"item",15885,"Pendant of the Sea Lion: 0/1"},
        {94888,"No Soldier Left Behind",265821,1277271,469299,"monster",272737,"Farholde Scouts rescued: 0/5"},
    }) do
        local q,title,item,expected,record,kind,result,caption=unpack(f)
        local held,ready,active,spell,requests=true,false,true,expected,0
        entries={{isHeader=true,title=names[1]},{questID=q,title=title}}
        map=1;IsInInstance=function()return false,"none" end
        C_QuestLog.GetNumQuestLogEntries=function()return #entries end
        C_QuestLog.GetInfo=function(i)return entries[i] end
        C_QuestLog.IsOnQuest=function(id)return id==q and active end
        C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
        C_QuestLog.GetNextWaypoint=function(id)if id==q then return 1,.5,.5 end end
        C_QuestLog.GetQuestObjectives=function(id)if id==q then
            return {{type=kind,objectiveID=record,objectID=result,text=caption,finished=ready}}
        end end
        AT.IsQuestReadyForTurnIn=function(id)return id==q and ready end
        GetQuestLogSpecialItemInfo=function()end
        C_Container=nil
        C_Item={GetItemIconByID=function(i)if i==item then return 132996 end end,
          GetItemCount=function(i)return i==item and held and 1 or 0 end,
          GetItemSpell=function(i)if i==item then return "Exact spell",spell end end,
          RequestLoadItemDataByID=function(i)if i==item then requests=requests+1 end end}
        local verified
        local token="item:"..item
        AT.SetRankQuestItemTargets=function(rows,scroll,check)
            if rows then
                verified=check(q,2,token)
                assert(not check(q+1,2,token),"never inherit same-name or nearby quest item")
            end
        end
        AT.BrowseQuestHUD(nil); AT.RefreshQuestHUD()
        local row=assert(find(title))
        assert(row.item.shown and row.item.link==token and verified==token,"missing witnessed held quest action "..q)
        spell=1;AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
        spell=nil;AT.RefreshQuestHUD();assert(not row.item.shown and requests==1)
        spell=expected;startupWatcher.scripts.OnEvent(startupWatcher,"ITEM_DATA_LOAD_RESULT",item,true)
        AT.RefreshQuestHUD();assert(row.item.shown and verified==token)
        held=false;startupWatcher.scripts.OnEvent(startupWatcher,"BAG_UPDATE_DELAYED")
        AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
        held=true;active=false;AT.RefreshQuestHUD();assert(not row.item.shown and not verified)
        active=true;ready=true;AT.RefreshQuestHUD();AT.BrowseQuestHUD(nil)
        assert(find(title) and not find(title).item.shown and not verified)
    end
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo=oldWP,oldObjectives,oldSpecial
    C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance=oldItem,oldBags,oldReady,oldInstance
    AT.SetRankQuestItemTargets,AT.ForeverObservedQuestUses=oldTargets,oldUses
    print("PASS exact held Sea Lion pendant half and Farholde cage key: owned active live-spell-only and safe invalidations")
end


do
    local before,prevInst=AT.GetZoneQuestProgress,IsInInstance
    IsInInstance=function()return false,"none" end
    AT.db.questHUDEnabled,AT.db.questHUDCollapsed=true,false
    AT.GetZoneQuestProgress=function(z) if z==1 then return 7,21 elseif z==2 then return 2,8 end end
    map=1;AT.RefreshQuestHUD();AT.BrowseQuestHUD(nil)
    local body=assert(find("7/21 Zone Quests"))
    local left,right
    for _,f in ipairs(body.child) do
        if f:GetText()=="7/21 Zone Quests" then left=f
        elseif f:GetText() and f:GetText():match("^%d+/%d+ Quests$") then right=f end
    end
    if not left or not right then
        local frame=assert(find("7/21 Zone Quests"))
        for _,f in ipairs(frame.child) do
            if f:GetText()=="7/21 Zone Quests" then left=f
            elseif f:GetText() and f:GetText():match("^%d+/%d+ Quests$") then right=f end
        end
    end
    assert(left and right and left.points.TOPLEFT[4]==13 and right.points.TOPRIGHT[4]==-13)
    AT.BrowseQuestHUD(2)
    assert(left:GetText()=="2/8 Zone Quests" and right:GetText():match("^%d+/%d+ Quests$"))
    AT.BrowseQuestHUD(nil)
    openZones()
    local dungeonScope=assert(find("All Dungeons"))
    dungeonScope.scripts.OnClick(dungeonScope)
    assert(left:GetText()=="","outdoor completion must not leak into the dungeon list")
    AT.BrowseQuestHUD(nil)
    assert(left:GetText()=="7/21 Zone Quests","returning to Current restores outdoor progress")
    AT.GetZoneQuestProgress,IsInInstance=before,prevInst
    print("PASS Rank Quest: zone completion left and existing quest-log count right")
end
do
    local oldEntries,oldMap,oldInstance=entries,map,IsInInstance
    local oldN,oldI,oldO=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest
    local oldReady,oldWP,oldNav=AT.IsQuestReadyForTurnIn,C_QuestLog.GetNextWaypoint,AT.GetQuestNavigationID
    local flags={[701001]=false,[701002]=true}
    local a,b={questID=701001,title="Last local task"},{questID=701002,title="Local hand-in"}
    entries={{isHeader=true,title=names[1]},a,b}
    map=1;IsInInstance=function()return false,"none" end
    AT.GetQuestNavigationID=function()end
    AT.IsQuestReadyForTurnIn=function(q)return flags[q] end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    C_QuestLog.IsOnQuest=function(q)for _,r in ipairs(entries) do if r.questID==q then return true end end return false end
    C_QuestLog.GetNextWaypoint=function(q)if flags[q]~=nil then return 1,.5,.5 end end
    AT.RefreshQuestHUD();AT.BrowseQuestHUD(nil)
    if find("Completed") then clickButton("Completed") end
    assert(find("In Progress") and find("Last local task") and not find("Local hand-in"))
    flags[701001]=true;AT.RefreshQuestHUD()
    assert(find("Completed") and find("Last local task") and find("Local hand-in"),"last progress objective becomes ready without changing scope")
    table.remove(entries,2);AT.RefreshQuestHUD()
    assert(find("Completed") and find("Local hand-in"))
    flags[701001]=false;entries[#entries+1]=a;AT.RefreshQuestHUD()
    assert(find("In Progress") and find("Last local task") and not find("Local hand-in"),"a new in-progress quest restores normal view")
    table.remove(entries,3);AT.RefreshQuestHUD();assert(find("Completed") and find("Local hand-in"))
    table.remove(entries,2);AT.RefreshQuestHUD();assert(find("In Progress"),"no quests remain")
    entries,map,IsInInstance=oldEntries,oldMap,oldInstance
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest=oldN,oldI,oldO
    AT.IsQuestReadyForTurnIn,C_QuestLog.GetNextWaypoint,AT.GetQuestNavigationID=oldReady,oldWP,oldNav
    print("PASS Current Zone automatically shows turn-ins until done; new in-progress quest restores normal view")
end

do
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldPOI,oldReady=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestsOnMap,C_QuestLog.ReadyForTurnIn
    local oldLocale,oldSide=GetLocale,UnitFactionGroup
    local oldPack,oldBuilder=AT.ForeverVerifiedEndpointReferences,AT.GetRankQuestNPCMacro
    local pack={}
    assert(loadfile("NQT/ForeverVerifiedEndpoints.lua"))("NQT",pack)
    AT.ForeverVerifiedEndpointReferences=pack.ForeverVerifiedEndpointReferences
    GetLocale=function()return "enUS" end
    AT.GetRankQuestNPCMacro=function()return "existing target helper" end
    local function line(row,wanted)
        for _,v in ipairs(row.objectives) do if v.shown and v.text==wanted then return true end end
    end
    for _,f in ipairs({
        {79092,"Archmage Theocritus' Research Journal","Garion Wendell",1453,.4901,.8649,"Alliance",true},
        {96392,"Farsen's Watch","Earthseer Farsen",1426,.6481,.5848,"Alliance",true},
    }) do
        local q,title,npc,m,x,y,side,click=unpack(f)
        local own,complete=true,true
        local p
        entries,map={{isHeader=true,title=names[1]},{questID=q,title=title}},m
        C_QuestLog.GetNumQuestLogEntries=function()return #entries end
        C_QuestLog.GetInfo=function(i)return entries[i] end
        C_QuestLog.IsOnQuest=function(id)return id==q and own end
        C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
        C_QuestLog.GetNextWaypoint=function()end
        C_QuestLog.GetQuestsOnMap=function(id)if id==m and p then return {p} end end
        C_QuestLog.ReadyForTurnIn=function(id)return id==q and complete end
        UnitFactionGroup=function()return side end
        AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs) do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"ready quest missing from actual HUD "..q)
        assert(line(row,npc),"missing independently observed turn-in line "..q)
        assert((row.turnInLabel~=nil)==click and (row.npcHit and row.npcHit.shown or false)==click)
        local rm,rx,ry,rn,c,estimate=AT.GetReadyQuestTurnInPoint(q)
        assert(rm==m and rx==x and ry==y and rn==npc and (not not c)==click and estimate)
        local navigation=AT.IsQuestTurnInNavigation
        AT.IsQuestTurnInNavigation=function(id)return id==q end
        assert(not AT.GetQuestTurnInPoint(q),"reference must not become synthetic GPS")
        AT.IsQuestTurnInNavigation=navigation
        p={questID=q,isQuestStart=false,inProgress=false,x=x+.001,y=y+.001}
        rm,rx,ry,rn,c,estimate=AT.GetReadyQuestTurnInPoint(q,m)
        assert(rx==p.x and ry==p.y and rn==npc and not estimate)
        p=nil
        UnitFactionGroup=function()return side=="Alliance" and "Horde" or "Alliance" end
        assert(not AT.GetReadyQuestTurnInPoint(q))
        UnitFactionGroup=function()return side end
        own=false;assert(not AT.GetReadyQuestTurnInPoint(q));own=true
        complete=false;assert(not AT.GetReadyQuestTurnInPoint(q))
        search.scripts.OnEscapePressed(search)
    end
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestsOnMap,C_QuestLog.ReadyForTurnIn=oldWP,oldPOI,oldReady
    GetLocale,UnitFactionGroup=oldLocale,oldSide
    AT.ForeverVerifiedEndpointReferences,AT.GetRankQuestNPCMacro=oldPack,oldBuilder
    AT.RefreshQuestHUD()
    print("PASS 71139 witnessed Journal and Farsen turn-ins display without synthetic GPS")
end

do
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldPOI,oldReady=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestsOnMap,C_QuestLog.ReadyForTurnIn
    local oldLocale,oldSide=GetLocale,UnitFactionGroup
    local oldPack,oldDB,oldBuilder=AT.ObservedQuestTurnIns,AT.NQTDB,AT.GetRankQuestNPCMacro
    local pack={}
    for _,a in ipairs({"ForeverTownPins","NQTDB"})do assert(loadfile("NQT/"..a..".lua"))("NQT",pack) end
    AT.ObservedQuestTurnIns,AT.NQTDB=pack.ObservedQuestTurnIns,pack.NQTDB
    AT.GetRankQuestNPCMacro=function()error("An object turn-in must not construct an NPC target")end
    local function line(row,wanted)
        for _,v in ipairs(row.objectives) do if v.shown and v.text==wanted then return true end end
    end
    for _,f in ipairs({
        {595,"The Bloodsail Buccaneers","Bloodsail Correspondence","Alliance",1434,.2722,.6944},
        {894,"Samophlange","Control Console","Horde",1413,.5236,.1166},
        {900,"Samophlange","Control Console","Horde",1413,.5236,.1166},
        {901,"Samophlange","Control Console","Horde",1413,.5236,.1166},
        {2741,"The Super Egg-O-Matic","Egg-O-Matic","Horde",1446,.5235,.2697},
        {96337,"More Valuable Than Gold","Connery's Trunk","Horde",1436,.4341,.6781},
    }) do
        local q,title,name,side,m,x,y=unpack(f)
        local native
        GetLocale=function()return "enUS" end
        UnitFactionGroup=function()return side end
        entries,map={{isHeader=true,title=names[1]},{questID=q,title=title}},m
        C_QuestLog.GetNumQuestLogEntries=function()return #entries end
        C_QuestLog.GetInfo=function(i)return entries[i] end
        C_QuestLog.IsOnQuest=function(id)return id==q end
        C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
        C_QuestLog.GetNextWaypoint=function()end
        C_QuestLog.GetQuestsOnMap=function(id)if id==m and native then return {native} end end
        C_QuestLog.ReadyForTurnIn=function(id)return id==q end
        AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs) do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(line(row,name),"missing verified object turn-in name "..q)
        assert(not row.turnInLabel and (not row.npcHit or not row.npcHit.shown))
        local nav=AT.IsQuestTurnInNavigation
        AT.IsQuestTurnInNavigation=function(id)return id==q end
        local rm,rx,ry=AT.GetQuestTurnInPoint(q);assert(rm==m and rx==x and ry==y,"never move the existing route")
        local nm,nx,ny,label,click=AT.GetReadyQuestTurnInPoint(q)
        assert(nm==m and nx==x and ny==y and label==name and not click)
        native={questID=q,isQuestStart=false,inProgress=false,x=x+.001,y=y+.001}
        nm,nx,ny,label,click=AT.GetReadyQuestTurnInPoint(q,m)
        assert(nm==m and nx==native.x and ny==native.y and label==name and not click)
        native.x=x+.015
        nm,nx,ny,label=AT.GetReadyQuestTurnInPoint(q,m)
        assert(nm==m and nx==native.x and ny==native.y and not label,"do not attach object name to conflicting live pin")
        AT.IsQuestTurnInNavigation=nav
        native=nil
        local witnessed=AT.ObservedQuestTurnIns[q][1]
        local savedObject=witnessed[5]
        witnessed[5]=savedObject+1
        nm,nx,ny,label=AT.GetReadyQuestTurnInPoint(q);assert(nm==m and nx==x and ny==y and not label)
        witnessed[5]=savedObject
        GetLocale=function()return "frFR" end
        nm,nx,ny,label=AT.GetReadyQuestTurnInPoint(q); assert(nm==m and nx==x and ny==y and not label)
        GetLocale=function()return "enUS" end
        UnitFactionGroup=function()return side=="Alliance" and "Horde" or "Alliance" end
        nm,nx,ny,label=AT.GetReadyQuestTurnInPoint(q); assert(nm==m and nx==x and ny==y and not label)
        search.scripts.OnEscapePressed(search)
    end
    assert(not AT.NQTDB.ObservedObjectTurnInNames[926] and not AT.NQTDB.ObservedObjectTurnInNames[2742])
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestsOnMap,C_QuestLog.ReadyForTurnIn=oldWP,oldPOI,oldReady
    GetLocale,UnitFactionGroup=oldLocale,oldSide
    AT.ObservedQuestTurnIns,AT.NQTDB,AT.GetRankQuestNPCMacro=oldPack,oldDB,oldBuilder
    AT.RefreshQuestHUD()
    print("PASS six witnessed turn-in object labels preserve existing routes and native pins, never show NPC targets")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {947,"Cave Mushrooms",5270,381215,1,"Death Cap",11713,"Death Cap"},
        {982,"Deep Ocean, Vast Sea",12191,381026,1,"Silver Dawning's Lockbox",175165,"Silver Dawning's Lockbox"},
        {982,"Deep Ocean, Vast Sea",12192,381027,1,"Mist Veil's Lockbox",175166,"Mist Veil's Lockbox"},
        {5213,"The Active Agent",13176,382804,1,"Scourge Data",176249,"Scourge Data"},
        {6123,"Gathering the Cure",15851,383542,12,"Lunar Fungus",177750,"Lunar Fungal Bloom"},
        {96403,"Important Heirlooms",274289,473157,8,"Dwarven Heirloom",nil,"Dwarven Heirloom"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption==name and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS six exact witnessed object pickup hints, no corpse target or percentage and completion guards")
end

do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[5621]
    local keys={ "GetQuestObjectiveNPC", "GetQuestMobDisplayID", "GetQuestKillMobName", "GetQuestCombatSources", "NQTDB", "SetQuestMobTarget" }
    local saved, s = {}, {}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Shaya treatment must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    entries[5],dest[5621]={questID=5621,title="Garments of the Moon"},1
    local o={type="monster",text="Heal and fortify Sentinel Shaya: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==5621 then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText("5621")
    local row=assert(find("Garments of the Moon"))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==12429 and icon.displayID==12476,
        "missing pinned 71139 Sentinel Shaya treatment portrait")
    assert(hit and hit.shown and hit.npcObjective==1)
    icon.scripts.OnClick(icon,"LeftButton")
    o.objectiveID,o.npcID=382626,12429
    assert(s.GetQuestObjectiveNPC(5621,o,o.text)=="Sentinel Shaya")
    assert(not s.GetQuestKillMobName(5621,o,o.text) and not s.GetQuestCombatSources(5621,o,o.text))
    o.npcID=12430
    assert(not s.GetQuestObjectiveNPC(5621,o,o.text),"contradictory NPC must not resolve")
    o.npcID=nil
    o.finished=true
    AT.RefreshQuestHUD()
    assert(not icon.shown and not hit.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[5621]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Sentinel Shaya exact treatment portrait, no combat macro and completion guard")
end

do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[92849]
    local keys={ "GetQuestObjectiveNPC", "GetQuestMobDisplayID", "GetQuestKillMobName", "GetQuestCombatSources", "NQTDB", "SetQuestMobTarget" }
    local saved, s = {}, {}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Fillion discovery must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    entries[5],dest[92849]={questID=92849,title="The Missing Scholar"},1
    local o={type="talkTo",text="Find Fillion Flamebreeze: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==92849 then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText("92849")
    local row=assert(find("The Missing Scholar"))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==253002 and icon.displayID==137707,
        "missing pinned 71139 Fillion Flamebreeze discovery portrait")
    assert(hit and hit.shown and hit.npcObjective==1)
    icon.scripts.OnClick(icon,"LeftButton")
    o.objectiveID,o.npcID=465686,253002
    assert(s.GetQuestObjectiveNPC(92849,o,o.text)=="Fillion Flamebreeze")
    assert(not s.GetQuestKillMobName(92849,o,o.text) and not s.GetQuestCombatSources(92849,o,o.text))
    o.npcID=253281
    assert(not s.GetQuestObjectiveNPC(92849,o,o.text),"contradictory NPC must not resolve")
    local carry={type="monster",objectiveID=465687,npcID=253281,text="Carry Fillion Flamebreeze to safety while avoiding enemies: 0/1"}
    assert(not s.GetQuestObjectiveNPC(92849,carry,carry.text) and not s.GetQuestKillMobName(92849,carry,carry.text))
    o.npcID=nil
    o.finished=true
    AT.RefreshQuestHUD()
    assert(not icon.shown and not hit.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[92849]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Fillion Flamebreeze exact discovery portrait, no combat macro and completion guard")
end

do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[99214]
    local keys={"GetQuestObjectiveNPC","GetQuestMobDisplayID","GetQuestKillMobName","GetQuestCombatSources","NQTDB","SetQuestMobTarget"}
    local saved,s={},{}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Mount inspection must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    entries[5],dest[99214]={questID=99214,title="An Epic Ride"},1
    local mounts={{"Swift Stormsaber",479641,276730,14632},{"Swift Mistsaber",479642,276731,14332},{"Swift Frostsaber",479643,276732,14331}}
    local objectives={}
    for i,m in ipairs(mounts) do objectives[i]={type="talkTo",text=m[1]..": 0/1",finished=false} end
    C_QuestLog.GetQuestObjectives=function(id) if id==99214 then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText("99214")
    local row=assert(find("An Epic Ride"))
    for i,m in ipairs(mounts)do
        local name,oid,npc,display=unpack(m)
        local icon,hit=row.objectiveMobIcons[i],row.objectiveMobHits[i]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display,"missing exact An Epic Ride inspection portrait: "..name)
        assert(hit and hit.shown and hit.npcObjective==i and hit.objectiveAction=="exact", "inspection hit "..i.." got "..tostring(hit and hit.npcObjective))
        icon.scripts.OnClick(icon,"LeftButton")
        local o=objectives[i]
        o.objectiveID,o.npcID=oid,npc
        assert(s.GetQuestObjectiveNPC(99214,o,o.text)==name)
        assert(not s.GetQuestKillMobName(99214,o,o.text) and not s.GetQuestCombatSources(99214,o,o.text))
        o.npcID=mounts[(i%3)+1][3]
        assert(not s.GetQuestObjectiveNPC(99214,o,o.text),"another mount may not satisfy this inspection")
        o.npcID=npc
    end
    for _,o in ipairs(objectives)do o.finished=true end
    AT.RefreshQuestHUD()
    for i=1,#mounts do assert(not row.objectiveMobIcons[i].shown and not row.objectiveMobHits[i].shown) end
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[99214]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS An Epic Ride three exact noncombat mount inspection portraits and completion guard")
end

for _, qid in ipairs({92640,93159}) do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[qid]
    local keys={"GetQuestObjectiveNPC","GetQuestMobDisplayID","GetQuestKillMobName","GetQuestCombatSources","NQTDB","SetQuestMobTarget"}
    local saved,s={},{}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Dialogue must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    local title=qid==92640 and "Desperate Times" or "The Strange Hermit"
    entries[5],dest[qid]={questID=qid,title=title},1
    local actors=qid==92640 and {
      {"Valennia Stormfist",465840,252383,137871,"Speak with Valennia Stormfist"},
      {"Ayessa Dawnsinger",465809,251968,137633,"Recruit the Windshapers"},
      {"Elaadrin Evengale",465810,252475,138152,"Recruit the High Order"},
    } or {{"Strange Hermit",466251,251684,137165,"Learn more about the Strange Hermit"}}
    local objectives={}
    for i,m in ipairs(actors) do objectives[i]={type="monster",text=m[5]..": 0/1",finished=false} end
    C_QuestLog.GetQuestObjectives=function(id) if id==qid then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(qid))
    local row=assert(find(title))
    for i,m in ipairs(actors)do
        local name,oid,npc,display=unpack(m)
        local icon,hit=row.objectiveMobIcons[i],row.objectiveMobHits[i]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display, "missing exact witnessed dialogue portrait: "..name)
        assert(hit and hit.shown and hit.npcObjective==i and hit.objectiveAction=="exact")
        icon.scripts.OnClick(icon,"LeftButton")
        local o=objectives[i]
        o.objectiveID,o.npcID=oid,npc
        assert(s.GetQuestObjectiveNPC(qid,o,o.text)==name)
        assert(not s.GetQuestKillMobName(qid,o,o.text) and not s.GetQuestCombatSources(qid,o,o.text))
        o.npcID=npc+900000
        assert(not s.GetQuestObjectiveNPC(qid,o,o.text),"contradictory actor may not satisfy this dialogue")
        o.npcID=npc
    end
    for _,o in ipairs(objectives)do o.finished=true end
    AT.RefreshQuestHUD()
    for i=1,#actors do assert(not row.objectiveMobIcons[i].shown and not row.objectiveMobHits[i].shown) end
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[qid]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed noncombat recruitment or Hermit dialogue, contradictory NPC and completion guards")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {98396,"The Great Cat Spirit",280502,477548,1,"Relic of the Fang",672821,"Relic of the Fang"},
        {98396,"The Great Cat Spirit",280679,477549,1,"Relic of the Claw",673093,"Relic of the Claw"},
        {98396,"The Great Cat Spirit",280680,477550,1,"Relic of the Silent Shadow",673094,"Relic of the Silent Shadow"},
        {98404,"The Great Windborne Cat Spirit",280502,477555,1,"Relic of the Fang",672821,"Relic of the Fang"},
        {98404,"The Great Windborne Cat Spirit",280679,477556,1,"Relic of the Claw",673093,"Relic of the Claw"},
        {98404,"The Great Windborne Cat Spirit",280680,477557,1,"Relic of the Silent Shadow",673094,"Relic of the Silent Shadow"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption==name and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        assert(not s.GetQuestLootObjectName(98405,item), "the other Great Cat Spirit sibling has no relic binding")
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS six witnessed object pickups in the distinct Cat Spirit and Windborne quests; unrelated Cat Spirit sibling unchanged")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {5243,"Houses of the Holy",13180,383381,5,"Stratholme Holy Water",181085,"Stratholme Supply Crate"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption==name and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({7642,97179}) do assert(not s.GetQuestLootObjectName(other,item), "unattributed sibling stays unchanged") end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Stratholme Holy Water exact crate for Houses of the Holy, separate Collection of Goods quests unchanged")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {4284,"Crystals of Power",11184,383625,7,"Blue Power Crystal",164778,"Blue Power Crystal"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption==name and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({11185,11186,11188}) do assert(not s.GetQuestLootObjectName(q,other), "unwitnessed other crystal colors stay unchanged") end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Blue Power Crystal exact native object and current-build loot, other colors unchanged")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {4763,"The Blackwood Corrupted",380359,12355,"Talisman of Corruption","Fill the bowl at Auberdine's moonwell. Gather fruit, nuts, and grain from the northern camps, then place the mixed bowl by the bonfire near Cliffspring River",12346},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/1",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing exact Blackwood summoning preparation "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==tool)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Blackwood bowl preparation on the exact talisman objective, mismatch and completion guards")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {7067,"The Pariah's Instructions",383776,17758,"Amulet of Union","Use a Khan gem to combine all five gems with the Amulet of Spirits",17761},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/1",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Amulet of Union transformation "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==tool)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS Amulet of Union crafting instructions on the exact quest objective, mismatch and completion guards")
end

do
    local q=92753
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Destruction in Deadmines"},1
    local o={type="monster",text="Explosives placed: 0/1",finished=false}
    local separate={type="item",text="Extra-Destructive Explosives: 0/1",itemID=254553,finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o,separate} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Destruction in Deadmines"))
    local detail="Plant the Extra-Destructive Explosives by the hidden forge in the Deadmines"
    assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Deadmines forge objective guidance")
    assert(not row.objectives[2].text:find(detail,1,true),"separate possession objective must stay unchanged")
    assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
    o.objectiveID,o.objectID=465741,253370
    assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    assert(not s.GetQuestKillMobName(q,o,o.text) and not s.GetQuestCombatSources(q,o,o.text))
    o.objectID=253371;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectID=253370
    o.itemID=254553;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.itemID=nil
    assert(not s.GetQuestObjectiveAcquisitionHint(q,254553,separate))
    o.finished=true;AT.RefreshQuestHUD(); assert(not row.objectives[1].text:find(detail,1,true))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed Deadmines forge action on placement objective only; completion and conflicting IDs")
end

for _,p in ipairs({{"Western",471842,263435},{"Eastern",471843,263436}}) do
    local q=96018
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Powering the Pylons"},1
    local o={type="monster",text=p[1].." pylon repaired: 0/1",finished=false}
    local separate={type="item",text="Pile of Pylon Parts: 0/1",itemID=271882,finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o,separate} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Powering the Pylons"))
    local detail="Collect Ancient Mana Crystals with the Mana Sieve, then use the Pile of Pylon Parts at the "..p[1]:lower().." pylon"
    assert(row.objectives[1].text:find(detail,1,true),"missing witnessed pylon repair guidance: "..p[1].."")
    assert(not row.objectives[2].text:find(detail,1,true),"separate possession objective must stay unchanged")
    assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
    o.objectiveID,o.objectID=p[2],p[3]
    assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    assert(not s.GetQuestKillMobName(q,o,o.text) and not s.GetQuestCombatSources(q,o,o.text))
    o.objectID=p[1]=="Western" and 263436 or 263435;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectID=p[3]
    o.itemID=271882;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.itemID=nil
    assert(not s.GetQuestObjectiveAcquisitionHint(q,271882,separate))
    assert(s.GetQuestLootObjectName(q,255662)=="Mana Sieve","existing Mana Sieve pickup remains")
    o.finished=true;AT.RefreshQuestHUD(); assert(not row.objectives[1].text:find(detail,1,true))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed repair action on exact pylon only; completion and conflicting IDs")
end

do
    local q=93404
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Rot and Regret"},1
    local o={type="monster",text="Woodwyrd extinguished: 0/1",finished=false}
    local separate={type="item",text="Vial of Earth Song Water: 0/1",itemID=258296,finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o,separate} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Rot and Regret"))
    local detail="Use the Vial of Earth Song Water on Woodwyrd at the Forlorn Gardens in Desolace"
    assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Woodwyrd extinguishing guidance")
    assert(not row.objectives[2].text:find(detail,1,true),"separate possession objective must stay unchanged")
    assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
    o.objectiveID,o.objectID=466929,255638
    assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    assert(not s.GetQuestKillMobName(q,o,o.text) and not s.GetQuestCombatSources(q,o,o.text))
    o.objectID=255639;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectID=255638
    o.itemID=258296;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.itemID=nil
    assert(not s.GetQuestObjectiveAcquisitionHint(q,258296,separate))
    assert(s.GetQuestLootObjectName(q,258296)=="Earth Song Splash","existing Maraudon water source unaffected")
    o.finished=true;AT.RefreshQuestHUD(); assert(not row.objectives[1].text:find(detail,1,true))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed Woodwyrd water use, separate collection unchanged; completion and conflicting IDs")
end

do
    local q=7029
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Vyletongue Corruption"},1
    local o={type="monster",text="Vylestem Vines healed: 0/8",finished=false}
    local separate={type="item",text="Filled Cerulean Vial: 0/1",itemID=17696,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o,separate} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Vyletongue Corruption"))
    local detail="Fill the vial at Maraudon's orange crystal pool, then use it on the vines to summon a Noxxious Scion"
    assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Vylestem preparation beside the combat portrait")
    assert(not row.objectives[2].text:find(detail,1,true))
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==13696 and icon.displayID==13749)
    icon.scripts.OnClick(icon,"LeftButton"); assert(target=="Noxxious Scion")
    assert(not row.objectives[1].text:find("%%"))
    o.objectiveID,o.objectID=383835,13696
    assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    o.objectID=13697;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectID=13696
    assert(not s.GetQuestObjectiveAcquisitionHint(7041,nil,o))
    assert(not s.GetQuestObjectiveAcquisitionHint(q,17696,separate))
    o.finished=true;AT.RefreshQuestHUD();assert(not row.objectives[1].text:find(detail,1,true))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Vylestem preparation retains the exact Noxxious Scion portrait and macro")
end

do
    local q=924
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="The Demon Seed"},1
    local o={type="gameObject",text="Destroy the Demon Seed: 0/1",finished=false}
    local separate={type="item",text="Flawed Power Stone: 0/1",itemID=4986,finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("The Demon Seed"))
    local detail="Bring a Flawed Power Stone to the Altar of Fire atop Dreadmist Peak before it expires"
    assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Demon Seed altar guidance")
    assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
    o.objectiveID,o.objectID=380688,3525
    assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    assert(not s.GetQuestKillMobName(q,o,o.text) and not s.GetQuestCombatSources(q,o,o.text))
    o.objectID=3526;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectID=3525
    o.itemID=4986;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.itemID=nil
    assert(not s.GetQuestObjectiveAcquisitionHint(q,4986,separate))
    o.type="object";assert(s.GetQuestObjectiveAcquisitionHint(q,nil,o)==detail)
    o.type="monster";assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.type="gameObject"
    o.objectiveID=380689;assert(not s.GetQuestObjectiveAcquisitionHint(q,nil,o));o.objectiveID=380688
    assert(not s.GetQuestObjectiveAcquisitionHint(926,nil,o))
    o.finished=true;AT.RefreshQuestHUD(); assert(not row.objectives[1].text:find(detail,1,true))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed Demon Seed stone action on the Altar of Fire only; completion and conflicting IDs")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {78127,"The Dalaran Digest",209844,443949,1,"The Dalaran Digest, Vol. 23",409501,"Dalaran Digest"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption:find(name,1,true) and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({78142,78143}) do assert(not s.GetQuestLootObjectName(other,item), "other books must not inherit this source") end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Dalaran Digest library book object observed in current build")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {78143,"Secrets of the Dreamers",209846,443982,1,"Secrets of the Dreamers",409692,"Scrolls"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption:find(name,1,true) and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({78142,78127}) do assert(not s.GetQuestLootObjectName(other,item), "other books must not inherit this source") end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Secrets of the Dreamers exact Scrolls pickup observed in current build")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {84398,"A Study of the Light",228135,452524,1,"A Study of the Light",463207,"Book"},
        {84400,"The Knight and the Lady",228138,452526,1,"The Knight and the Lady",463208,"Book"},
        {84402,"Necromancy 101",228141,452528,1,"Necromancy 101",463211,"Book"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption:find(name,1,true) and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({84398,84400,84402,78127}) do if other~=q then assert(not s.GetQuestLootObjectName(other,item),"same object label cannot leak across book quests") end end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Three distinct Plaguelands library books show exact witnessed pickup despite shared object label")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {79097,"Baxtan: On Destructive Magics",208800,445451,1,"Baxtan: On Destructive Magics",407566,"Goblin Tome"},
        {79535,"Basilisks: Should Petrification be Feared?",213165,446383,1,"Basilisks: Should Petrification be Feared?",421526,"Research Notes"},
    }) do
        local q,title,item,oid,need,caption,object,name=unpack(f,1,8)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
        AT.RefreshQuestHUD()
        local search
        for _,o in ipairs(objs)do if o.kind=="EditBox" then search=o;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title),"object pickup quest absent "..q)
        local expected=caption:find(name,1,true) and "Loot object" or "Loot: "..name
        assert(row.objectives[1].text:find(expected,1,true),"missing pinned object pickup "..q..":"..item)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local text,objectID=s.GetQuestLootObjectName(q,item)
        assert(text==name and objectID==object,"identical heirloom variants have no unique ID")
        for _,other in ipairs({79097,79535,79093,78127}) do if other~=q then assert(not s.GetQuestLootObjectName(other,item),"book sources cannot leak across quest item IDs") end end
        assert(not s.GetQuestLootObjectName(q,item+100))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(expected,1,true))
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.RefreshQuestHUD()
    print("PASS Exact Goblin Tome and Research Notes show witnessed sources without corpse or drop rate")
end

do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[93739]
    local keys={ "GetQuestObjectiveNPC", "GetQuestMobDisplayID", "GetQuestKillMobName", "GetQuestCombatSources", "NQTDB", "SetQuestMobTarget" }
    local saved, s = {}, {}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Nazgrel instructions must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    entries[5],dest[93739]={questID=93739,title="Exploring the Horde"},1
    local o={type="monster",text="Obtain Instructions from Nazgrel: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id) if id==93739 then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText("93739")
    local row=assert(find("Exploring the Horde"))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==3230 and icon.displayID==1872,
        "missing pinned 71139 Nazgrel dialogue portrait")
    assert(hit and hit.shown and hit.npcObjective==1 and hit.objectiveAction=="exact")
    icon.scripts.OnClick(icon,"LeftButton")
    o.objectiveID,o.npcID=467266,3230
    assert(s.GetQuestObjectiveNPC(93739,o,o.text)=="Nazgrel")
    assert(not s.GetQuestKillMobName(93739,o,o.text) and not s.GetQuestCombatSources(93739,o,o.text))
    o.npcID=3231
    assert(not s.GetQuestObjectiveNPC(93739,o,o.text),"contradictory NPC must not resolve")
    assert(not s.GetQuestObjectiveNPC(93737,o,o.text),"Alliance sibling must not inherit Nazgrel")
    assert(s.GetQuestObjectiveNPC(93739,{type="talkTo"},"Speak with Vol'jin: 0/1")=="Vol'jin")
    assert(s.GetQuestObjectiveNPC(93739,{type="talkTo"},"Speak with Cairne Bloodhoof: 0/1")=="Cairne Bloodhoof")
    o.npcID=nil
    o.finished=true
    AT.RefreshQuestHUD()
    assert(not icon.shown and not hit.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[93739]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Nazgrel exact dialogue portrait, no combat macro and completion guard")
end

for _, qid in ipairs({92679,93739}) do
    local old, orig, locale, prior = entries[5], C_QuestLog.GetQuestObjectives, GetLocale, dest[qid]
    local keys={"GetQuestObjectiveNPC","GetQuestMobDisplayID","GetQuestKillMobName","GetQuestCombatSources","NQTDB","SetQuestMobTarget"}
    local saved,s={},{}
    for _,m in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..m..".lua"))("NQT",s) end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
    AT.SetQuestMobTarget=function() error("Dialogue must not configure a combat macro") end
    GetLocale=function()return "enUS" end
    local title=qid==92679 and "Blood Tithe" or "Exploring the Horde"
    entries[5],dest[qid]={questID=qid,title=title},1
    local actors=qid==92679 and {
        {"Alvarion Windfield",465403,252448,144573,"Listen to Alvarion Windfield's Story"},
    } or {{"Lady Sylvanas Windrunner",479027,10181,11657,"Speak with Lady Sylvanas Windrunner"}}
    local objectives={}
    for i,m in ipairs(actors) do objectives[i]={type="monster",text=m[5]..": 0/1",finished=false} end
    C_QuestLog.GetQuestObjectives=function(id) if id==qid then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs) do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(qid))
    local row=assert(find(title))
    for i,m in ipairs(actors)do
        local name,oid,npc,display=unpack(m)
        local icon,hit=row.objectiveMobIcons[i],row.objectiveMobHits[i]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display, "missing exact witnessed dialogue portrait: "..name)
        assert(hit and hit.shown and hit.npcObjective==i and hit.objectiveAction=="exact")
        icon.scripts.OnClick(icon,"LeftButton")
        local o=objectives[i]
        o.objectiveID,o.npcID=oid,npc
        assert(s.GetQuestObjectiveNPC(qid,o,o.text)==name)
        assert(not s.GetQuestKillMobName(qid,o,o.text) and not s.GetQuestCombatSources(qid,o,o.text))
        o.npcID=npc+900000
        assert(not s.GetQuestObjectiveNPC(qid,o,o.text),"contradictory actor may not satisfy this dialogue")
        o.npcID=npc
    end
    if qid==92679 then
        assert(s.GetQuestObjectiveNPC(qid,{type="talkTo"},"Find Aamelia Windfield: 0/1")=="Aamelia Windfield")
    else
        assert(s.GetQuestObjectiveNPC(qid,{type="monster"},"Obtain Instructions from Nazgrel: 0/1")=="Nazgrel")
        assert(s.GetQuestObjectiveNPC(qid,{type="talkTo"},"Speak with Vol'jin: 0/1")=="Vol'jin")
        assert(s.GetQuestObjectiveNPC(qid,{type="talkTo"},"Speak with Cairne Bloodhoof: 0/1")=="Cairne Bloodhoof")
    end
    for _,o in ipairs(objectives)do o.finished=true end
    AT.RefreshQuestHUD()
    for i=1,#actors do assert(not row.objectiveMobIcons[i].shown and not row.objectiveMobHits[i].shown) end
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[qid]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Alvarion or Sylvanas dialogue, preserves sibling steps, guarded noncombat click")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {92109,"My First Alchemy Set",464213,2447,"Peacebloom","Herbalism: gather Peacebloom or Wilted Peacebloom",999001},
        {92109,"My First Alchemy Set",464214,765,"Silverleaf","Herbalism: gather Silverleaf or Stunted Silverleaf",999002},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/5",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Alchemy herb source "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==nil)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,3371,{type="item",text="Empty Vials: 0/5"}))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,2447,{type="item",text="Silverleaf: 0/5"}))
        assert(not (data.NQTDB.ContainerOnlyQuestItems[q] or {})[item],"do not restrict how these common herbs can be obtained")
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact herb gathering sources, preserve generic trade/vendor items and objective scope")
end

do
    local q=1125
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="The Spirits of Southwind"},1
    local specs={{"Tortured Druid",381245,12178,12269},{"Tortured Sentinel",381246,12179,12270}}
    local rows={}
    for i,a in ipairs(specs)do rows[i]={type="monster",text=a[1].." slain: 0/8",finished=false} end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return rows end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("The Spirits of Southwind"))
    for i,a in ipairs(specs)do
        local name,oid,npc,display=unpack(a)
        local icon=row.objectiveMobIcons[i]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display, "missing pinned Southwind combat portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton"); assert(target==name)
        local o=rows[i]
        o.objectiveID,o.objectID=oid,npc
        local names=s.GetQuestCombatSources(q,o,o.text);assert(names and names[1]==name and #names==1)
        o.objectID=specs[(i%2)+1][3];assert(not s.GetQuestCombatSources(q,o,o.text));o.objectID=npc
        o.objectiveID=specs[(i%2)+1][2];assert(not s.GetQuestCombatSources(q,o,o.text));o.objectiveID=oid
        o.text=name..": 0/8";assert(s.GetQuestCombatSources(q,o,o.text))
        o.type="talkTo";assert(not s.GetQuestCombatSources(q,o,o.text));o.type="monster"
        o.finished=true
    end
    AT.RefreshQuestHUD();assert(not row.objectiveMobIcons[1].shown and not row.objectiveMobIcons[2].shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Southwind exact Druid and Sentinel portraits, correct click, and identity/type controls")
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {6123,"Gathering the Cure",383541,2449,"Earthroot","Herbalism: gather Earthroot",15851},
        {6128,"Gathering the Cure",383678,2449,"Earthroot","Herbalism: gather Earthroot",15852},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/5",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing witnessed Gathering the Cure Earthroot source "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==nil)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,tool,{type="item",text="Earthroot: 0/5"}))
        local sibling=q==6123 and 6128 or 6123
        assert(not data.GetQuestObjectiveAcquisitionHint(sibling,item,{type="item",text="Earthroot: 0/5",objectiveID=oid}))
        if q==6123 then assert(data.GetQuestLootObjectName(q,tool)=="Lunar Fungal Bloom") end
        assert(not (data.NQTDB.ContainerOnlyQuestItems[q] or {})[item],"do not restrict how these common herbs can be obtained")
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS exact Earthroot sources in both Gathering the Cure variants; keeps fungal pickup")
end

do
    local q,item=6128,15852
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Gathering the Cure"},1
    local o={type="item",itemID=item,objectiveID=383679,text="Kodo Horn: 0/5",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Gathering the Cure"))
    local specs={{"Lost Barrens Kodo",3234,10918},{"Barrens Kodo",3236,1453}}
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact Kodo Horn source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    assert(not s.GetKnownQuestDropItem(6123,"Kodo Horn"),"Alliance Gathering the Cure has no Kodo Horn objective")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown and row.objectiveMobIcons[2].shown,"preserve ordinary completed item-row presentation")
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS both exact native Barrens Kodo sources with unchanged Lost Barrens Kodo and no estimated rates")
end

do
    local q,item=7028,17684
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title="Twisted Evils"},1
    local o={type="item",itemID=item,objectiveID=383740,text="Theradric Crystal Carving: 0/25",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find("Twisted Evils"))
    local specs={{"Celebrian Dryad",11793,11714},{"Vile Larva",12218,12346},{"Barbed Lasher",12219,12347},{"Constrictor Vine",12220,12348},{"Creeping Sludge",12222,14350},{"Noxxion",13282,11172},{"Noxxious Scion",13696,13749}}
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing verified Maraudon carving source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    local names=s.GetQuestDropMobNames(item,q)
    local supplemental=s.ObservedQuestCorpseSupplements and s.ObservedQuestCorpseSupplements[q]
    supplemental=supplemental and supplemental[item]
    assert(#names==(supplemental and 26 or 8)
        and table.concat(names,","):find("The Nameless Prophet",1,true),"retain exact old and current-era source census")
    local expectedNew={11790,11791,11792,11794,12201,12203,12206,12207,12216,12221,12223,12224,12225,12236,12237,12258,13596,13601}
    local actualNew={}
    for _,name in ipairs(names)do
        local _,id=s.GetQuestMobDisplayID(name,true,q,item)
        assert(id,"exact creature identity remains available")
        actualNew[id]=true
    end
    if supplemental then assert(#supplemental==18,"only the verified in-instance additions") end
    for i,id in ipairs(expectedNew)do
        assert((actualNew[id]==true)==(supplemental~=nil),"exact archived before/after presence for "..id)
        if supplemental then assert(supplemental[i]==id,"exact signed source order") end
    end
    assert(not actualNew[11688],"never add the outdoor Cursed Centaur")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS seven witnessed Maraudon carvings portraits and clicks with no estimated rates")
end

for _,p in ipairs({
    {214,915,380017,10,"Red Silk Bandanas","Red Silk Bandana",{{"Defias Watchman",1725,184},{"Defias Digger",824,556},{"Defias Worker",1727,341}}},
    {5212,13174,382779,20,"The Flesh Does Not Lie","Plagued Flesh Sample",{{"Plague Ghoul",10405,559},{"Ghoul Ravener",10406,10626},{"Fleshflayer Ghoul",10407,414},{"Crypt Crawler",10412,6841},{"Venom Belcher",10417,12819},{"Shrieking Banshee",10463,10728},{"Mangled Cadaver",10382,4631}}},
    {96334,274028,472865,8,"Blood Red Bandanas","Blood Red Bandana",{{"Alcaz Chaplain",255262,138722},{"Renegade Conjurer",255364,2561},{"Defias Bounty Hunter",255309,138839},{"Overseer Wrex",255391,7914}}},
}) do
    local q,item,oid,need,title,itemName,specs=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing verified dungeon item source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    if q==96334 then
        local names=s.GetQuestDropMobNames(item,q)
        assert(table.concat(names,","):find("Alcaz Jailer",1,true))
        local art,id,shared=s.GetQuestMobDisplayID("Alcaz Jailer",true,q,item)
        assert(art==138843 and id==nil and shared, "keep ambiguous jailer identity unresolved")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact observed dungeon item sources, prior names and no fabricated rates: "..q)
end

do
    local old,orig,locale=entries[5],C_QuestLog.GetQuestObjectives,GetLocale
    local previous=AT.GetQuestObjectiveAcquisitionHint
    local data={}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",data) end
    AT.GetQuestObjectiveAcquisitionHint=data.GetQuestObjectiveAcquisitionHint
    GetLocale=function()return "enUS" end
    for _,f in ipairs({
        {8503,"The Alliance Needs Stranglekelp!",384087,3820,"Stranglekelp","Herbalism: gather Stranglekelp",2447},
        {8549,"The Horde Needs Peacebloom!",381424,2447,"Peacebloom","Herbalism: gather Peacebloom or Wilted Peacebloom",3820},
    }) do
        local q,title,oid,item,caption,detail,tool=unpack(f)
        local prior=dest[q]
        entries[5],dest[q]={questID=q,title=title},1
        local o={type="item",text=caption..": 0/20",finished=false}
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end;return orig(id) end
        AT.RefreshQuestHUD()
        local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
        assert(search):SetText(tostring(q))
        local row=assert(find(title))
        assert(row.objectives[1].text:find(detail,1,true),"missing witnessed War Effort gathering source "..q)
        assert(not row.objectives[1].text:find("%%") and (not row.objectiveMobHits[1] or not row.objectiveMobHits[1].shown))
        local hint,supplied=data.GetQuestObjectiveAcquisitionHint(q,item,o)
        assert(hint==detail and supplied==nil)
        o.objectiveID,o.objectId=oid,item
        assert(data.GetQuestObjectiveAcquisitionHint(q,item,o)==detail)
        o.objectId=tool;assert(not data.GetQuestObjectiveAcquisitionHint(q,item,o))
        o.objectId=nil;assert(not data.GetQuestObjectiveAcquisitionHint(q+1,item,o))
        o.finished=true;AT.RefreshQuestHUD()
        assert(not row.objectives[1].text:find(detail,1,true))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,tool,{type="item",text=caption..": 0/20"}))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,item,{type="item",text=caption..": 0/5"}))
        assert(not data.GetQuestObjectiveAcquisitionHint(q,item,{type="item",text=caption..": 0/20",objectiveID=oid+1}))
        assert(data.GetQuestObjectiveAcquisitionHint(92109,2447,{type="item",text="Peacebloom: 0/5"}))
        assert(not (data.NQTDB.ContainerOnlyQuestItems[q] or {})[item],"do not restrict how these common herbs can be obtained")
        search.scripts.OnEscapePressed(search)
        dest[q]=prior
    end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale=old,orig,locale
    AT.GetQuestObjectiveAcquisitionHint=previous
    AT.RefreshQuestHUD()
    print("PASS two exact war-effort gathering sources, no exclusivity and existing Alchemy unaffected")
end

for _,p in ipairs({
    {87760,280686,477500,1,"Holy Diver","Rod of Deep Dominion",{{"Stormscale Beastmistress",271903,4975}}},
    {81919,220213,448994,1,"Brought to Heel","Fel Lifeblood",{{"Calefactus the Unleashed",221740,118830}}},
}) do
    local q,item,oid,need,title,itemName,specs=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native named item source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    assert(not s.GetQuestDropMobNames(220216,q),"separate supplied tool is not a source for the fel lifeblood")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native NPC source in "..title..", distinct from supplied tool and no rates")
end

for _,p in ipairs({
    {92859,281241,477789,5,"Shroud of the Winter Wilds","Chillwind Chimaera Fur",{{"Fledgling Chillwind",7447,10807},{"Chillwind Chimaera",7448,10810},{"Chillwind Ravager",7449,10809}}},
    {92859,281242,477790,5,"Shroud of the Winter Wilds","Winterspring Owl Feather",{{"Winterspring Owl",7455,6212},{"Winterspring Screecher",7456,10833}}},
}) do
    local q,item,oid,need,title,itemName,specs=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing native Winterspring collection portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    local other=item==281241 and 281242 or 281241
    local otherNames=s.GetQuestDropMobNames(other,q)
    for _,m in ipairs(specs) do
        assert(not otherNames or not table.concat(otherNames,";"):find(m[1],1,true),"owl and chimaera sources stay distinct")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Winterspring collection portraits and separate macro sources for item "..item)
end

for _,p in ipairs({
    {88809,280608,459134,12,"Preserving Eldarath","Eldarath Relic",{{"Spitelash Siren",6195,11266}}},
}) do
    local q,item,oid,need,title,itemName,specs=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing native Eldarath Relic collection portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(not row.objectives[1].text:find("%%"),"native quest-item association does not establish odds")
    local otherNames=s.GetQuestDropMobNames(280610,q)
    assert(not otherNames or not table.concat(otherNames,";"):find("Spitelash Siren",1,true),"Lord Sarthiss' Head has an independent source")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS native Eldarath Relic exact Siren portrait and target, no rate or crossover")
end

for _,p in ipairs({
    {156,1598,380959,8,"Gather Rot Blossoms","Rot Blossom",{{"Skeletal Fiend",531,7550}},{"Skeletal Horror"}},
    {907,5143,381220,3,"Enraged Thunder Lizards","Thunder Lizard Blood",{{"Stormhide",3238,1539}},{"Stormsnout","Thunderhead"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact named native quest source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==(item==5143 and "14" or nil),"existing item rate must not change when adding a portrait")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve original sources") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native source, existing targets and no rate for "..title)
end

for _,p in ipairs({
    {983,5385,381048,6,"Buzzbox 827","Crawler Leg",{{"Tide Crawler",2232,979},{"Encrusted Tide Crawler",2233,9566},{"Reef Crawler",2235,981},{"Raging Reef Crawler",2236,1001}},{"Pygmy Tide Crawler","Young Reef Crawler"}},
    {1001,5412,381212,3,"Buzzbox 411","Thresher Eye",{{"Elder Darkshore Thresher",2187,994}},{"Darkshore Thresher"}},
    {1002,5413,381218,6,"Buzzbox 323","Moonstalker Fang",{{"Moonstalker Matriarch",2071,3031},{"Shadowclaw",2175,3030},{"Moonstalker Sire",2237,11450}},{"Moonstalker","Moonstalker Runt"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact Darkshore Buzzbox source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"new native source must not fabricate odds")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve original sources") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Buzzbox portraits, click targets and prior sources: "..title)
end

for _,p in ipairs({
    {92744,254548,465710,7,"Murloc Gills","Longshore Murloc Gill",{{"Murloc Tidehunter",127,1995},{"Murloc Hunter",458,757},{"Murloc Oracle",517,1079}},{"Murloc Coastrunner","Murloc Minor Oracle","Murloc Netter","Murloc Raider","Murloc Warrior"}},
    {576,3897,380540,1,"Keep An Eye Out","Dizzy's Eye",{{"Bloodsail Raider",1561,793}},{"Bloodsail Swashbuckler"}},
    {587,3910,381086,15,"Up to Snuff","Snuff",{{"Bloodsail Raider",1561,793}},{"Bloodsail Swashbuckler","Captain Keelhaul","Fleet Master Firallon"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native coast quest source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve the original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve original sources") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact coastal source portraits, current collection behavior and prior names: "..title)
end

for _,p in ipairs({
    {490,5220,380608,15,"Bounty: Gnarlpine Furbolg","Gnarlpine Fang",{{"Gnarlpine Ambusher",2152,3024},{"Uruson",14428,6818},{"Grimmaw",14429,1011}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing native Gnarlpine Fang source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve the original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    assert(not names:find("Gnarlpine Defender",1,true),"do not guess other furbolgs by name")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS three exact native Gnarlpine Fang portraits and macro targets")
end

for _,p in ipairs({
    {102,725,380088,8,"Patrolling Westfall","Gnoll Paw",{{"Riverpaw Taskmaster",98,376},{"Riverpaw Mongrel",123,383},{"Riverpaw Brute",124,384},{"Riverpaw Bandit",452,383},{"Riverpaw Herbalist",501,413},{"Sergeant Brashclaw",506,383},{"Riverpaw Shaman",1065,204},{"Riverpaw Miner",1426,374}},{"Riverpaw Gnoll","Riverpaw Scout"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing native Gnoll Paw source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve the original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS eight added exact Westfall Gnoll Paw portraits and macro clicks; original targets preserved")
end

for _,p in ipairs({
    {459,3297,380235,8,"The Woodland Protector","Fel Moss",{{"Grell",1988,6806}},{"Grellkin"}},
    {3521,10639,382368,7,"Iverron's Antidote","Hyacinth Mushroom",{{"Grell",1988,6806},{"Grellkin",1989,3023}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact Shadowglen source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve the original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    if q==3521 then
        local object,objID=s.GetQuestLootObjectName(q,item)
        assert(object=="Hyacinth Mushroom" and objID==152094,"exact independent gather alternative")
        assert(row.objectives[1].text:find("Also loot object",1,true),"actual HUD retains mushroom pickup beside combat portrait")
        local spider=s.GetQuestDropMobNames(10640,q)
        assert(spider and table.concat(spider,";"):find("Webwood Spider",1,true),"unchanged third objective")
        assert(s.GetQuestLootObjectName(q,10641)=="Moonpetal Lily","unchanged second objective")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Shadowglen portrait/macro sources and independent mushroom gathering alternative")
end

for _,p in ipairs({
    {20,3014,380091,10,"Blackrock Menace","Battleworn Axe",{{"Blackrock Champion",435,6044},{"Blackrock Shadowcaster",436,6039},{"Blackrock Tracker",615,6040},{"Blackrock Scout",4064,6038},{"Blackrock Summoner",4463,6030}},{"Blackrock Grunt","Blackrock Outrunner","Blackrock Renegade"}},
    {464,3337,381179,8,"War Banners","Dragonmaw War Banner",{{"Dragonmaw Battlemaster",1037,4912},{"Dragonmaw Infiltrator",271346,146631},{"Dragonmaw Soulbinder",271348,146634},{"Dragonmaw Reclaimer",271351,146635}},{"Dragonmaw Raider","Dragonmaw Bonewarder","Dragonmaw Swamprunner"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native orc source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"verified source identity does not imply a drop rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Orc quest sources/macro clicks, original targets preserved: "..q)
end

for _,p in ipairs({
    {101,1129,381501,10,"The Totem of Infliction","Ghoul Fang",{{"Flesh Eater",3,987},{"Bone Chewer",210,570},{"Brain Eater",570,569}},{"Fetid Corpse","Plague Spreader","Rotted One"}},
    {101,1130,381502,5,"The Totem of Infliction","Vial of Spider Venom",{{"Venom Web Spider",217,955},{"Pygmy Venom Web Spider",539,958},{"Green Recluse",569,2541},{"Naraxis",574,963},{"Carrion Recluse",949,545}},{"Black Widow Hatchling"}},
    {101,2378,381503,10,"The Totem of Infliction","Skeleton Finger",{{"Skeletal Fiend",531,7550},{"Skeletal Warder",785,612},{"Skeletal Healer",787,7555},{"Skeletal Raider",1110,734}},{"Skeletal Horror","Skeletal Mage","Skeletal Warrior"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Totem source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    for _,other in ipairs({1129,1130,2378})do
        if other~=item then
            local otherNames=table.concat(s.GetQuestDropMobNames(other,q) or {},";")
            for _,m in ipairs(specs)do assert(not otherNames:find(m[1],1,true),"no cross-item source leakage") end
        end
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Totem item-specific monster targets and earlier sources: "..item)
end

for _,p in ipairs({
    {97329,277957,475819,1,"Where's the Key?","Primitive Key",{{"Bloodscalp Scout",588,4575},{"Bloodscalp Berserker",597,4579},{"Bloodscalp Witch Doctor",660,4581},{"Bloodscalp Headhunter",671,4580},{"Bloodscalp Beastmaster",699,4576}},{"Bloodscalp Hunter","Bloodscalp Mystic"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Zul\x27kunda key source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"preserve original rate-free display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Zul\x27kunda key monster targets and earlier sources: "..item)
end

for _,p in ipairs({
    {89,2856,380092,5,"The Everstill Bridge","Iron Pike",{{"Redridge Mystic",430,10789},{"Redridge Basher",446,609},{"Ribchaser",14271,500}},{"Redridge Brute"}},
    {89,1013,380093,5,"The Everstill Bridge","Iron Rivet",{{"Redridge Basher",446,609},{"Ribchaser",14271,500}},{"Redridge Brute","Redridge Mystic"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Everstill Bridge material source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==({[2856]="35",[1013]="22"})[item],"preserve prior displayed bridge rate; no rate inferred for new sources")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Everstill Bridge material sources and earlier targets: "..item)
end

for _,p in ipairs({
    {11,782,380027,8,"Riverpaw Gnoll Bounty","Painted Gnoll Armband",{{"Riverpaw Runt",97,10791}},{"Riverpaw Outrunner"}},
    {91,1075,379960,10,"Solomon's Law","Shadowhide Pendant",{{"Shadowhide Darkweaver",429,491},{"Rohh the Silent",947,10792}},{"Shadowhide Brute","Shadowhide Gnoll","Rabid Shadowhide Gnoll","Shadowhide Warrior"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native gnoll bounty source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"native source association does not imply a measured drop rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Elwynn and Redridge gnoll sources and earlier targets: "..item)
end

for _,p in ipairs({
    {153,829,380111,15,"Red Leather Bandanas","Red Leather Bandana",{{"Benny Blaanco",502,4422},{"Defias Pathstalker",121,2336},{"Defias Highwayman",122,2342},{"Defias Knuckleduster",449,2344},{"Defias Renegade Mage",450,4420},{"Defias Footpad",481,2333},{"Defias Pillager",589,2338},{"Defias Raider",6180,4908}},{"Defias Looter","Defias Trapper","Defias Smuggler"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Defias bandana source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"do not infer a new measured bandana drop rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Westfall Defias bandana sources and earlier targets: "..item)
end

for _,p in ipairs({
    {1116,5803,380829,10,"Dream Dust in the Swamp","Speck of Dream Dust",{{"Adolescent Whelp",740,9582},{"Dreaming Whelp",741,621},{"Elder Dragonkin",746,625},{"Lord Captain Wyrmak",14445,7976}},{"Green Wyrmkin","Green Scalebane","Scalebane Captain"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Swamp of Sorrows dream dust source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(not shownRate,"do not infer a new measured dream dust drop rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Swamp of Sorrows dream dust sources and earlier targets: "..item)
end

for _,p in ipairs({
    {3042,9523,382123,20,"Troll Temper","Troll Temper",{{"Chief Ukorz Sandscalp",7267,6439},{"Theka the Martyr",7272,6696},{"Sandfury Executioner",7274,6440},{"Nekrum Gutchewer",7796,6690},{"Sandarr Dunereaver",10080,9291},{"Dustwraith",10081,9292},{"Zerillis",10082,9293}},{"Antu'sul","Ruuzlu","Sandfury Blood Drinker","Sandfury Shadowcaster","Sandfury Shadowhunter","Sandfury Soul Eater","Sandfury Witch Doctor","Zul'Farrak Dead Hero","Zul'Farrak Zombie"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Troll Temper source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior temper drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Zul\x27Farrak temper sources and earlier targets: "..item)
end

for _,p in ipairs({
    {1275,5952,381491,8,"Researching the Corruption","Corrupt Brain Stem",{{"Fallenroot Satyr",4788,2012},{"Fallenroot Rogue",4789,2011},{"Fallenroot Shadowstalker",4798,2014},{"Fallenroot Hellcaller",4799,2021},{"Blackfathom Tide Priestess",4802,4983},{"Blackfathom Sea Witch",4805,4982},{"Blackfathom Myrmidon",4807,4762},{"Lady Sarevess",4831,4979}},{"Blackfathom Oracle"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Blackfathom brain stem source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior brain stem drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Blackfathom brain stem sources and earlier targets: "..item)
end

for _,p in ipairs({
    {95195,268540,473551,10,"Bloodied Insignia","Bloodied Insignia",{{"Skeletal Mage",250624,7550},{"Ghoul",250627,1065},{"Plague Ghoul",250630,559},{"Living Monstrosity",250689,10433},{"Flesh Golem",255109,1693},{"Mangled Cadaver",250623,4631}},{"Fallen Berserker","Fallen Necromancer","Ragged Ghoul"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Bloodied Insignia source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"no measured Bloodied Insignia odds")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Bloodied Insignia sources and earlier targets: "..item)
end

for _,p in ipairs({
    {1445,6181,381339,20,"The Temple of Atal'Hakkar","Fetish of Hakkar",{{"Atal'ai Warrior",5256,7709},{"Atal'ai Witch Doctor",5259,6670},{"Unliving Atal'ai",5267,4771},{"Atal'ai Corpse Eater",5270,4778},{"Atal'ai Deathwalker",5271,4773},{"Atal'ai High Priest",5273,6675},{"Jammal'an the Prophet",5710,6708},{"Ogom the Wretched",5711,6709},{"Zolo",5712,6699},{"Gasher",5713,6698},{"Loro",5714,6700},{"Hukku",5715,6702},{"Zul'Lor",5716,6701},{"Mijan",5717,6707},{"Atal'alarion",8580,7873}},{"Atal'ai Priest","Cursed Atal'ai","Enthralled Atal'ai","Mummified Atal'ai"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Temple fetish source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior Temple fetish drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Atal\x27Hakkar fetish sources and earlier targets: "..item)
end

for _,p in ipairs({
    {1113,5805,381015,20,"Hearts of Zeal","Heart of Zeal",{{"Houndmaster Loksey",3974,2040},{"Herod",3975,2041},{"Scarlet Commander Mograine",3976,2042},{"High Inquisitor Whitemane",3977,2043},{"Scarlet Preserver",4280,2464},{"Scarlet Magician",4282,2512},{"Scarlet Sentry",4283,2520},{"Scarlet Disciple",4285,2505},{"Scarlet Gallant",4287,2463},{"Scarlet Wizard",4300,2525},{"Arcanist Doan",6487,5266}},{"Scarlet Scout"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Scarlet Monastery zeal source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior Heart of Zeal drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Scarlet Monastery zeal sources and earlier targets: "..item)
end

for _,p in ipairs({
    {99,3218,380029,6,"Arugal's Folly","Pyrewood Shackle",{{"Moonrage Watcher",1892,574},{"Moonrage Sentry",1893,564},{"Moonrage Elder",1896,729},{"Pyrewood Armorer",3528,3349},{"Moonrage Armorer",3529,729},{"Moonrage Tailor",3531,729},{"Pyrewood Leatherworker",3532,3365},{"Moonrage Leatherworker",3533,729}},{"Pyrewood Watcher","Pyrewood Sentry","Pyrewood Elder","Pyrewood Tailor"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Pyrewood shackle source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior Pyrewood Shackle drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Pyrewood shackle sources and earlier targets: "..item)
end

for _,p in ipairs({
    {4496,11837,382786,1,"Bungle in the Jungle","Gorishi Scent Gland",{{"Gorishi Wasp",6551,11090},{"Gorishi Worker",6552,11091},{"Gorishi Reaver",6553,11087},{"Gorishi Stinger",6554,11088}},{"Gorishi Tunneler"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Gorishi gland source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior Gorishi gland drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    assert(not names:find("Gorishi Hive Queen",1,true) and not names:find("Gorishi Hive Guard",1,true),"no circular follow-up encounter targets")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Gorishi gland sources and earlier targets: "..item)
end

for _,p in ipairs({
    {821,4893,381056,5,"Chen's Empty Keg","Savannah Lion Tusk",{{"Humar the Pridelord",5828,4424},{"Dishu",5865,1043}},{"Savannah Highmane","Savannah Huntress","Savannah Matriarch","Savannah Patriarch","Savannah Prowler"}},
    {821,4895,381058,1,"Chen's Empty Keg","Thunder Lizard Horn",{{"Stormhide",3238,1539},{"Thunderhead",3239,1538},{"Owatanka",3473,10934},{"Thunderstomp",5832,6085}},{"Stormsnout"}},
    {821,4894,381057,5,"Chen's Empty Keg","Plainstrider Kidney",{},{"Greater Plainstrider","Ornery Plainstrider","Fleeting Plainstrider"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Chen keg ingredient source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==({[4893]="17",[4895]="14"})[item],"preserve prior ingredient drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    for _,other in ipairs({4893,4894,4895})do
        if other~=item then
            local otherNames=table.concat(s.GetQuestDropMobNames(other,q) or {},";")
            for _,m in ipairs(specs)do assert(not otherNames:find(m[1],1,true),"no cross-ingredient source leakage") end
        end
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Chen keg ingredient sources and earlier targets: "..item)
end

for _,p in ipairs({
    {818,4887,380770,4,"A Solvent Spirit","Intact Makrura Eye",{{"Makrura Snapclaw",3105,1248},{"Makrura Elder",3141,1818}},{"Makrura Clacker","Makrura Shellhide"}},
    {818,4888,380771,8,"A Solvent Spirit","Crawler Mucus",{{"Encrusted Surf Crawler",3108,999},{"Corrupted Surf Crawler",3228,1000}},{"Pygmy Surf Crawler","Surf Crawler"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Solvent Spirit ingredient source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==({[4888]="50"})[item],"preserve prior ingredient drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    for _,other in ipairs({4887,4888})do
        if other~=item then
            local otherNames=table.concat(s.GetQuestDropMobNames(other,q) or {},";")
            for _,m in ipairs(specs)do assert(not otherNames:find(m[1],1,true),"no cross-ingredient source leakage") end
        end
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Solvent Spirit ingredient sources and earlier targets: "..item)
end

for _,p in ipairs({
    {2862,9237,382057,10,"War on the Woodpaw","Woodpaw Gnoll Mane",{{"Woodpaw Mystic",5254,10794},{"Woodpaw Reaver",5255,10795},{"Woodpaw Alpha",5258,10793}},{"Woodpaw Mongrel","Woodpaw Trapper","Woodpaw Brute"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Feralas Woodpaw source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior Woodpaw drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Feralas Woodpaw sources and earlier targets: "..item)
end

for _,p in ipairs({
    {1452,6258,381435,3,"Rhapsody's Kalimdor Kocktail","Ironfur Liver",{{"Old Grizzlegut",5352,706}},{"Ironfur Bear","Grizzled Ironfur Bear","Ironfur Patriarch"}},
    {1452,6257,381434,3,"Rhapsody's Kalimdor Kocktail","Roc Gizzard",{},{"Roc","Fire Roc","Searing Roc"}},
    {1452,6259,381436,3,"Rhapsody's Kalimdor Kocktail","Groddoc Liver",{},{"Groddoc Ape","Groddoc Thunderer"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Feralas Ironfur source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"preserve prior ingredient drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    assert(item==6258 or not names:find("Old Grizzlegut",1,true),"no cross-ingredient source leakage")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Kalimdor Kocktail ingredient sources and earlier targets: "..item)
end

do
    local q,parchment,venom,oid=2937,9323,9324,382148
    local title,token="Summoning Shadra","item:9323"
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldObjectives,oldSpecial=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo
    local oldItem,oldBags,oldReady,oldInstance,locale=C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale
    local keys={"SetRankQuestItemTargets","ForeverProvidedQuestUses","GetQuestLootPreparationHint","GetQuestDropMobNames","GetQuestMobDisplayID","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    GetLocale=function()return "enUS" end
    local held,verified,selected=true
    local objective={type="item",itemID=venom,objectiveID=oid,text="Shadra's Venom: 0/1",finished=false}
    entries={{isHeader=true,title=names[1]},{questID=q,title=title}}
    map=1;IsInInstance=function()return false,"none" end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    C_QuestLog.IsOnQuest=function(id)return id==q end
    C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
    C_QuestLog.GetNextWaypoint=function(id)if id==q then return 1,.5,.5 end end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetQuestLogSpecialItemInfo=function()end
    C_Container=nil
    C_Item={GetItemIconByID=function(i)if i==parchment then return 134939 end end,
        GetItemCount=function(i)return i==parchment and held and 1 or 0 end,
        GetItemSpell=function(i)if i==parchment then return "Summon Shadra",11548 end end}
    AT.SetRankQuestItemTargets=function(rows,scroll,check)if rows then verified=check(q,2,token) end end
    AT.SetQuestMobTarget=function(name)selected=name;return true end
    AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
    local row=assert(find(title))
    assert(row.item.shown and row.item.link==token and verified==token,"preserve confirmed clickable parchment")
    local function hasHint()
        return row.objectives[1].text:find("Read the parchment at the altar of Shadra'Alor to summon Shadra",1,true)
    end
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==2707 and icon.displayID==7536 and icon.dropItem==venom,"preserve existing exact Shadra portrait")
    icon.scripts.OnClick(icon,"LeftButton");assert(selected=="Shadra","preserve exact Shadra macro")
    assert(hasHint(),"Missing exact Shadra altar preparation on the venom objective")
    held=false;AT.RefreshQuestHUD();assert(not hasHint() and not row.item.shown and not verified,"no suggestion or click when parchment is missing")
    held=true;objective.objectiveID=oid+1;AT.RefreshQuestHUD();assert(not hasHint(),"reject contradictory native objective")
    objective.objectiveID=oid;objective.finished=true;AT.RefreshQuestHUD();assert(not hasHint(),"no preparation on completed objectives")
    objective.finished=false;GetLocale=function()return "deDE" end;AT.RefreshQuestHUD();assert(not hasHint(),"do not inject unlocalized preparation")
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo=oldWP,oldObjectives,oldSpecial
    C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale=oldItem,oldBags,oldReady,oldInstance,locale
    for _,k in ipairs(keys)do AT[k]=save[k] end
    AT.RefreshQuestHUD()
    print("PASS exact Shadra summoning preparation, held parchment and combat portrait, identity/completion guards")
end

for _,probe in ipairs({
    {97074,475024,231896,4753,5070,"Jartsam","Learning to Ride","Learn: Apprentice Riding"},
    {96655,473835,227879,3191,3751,"Cook Torka","Camping 101: Cooking","Learn cooking from Cook Torka in Razor Hill"},
    {96661,473847,227886,3067,3795,"Pyall Silentstride","Camping 101: Cooking","Learn cooking from Pyall Silentstride in Bloodhoof Village"},
}) do
    local q,oid,tree,npc,display,name,title,caption=unpack(probe)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","NQTDB","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    AT.SetQuestMobTarget=function()error("Trainer objective must never set a combat macro")end
    GetLocale=function()return "enUS" end
    local objective={type="criteriaTree",objectiveID=oid,objectID=tree,text=caption..": 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display and icon.mobName==name,"missing exact noncombat training portrait for "..q)
    assert(hit and hit.shown and hit.npcObjective==1 and hit.objectiveAction=="exact","trainer objective must be target-only")
    icon.scripts.OnClick(icon,"LeftButton")
    hit.scripts.OnClick(hit,"LeftButton")
    assert(not db.GetQuestKillMobName(q,objective,objective.text) and not db.GetQuestCombatSources(q,objective,objective.text))
    objective.objectID=tree+1;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.objectID=tree;objective.objectiveID=oid+1;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.objectiveID,objective.objectID=nil,nil;AT.RefreshQuestHUD();assert(icon.shown,"exact native caption works when IDs are unavailable")
    if q~=97074 then
        objective.numRequired=2;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
        objective.numRequired=1;objective.text=caption..": 0/2";AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
        objective.text="0/2 "..caption;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
        objective.text=caption..": 0/1";AT.RefreshQuestHUD();assert(icon.shown and hit.shown)
    end
    objective.type="monster";AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.type="criteriaTree";objective.finished=true;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact noncombat trainer portrait and target-only hit",q)
end

do
    local q,oid,credit,npc=94568,474392,264712,252476
    local title="The Cult's True Plans"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","ForeverLevelGuideQuests","NQTDB","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","LevelGuideData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    AT.SetQuestMobTarget=function()error("Conversation cannot configure a combat macro")end
    GetLocale=function()return "enUS" end
    local objective={type="monster",objectiveID=oid,objectID=credit,npcID=credit,text="Learn what you can from the crystal: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local icon,hit=row.objectiveMobIcons[1],row.objectiveMobHits[1]
    assert(icon and icon.shown and icon.npcID==npc and icon.displayID==137873 and icon.mobName=="Talaanis Shadowsong","missing exact noncombat Talaanis crystal-conversation portrait")
    assert(hit and hit.shown and hit.npcObjective==1 and hit.objectiveAction=="exact","Talaanis must be target-only")
    icon.scripts.OnClick(icon,"LeftButton")
    hit.scripts.OnClick(hit,"LeftButton")
    assert(not db.GetQuestKillMobName(q,objective,objective.text) and not db.GetQuestCombatSources(q,objective,objective.text),"never show Lorthuna as a kill for this conversation")
    objective.objectID=credit+1;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.objectID=credit;objective.npcID=credit+1;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.npcID=credit;objective.objectiveID=oid+1;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    objective.objectiveID,objective.objectID,objective.npcID=nil,nil,nil;AT.RefreshQuestHUD();assert(icon.shown,"exact native caption works when IDs are unavailable")
    objective.finished=true;AT.RefreshQuestHUD();assert(not icon.shown and not hit.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Talaanis crystal conversation and suppression of combat credit proxy")
end

do
    local q=92693
    local title="Standing Our Ground"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","ForeverLevelGuideQuests","NQTDB","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","LevelGuideData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    AT.SetQuestMobTarget=function()error("Selecting Aamelia must not set a combat macro")end
    GetLocale=function()return "enUS" end
    local dialogue={type="monster",objectiveID=474454,objectID=252800,npcID=252800,text="Speak with Aamelia Windfield: 0/1",finished=false}
    local follow={type="monster",objectiveID=465421,objectID=252863,npcID=252863,text="Follow Aamelia and make your final stand: 0/1",finished=false}
    local phases={dialogue,follow}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return phases end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function npcHit(index)
        for _,h in ipairs(row.objectiveMobHits)do
            if h and h.shown and h.npcObjective==index then return h end
        end
    end
    assert(npcHit(1) and npcHit(1).npcID==252800 and not npcHit(2),"preserve initial dialogue without a premature follow action")
    dialogue.finished=true
    dialogue.text="Speak with Aamelia Windfield: 1/1"
    AT.RefreshQuestHUD()
    local icon,hit=row.objectiveMobIcons[1],npcHit(2)
    assert(icon and icon.shown and icon.npcID==252800 and icon.displayID==137628 and hit and hit.npcID==252800,"missing Aamelia as the exact post-dialogue follow target")
    assert(hit.objectiveAction=="exact" and not npcHit(1),"follow hit must be target-only after the dialogue")
    icon.scripts.OnClick(icon,"LeftButton")
    hit.scripts.OnClick(hit,"LeftButton")
    assert(not db.GetQuestKillMobName(q,follow,follow.text) and not db.GetQuestCombatSources(q,follow,follow.text),"do not treat follow credit as an explicit kill")
    assert(db.GetQuestKillMobName(q,follow,"Ferauu the Bludgeon slain: 0/1")=="Ferauu the Bludgeon","do not change the independently named combat path")
    follow.objectID=252864;AT.RefreshQuestHUD();assert(not npcHit(2))
    follow.objectID=252863;dialogue.objectiveID=474455;AT.RefreshQuestHUD();assert(not npcHit(2),"contradictory dialogue must not unlock follow")
    dialogue.objectiveID=474454;phases={follow,dialogue};AT.RefreshQuestHUD();assert(npcHit(1) and npcHit(1).npcID==252800,"use identity, not API array order")
    follow.finished=true;AT.RefreshQuestHUD();assert(not npcHit(1) and not npcHit(2))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Standing Our Ground: phase-gated Aamelia follow only, dialogue and explicit Ferauu behavior preserved")
end

do
    local q,oid,npc=96085,472122,263615
    local title="Upstream Contamination"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","ForeverLevelGuideQuests","NQTDB","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","LevelGuideData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    local selected
    AT.SetQuestMobTarget=function(name)selected=name;return true end
    GetLocale=function()return "enUS" end
    local objective={type="monster",objectiveID=oid,objectID=npc,text="Contaminant eliminated: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==npc and icon.displayID==143766 and icon.mobName=="Krek the Noxious","missing current Krek portrait for cold Contaminant eliminated objective")
    assert(row.objectives[1].text:find("Contaminant eliminated",1,true))
    icon.scripts.OnClick(icon,"LeftButton");assert(selected=="Krek the Noxious","Krek sets the exact combat macro")
    objective.npcID=npc;objective.objectID=npc+1;AT.RefreshQuestHUD();assert(not icon.shown,"no legacy fallback when native object contradicts")
    objective.objectID=npc;objective.objectiveID=oid+1;AT.RefreshQuestHUD();assert(not icon.shown,"reject contradictory objective")
    objective.npcID,objective.objectID,objective.objectiveID=nil,nil,nil;AT.RefreshQuestHUD();assert(icon.shown)
    objective.type="event";AT.RefreshQuestHUD();assert(not icon.shown)
    assert(not db.GetQuestCombatSources(96084,objective,objective.text),"water sampler sibling must not inherit Krek")
    objective.type="monster";objective.finished=true;AT.RefreshQuestHUD();assert(not icon.shown)
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Upstream Contamination: exact Krek combat portrait and macro from native credit caption")
end

do
    local q,item,expected=7843,19036,23514
    local title,token="The Final Message to the Wildhammer","item:19036"
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldObjectives,oldSpecial=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo
    local oldItem,oldBags,oldReady,oldInstance,locale=C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale
    local keys={"SetRankQuestItemTargets","ForeverObservedQuestUses","GetQuestObjectiveAcquisitionHint","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    GetLocale=function()return "enUS" end
    local held,spell,verified=true,expected
    local objective={type="event",text="Message to the Wildhammer Delivered: 0/1",finished=false}
    entries={{isHeader=true,title=names[1]},{questID=q,title=title}}
    map=1;IsInInstance=function()return false,"none" end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    C_QuestLog.IsOnQuest=function(id)return id==q end
    C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
    C_QuestLog.GetNextWaypoint=function(id)if id==q then return 1,.5,.5 end end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective} end end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetQuestLogSpecialItemInfo=function()end
    C_Container=nil
    C_Item={GetItemIconByID=function(i)if i==item then return 134939 end end,
        GetItemCount=function(i)return i==item and held and 1 or 0 end,
        GetItemSpell=function(i)if i==item then return "Place the Wildhammer message",spell end end}
    AT.SetRankQuestItemTargets=function(rows,scroll,check)if rows then verified=check(q,2,token) end end
    AT.SetQuestMobTarget=function()error("A placement objective must not target a creature")end
    AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
    local row=assert(find(title))
    assert(row.item.shown and row.item.link==token and verified==token,"preserve confirmed clickable Wildhammer item")
    local function hasHint()
        return row.objectives[1].text:find("Plant the Final Message by the well in the center of Aerie Peak",1,true)
    end
    assert(hasHint(),"Missing exact Aerie Peak well placement on the delivery objective")
    local icon=row.objectiveMobIcons[1]
    assert(not icon or not icon.shown,"never invent a combat or NPC button for the well")
    spell=expected+1;AT.RefreshQuestHUD();assert(not hasHint() and not row.item.shown and not verified)
    spell=expected;held=false;AT.RefreshQuestHUD();assert(not hasHint() and not row.item.shown and not verified)
    held=true;objective.objectID=999999;AT.RefreshQuestHUD();assert(not hasHint(),"reject a conflicting typed object")
    objective.objectID=nil;objective.finished=true;AT.RefreshQuestHUD();assert(not hasHint(),"do not repeat placement after quest objective advances")
    objective.finished=false;objective.text="Another message delivered: 0/1";AT.RefreshQuestHUD();assert(not hasHint())
    objective.text="Message to the Wildhammer Delivered: 0/1";GetLocale=function()return "deDE" end;AT.RefreshQuestHUD();assert(not hasHint())
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo=oldWP,oldObjectives,oldSpecial
    C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale=oldItem,oldBags,oldReady,oldInstance,locale
    for _,k in ipairs(keys)do AT[k]=save[k] end
    AT.RefreshQuestHUD()
    print("PASS exact Aerie Peak well placement, existing held Wildhammer item and noncombat guards")
end

do
    local q,item,expected=2932,15002,18887
    local title,token="Grim Message","item:15002"
    local oldEntries,oldMap=entries,map
    local oldCount,oldInfo,oldOn,oldIndex=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
    local oldWP,oldObjectives,oldSpecial=C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo
    local oldItem,oldBags,oldReady,oldInstance,locale=C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale
    local keys={"SetRankQuestItemTargets","ForeverProvidedQuestUses","GetQuestObjectiveAcquisitionHint","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    GetLocale=function()return "enUS" end
    local held,spell,verified=true,expected
    local objective={type="event",text="Place the grim message.: 0/1",finished=false}
    local skulls={type="item",itemID=9320,text="Witherbark Skull: 9/20",finished=false}
    entries={{isHeader=true,title=names[1]},{questID=q,title=title}}
    map=1;IsInInstance=function()return false,"none" end
    C_QuestLog.GetNumQuestLogEntries=function()return #entries end
    C_QuestLog.GetInfo=function(i)return entries[i] end
    C_QuestLog.IsOnQuest=function(id)return id==q end
    C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 2 end end
    C_QuestLog.GetNextWaypoint=function(id)if id==q then return 1,.5,.5 end end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {objective,skulls} end end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetQuestLogSpecialItemInfo=function()end
    C_Container=nil
    C_Item={GetItemIconByID=function(i)if i==item then return 134939 end end,
        GetItemCount=function(i)return i==item and held and 1 or 0 end,
        GetItemSpell=function(i)if i==item then return "Place the grim message",spell end end}
    AT.SetRankQuestItemTargets=function(rows,scroll,check)if rows then verified=check(q,2,token) end end
    AT.SetQuestMobTarget=function()error("A placement objective must not target a creature")end
    AT.BrowseQuestHUD(nil);AT.RefreshQuestHUD()
    local row=assert(find(title))
    assert(row.item.shown and row.item.link==token and verified==token,"preserve confirmed clickable Pike")
    local function hasHint()
        return row.objectives[1].text:find("Once the Witherbark Skulls are gathered, plant Nimboya's Laden Pike at Hiri'watha or Zun'watha",1,true)
    end
    assert(hasHint(),"Missing exact Nimboya pike preparation and placement on the event objective")
    assert(row.objectives[2].text:find("Witherbark Skull: 9/20",1,true),"keep the skull count intact")
    assert(not row.objectives[2].text:find("Hiri'watha",1,true),"don't place a hint on the skull progress")
    for _,hit in ipairs(row.objectiveMobHits)do assert(not hit.shown or hit.npcObjective~=1,"never invent an NPC for the pike placement") end
    spell=expected+1;AT.RefreshQuestHUD();assert(not hasHint() and not row.item.shown and not verified)
    spell=expected;held=false;AT.RefreshQuestHUD();assert(not hasHint() and not row.item.shown and not verified)
    held=true;objective.objectID=999999;AT.RefreshQuestHUD();assert(not hasHint(),"reject a conflicting typed object")
    objective.objectID=nil;objective.finished=true;AT.RefreshQuestHUD();assert(not hasHint(),"do not repeat placement after quest objective advances")
    objective.finished=false;objective.text="Another message delivered: 0/1";AT.RefreshQuestHUD();assert(not hasHint())
    objective.text="Place the grim message.: 0/1";GetLocale=function()return "deDE" end;AT.RefreshQuestHUD();assert(not hasHint())
    entries,map=oldEntries,oldMap
    C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=oldCount,oldInfo,oldOn,oldIndex
    C_QuestLog.GetNextWaypoint,C_QuestLog.GetQuestObjectives,GetQuestLogSpecialItemInfo=oldWP,oldObjectives,oldSpecial
    C_Item,C_Container,AT.IsQuestReadyForTurnIn,IsInInstance,GetLocale=oldItem,oldBags,oldReady,oldInstance,locale
    for _,k in ipairs(keys)do AT[k]=save[k] end
    AT.RefreshQuestHUD()
    print("PASS exact Nimboya pike placement, existing held Pike and noncombat guards")
end

for _,spec in ipairs({
    {95998,471841,225069,471934,225134,"Sam"},
    {96607,473701,227693,473702,227696,"Eleanor"},
}) do
    local q,firstID,firstTree,secondID,secondTree,owner=unpack(spec)
    local title="The Great Outdoors"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget
    local db={}
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",db)
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Waiting next to a campfire is not a combat action") end
    GetLocale=function()return "enUS" end
    local first={type="criteriaTree",objectiveID=firstID,objectID=firstTree,text="Sit near the campfire: 0/1",finished=false}
    local second={type="criteriaTree",objectiveID=secondID,objectID=secondTree,text="Gain the Boosted Rest buff: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {first,second} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local campfire=owner.."'s Basic Campfire"
    local function has(index,text)return row.objectives[index].text:find(text,1,true)end
    assert(has(1,"Sit beside "..campfire),"missing exact campfire owner for resting")
    assert(has(2,"Stay by "..campfire.." until Boosted Rest appears"),"missing wait instruction for the separate buff criterion")
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no fabricated campfire target") end
    assert(not has(1,owner=="Sam" and "Eleanor" or "Sam"),"do not mix faction versions")
    first.finished=true;AT.RefreshQuestHUD();assert(not has(1,campfire) and has(2,campfire))
    second.objectID=secondTree+1;AT.RefreshQuestHUD();assert(not has(2,campfire))
    second.objectID=secondTree;second.objectiveID=secondID+1;AT.RefreshQuestHUD();assert(not has(2,campfire))
    second.objectiveID=nil;second.objectID=nil;AT.RefreshQuestHUD();assert(has(2,campfire),"exact typed caption still works when identity is unavailable")
    second.type="item";AT.RefreshQuestHUD();assert(not has(2,campfire))
    second.type="criteriaTree";second.finished=true;AT.RefreshQuestHUD();assert(not has(2,campfire))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget=hint,target
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Great Outdoors campfire and boosted-rest criteria: "..owner)
end

do
    local q,title=2995,"Lines of Communication"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget
    local db={}
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",db)
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Burning documents is not a combat action") end
    GetLocale=function()return "enUS" end
    local specs={
        {382531,144071,"Highvale Records","gameObject"},
        {382532,144072,"Highvale Notes","object"},
        {382533,144073,"Highvale Report","gameObject"},
    }
    local objectives={}
    for _,s in ipairs(specs)do
        objectives[#objectives+1]={type=s[4],objectiveID=s[1],objectID=s[2],text="Burn the "..s[3]..": 0/1",finished=false}
    end
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local location="at Quel'Danil Lodge in the Hinterlands"
    local function has(index,text)return row.objectives[index].text:find(text,1,true)end
    for i,s in ipairs(specs)do
        assert(has(i,"Burn the "..s[3]..": 0/1"),"preserve native objective progress")
        assert(has(i,"Burn the "..s[3].." "..location),"missing exact Quel'Danil Lodge action for "..s[3])
    end
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no fabricated document NPC or macro") end
    assert(not row.item.shown,"do not invent a quest item for the world-object action")
    objectives[1].finished=true;objectives[1].text="Burn the Highvale Records: 1/1"
    AT.RefreshQuestHUD();assert(not has(1,location) and has(2,location) and has(3,location))
    objectives[2].objectID=144073;AT.RefreshQuestHUD();assert(not has(2,location),"another document cannot unlock a matching hint")
    objectives[2].objectID=144072;objectives[2].objectiveID=382533;AT.RefreshQuestHUD();assert(not has(2,location))
    objectives[2].objectiveID=nil;objectives[2].objectID=nil;AT.RefreshQuestHUD();assert(has(2,location),"exact cold caption works when object fields are unavailable")
    objectives[2].type="monster";AT.RefreshQuestHUD();assert(not has(2,location))
    objectives[2].type="object";objectives[2].finished=true;objectives[3].finished=true
    AT.RefreshQuestHUD();assert(not has(2,location) and not has(3,location))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget=hint,target
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Lines of Communication document actions at Quel'Danil Lodge")
end

do
    local q,title=900,"Samophlange"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target,oldReady=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn
    local db={}
    assert(loadfile("NQT/QuestMobs.lua"))("NQT",db)
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Closing a valve is not a combat action") end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetLocale=function()return "enUS" end
    local specs={{380816,4072,"Main Control Valve"},{380817,61936,"Fuel Control Valve"},{380818,61935,"Regulator Valve"}}
    local objectives={}
    for _,s in ipairs(specs)do
        objectives[#objectives+1]={type="gameObject",objectiveID=s[1],objectID=s[2],text="Shut off "..s[3]..": 0/1",finished=false}
    end
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local suffix="After all three valves are closed, use the Control Console again."
    local function has(index,text)return row.objectives[index].text:find(text,1,true)end
    for i,s in ipairs(specs)do
        assert(has(i,"Shut off "..s[3]..": 0/1"),"preserve native valve progress")
        assert(has(i,"Close the "..s[3].." at the Venture Company research site."),"missing exact Samophlange valve action: "..s[3])
        assert(has(i,suffix),"console instruction must be conditional on all valves")
    end
    assert(not row.item.shown,"do not invent an item for a valve")
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no fabricated valve attack target") end
    for _,sibling in ipairs({894,901,902})do
        assert(not db.GetQuestObjectiveAcquisitionHint(sibling,nil,objectives[1]),"same-name stages cannot inherit valve action")
    end
    objectives[3].finished=true;AT.RefreshQuestHUD()
    assert(has(1,suffix) and has(2,suffix) and not has(3,suffix),"any valve order is supported")
    objectives[2].objectID=4072;AT.RefreshQuestHUD();assert(not has(2,suffix),"wrong world object is not a valid valve")
    objectives[2].objectID=61936;objectives[2].objectiveID=380818;AT.RefreshQuestHUD();assert(not has(2,suffix))
    objectives[2].objectID,objectives[2].objectiveID=nil,nil;AT.RefreshQuestHUD();assert(has(2,suffix))
    objectives[2].finished=true;objectives[1].finished=true;AT.RefreshQuestHUD()
    assert(not has(1,suffix) and not has(2,suffix) and not has(3,suffix),"hide completed valve hints and let native readiness control turn-in")
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn=hint,target,oldReady
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Samophlange three independent valve hints and the conditional manual console return")
end

do
    local q,title=5251,"The Archivist"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestKillMobName","GetQuestMobDisplayID","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","LevelGuideData","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    GetLocale=function()return "enUS" end
    local selected
    AT.SetQuestMobTarget=function(name)selected=name;return true end
    local galford={type="monster",objectiveID=380141,objectID=10811,npcID=10811,text="Archivist Galford slain: 0/1",finished=false}
    local archive={type="gameObject",objectiveID=380142,objectID=176245,text="Archive Burned: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {galford,archive} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(index,text)return row.objectives[index].text:find(text,1,true)end
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==10811 and icon.displayID==10544 and icon.mobName=="Archivist Galford","preserve distinct existing Galford combat portrait")
    icon.scripts.OnClick(icon,"LeftButton");assert(selected=="Archivist Galford","preserve Galford's manual attack macro")
    assert(has(2,"Archive Burned: 0/1"),"native object progress remains visible")
    local action="After defeating Archivist Galford, burn the Scarlet Archive in Stratholme"
    assert(has(2,action),"missing exact Scarlet Archive action on the burn objective")
    assert(not has(1,action) and not row.item.shown,"never invent a missing item or put the archive action on Galford")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"the archive must not create an NPC hit") end
    archive.objectID=10811;AT.RefreshQuestHUD();assert(not has(2,action) and icon.shown)
    archive.objectID=176245;archive.objectiveID=380141;AT.RefreshQuestHUD();assert(not has(2,action))
    archive.objectID,archive.objectiveID=nil,nil;AT.RefreshQuestHUD();assert(has(2,action))
    archive.type="monster";AT.RefreshQuestHUD();assert(not has(2,action))
    archive.type="object";galford.finished=true;AT.RefreshQuestHUD();assert(has(2,action))
    archive.finished=true;AT.RefreshQuestHUD();assert(not has(2,action))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS The Archivist exact Scarlet Archive action and separate Galford combat")
end

do
    local q,title=5382,"Doctor Theolen Krastinov, the Butcher"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestKillMobName","GetQuestMobDisplayID","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    GetLocale=function()return "enUS" end
    local selected
    AT.SetQuestMobTarget=function(name)selected=name;return true end
    local doctor={type="monster",objectiveID=383384,objectID=11261,npcID=11261,text="Doctor Theolen Krastinov slain: 0/1",finished=false}
    local eva={type="gameObject",objectiveID=383385,objectID=176544,text="Remains of Eva Sarkhoff Burned: 0/1",finished=false}
    local lucien={type="object",objectiveID=383386,objectID=176545,text="Remains of Lucien Sarkhoff Burned: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {doctor,eva,lucien} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(index,text)return row.objectives[index].text:find(text,1,true)end
    local icon=row.objectiveMobIcons[1]
    assert(icon and icon.shown and icon.npcID==11261 and icon.displayID==10901 and icon.mobName=="Doctor Theolen Krastinov","preserve distinct existing Doctor combat portrait")
    icon.scripts.OnClick(icon,"LeftButton");assert(selected=="Doctor Theolen Krastinov","preserve Doctor's manual attack macro")
    assert(has(2,"Remains of Eva Sarkhoff Burned: 0/1") and has(3,"Remains of Lucien Sarkhoff Burned: 0/1"),"preserve native separate prop progress")
    local evaAction="After defeating Doctor Theolen Krastinov, burn Eva Sarkhoff's remains in Scholomance"
    local lucienAction="After defeating Doctor Theolen Krastinov, burn Lucien Sarkhoff's remains in Scholomance"
    assert(has(2,evaAction),"missing exact post-Krastinov action for Eva's remains")
    assert(has(3,lucienAction),"missing exact post-Krastinov action for Lucien's remains")
    assert(not has(1,evaAction) and not has(1,lucienAction) and not row.item.shown,"never invent a quest item or put a remains action on the boss")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"the remains must not create an NPC hit") end
    eva.objectID=176545;AT.RefreshQuestHUD();assert(not has(2,evaAction) and has(3,lucienAction) and icon.shown)
    eva.objectID=176544;eva.objectiveID=383386;AT.RefreshQuestHUD();assert(not has(2,evaAction))
    eva.objectID,eva.objectiveID=nil,nil;AT.RefreshQuestHUD();assert(has(2,evaAction))
    doctor.finished=true;lucien.finished=true;AT.RefreshQuestHUD();assert(has(2,evaAction) and not has(3,lucienAction),"either remains can be completed independently")
    eva.finished=true;AT.RefreshQuestHUD();assert(not has(2,evaAction) and not has(3,lucienAction))
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Scholomance exact Eva and Lucien remains actions with separate Doctor combat")
end

do
    local q,title=95511,"Your First Feline Friend"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveNPC","GetQuestKillMobName","GetQuestCombatSources","GetQuestMobDisplayID","NQTDB","SetQuestMobTarget"}
    local save,db={},{}
    for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    for _,k in ipairs(keys)do save[k],AT[k]=AT[k],db[k] end
    AT.SetQuestMobTarget=function()error("Saber inspection cannot configure a combat action")end
    GetLocale=function()return "enUS" end
    local mounts={
        {"Striped Frostsaber",470820,261529,6080},
        {"Striped Nightsaber",470842,261578,6448},
        {"Spotted Frostsaber",470844,261579,6444},
        {"Striped Dawnsaber",473469,265472,144509},
    }
    local objectives={}
    for i,m in ipairs(mounts)do
        objectives[i]={type="talkTo",text="Inspect the "..m[1]..": 0/1",finished=false}
    end
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return objectives end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for i,m in ipairs(mounts)do
        local name,oid,npc,display=unpack(m)
        local icon,hit=row.objectiveMobIcons[i],row.objectiveMobHits[i]
        assert(icon and icon.shown and icon.npcID==npc and icon.displayID==display and icon.mobName=="Riding "..name,"missing exact first-saber portrait: "..name)
        assert(hit and hit.shown and hit.npcObjective==i and hit.objectiveAction=="exact","inspection is target-only, not training or selection")
        icon.scripts.OnClick(icon,"LeftButton")
        hit.scripts.OnClick(hit,"LeftButton")
        local o=objectives[i]
        o.objectiveID,o.objectID,o.npcID=oid,npc,npc
        assert(db.GetQuestObjectiveNPC(q,o,o.text)=="Riding "..name)
        local wrong=mounts[(i%4)+1][3]
        o.objectID=wrong;assert(not db.GetQuestObjectiveNPC(q,o,o.text))
        o.objectID=npc;o.npcID=wrong;assert(not db.GetQuestObjectiveNPC(q,o,o.text))
        o.npcID=npc;o.objectiveID=oid+1;assert(not db.GetQuestObjectiveNPC(q,o,o.text))
        o.objectiveID=oid
        assert(not db.GetQuestKillMobName(q,o,o.text) and not db.GetQuestCombatSources(q,o,o.text))
        assert(not db.GetQuestObjectiveNPC(99214,o,o.text),"do not spill into An Epic Ride")
    end
    assert(not row.item.shown,"inspection does not manufacture a quest item")
    objectives[2].finished=true;AT.RefreshQuestHUD()
    for _,hit in ipairs(row.objectiveMobHits)do assert(not hit.shown or hit.npcObjective~=2,"remove only finished inspection") end
    for _,o in ipairs(objectives)do o.finished=true end
    AT.RefreshQuestHUD()
    for i=1,#mounts do assert(not row.objectiveMobIcons[i].shown and not row.objectiveMobHits[i].shown) end
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=save[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS four exact first-saber noncombat inspections, preserving adjacent Epic Ride")
end

do
    local q,title=96337,"More Valuable Than Gold"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target,ready=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn
    local db={}
    for _,f in ipairs({"NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Searching a floorboard cannot set a combat macro") end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetLocale=function()return "enUS" end
    local floorboard={type="gameObject",objectiveID=472910,objectID=653847,text="Find Mason Connery's Treasure: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {floorboard} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(text)return row.objectives[1].text:find(text,1,true)end
    local action="Follow Mason Connery's note to the Loose Floorboard"
    assert(has("Find Mason Connery's Treasure: 0/1"),"preserve current native treasure progress")
    assert(has(action),"missing witnessed Loose Floorboard clue on the treasure objective")
    local turnin=assert(db.NQTDB.ObservedObjectTurnInNames[q])
    assert(turnin[4]==611086 and turnin[6]=="Connery's Trunk","keep the exact independent ready turn-in")
    assert(not row.item.shown,"no invented use button for the note")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"no fabricated floorboard NPC")end
    floorboard.objectID=611086;AT.RefreshQuestHUD();assert(not has(action),"the ready trunk is not the in-progress floorboard")
    floorboard.objectID=653847;floorboard.objectiveID=472911;AT.RefreshQuestHUD();assert(not has(action))
    floorboard.objectiveID,floorboard.objectID=nil,nil;AT.RefreshQuestHUD();assert(has(action),"exact native caption works on cold typed record")
    floorboard.type="item";AT.RefreshQuestHUD();assert(not has(action))
    floorboard.type="gameObject";floorboard.finished=true;AT.RefreshQuestHUD();assert(not has(action))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn=hint,target,ready
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS More Valuable Than Gold: exact Loose Floorboard action stays separate from ready trunk")
end

do
    local q,title=95322,"Get the Goods"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target,ready=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn
    local db={}
    for _,f in ipairs({"NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Examining a trunk cannot set a combat macro") end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetLocale=function()return "enUS" end
    local trunk={type="gameObject",objectiveID=470256,objectID=639870,text="Bloodsail Trunk examined: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {trunk} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(text)return row.objectives[1].text:find(text,1,true)end
    local action="Examine the Bloodsail Trunk on the hill outside Booty Bay"
    assert(has("Bloodsail Trunk examined: 0/1"),"preserve current native treasure progress")
    assert(has(action),"missing exact Booty Bay hill clue on the Bloodsail Trunk objective")
    assert(not db.GetQuestObjectiveAcquisitionHint(95325,nil,trunk),"follow-up must not inherit the trunk clue")
    assert(not row.item.shown,"no invented use button for the trunk")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"no fabricated trunk NPC")end
    trunk.objectID=639871;AT.RefreshQuestHUD();assert(not has(action),"wrong object must not inherit the trunk clue")
    trunk.objectID=639870;trunk.objectiveID=470257;AT.RefreshQuestHUD();assert(not has(action))
    trunk.objectiveID,trunk.objectID=nil,nil;AT.RefreshQuestHUD();assert(has(action),"exact native caption works on cold typed record")
    trunk.type="item";AT.RefreshQuestHUD();assert(not has(action))
    trunk.type="gameObject";trunk.finished=true;AT.RefreshQuestHUD();assert(not has(action))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn=hint,target,ready
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Get the Goods: exact Bloodsail Trunk clue without bleed into follow-up")
end

for _,p in ipairs({
    {546,3692,380516,30,"Souvenirs of Death","Hillsbrad Human Skull",{{"Farmer Ray",232,3614},{"Syndicate Rogue",2260,3616},{"Syndicate Watchman",2261,3623},{"Hillsbrad Apprentice Blacksmith",2265,3613},{"Foreman Bonds",2305,3635},{"Magistrate Burnside",2335,3637},{"Farmer Getz",2403,3620}},{"Blacksmith Verringtan","Citizen Wilkes","Clerk Horrace Whitesteed","Farmer Kalaba","Hillsbrad Councilman","Hillsbrad Farmer","Hillsbrad Farmhand","Hillsbrad Footman","Hillsbrad Foreman","Hillsbrad Miner","Hillsbrad Peasant","Hillsbrad Sentry","Miner Hackett","Syndicate Shadow Mage"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Hillsbrad Human Skull source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate=="10","preserve prior Hillsbrad skull drop-rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Hillsbrad skull sources and earlier targets: "..item)
end

do
    local q,title=91772,"Shhh! We're Hunting Kobolds"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target,ready=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn
    local db={}
    for _,f in ipairs({"NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Following the tracks cannot set a combat macro") end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetLocale=function()return "enUS" end
    local tracks={type="gameObject",objectiveID=463417,objectID=563442,text="Followed Kobold Tracks: 2/6",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {tracks} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(text)return row.objectives[1].text:find(text,1,true)end
    local action="Follow the tracks, then report to Marshal Dughan in Goldshire with your Kobold Tracking Kit"
    assert(has("Followed Kobold Tracks: 2/6"),"preserve current native treasure progress")
    assert(has(action),"missing verified Kobold Tracks and Goldshire handoff clue")
    assert(not db.GetQuestObjectiveAcquisitionHint(91775,nil,tracks),"follow-up must not inherit the tracks clue")
    assert(not row.item.shown,"no invented use button for the tracking kit")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"no fabricated kobold target")end
    tracks.objectID=247970;AT.RefreshQuestHUD();assert(not has(action),"wrong object must not inherit the tracks clue")
    tracks.objectID=563442;tracks.objectiveID=463416;AT.RefreshQuestHUD();assert(not has(action))
    tracks.objectiveID,tracks.objectID=nil,nil;AT.RefreshQuestHUD();assert(has(action),"exact native caption works on cold typed record")
    tracks.type="item";AT.RefreshQuestHUD();assert(not has(action))
    tracks.type="gameObject";tracks.finished=true;AT.RefreshQuestHUD();assert(not has(action))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn=hint,target,ready
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Kobold Tracks: keep progress and preserve native kit behavior; exact Goldshire handoff")
end

do
    local q,title=93341,"Forlorn Gardens"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,target,ready=AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn
    local db={}
    for _,f in ipairs({"NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.SetQuestMobTarget=function()error("Examining the pedestal cannot set a combat macro") end
    AT.IsQuestReadyForTurnIn=function()return false end
    GetLocale=function()return "enUS" end
    local pedestal={type="event",objectiveID=466465,objectID=40275,text="Pedestal examined",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {pedestal} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(text)return row.objectives[1].text:find(text,1,true)end
    local action="Find the enchanted pedestal inside the small shrine at the Forlorn Gardens near Shen'dralas, then return to Mithera at the nearby temple"
    assert(has("Pedestal examined"),"preserve current native pedestal progress")
    assert(has(action),"missing witnessed Forlorn Gardens shrine and Mithera hint")
    assert(not db.GetQuestObjectiveAcquisitionHint(93404,nil,pedestal),"Woodwyrd must not inherit the pedestal clue")
    assert(not row.item.shown,"no invented use button for the pedestal")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"no fabricated pedestal NPC target")end
    pedestal.objectID=40276;AT.RefreshQuestHUD();assert(not has(action),"wrong area credit must not inherit the pedestal clue")
    pedestal.objectID=40275;pedestal.objectiveID=466466;AT.RefreshQuestHUD();assert(not has(action))
    pedestal.objectiveID,pedestal.objectID=nil,nil;AT.RefreshQuestHUD();assert(has(action),"exact native caption works on cold typed record")
    pedestal.type,pedestal.areaTriggerID="areaTriggerEnter",40275;AT.RefreshQuestHUD();assert(has(action),"exact area-entry type and ID")
    pedestal.areaTriggerId=40276;AT.RefreshQuestHUD();assert(not has(action),"conflicting area-trigger alias rejects")
    pedestal.areaTriggerId,pedestal.areaTriggerID=nil,nil
    pedestal.gameObjectID=40275;AT.RefreshQuestHUD();assert(not has(action),"must not reclassify a game object as an area trigger")
    pedestal.gameObjectID=nil
    for _,wrongType in ipairs({"item","gameObject","object","monster"})do
        pedestal.type=wrongType;AT.RefreshQuestHUD();assert(not has(action))
    end
    pedestal.type="event";pedestal.finished=true;AT.RefreshQuestHUD();assert(not has(action))
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.SetQuestMobTarget,AT.IsQuestReadyForTurnIn=hint,target,ready
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS Forlorn Gardens: exact event clue leads to the shrine and preserves the separate Woodwyrd quest")
end

for _,p in ipairs({
    {82084,221359,449288,1,"A Lesson in Literacy","Pristine Owlbeast Quill",{{"Savage Owlbeast",2929,12238}},{"Vicious Owlbeast"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Hinterlands quill source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock unmeasured quill rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Hinterlands quill source and earlier targets: "..item)
end

for _,p in ipairs({
    {97530,278186,476052,1,"Dunemaul Dues","Brilliantly Polished Bangle",{{"Dunemaul Ogre Mage",5473,12003},{"Dunemaul Warlock",5475,11542}},{5471,5474,5472}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Dunemaul bangle caster: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[97530]="Brilliantly Polished Bangle: 0/1"}
    assert(row.objectives[1].text==previous[q],"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    local legacy={[5471]={"Dunemaul Ogre",11545},[5474]={"Dunemaul Brute",11545},[5472]={"Dunemaul Enforcer",11544}}
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        local known=legacy[icon.npcID]
        if icon.shown and known then
            assert(icon.displayID==known[2],"preserve previous exact portrait")
            icon.scripts.OnClick(icon,"LeftButton");assert(target==known[1],"preserve previous exact macro name")
        end
    end

    assert(count==#priorNames+#specs,"exact scoped increase by one source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[97530]="Brilliantly Polished Bangle: 0/1"}
    assert(row.objectives[1].text==partyPrevious[q],"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need,"rates-off remains a plain label")
    local hunted={type="monster",objectID=5472,objectiveID=383580,text="Dunemaul Enforcer slain: 0/10",finished=false}
    assert(s.GetQuestKillMobName(5863,hunted,hunted.text)=="Dunemaul Enforcer","preserve separate native compound hunt")
    for _,name in ipairs(s.GetQuestDropMobNames(item,5863) or {})do
        assert(name~="Dunemaul Ogre Mage" and name~="Dunemaul Warlock" and name~="Dunemaul Enforcer","no scoped bangle association on native hunt")
    end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Dunemaul bangle caster sources, three earlier portraits and independent compound hunt: "..item)
end

for _,spec in ipairs({
    {62,385474,44590,76,"The Fargodeep Mine","Scout through the Fargodeep Mine","areaTriggerEnter","Scout the Fargodeep Mine south of Goldshire, between the Stonefield and Maclure homesteads"},
    {870,385484,216,877,"The Forgotten Pools","Explore the waters of the Forgotten Pools","areaTrigger","Search the waters of the Forgotten Pools northwest of the Crossroads"},
})do
    local q,oid,aid,follow,title,caption,kind,action=unpack(spec)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local hint,ready,macro=AT.GetQuestObjectiveAcquisitionHint,AT.IsQuestReadyForTurnIn,AT.SetQuestMobTarget
    local db={}
    for _,f in ipairs({"NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",db) end
    AT.GetQuestObjectiveAcquisitionHint=db.GetQuestObjectiveAcquisitionHint
    AT.IsQuestReadyForTurnIn=function()return false end
    AT.SetQuestMobTarget=function()error("scouting cannot set a combat macro")end
    GetLocale=function()return "enUS" end
    local scouting={type="event",objectiveID=oid,objectID=aid,text=caption,finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {scouting} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,f in ipairs(objs)do if f.kind=="EditBox" then search=f;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    local function has(text)return row.objectives[1].text:find(text,1,true)end
    assert(has(caption),"preserve native scouting status")
    assert(has(action),"missing witnessed outdoor scouting approach: "..title)
    assert(not row.item.shown,"no item invented for exploration")
    for _,h in ipairs(row.objectiveMobHits)do assert(not h.shown or not h.npcObjective,"no NPC invented for exploration")end
    scouting.type=kind;AT.RefreshQuestHUD();assert(has(action),"raw native trigger type must work")
    scouting.type=kind=="areaTrigger" and "areaTriggerEnter" or "areaTrigger";AT.RefreshQuestHUD();assert(not has(action),"wrong trigger type")
    scouting.type,scouting.areaTriggerId="event",aid+1;AT.RefreshQuestHUD();assert(not has(action),"contradictory native trigger alias")
    scouting.objectiveID,scouting.objectID,scouting.areaTriggerId=nil,nil,nil;AT.RefreshQuestHUD();assert(has(action),"cold exact caption")
    assert(not db.GetQuestObjectiveAcquisitionHint(follow,nil,scouting),"no carryover into follow-up quest")
    scouting.finished=true;AT.RefreshQuestHUD();assert(not has(action),"remove stale approach once finished")
    search.scripts.OnEscapePressed(search)
    AT.GetQuestObjectiveAcquisitionHint,AT.IsQuestReadyForTurnIn,AT.SetQuestMobTarget=hint,ready,macro
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS witnessed outdoor scouting approach: "..title)
end

for _,p in ipairs({
    {556,3714,380597,10,"Stone Tokens","Worn Stone Token",{{"Dalaran Summoner",2358,3718}},{"Dalaran Shield Guard","Dalaran Theurgist","Warden Belamoore"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Worn Stone Token source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate=="36","retain stock token rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    assert(names:find("Dalaran Worker",1,true),"native and exact quest data corroborate this target")
    local workerDisplay,workerNPC=s.GetQuestMobDisplayID("Dalaran Worker",true,q,item)
    assert(workerDisplay==3720 and workerNPC==2628,"exact source, no location inferred")
    local outside=table.concat(s.GetQuestDropMobNames(item,545) or {},";")
    assert(not outside:find("Dalaran Summoner",1,true),"do not leak this item-specific source into the nearby kill quest")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Worn Stone Token source and earlier targets: "..item)
end

for _,p in ipairs({
    {8365,20519,383948,20,"Pirate Hats Ahoy!","Southsea Pirate Hat",{{"Andre Firebeard",7883,9073}},{"Southsea Dock Worker","Southsea Freebooter","Southsea Pirate","Southsea Swashbuckler"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Southsea hat source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate=="27","retain stock hat rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local newModel,newId=s.GetQuestMobDisplayID("Kregg Keelhaul",true,q,item)
    assert(names:find("Kregg Keelhaul",1,true) and newId==8203 and newModel==7509,
        "native Kregg Keelhaul now verified in the authored cove")
    local outside=table.concat(s.GetQuestDropMobNames(item,2875) or {},";")
    assert(not outside:find("Andre Firebeard",1,true),"do not leak this item-specific source into the nearby kill quest")
    local head=table.concat(s.GetQuestDropMobNames(9246,2875) or {},";")
    assert(head=="Andre Firebeard","preserve exact independent head-bounty target")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Southsea hat source and earlier targets: "..item)
end

for _,p in ipairs({
    {1148,5855,381505,1,"Parts of the Swarm","Silithid Heart",{{"Silithid Invader",4131,11143}},{"Silithid Searcher","Silithid Hive Drone"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Silithid Heart source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock heart rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local model,actor=s.GetQuestMobDisplayID("Silithid Ravager",true,q,item)
    assert(model==11099 and actor==4132 and names:find("Silithid Ravager",1,true),
        "native item relationship proves portrait identity without supplying a location")
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,click)options[name]=click end})
    end}
    AT.RefreshQuestHUD()
    local ravager
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown and icon.overflow then icon.scripts.OnClick(icon,"LeftButton")
        elseif icon.shown and icon.npcID==actor then ravager=icon end
    end
    target=nil
    if ravager then ravager.scripts.OnClick(ravager,"LeftButton")
    else assert(options["Silithid Ravager"],"Ravager must be clickable from Rank Quest")() end
    assert(target=="Silithid Ravager","only configure the exact verified creature name")
    for _,sibling in ipairs({5853,5854}) do
        local siblingNames=table.concat(s.GetQuestDropMobNames(sibling,q) or {},";")
        assert(siblingNames=="Silithid Hive Drone;Silithid Invader;Silithid Ravager;Silithid Searcher","preserve and extend only the three verified Silithid item sources")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Silithid Heart source and earlier targets: "..item)
end

for _,p in ipairs({
    {47,773,380018,10,"Gold Dust Exchange","Gold Dust",{{"Kobold Geomancer",476,163}},{"Goldtooth","Kobold Miner","Kobold Tunneler"}},
    {60,772,380129,8,"Kobold Candles","Large Candle",{{"Kobold Geomancer",476,163}},{"Goldtooth","Kobold Miner","Kobold Tunneler"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Jasperlode source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    local previous={[47]=false,[60]=false}
    assert((shownRate or false)==previous[q],"retain each separate stock item rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local other=item==772 and 773 or 772
    for _,candidate in ipairs(row.objectiveMobIcons)do
        assert(not candidate.shown or candidate.dropItem~=other,"do not cross-label Gold Dust and Large Candle portraits")
    end
    local outside=table.concat(s.GetQuestDropMobNames(item,91723) or {},";")
    assert(not outside:find("Kobold Geomancer",1,true),"keep this per-item addition scoped away from the nearby kill quest")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Jasperlode source and earlier targets: "..item)
end

for _,p in ipairs({
    {97047,216616,474894,1,"The Cook in the Cage","Compound Cage Key",{{"Kurzen Subchief",978,4459},{"Colonel Kurzen",813,637}},{"Kurzen Elite"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Kurzen key source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock key rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local uniform={type="item",itemID=216617,objectiveID=474895,text="Kurzen Fighter's Uniform: 0/1",finished=false}
    local crate,crateID=s.GetQuestLootObjectName(q,216617)
    assert(crate=="Kurzen Supply Crate" and crateID==424002,"preserve exact witnessed separate uniform crate")
    assert(not s.GetQuestDropMobNames(216617,q),"no mob association for the separate uniform")
    assert(s.GetQuestDropMobNames(3615,202)[1]=="Colonel Kurzen","preserve neighboring head bounty")
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {uniform} end return orig(id) end
    AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("Kurzen Supply Crate",1,true),"preserve visible uniform object source")
    for _,candidate in ipairs(row.objectiveMobIcons)do assert(not candidate.shown,"never show key combat icons for the uniform") end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Kurzen key sources, separate witnessed uniform: "..item)
end

for _,p in ipairs({
    {613,3930,381333,1,"Cracking Maury's Foot","Maury's Key",{{"Mosh'Ogg Mauler",678,416},{"Mosh'Ogg Warmonger",709,655},{"Mosh'Ogg Spellcrafter",710,6704}},{"Mosh'Ogg Shaman"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Maury key source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock key rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    assert(names:find("Mosh'Ogg Butcher",1,true),"confirmed loot source is eligible for the target menu")
    local butcherDisplay,butcherNPC=s.GetQuestMobDisplayID("Mosh'Ogg Butcher",true,q,item)
    assert(butcherDisplay==11568 and butcherNPC==723,"exact native Butcher portrait; no route inferred")
    for _,adjacent in ipairs({97386,97405})do
        local outside=table.concat(s.GetQuestDropMobNames(item,adjacent) or {},";")
        for _,targetSpec in ipairs(specs)do assert(not outside:find(targetSpec[1],1,true),"keep the key separate from independent kill quests") end
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Maury key sources and separate kill quests: "..item)
end

for _,p in ipairs({
    {374,2875,380172,10,"Proof of Demise","Scarlet Insignia Ring",{{"Captain Melrache",1665,1739}},{"Captain Perrine","Captain Vachon","Scarlet Friar","Scarlet Missionary","Scarlet Zealot"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Scarlet ring source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    if not MELRACHE_RATE_DIAGNOSTIC then
        GetLocale=function()return "enGB" end; AT.RefreshQuestHUD()
        local british
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate.shown and candidate.npcID==1665 and candidate.dropItem==2875 then british=candidate;break end
        end
        assert(british,"preserve exact enGB actor and item identity")
        GetLocale=function()return "enUS" end; AT.RefreshQuestHUD()
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock ring rate display")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local kill={type="monster",objectiveID=380302,objectID=1665,text="Captain Melrache slain: 0/1",finished=false}
    local killName=s.GetQuestKillMobName(372,kill,kill.text)
    assert(killName=="Captain Melrache","preserve the exact separate #372 kill target")
    local outside=table.concat(s.GetQuestDropMobNames(item,372) or {},";")
    assert(not outside:find("Captain Melrache",1,true),"do not leak exact ring item source into #372")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Scarlet ring source and separate Melrache kill quest: "..item)
end

for _,p in ipairs({
    {82084,221359,449288,1,"A Lesson in Literacy","Pristine Owlbeast Quill",{{"Primitive Owlbeast",2928,12238}},{"Vicious Owlbeast","Savage Owlbeast"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact hinterlands-verified Primitive quill source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local shownRate=row.objectives[1].text:match("%((%d+)%%%)")
    assert(shownRate==nil,"retain stock unmeasured quill rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    for _,other in ipairs({221360,221361})do
        local alongside=table.concat(s.GetQuestDropMobNames(other,q) or {},";")
        assert(not alongside:find("Primitive Owlbeast",1,true),"do not spill quill sources into ink and papyrus objectives")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Primitive Owlbeast quill source and the two earlier targets: "..item)
end

for _,p in ipairs({
    {605,3918,380217,10,"Singing Blue Shards","Singing Crystal Shard",{{"Thrashtail Basilisk",1550,8802}},{"Cold Eye Basilisk","Crystal Spine Basilisk","Stone Maw Basilisk"}},
    {570,3838,380591,8,"Mok'thardin's Enchantment","Shadowmaw Claw",{{"Elder Shadowmaw Panther",1713,11452}},{"Shadowmaw Panther"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Stranglethorn material source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local expected=itemName..": 0/"..need..(q==570 and " (30%)" or "")
    assert(row.objectives[1].text==expected,"preserve the exact prior rate output from the existing pack")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve previously available target") end
    local other=item==3918 and 3838 or 3918
    for _,candidate in ipairs(row.objectiveMobIcons)do
        assert(not candidate.shown or candidate.dropItem~=other,"no cross-assignment between Stranglethorn quests")
    end
    local fangs=s.GetQuestDropMobNames(3839,570)
    assert(fangs and #fangs==1 and fangs[1]=="Stranglethorn Tigress","retain the separate exact Tigress Fang objective")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Stranglethorn material source with earlier and separate targets: "..item)
end

for _,p in ipairs({
    {3128,9592,382283,40,"Natural Materials","Metallic Fragments",{{"Marauding Owlbeast",7808,12238},{"Frayfeather Skystormer",5305,3211}},{5300,5304,2928,2929,2927,7584}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Metallic Fragments source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(row.objectives[1].text=="Metallic Fragments: 0/40","preserve previous exact Metallic Fragments label/rate")
    local priorIDs={}
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown and candidate.dropItem==item then priorIDs[candidate.npcID]=true end
        assert(not candidate.shown or candidate.dropItem~=9591,"no Sinew identity on Fragments")
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve the six previous Fragments portraits") end
    local sinew={type="item",itemID=9591,objectiveID=382282,text="Resilient Sinew: 0/20",finished=false}
    local host=C_QuestLog.GetQuestObjectives
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {sinew} end return orig(id) end
    AT.RefreshQuestHUD()
    local seen,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==9591,"never cross-map Fragments into Sinew")
            seen[candidate.npcID]=true;count=count+1
        end
    end
    assert(count==9,"preserve exact nine existing Sinew portraits")
    for _,npc in ipairs({5347,5300,5306,5305,5304,7808,2928,2929,2927})do assert(seen[npc],"prior Sinew roster changed") end
    C_QuestLog.GetQuestObjectives=host
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Metallic Fragments sources, prior six portraits and independent Sinew roster: "..item)
end

for _,p in ipairs({
    {97282,277665,475722,5,"Stormy Potential","Charged Thunder Lizard Organ",{{"Halikor",266852,10933}},{3130,3131}},
    {96875,275720,474490,5,"Beasts of Thunder Ridge","Rough Lizard Hide",{{"Halikor",266852,10933}},{3130,3131}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Halikor material source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[97282]="Charged Thunder Lizard Organ: 0/5",[96875]="Rough Lizard Hide: 0/5"}
    assert(row.objectives[1].text==previous[q],"preserve each exact stock label/rate")
    local priorIDs={}
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown and candidate.dropItem==item then priorIDs[candidate.npcID]=true end
        assert(not candidate.shown or candidate.dropItem==item,"no cross-mapped Halikor material objectives")
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve both Thunder Lizard stock portraits") end
    local spines=s.GetQuestDropMobNames(275719,96874)
    local _,spineNPC=s.GetQuestMobDisplayID("Halikor",true,96874,275719)
    assert(spines and #spines==3 and spineNPC==266852,"preserve the separate 3-target spines recipe")
    local hoof=s.GetQuestDropMobNames(275723,96877)
    local _,hoofNPC=s.GetQuestMobDisplayID("Halikor",true,96877,275723)
    assert(hoof and #hoof==1 and hoofNPC==266852,"preserve the exact Halikor hoof")
    assert(not s.GetQuestDropMobNames(4231,96875),"Cured Light Hide is a crafting ingredient, not corpse loot")
    if q==96875 then
        local crafted={type="item",itemID=4231,objectiveID=474491,text="Cured Light Hide: 0/2",finished=false}
        local host=C_QuestLog.GetQuestObjectives
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {crafted} end return orig(id) end
        AT.RefreshQuestHUD()
        assert(row.objectives[1].text:find("Cured Light Hide: 0/2",1,true),"preserve exact independent crafted ingredient")
        for _,candidate in ipairs(row.objectiveMobIcons)do assert(not candidate.shown,"no Halikor source on crafted hide") end
        C_QuestLog.GetQuestObjectives=host
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Halikor source, prior lizards, separate Weathered Spines/Hoof/Cured Hide: "..item)
end

for _,p in ipairs({
    {547,3693,380526,1,"Humbert's Sword","Humbert's Sword",{{"Dun Garok Rifleman",2345,3761},{"Dun Garok Priest",2346,3765}},{"Dun Garok Mountaineer"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Humbert sword source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    do
        GetLocale=function()return "enGB" end; AT.RefreshQuestHUD()
        for _,spec in ipairs(specs)do
            local british
            for _,candidate in ipairs(row.objectiveMobIcons)do
                if candidate.shown and candidate.npcID==spec[2] and candidate.dropItem==item then british=candidate;break end
            end
            assert(british,"preserve each exact enGB actor and source item")
        end
        GetLocale=function()return "enUS" end; AT.RefreshQuestHUD()
    end
    assert(row.objectives[1].text=="Humbert's Sword: 0/1 (5%)","preserve exact stock Humbert item label/rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve exact existing Mountaineer") end
    for _,marker in ipairs({{380466,2345,"Dun Garok Rifleman",8},{380467,2346,"Dun Garok Priest",4}})do
        local oid,npc,name,need=unpack(marker)
        local kill={type="monster",objectiveID=oid,objectID=npc,text=name.." slain: 0/"..need,finished=false}
        assert(s.GetQuestKillMobName(541,kill,kill.text)==name,"preserve independent exact #541 combat target")
        local outside=table.concat(s.GetQuestDropMobNames(item,541) or {},";")
        assert(not outside:find(name,1,true),"do not leak the sword into independent #541")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Dun Garok sword sources with Mountaineer and independent Battle of Hillsbrad: "..item)
end

for _,p in ipairs({
    {515,3510,380395,5,"Elixir of Agony","Torn Fin Eye",{{"Torn Fin Tidehunter",2377,1079}},{"Torn Fin Coastrunner","Torn Fin Muckdweller","Torn Fin Oracle"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Torn Fin Eye source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    assert(row.objectives[1].text=="Torn Fin Eye: 0/5","preserve exact stock Torn Fin Eye label/rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve the existing three Torn Fin sources") end
    local scale=table.concat(s.GetQuestDropMobNames(3509,q) or {},";")
    assert(scale=="Daggerspine Screamer;Daggerspine Shorehunter;Daggerspine Shorestalker;Daggerspine Siren","preserve exact distinct Daggerspine scale sources")
    for _,other in ipairs({3508,3388})do
        assert(not s.GetQuestDropMobNames(other,q),"prepare/obtain the mix and elixir separately; no Tidehunter bleed")
    end
    local kill={type="monster",objectiveID=381161,objectID=2377,text="Torn Fin Tidehunter slain: 0/10",finished=false}
    assert(s.GetQuestKillMobName(536,kill,kill.text)=="Torn Fin Tidehunter","preserve separate #536 combat objective")
    local outside=table.concat(s.GetQuestDropMobNames(item,536) or {},";")
    assert(not outside:find("Torn Fin Tidehunter",1,true),"do not leak the eye into independent #536")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Torn Fin Eye source with separate elixir and Down the Coast: "..item)
end

for _,p in ipairs({
    {3911,11129,382934,10,"The Last Element","Essence of the Elements",{{"Lord Incendius",9017,1204}},{}},
    {6161,15881,383685,1,"Claim Rackmore's Treasure!","Rackmore's Golden Key",{{"Slitherblade Myrmidon",4714,6748}},{"Slitherblade Oracle"}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native scoped source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[3911]="Essence of the Elements: 0/10",[6161]="Rackmore's Golden Key: 0/1"}
    assert(row.objectives[1].text==previous[q],"preserve each exact stock label/rate")
    local names=table.concat(s.GetQuestDropMobNames(item,q) or {},";")
    for _,name in ipairs(priorNames)do assert(names:find(name,1,true),"preserve the verified earlier source") end
    if q==3911 then
        assert(names=="Lord Incendius","do not copy the sibling quest's extra source cohort")
        local existing=s.GetQuestDropMobNames(item,7201)
        assert(existing and #existing==12,"the same-title #7201 retains its existing twelve targets")
        local aliasModel,aliasID=s.GetQuestMobDisplayID("Lord Incendius",true,7201,item)
        assert(aliasID==9017 and aliasModel==1204,"same-title #7201 Incendius already works")
        for _,sibling in ipairs({{3907,383196},{4263,383234}})do
            local kill={type="monster",objectiveID=sibling[2],objectID=9017,text="Lord Incendius slain: 0/1",finished=false}
            assert(s.GetQuestKillMobName(sibling[1],kill,kill.text)=="Lord Incendius","keep the independent Incendius kill criteria")
        end
    else
        local silver={type="item",itemID=15878,objectiveID=383684,text="Rackmore's Silver Key: 0/1",finished=false}
        local host=C_QuestLog.GetQuestObjectives
        C_QuestLog.GetQuestObjectives=function(id)if id==q then return {silver} end return orig(id) end
        AT.RefreshQuestHUD()
        local silverSources,count={},0
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate.shown then
                assert(candidate.dropItem==15878 and not silverSources[candidate.npcID],"only independent silver sources, without duplicate portraits")
                count=count+1
                silverSources[candidate.npcID]=true
            end
        end
        assert(count==2 and silverSources[11562] and silverSources[11563],"the Silver Key retains both verified sources; don't cross-map Gold")
        C_QuestLog.GetQuestObjectives=host
        local kill={type="monster",objectiveID=383533,objectID=4714,text="Slitherblade Myrmidon slain: 0/7",finished=false}
        assert(s.GetQuestKillMobName(6143,kill,kill.text)=="Slitherblade Myrmidon","keep the independent #6143 combat target")
    end
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact scoped dungeon or island source, with adjacent sources preserved: "..item)
end

for _,p in ipairs({
    {94975,267091,469490,15,"A Token of Vengeance","Cultist Ear",{{"Zalfan Moonshadow",268423,145448}},{258042,258104,258102,258100}},
    {94983,267234,469528,8,"Twilight Mementos","Twilight Bangle",{{"Zalfan Moonshadow",268423,145448}},{258100}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Stronghold source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[94975]="Cultist Ear: 0/15 (32%)",[94983]="Twilight Bangle: 0/8"}
    assert(row.objectives[1].text==previous[q],"preserve each exact stock label/rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign bangle and ear source rows")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Stronghold portrait") end
    assert(count==#priorNames+1,"exact scoped increase of one source")
    local kill={type="monster",objectiveID=475395,objectID=268423,text="Zalfan Moonshadow slain: 0/1",finished=false}
    assert(s.GetQuestKillMobName(96771,kill,kill.text)=="Zalfan Moonshadow","preserve independent #96771 combat")
    local outside=table.concat(s.GetQuestDropMobNames(item,96771) or {},";")
    assert(not outside:find("Zalfan Moonshadow",1,true),"keep material links attached only to their exact collection quests")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Krol'dok material sources and independent Vengeance of the Highborne: "..item)
end

for _,p in ipairs({
    {86574,277917,475774,6,"Stonetalon Supply Run","Stonetalon Supplies",{{"Pridewing Consort",4014,2297},{"Pridewing Patriarch",4015,4585}},{4011,4012,4013}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Pridewing source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Pridewing portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of Pridewing sources")
    local outside=table.concat(s.GetQuestDropMobNames(item,86576) or {},";")
    assert(not outside:find("Pridewing",1,true),"do not attach supplies to the adjacent harpy quest")
    assert(row.objectives[1].text=="Stonetalon Supplies: 0/6","keep the exact existing label without unsupported odds")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Pridewing Stonetalon Supplies, earlier sources and independent harpy quest: "..item)
end

for _,p in ipairs({
    {891,5078,380867,10,"The Guns of Northwatch","Theramore Medal",{{"Cannoneer Whessan",3455,1864}},{3385,3386,3393,3454}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Northwatch medal source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Northwatch portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of Northwatch sources")
    local outside=table.concat(s.GetQuestDropMobNames(item,87760) or {},";")
    assert(not outside:find("Cannoneer Whessan",1,true),"do not attach medals to an unrelated quest")
    assert(row.objectives[1].text=="Theramore Medal: 0/10","keep the exact existing label without unsupported odds")
    local kill={type="monster",objectiveID=380865,objectID=3455,text="Cannoneer Whessan slain: 0/1",finished=false}
    assert(s.GetQuestKillMobName(q,kill,kill.text)=="Cannoneer Whessan","preserve the independent slain objective")
    o.finished=true;AT.RefreshQuestHUD()
    assert(row.objectiveMobIcons[1].shown, "existing completed collection row stays unchanged")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Northwatch medal source, earlier sources and independent named kill: "..item)
end

for _,p in ipairs({
    {95261,268632,470197,15,"It Takes Guts","Beast Entrails",{{"Shore Crawler",256807,999}},{255851,255901,258331,259055,260235,263307,263343,263348}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native shoreline entrail source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier entrail source portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of entrail sources")
    local outside=table.concat(s.GetQuestDropMobNames(268664,95261) or {},";")
    assert(not outside:find("Shore Crawler",1,true),"do not attach the Shore Crawler to Rotflesh Mushrooms")
    assert(row.objectives[1].text=="Beast Entrails: 0/15","keep the exact existing label without unsupported odds")
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Shore Crawler, eight prior entrail targets and separate mushrooms: "..item)
end

for _,p in ipairs({
    {93319,257945,466421,10,"Pilfered Windstones","Pilfered Windstone",{{[=["Badwind" Bennic]=],255534,138933}},{251918}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Bandit Leader windstone source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Highlands Bandit portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of windstone sources")
    local kill={type="monster",objectiveID=464916,objectID=255534,text=[=["Badwind" Bennic slain: 0/1]=],finished=false}
    assert(s.GetQuestKillMobName(92517,kill,kill.text)==[=["Badwind" Bennic]=],"preserve the separate exact Bennic kill")
    local outside=table.concat(s.GetQuestDropMobNames(item,92517) or {},";")
    assert(not outside:find("Bennic",1,true),"do not attach windstones to the independent kill quest")
    assert(row.objectives[1].text=="Pilfered Windstone: 0/10","keep the exact existing label without unsupported odds")
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Badwind Bennic windstones, original Highlands Bandit and independent kill objective: "..item)
end

for _,p in ipairs({
    {92834,255658,465649,10,"Avenged Tenfold","Al'Aketh Windstone Charm",{{"Al'Aketh Guardian",252762,137755},{"Al'Aketh Spiritcaller",252763,143534},{"Al'Aketh Blademaster",252765,143555}},{253195,253511,270201}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Shrine charm source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Gustberry portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of Shrine sources")
    assert(row.objectives[1].text=="Al'Aketh Windstone Charm: 0/10","keep the stock charm label and rates intact")
    local other=s.GetQuestDropMobNames(item,93740) or {}
    assert(#other==3,"Gustberry-only quest keeps exact existing sources")
    for _,x in ipairs(specs) do
        assert(not table.concat(other,";"):find(x[1],1,true),"do not attach Shrine sources across to Blood for Blood")
    end
    for _,x in ipairs({{252762,465892,"Al'Aketh Guardian"},{252763,465893,"Al'Aketh Spiritcaller"},{252765,465894,"Al'Aketh Blademaster"}}) do
        local kill={type="monster",objectID=x[1],objectiveID=x[2],text=x[3].." slain: 0/7",finished=false}
        assert(s.GetQuestKillMobName(92947,kill,kill.text)==x[3],"preserve the separate Making Our Move native kills")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Shrine charms, original Gustberry sources and independent quest: "..item)
end

for _,p in ipairs({
    {86925,235645,457571,1,"Toil and Trouble","Legashi Firewater Recipe",{{"Legashi Satyr",6200,2878},{"Legashi Rogue",6201,2019}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Legashi recipe source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier recipe portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of recipe sources")
    assert(row.objectives[1].text=="Legashi Firewater Recipe: 0/1","keep the stock charm label and rates intact")
    for _,x in ipairs({{6200,457333,"Legashi Satyr"},{6201,457332,"Legashi Rogue"},{6202,457331,"Legashi Hellcaller"}}) do
        local kill={type="monster",objectID=x[1],objectiveID=x[2],text=x[3].." slain: 0/5",finished=false}
        assert(s.GetQuestKillMobName(86746,kill,kill.text)==x[3],"preserve the separate Legashi threats")
    end
    assert(not s.GetQuestDropMobNames(235470,q) and not s.GetQuestDropMobNames(235471,q),"do not attach actors to adjacent cauldron reagent items")
    assert(not s.GetQuestDropMobNames(item,86926),"do not attach the recipe to its followup")
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Legashi recipe sources and distinct native kill/Reagent quests: "..item)
end

for _,p in ipairs({
    {92317,272973,472526,1,"Stolen Life","Drop of Stolen Life",{{"Death Wailer",249226,8783},{"Fleshflay Ravener",249228,414}},{249247}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Stolen Life source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Forgotten Soldier portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of Stolen Life sources")
    assert(row.objectives[1].text=="Drop of Stolen Life: 0/1","keep the stock charm label and rates intact")
    for _,x in ipairs({{92449,472459},{95026,472465}}) do
        local kill={type="monster",objectID=249228,objectiveID=x[2],text="Fleshflay Ravener slain: 0/12",finished=false}
        assert(s.GetQuestKillMobName(x[1],kill,kill.text)=="Fleshflay Ravener","preserve both independent Blight No More kill objectives")
        assert(not table.concat(s.GetQuestDropMobNames(item,x[1]) or {},";"):find("Death Wailer",1,true),"no collection-source leakage onto kill quests")
    end
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Stolen Life sources, original Forgotten Soldier and two independent Blight No More quests: "..item)
end

for _,p in ipairs({
    {429,3164,380369,3,"Wild Hearts","Discolored Worg Heart",{{"Worg",1765,11421}},{1766}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","ObservedQuestDrops","ClassicQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native Wild Hearts source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve every earlier Mottled Worg portrait") end
    assert(count==#priorNames+#specs,"exact scoped increase of Wild Hearts sources")
    assert(row.objectives[1].text=="Discolored Worg Heart: 0/3 (37%–47%)","keep the stock charm label and rates intact")
    for _,name in ipairs(s.GetQuestDropMobNames(item,430) or {}) do
        assert(name~="Worg","no new collection-source leakage onto Return to Quinn")
    end
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown and candidate.npcID==1766 then
            assert(candidate.displayID==246,"preserve original Mottled Worg portrait")
        end
    end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text=="Discolored Worg Heart: 0/3","Wild Hearts rates-off remains a plain label")
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil=priorMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Wild Hearts sources, original Mottled Worg portrait and independent Return to Quinn: "..item)
end

for _,p in ipairs({
    {92909,255010,465795,5,"Harvesting the Harvesters","Harvester Gyrostabilizer",{{"Harvest Reaper",115,379}},{36,114}},
    {86576,277936,475779,15,"Bloodfury Trinkets","Glittering Sunstone",{{"Sister Riven",5930,10875}},{4022,4023,4024,4025,4026,4027}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native material source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[92909]="Harvester Gyrostabilizer: 0/5 (14%)",[86576]="Glittering Sunstone: 0/15"}
    assert(row.objectives[1].text==previous[q],"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    assert(count==#priorNames+#specs,"exact scoped increase by one source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[92909]="Harvester Gyrostabilizer: 0/5",[86576]="Glittering Sunstone: 0/15"}
    assert(row.objectives[1].text==partyPrevious[q],"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need,"rates-off remains a plain label")
    if q==92909 then
        o.itemID,o.objectiveID,o.text=255007,465794,"Golem Isospring: 0/14"
        AT.RefreshQuestHUD()
        local ids,count={},0
        for _,icon in ipairs(row.objectiveMobIcons)do
            if icon.shown then assert(icon.dropItem==255007);ids[icon.npcID]=true;count=count+1 end
        end
        assert(count==3 and ids[36] and ids[114] and ids[480],"keep exactly the three independent Isospring sources")
        assert(row.objectives[1].text=="Golem Isospring: 0/14","preserve distinct pinned progress")
        o.itemID,o.objectiveID,o.text=item,oid,itemName..": 0/"..need
    else
        for _,name in ipairs(s.GetQuestDropMobNames(item,86574) or {})do
            assert(name~="Sister Riven","no sunstone source leakage onto adjacent Stonetalon Supply Run")
        end
    end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact current native source, previous portraits/rates and adjacent objective: "..item)
end

for _,p in ipairs({
    {95214,267415,470162,16,"Stolen Blasting Powder","Stolen Blasting Powder",{{"Rockjaw Backbreaker",1118,723}},{1116}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native powder source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[95214]="Stolen Blasting Powder: 0/16"}
    assert(row.objectives[1].text==previous[q],"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    assert(count==#priorNames+#specs,"exact scoped increase by one source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[95214]="Stolen Blasting Powder: 0/16"}
    assert(row.objectives[1].text==partyPrevious[q],"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need,"rates-off remains a plain label")
    local exactId=95213
    local firstDest=dest[exactId]
    entries[5],dest[exactId]={questID=exactId,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)
        if id==exactId then return {{type="item",itemID=268548,objectiveID=470161,text="Empty Powder Keg: 0/1",finished=false}} end
        return orig(id)
    end
    search:SetText(tostring(exactId));AT.RefreshQuestHUD()
    local earlier=assert(find(title))
    assert(earlier.objectives[1].text=="Empty Powder Keg: 0/1","same-title earlier quest keeps exact keg/count")
    for _,icon in ipairs(earlier.objectiveMobIcons)do
        assert(not icon.shown or icon.dropItem==268548,"never cross-attach powder source to same-title keg")
    end
    entries[5],dest[exactId]={questID=q,title=title},firstDest
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    search:SetText(tostring(q));AT.RefreshQuestHUD()
    row=assert(find(title))
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Rockjaw Backbreaker, original Ambusher/rates and independent same-title Empty Powder Keg: "..item)
end

for _,p in ipairs({
    {86577,277958,475820,8,"A Sampling of Putrescence","Putrescent Bear Organs",{{"Angerclaw Grizzly",8957,9277}},{8956,8958}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native bear organ source: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[86577]="Putrescent Bear Organs: 0/8"}
    assert(row.objectives[1].text==previous[q],"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    assert(count==#priorNames+#specs,"exact scoped increase by one source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[86577]="Putrescent Bear Organs: 0/8"}
    assert(row.objectives[1].text==partyPrevious[q],"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need,"rates-off remains a plain label")
    o.itemID,o.objectiveID,o.text=277959,475821,"Putrescent Wolf Organs: 0/10"
    AT.RefreshQuestHUD()
    assert(row.objectives[1].text=="Putrescent Wolf Organs: 0/10","keep native sibling item and count")
    local wolfIDs,wolfCount={},0
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            assert(icon.dropItem==277959,"bear and wolf organ icons stay separate")
            wolfIDs[icon.npcID]=true;wolfCount=wolfCount+1
        end
    end
    assert(wolfCount==3 and wolfIDs[8959] and wolfIDs[8960] and wolfIDs[8961],"preserve all three independent wolf sources")
    o.itemID,o.objectiveID,o.text=item,oid,itemName..": 0/"..need
    local hunted={type="monster",objectID=8957,objectiveID=381344,text="Angerclaw Grizzly slain: 0/12",finished=false}
    assert(s.GetQuestKillMobName(4120,hunted,hunted.text)=="Angerclaw Grizzly","preserve separate native hunt")
    for _,name in ipairs(s.GetQuestDropMobNames(item,4120) or {})do
        assert(name~="Angerclaw Grizzly","no new bear organ sourcing on separate hunt")
    end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Grizzly bear organs, prior portraits/rates and three distinct wolf sources: "..item)
end

for _,p in ipairs({
    {91751,247877,463372,7,"Rough Wolf Pelts","Rough Wolf Pelt",{{"Prowler",118,11415}},{1922}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"missing exact native wolf skinning actor: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[91751]="Rough Wolf Pelt: 0/7"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Skin wolves after looting|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"exact scoped increase by one source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[91751]="Rough Wolf Pelt: 0/7"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Skin wolves after looting|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Skin wolves after looting|r","rates-off remains a plain label")
    local prowler={type="monster",objectID=118,objectiveID=379963,text="Prowler slain: 0/8",finished=false}
    assert(s.GetQuestKillMobName(52,prowler,prowler.text)=="Prowler","preserve separate Prowler hunt")
    for _,name in ipairs(s.GetQuestDropMobNames(item,52) or {})do
        assert(name~="Prowler","no new pelt source on separate kill quest")
    end
    o.objectiveID=379963;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Skin wolves",1,true),"no hint on conflicting objective ID")
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished=true;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Skin wolves",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Rough Wolf Pelt skinning instruction, exact animals and separate Prowler hunt: "..item)
end

for _,p in ipairs({
    {2882,9275,382210,1,"Cuergo's Gold","Cuergo's Key",{{"Treasure Hunting Pirate",7899,6959},{"Treasure Hunting Swashbuckler",7901,6963},{"Treasure Hunting Buccaneer",7902,6957}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"preserve exact Cuergo key pirate: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[2882]="Cuergo's Key: 0/1 (100%)"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Dig at the flagged mast to summon the pirates|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"preserve exactly the three existing key sources")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[2882]="Cuergo's Key: 0/1 (100%)"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Dig at the flagged mast to summon the pirates|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Dig at the flagged mast to summon the pirates|r","rates-off remains a plain label")
    assert(not s.GetQuestLootPreparationHint(2883,item,o),"no mast hint on another quest")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    o.objectiveID=382211;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Dig at the flagged mast",1,true),"no hint on conflicting objective ID")
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished,o.text=true,itemName..": 1/1";AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("1/1",1,true),"completion preserves native key progress")

    assert(not row.objectives[1].text:find("Dig at the flagged mast",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup=priorMenu,priorGroup
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Cuergo mast preparation, three pirate portraits, and no prep on mismatched or completed objectives: "..item)
end

for _,p in ipairs({
    {95986,281052,471755,1,"King of the Wild Plains","Ombassa's Hide",{{"Ombassa",263315,4424}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local oldItems,qty,spell=C_Item,1,1289490
    local oldFaction,faction=UnitFactionGroup,"Alliance"
    UnitFactionGroup=function()return faction end
    local oldContainer,oldOnQuest=C_Container,C_QuestLog.IsOnQuest
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id) return id==271779 and qty or 0 end,
        GetItemIconByID=function(id)if id==271779 then return 133 end end,
        GetItemSpell=function(id) if id==271779 then return "Tallstrider Call",spell end end},{__index=oldItems or {}})
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    assert(row.item.shown and row.item.link=="item:271779","existing native-verified manual caller remains available")
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"preserve exact Ombassa portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[95986]="Ombassa's Hide: 0/1"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Use Tallstrider Call on the hill with the lions|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"preserve exactly the existing Ombassa source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[95986]="Ombassa's Hide: 0/1"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Use Tallstrider Call on the hill with the lions|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Use Tallstrider Call on the hill with the lions|r","rates-off remains a plain label")
    assert(not s.GetQuestLootPreparationHint(96105,item,{type="item",objectiveID=477630,itemID=item,finished=false}),"protect separate unwitnessed Horde variant")
    qty=0;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use Tallstrider Call",1,true),"neither existing manual item nor cue when absent")
    qty,spell=1,999;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use Tallstrider Call",1,true),"neither existing manual item nor cue when spell contradicts")
    spell=1289490;AT.RefreshQuestHUD()
    assert(row.item.shown and row.item.link=="item:271779","original click-to-use link recovers")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    faction="Horde";AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use Tallstrider Call",1,true),"no cue for contradictory character faction")
    faction="Alliance";AT.RefreshQuestHUD()
    o.objectiveID=471756;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use Tallstrider Call",1,true),"no hint on conflicting objective ID")
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished,o.text=true,itemName..": 1/1";AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("1/1",1,true),"completion preserves native hide progress")

    assert(not row.objectives[1].text:find("Use Tallstrider Call",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup,C_Item=priorMenu,priorGroup,oldItems
    C_Container,C_QuestLog.IsOnQuest,UnitFactionGroup=oldContainer,oldOnQuest,oldFaction
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Tallstrider Call manual preparation, Ombassa portrait and held/spell/scope guards: "..item)
end

for _,p in ipairs({
    {95267,268633,470205,1,"The Monster Surfaces","Sea Monster's Head",{{"Monstrous Threshadon",260244,992}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local oldItems,qty,spell=C_Item,1,1283137
    local oldContainer,oldOnQuest=C_Container,C_QuestLog.IsOnQuest
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id) return id==268647 and qty or 0 end,
        GetItemIconByID=function(id)if id==268647 then return 133 end end,
        GetItemSpell=function(id) if id==268647 then return "Big Ball o' Bait",spell end end},{__index=oldItems or {}})
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    assert(row.item.shown and row.item.link=="item:268647","existing native-verified manual caller remains available")
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"preserve exact Threshadon portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[95267]="Sea Monster's Head: 0/1"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Throw the bait at fresh wreckage near the murloc islands|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"preserve exactly the existing Threshadon source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[95267]="Sea Monster's Head: 0/1"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Throw the bait at fresh wreckage near the murloc islands|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Throw the bait at fresh wreckage near the murloc islands|r","rates-off remains a plain label")
    assert(not s.GetQuestLootPreparationHint(95261,item,o),"no hint on adjacent It Takes Guts")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    qty=0;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Throw the bait",1,true),"neither existing manual item nor cue when absent")
    qty,spell=1,999;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Throw the bait",1,true),"neither existing manual item nor cue when spell contradicts")
    spell=1283137;AT.RefreshQuestHUD()
    assert(row.item.shown and row.item.link=="item:268647","original click-to-use link recovers")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    o.objectiveID=470206;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Throw the bait",1,true),"no cue on contradictory objective ID")
    o.itemID,o.objectiveID,o.text=268647,470206,"Big Ball o' Bait: 0/1"
    AT.RefreshQuestHUD()
    assert(row.objectives[1].text=="Big Ball o' Bait: 0/1","sibling bait objective stays native, not marked as head acquisition")
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.dropItem~=268633,"no head source on the bait objective") end
    o.itemID,o.text=item,itemName..": 0/"..need
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished,o.text=true,itemName..": 1/1";AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("1/1",1,true),"completion preserves native head progress")

    assert(not row.objectives[1].text:find("Throw the bait",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup,C_Item=priorMenu,priorGroup,oldItems
    C_Container,C_QuestLog.IsOnQuest=oldContainer,oldOnQuest
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Sea monster bait preparation, Threshadon portrait and held/spell/scope guards: "..item)
end

for _,p in ipairs({
    {92592,268573,465180,1,"Final Death","Reanimator's Amulet",{{"Scourge Reanimator",260148,16197}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local oldItems,qty,spell=C_Item,1,1293966
    local oldFaction,faction=UnitFactionGroup,"Horde"
    UnitFactionGroup=function()return faction end
    local oldContainer,oldOnQuest=C_Container,C_QuestLog.IsOnQuest
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q or id==92591 then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id) return id==274411 and qty or 0 end,
        GetItemIconByID=function(id)if id==274411 then return 133 end end,
        GetItemSpell=function(id) if id==274411 then return "Survivor's Torch",spell end end},{__index=oldItems or {}})
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    assert(row.item.shown and row.item.link=="item:274411","existing native-verified manual caller remains available")
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"preserve exact Reanimator portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[92592]="Reanimator's Amulet: 0/1"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Use the Survivor's Torch on the bone pile in the ruins|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"preserve exactly the existing Reanimator source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[92592]="Reanimator's Amulet: 0/1"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Use the Survivor's Torch on the bone pile in the ruins|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Use the Survivor's Torch on the bone pile in the ruins|r","rates-off remains a plain label")
    assert(not s.GetQuestLootPreparationHint(92317,item,o),"no hint on adjacent Stolen Life")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    qty=0;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use the Survivor's Torch",1,true),"neither existing manual item nor cue when absent")
    qty,spell=1,999;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use the Survivor's Torch",1,true),"neither existing manual item nor cue when spell contradicts")
    spell=1293966;AT.RefreshQuestHUD()
    assert(row.item.shown and row.item.link=="item:274411","original click-to-use link recovers")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    o.objectiveID=465179;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use the Survivor's Torch",1,true),"no cue on contradictory objective ID")
    o.objectiveID=oid
    faction="Alliance";AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use the Survivor's Torch",1,true),"no cue on contradictory faction")
    local other=92591
    local otherDest=dest[other]
    entries[5],dest[other]={questID=other,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)
        if id==other then return {{type="item",itemID=item,objectiveID=465179,text=itemName..": 0/"..need,finished=false}} end
        return orig(id)
    end
    search:SetText(tostring(other));AT.RefreshQuestHUD()
    local earlier=assert(find(title))
    assert(earlier.objectives[1].text==itemName..": 0/"..need,"same-title Alliance objective keeps native text and no new cue")
    assert(earlier.item.shown and earlier.item.link=="item:274411","Alliance existing provided torch link is untouched")
    faction="Horde"
    entries[5],dest[other]={questID=q,title=title},otherDest
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    search:SetText(tostring(q));AT.RefreshQuestHUD();row=assert(find(title))
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished,o.text=true,itemName..": 1/1";AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("1/1",1,true),"completion preserves native amulet progress")

    assert(not row.objectives[1].text:find("Use the Survivor's Torch",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup,C_Item=priorMenu,priorGroup,oldItems
    C_Container,C_QuestLog.IsOnQuest,UnitFactionGroup=oldContainer,oldOnQuest,oldFaction
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Final Death torch preparation, Reanimator portrait, original item and same-title guards: "..item)
end

for _,p in ipairs({
    {96241,273001,472575,5,"Talkin' bout Toxins, Mon","Gloomrise Toxin Samples",{{"Gnawed Corpse",264096,143994}},{}},
}) do
    local q,item,oid,need,title,itemName,specs,priorNames=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","SetQuestMobTarget","GetQuestLootPreparationHint","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","ObservedQuestDrops","ClassicQuestDropReferences","NQTDB","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local previousRates,previousClassic=AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=nil,nil
    local oldItems,qty,spell=C_Item,1,1291549
    local oldFaction,faction=UnitFactionGroup,"Horde"
    UnitFactionGroup=function()return faction end
    local oldContainer,oldOnQuest=C_Container,C_QuestLog.IsOnQuest
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id) return id==273015 and qty or 0 end,
        GetItemIconByID=function(id)if id==273015 then return 133 end end,
        GetItemSpell=function(id) if id==273015 then return "Toxin Extractor",spell end end},{__index=oldItems or {}})
    local priorGroup=IsInGroup;IsInGroup=function()return false end
    local priorMenu=MenuUtil; MenuUtil=nil
    local target
    AT.SetQuestMobTarget=function(name)target=name end
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,text=itemName..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row=assert(find(title))
    assert(row.item.shown and row.item.link=="item:273015","existing native-verified manual caller remains available")
    for _,a in ipairs(specs)do
        local name,npc,display=unpack(a)
        local icon
        for _,candidate in ipairs(row.objectiveMobIcons)do
            if candidate and candidate.shown and candidate.npcID==npc then icon=candidate;break end
        end
        assert(icon and icon.displayID==display and icon.dropItem==item,"preserve exact Gnawed Corpse portrait: "..name)
        icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    end
    local previous={[96241]="Gloomrise Toxin Samples: 0/5"}
    assert(row.objectives[1].text==(previous[q].."  |cff9bd6d4Use the Toxin Extractor on Gnawed Corpses at Gloomrise|r"),"keep the exact original label and rate")
    local priorIDs,count={},0
    for _,candidate in ipairs(row.objectiveMobIcons)do
        if candidate.shown then
            assert(candidate.dropItem==item,"never cross-assign different quest items")
            priorIDs[candidate.npcID]=true;count=count+1
        end
    end
    for _,npc in ipairs(priorNames)do assert(priorIDs[npc],"preserve each prior actor") end
    for _,icon in ipairs(row.objectiveMobIcons)do
        if icon.shown then
            icon.scripts.OnEnter(icon)
            local hover
            for _,candidate in ipairs(objs)do if candidate.owner==icon and candidate.portrait then hover=candidate end end
            assert(hover and hover.shown and hover.instruction.text=="Click to set Auto Macro","portrait remains a target helper without any tooltip odds or action automation")
            icon.scripts.OnLeave(icon)
        end
    end

    assert(count==#priorNames+#specs,"preserve exactly the existing Gnawed Corpse source")
    IsInGroup=function()return true end; AT.RefreshQuestHUD()
    local partyPrevious={[96241]="Gloomrise Toxin Samples: 0/5"}
    assert(row.objectives[1].text==(partyPrevious[q].."  |cff9bd6d4Use the Toxin Extractor on Gnawed Corpses at Gloomrise|r"),"keep original same-group label and rate")
    IsInGroup=function()return false end
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==itemName..": 0/"..need.."  |cff9bd6d4Use the Toxin Extractor on Gnawed Corpses at Gloomrise|r","rates-off remains a plain label")
    assert(not s.GetQuestLootPreparationHint(92317,item,o),"no hint on adjacent Stolen Life")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    qty=0;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use the Toxin Extractor",1,true),"neither existing manual item nor cue when absent")
    qty,spell=1,999;AT.RefreshQuestHUD()
    assert(not row.item.shown and not row.objectives[1].text:find("Use the Toxin Extractor",1,true),"neither existing manual item nor cue when spell contradicts")
    spell=1291549;AT.RefreshQuestHUD()
    assert(row.item.shown and row.item.link=="item:273015","original click-to-use link recovers")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="monster",objectiveID=oid,itemID=item,finished=false}),"no hint on unrelated objective type")
    o.objectiveID=477910;AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use the Toxin Extractor",1,true),"no cue on contradictory objective ID")
    o.objectiveID=oid
    faction="Alliance";AT.RefreshQuestHUD()
    assert(not row.objectives[1].text:find("Use the Toxin Extractor",1,true),"no cue on contradictory faction")
    faction="Horde"
    o.itemID,o.objectiveID,o.text=273015,477910,"Toxin Extractor: 0/1"
    AT.RefreshQuestHUD()
    assert(row.objectives[1].text=="Toxin Extractor: 0/1","sibling extractor ownership remains independent")
    o.itemID,o.objectiveID,o.text=item,oid,itemName..": 0/"..need
    o.objectiveID=oid
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=1,finished=false}),"no hint on conflicting item")
    assert(not s.GetQuestLootPreparationHint(q,item,{type="item",objectiveID=oid,itemID=item,finished=true}),"no hint when already complete")
    GetLocale=function()return "frFR" end
    assert(not s.GetQuestLootPreparationHint(q,item,o),"no English hint in unrelated locale")
    GetLocale=function()return "enUS" end
    AT.db.rankQuestDropRates,AT.db.rankQuestLegacyDropRates=previousRates,previousClassic
    o.finished,o.text=true,itemName..": 5/5";AT.RefreshQuestHUD()
    assert(row.objectives[1].text:find("5/5",1,true),"completion preserves native sample progress")

    assert(not row.objectives[1].text:find("Use the Toxin Extractor",1,true),"finished objective has no prep instruction")
    assert((row.objectiveMobIcons[1] and row.objectiveMobIcons[1].shown), "completed objective has only its documented source set")
    MenuUtil,IsInGroup,C_Item=priorMenu,priorGroup,oldItems
    C_Container,C_QuestLog.IsOnQuest,UnitFactionGroup=oldContainer,oldOnQuest,oldFaction
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Gloomrise extraction, exact corpse portrait, original item and separate ownership guards: "..item)
end

do
local q,item,oid,title=60,772,380129,"Kobold Candles"
local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences"}
local saved,s={},{}
for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do
    assert(loadfile("NQT/"..file..".lua"))("NQT",s)
end
for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
local group,rates,groups=IsInGroup,AT.db.rankQuestDropRates,true
IsInGroup=function() return groups end
AT.db.rankQuestDropRates=nil
GetLocale=function()return "enUS" end
entries[5],dest[q]={questID=q,title=title},1
local o={type="item",itemID=item,objectiveID=oid,text="Large Candle: 0/8",finished=false}
C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
AT.RefreshQuestHUD()
local search
for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
assert(search):SetText(title)
local row; for _,obj in ipairs(objs) do if obj.qid==q and obj:IsShown() then row=obj;break end end; assert(row,"exact native quest visible")
assert(row.objectives[1].text=="Large Candle: 0/8 (32%)","exact active party sample should display only its unchanged percentage")
local documented={[40]=true,[327]=true,[475]=true,[476]=true}
local seen={}
for _,icon in ipairs(row.objectiveMobIcons) do
    if icon.shown then
        assert(documented[icon.npcID] and icon.dropItem==item)
        seen[icon.npcID]=true
        icon.scripts.OnEnter(icon)
        local tip
        for _,child in ipairs(objs)do if child.owner==icon and child.portrait then tip=child end end
        assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
        icon.scripts.OnLeave(icon)
    end
end
for npc in pairs(documented) do assert(seen[npc],"keep each documented Kobold macro target") end
groups=false;AT.RefreshQuestHUD()
assert(row.objectives[1].text=="Large Candle: 0/8 (53%)","own solo value stays 53%, never the party estimate")
AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
assert(row.objectives[1].text=="Large Candle: 0/8","master rate switch still clears the percentage")
IsInGroup,GetLocale,AT.db.rankQuestDropRates=group,locale,rates
search.scripts.OnEscapePressed(search)
for _,k in ipairs(keys)do AT[k]=saved[k] end
entries[5],C_QuestLog.GetQuestObjectives,dest[q]=old,orig,prior
AT.RefreshQuestHUD()
print("PASS exact real Kobold Candles party rate only, solo/macro/master controls unchanged")




end

do
local q,item,oid,npc,pic,title=98203,279913,476999,270772,146443,"Witch Doctor Ti'ik"
local caption="Witch Doctor Ti'ik's Head"
local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences","SetQuestMobTarget"}
local saved,s={},{}
for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"}) do
    assert(loadfile("NQT/"..file..".lua"))("NQT",s)
end
for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],s[k] end
local group,rates,oldItem,oldMenu=IsInGroup,AT.db.rankQuestDropRates,C_Item,MenuUtil
local target
MenuUtil=nil;C_Item={GetItemNameByID=function() return nil end}
AT.SetQuestMobTarget=function(name) target=name end
IsInGroup=function() return false end
AT.db.rankQuestDropRates=nil
GetLocale=function()return "enUS" end
entries[5],dest[q]={questID=q,title=title},1
local function make(text,record,required,explicit)
    return {type="item",itemID=explicit,objectiveID=record,numRequired=required,text=text,finished=false}
end
local o=make(caption..": 0/1")
C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
AT.RefreshQuestHUD()
local search
for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
assert(search):SetText(title)
local row;for _,obj in ipairs(objs) do if obj.qid==q and obj:IsShown() then row=obj;break end end
assert(row,"exact native quest visible")
local function portrait()
    local icon,count
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown then count=(count or 0)+1;if i.npcID==npc and i.displayID==pic and i.dropItem==item then icon=i end end
    end
    return count==1 and icon
end
    assert(row.objectives[1].text==caption..": 0/1")
    local icon=assert(portrait(),"caption-only live objective uses exact authored source")
    icon.scripts.OnClick(icon,"LeftButton");assert(target==title)
    icon.scripts.OnEnter(icon)
    local tip; for _,child in ipairs(objs)do if child.owner==icon and child.portrait then tip=child end end
    assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
    icon.scripts.OnLeave(icon)
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(portrait() and row.objectives[1].text==caption..": 0/1","same target, no invented group rate")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(portrait() and row.objectives[1].text==caption..": 0/1","target not coupled to rate display")
    for _,bad in ipairs({
        make(caption..": 0/1",oid+1,1),make(caption..": 0/1",oid,1,item+1),make(caption..": 0/2",oid,2),
        make(caption..": 0/1",nil,nil),make("Generic Head: 0/1"),
    })do
        if bad.text==caption..": 0/1" and bad.objectiveID==nil and bad.itemID==nil then bad.text=caption end
        o=bad;AT.RefreshQuestHUD();assert(not portrait(),"not enough or contradictory identity must not infer a macro")
    end
    o=make(caption..": 0/1");GetLocale=function() return "frFR" end;AT.RefreshQuestHUD();assert(not portrait())
    GetLocale=function() return "enGB" end;AT.RefreshQuestHUD();assert(portrait())
o=make(caption..": 0/1",oid,1,item);AT.RefreshQuestHUD()
assert(portrait(),"native explicit item path remains unchanged")
o=make("Ti'ik's Head: 0/1");AT.RefreshQuestHUD()
assert(portrait(),"already-correct inventory-name path remains unchanged")
IsInGroup,GetLocale,AT.db.rankQuestDropRates,C_Item,MenuUtil=group,locale,rates,oldItem,oldMenu
search.scripts.OnEscapePressed(search)
for _,k in ipairs(keys)do AT[k]=saved[k] end
entries[5],C_QuestLog.GetQuestObjectives,dest[q]=old,orig,prior
AT.RefreshQuestHUD()
print("PASS exact Ti'ik caption and existing numeric/inventory-name paths")

end

do
for _,test in ipairs({
    {93737,260880,467283,"The Broken Construct","Obtain Air Construct Core from the Bandit Camp","Air Construct Core","Construct Parts"},
    {94615,267223,469543,"Foal Play","Find Clues","Pawprint Tracing","Track"},
}) do
    local q,item,oid,title,caption,inventory,object=unpack(test)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","GetQuestObjectiveAcquisitionHint","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences"}
    local saved,s={},{}
    for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"})do
        assert(loadfile("NQT/"..file..".lua"))("NQT",s)
    end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,oldItem=IsInGroup,AT.db.rankQuestDropRates,C_Item
    C_Item={GetItemNameByID=function() return nil end}
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local function make(text,record,required,explicit)
        return {type="item",itemID=explicit,objectiveID=record,numRequired=required,text=text,finished=false}
    end
    local o=make(caption..": 0/1")
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(title)
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact native quest visible")
    local function found() return row.objectives[1].text:find("Loot: "..object,1,true) end
        assert(found(),"real caption row displays its exact object source")
        IsInGroup=function()return true end;AT.RefreshQuestHUD();assert(found())
        AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(found())
        for _,bad in ipairs({make(caption..": 0/1",oid+1,1),make(caption..": 0/1",oid,1,item+1),
            make(caption..": 0/2",oid,2),make(caption),make("Unrelated item: 0/1")})do
            o=bad;AT.RefreshQuestHUD();assert(not found(),"no exact object on conflicting/unsupported objective")
        end
        o=make(caption..": 0/1");GetLocale=function()return "frFR" end;AT.RefreshQuestHUD();assert(not found())
        GetLocale=function()return "enGB" end;AT.RefreshQuestHUD();assert(found())
        o.finished,o.text=true,caption..": 1/1";AT.RefreshQuestHUD();assert(not found())
    o=make(caption..": 0/1",oid,1,item);AT.RefreshQuestHUD()
    assert(found(),"existing explicit native source preserved")
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no fake macro for ground object") end
    assert(not row.objectives[1].text:find("%%"),"no unsupported odds")
    if q==93737 then
        for _,native in ipairs({
            {"Obtain Crystallized lightning from the Shriekling Cave",467281,260881},
            {"Obtain Enchanted Gyrozephyr from Windsong Lake",467282,260883},
        })do
            o=make(native[1]..": 0/1");AT.RefreshQuestHUD()
            assert(found() and row.objectives[1].text:find(native[1],1,true),"both existing sibling object captions preserved")
            local resolved=AT.ResolveRankQuestObjectiveItem(q,o,o.text)
            assert(resolved==native[3],"shared object name does not conflate different item IDs")
        end
    end
    IsInGroup,GetLocale,AT.db.rankQuestDropRates,C_Item=group,locale,rates,oldItem
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,dest[q]=old,orig,prior
    AT.RefreshQuestHUD()
    print("PASS exact cold object source and explicit native path",q)
end

end

do
local q,title,caption,oid,npc,item,spell=92894,"Bone Raising","Summon or Slay Haggard Bones",465787,253446,255403,1259093
local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
local keys={"GetQuestKillMobName","GetQuestCombatSources","GetQuestObjectiveAcquisitionHint","GetQuestSpecialItemFallback","GetQuestItemTargets","IsScriptedQuestObjective","ForeverQuestItemNames","ForeverItemQuestUses","ForeverQuestFacts","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","NQTDB"}
local saved,s={},{}
for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestItems"})do
    assert(loadfile("NQT/"..file..".lua"))("NQT",s)
end
for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
local oldItem,oldContainer,oldOnQuest=C_Item,C_Container,C_QuestLog.IsOnQuest
local owned,liveSpell=true,spell
C_Container=nil
C_QuestLog.IsOnQuest=function(id) if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
C_Item=setmetatable({
    GetItemCount=function(id) return id==item and owned and 1 or 0 end,
    GetItemIconByID=function(id) if id==item then return 133 end end,
    GetItemSpell=function(id) if id==item then return "Enhanced Necromancy Staff",liveSpell end end,
},{__index=oldItem or {}})
GetLocale=function()return "enUS" end
entries[5],dest[q]={questID=q,title=title},1
local o={type="monster",text=caption..": 0/10",objectiveID=oid,npcID=npc,finished=false}
local reputation={type="reputation",objectiveID=465788,text="Magram Clan reputation: 9000/9000",finished=true}
C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o,reputation} end return orig(id) end
AT.RefreshQuestHUD()
local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
assert(search):SetText(title)
local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
assert(row,"exact native quest visible")
local instruction="Use the Enhanced Necromancy Staff on the emerging undead in the Valley of Bones"
local function found()return row.objectives[1].text:find(instruction,1,true) end
assert(row.item.shown and row.item.link=="item:"..item,"existing exact provided staff remains independently clickable")
    assert(found())
    assert(not row.objectives[2].text:find(instruction,1,true),"no instruction on the reputation gate")
    for _,k in ipairs({"objectiveID","npcID","objectID","itemID"})do
        local id=o[k];o[k]=999;AT.RefreshQuestHUD();assert(not found(),"do not override contradictory identity: "..k);o[k]=id
    end
    liveSpell=999;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
    liveSpell=spell;owned=false;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
    owned=true;AT.RefreshQuestHUD();assert(found() and row.item.shown)
    GetLocale=function()return "frFR" end;AT.RefreshQuestHUD();assert(not found())
    GetLocale=function()return "enGB" end;AT.RefreshQuestHUD();assert(found())
    o.finished,o.text=true,caption..": 10/10";AT.RefreshQuestHUD();assert(not found(),"finished counter does not repeat instruction")
    assert(row.objectives[1].text:find("10/10",1,true),"native progress remains")
for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"do not force a kill macro for the native hybrid step") end
C_Item,C_Container,C_QuestLog.IsOnQuest=oldItem,oldContainer,oldOnQuest
search.scripts.OnEscapePressed(search)
for _,k in ipairs(keys)do AT[k]=saved[k] end
entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
AT.RefreshQuestHUD()
print("PASS exact Bone Raising hybrid method and existing manual item")

end

do
local q,title,caption,oid,tear,item,spell=91685,"Ley of the Land","Tear of Mennar",463174,246938,247238,1244625
local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
local keys={"GetQuestKillMobName","GetQuestCombatSources","GetQuestObjectiveAcquisitionHint","GetQuestSpecialItemFallback","GetQuestItemTargets","IsScriptedQuestObjective","ForeverQuestItemNames","ForeverItemQuestUses","ForeverQuestFacts","ForeverObservedQuestUses","ForeverProvidedQuestUses","ForeverInstructedQuestUses","NQTDB"}
local saved,s={},{}
for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestItems"})do
    assert(loadfile("NQT/"..file..".lua"))("NQT",s)
end
for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
local oldItem,oldContainer,oldOnQuest,oldFaction=C_Item,C_Container,C_QuestLog.IsOnQuest,UnitFactionGroup
local faction="Horde";UnitFactionGroup=function()return faction end
local owned,liveSpell=true,spell
C_Container=nil
C_QuestLog.IsOnQuest=function(id) if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
C_Item=setmetatable({
    GetItemCount=function(id) return id==item and owned and 1 or 0 end,
    GetItemIconByID=function(id) if id==item then return 133 end end,
    GetItemSpell=function(id) if id==item then return "Mana-Siphoning Wand",liveSpell end end,
},{__index=oldItem or {}})
GetLocale=function()return "enUS" end
entries[5],dest[q]={questID=q,title=title},1
local o={type="item",text=caption..": 0/1",objectiveID=oid,itemID=tear,finished=false}
C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
AT.RefreshQuestHUD()
local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
assert(search):SetText(title)
local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
assert(row,"exact native quest visible")
local instruction="Use the Mana-Siphoning Wand on the Leyline Rift in Lake Mennar"
local function found()return row.objectives[1].text:find(instruction,1,true) end
assert(row.item.shown and row.item.link=="item:"..item,"existing exact provided staff remains independently clickable")
    assert(found())
    for _,k in ipairs({"objectiveID","npcID","objectID","itemID"})do
        local id=o[k];o[k]=999;AT.RefreshQuestHUD();assert(not found(),"do not override contradictory identity: "..k);o[k]=id
    end
    faction="Alliance";AT.RefreshQuestHUD();assert(not found());faction="Horde"
    liveSpell=999;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
    liveSpell=spell;owned=false;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
    owned=true;AT.RefreshQuestHUD();assert(found() and row.item.shown)
    GetLocale=function()return "frFR" end;AT.RefreshQuestHUD();assert(not found())
    GetLocale=function()return "enGB" end;AT.RefreshQuestHUD();assert(found())
    o.finished,o.text=true,caption..": 1/1";AT.RefreshQuestHUD();assert(not found(),"finished counter does not repeat instruction")
    assert(row.objectives[1].text:find("1/1",1,true),"native progress remains")
for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no creature macro for this item use") end
C_Item,C_Container,C_QuestLog.IsOnQuest,UnitFactionGroup=oldItem,oldContainer,oldOnQuest,oldFaction
search.scripts.OnEscapePressed(search)
for _,k in ipairs(keys)do AT[k]=saved[k] end
entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
AT.RefreshQuestHUD()
print("PASS exact Ley of the Land rift target and existing manual wand")

end

do
local q,title,item,oid,name=9556,"To The Victor...",13180,382077,"Stratholme Supply Crate"
local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
local keys={"GetQuestLootObjectName","GetQuestDropMobNames","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
local saved,s={},{}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do
    assert(loadfile("NQT/"..f..".lua"))("NQT",s)
end
for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
local group,rates=IsInGroup,AT.db.rankQuestDropRates
IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil
GetLocale=function()return "enUS" end
entries[5],dest[q]={questID=q,title=title},1
local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Stratholme Holy Water: 0/1",finished=false}
C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
AT.RefreshQuestHUD()
local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
assert(search):SetText(tostring(q))
local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
assert(row,"exact quest visible")
local hint="Loot: "..name
local function found()return row.objectives[1].text:find(hint,1,true) end
    local full=o.text.."  |cff9bd6d4"..hint.."|r"
    assert(row.objectives[1].text==full)
    IsInGroup=function()return true end;AT.RefreshQuestHUD();assert(row.objectives[1].text==full)
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==full)
    local n,id=s.GetQuestLootObjectName(q,item);assert(n==name and id==181085)
    o.itemID=item+1;AT.RefreshQuestHUD();assert(not found());o.itemID=item
    o.finished,o.text=true,"Stratholme Holy Water: 1/1";AT.RefreshQuestHUD();assert(not found())
assert(not row.objectives[1].text:find("%%"),"no unsupported percentage from observed windows")
for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no creature macro for supply crate") end
local n,id=s.GetQuestLootObjectName(5243,item);assert(n==name and id==181085)
for _,other in ipairs({7642,97179})do assert(not s.GetQuestLootObjectName(other,item),"unattributed Collection of Goods rows remain unchanged") end
IsInGroup,AT.db.rankQuestDropRates=group,rates
search.scripts.OnEscapePressed(search)
for _,k in ipairs(keys)do AT[k]=saved[k] end
entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
AT.RefreshQuestHUD()
print("PASS exact To The Victor holy-water crate, no cross-quest, rate or macro leakage")

end

do
for _,f in ipairs({
    {93224,466320,"Carved Centaur Totems"},
    {93225,466323,"Carved Centaur Totems"},
    {92811,465571,"Economic Warfare"},
})do
    local q,oid,title=unpack(f)
    local item=254432
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences","SetQuestMobTarget"}
    local saved,s={},{}
    for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"})do
        assert(loadfile("NQT/"..file..".lua"))("NQT",s)
    end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,oldMenu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local target;AT.SetQuestMobTarget=function(name)target=name end
    MenuUtil=nil;IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=5,text="Carved Centaur Totem: 0/5",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact quest visible")
    local oldSources={[12977]=true,[4644]=true,[4645]=true,[4639]=true,[4638]=true,[4642]=true,[4641]=true,[4640]=true,[4655]=true}
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then
                assert(i.dropItem==item and i.npcID and not ids[i.npcID],"exact item-bound source identities remain distinct")
                ids[i.npcID]=i;count=count+1
            end
        end
        return ids,count
    end
    local ids,count=collect()
    for npc in pairs(oldSources)do assert(ids[npc],"established exact source must remain") end
    if q==92811 then
        assert(not ids[4635] and count==9,"unattributed Economic Warfare remains at original nine")
    else
        local i=assert(ids[4635],"targeted Windchaser must be clickable")
        assert(i.displayID==4871 and count==10)
        i.scripts.OnClick(i,"LeftButton");assert(target=="Kolkar Windchaser")
    end
    local oldRate="Carved Centaur Totem: 0/5 (12%\226\128\14727%)"
    assert(row.objectives[1].text==oldRate,"original numerical label preserved")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==oldRate,"existing group label preserved")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"rate toggle still independent")
    local n,art=s.GetQuestMobDisplayID("Magram Marauder",true,q,item)
    assert(art==4644 and n,"do not substitute same-name alternate Magram NPC")
    o.itemID=item+1;AT.RefreshQuestHUD()
    local noSource,noCount=collect()
    assert(not noSource[4635] and noCount==0,"wrong item does not inherit source")
    print("PASS exact Desolace total and stock rates",q)
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,oldMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
end

end

do
local q,oid,title,item=96391,473135,"Underground Map",274268
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences","SetQuestMobTarget"}
    local saved,s={},{}
    for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"})do
        assert(loadfile("NQT/"..file..".lua"))("NQT",s)
    end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,oldMenu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local target;AT.SetQuestMobTarget=function(name)target=name end
    MenuUtil=nil;IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Dark Iron Map: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then
                assert(i.dropItem==item and i.npcID and not ids[i.npcID],"exact item-bound source identities remain distinct")
                ids[i.npcID]=i;count=count+1
            end
        end
        return ids,count
    end
    local ids,count=collect()
    assert(ids[6124] and ids[6124].displayID==4957 and ids[6124].mobName=="Captain Beld","established exact source remains")
        local i=assert(ids[6123],"verified new source must be clickable")
        assert(i.displayID==4956 and count==2)
        i.scripts.OnClick(i,"LeftButton");assert(target=="Dark Iron Spy")
        i.scripts.OnEnter(i)
        local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==i then tip=child end end
        assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
        i.scripts.OnLeave(i)
    assert(row.objectives[1].text==o.text,"original no-rate line preserved")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"original group line preserved")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"rate toggle remains independent")
    local oldModel,oldNPC=s.GetQuestMobDisplayID("Captain Beld",true,96393,item)
    local unrelated=s.GetQuestDropMobNames(item,96393)
    assert(oldNPC==6124 and oldModel==4957 and #unrelated==1 and unrelated[1]=="Captain Beld","unrelated input preserves earlier generic fallback without the new exact source")
    local head=s.GetQuestDropMobNames(274286,96393)
    assert(#head==1 and head[1]=="Durgen Dirgehammer","separate named boss objective unchanged")
    o.itemID=item+1;AT.RefreshQuestHUD()
    local noSource,noCount=collect()
    assert(not noSource[6123] and noCount==0,"wrong item does not inherit source")
    print("PASS exact Dark Iron Map source and stock controls",q)
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,oldMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()


end

do
local q,oid,title,item=92070,464121,"A Lost Memento",249698
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ForeverQuestFacts","ForeverQuestItemNames","ForeverEarlyDropSamples","ForeverGroupedQuestDropSamples","ForeverQuestDropSamples","ForeverSoloQuestWindowSamples","ObservedQuestDrops","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","NQTDB","ClassicQuestDropReferences","SetQuestMobTarget"}
    local saved,s={},{}
    for _,file in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs","EverlootDrops","ClassicQuestDropReferences"})do
        assert(loadfile("NQT/"..file..".lua"))("NQT",s)
    end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,oldMenu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local target;AT.SetQuestMobTarget=function(name)target=name end
    MenuUtil=nil;IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Feathered Charm Necklace: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then
                assert(i.dropItem==item and i.npcID and not ids[i.npcID],"exact item-bound source identities remain distinct")
                ids[i.npcID]=i;count=count+1
            end
        end
        return ids,count
    end
    local ids,count=collect()
        local i=assert(ids[247235],"verified new source must be clickable")
        assert(i.displayID==2011 and count==1)
        i.scripts.OnClick(i,"LeftButton");assert(target=="Legashi Subjugator")
        i.scripts.OnEnter(i)
        local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==i then tip=child end end
        assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
        i.scripts.OnLeave(i)
    assert(row.objectives[1].text==o.text,"original no-rate line preserved")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"original group line preserved")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"rate toggle remains independent")
    assert(not s.GetQuestDropMobNames(item,92069),"sibling quest does not inherit verified source")
    local guidance=assert(s.NQTDB.ItemStarterWitnesses[q]);assert(guidance[1]==item and not guidance[3] and guidance[4]=="enemies including Felfire Imp" and guidance[5]=="Blackmaw Hold","existing independent guide pickup stays unchanged")
    o.itemID=item+1;AT.RefreshQuestHUD()
    local noSource,noCount=collect()
    assert(not noSource[247235] and noCount==0,"wrong item does not inherit source")
    print("PASS exact Feathered Charm Necklace source and stock controls",q)
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,oldMenu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()



end

do
for _,p in ipairs({
    {7738,18972,383989,1,"Perfect Yeti Hide","Perfect Yeti Hide",{5299},{{5297,3209,"Elder Rage Scar"}}},
    {2880,9259,382218,5,"Troll Necklace Bounty","Troll Tribal Necklace",{2641,2642,2643,2644,2645,2646,2647,2648,2654,4466,4467},
        {{2640,6542,"Vilebranch Witch Doctor"},{2649,6479,"Witherbark Scalper"},{2650,6480,"Witherbark Zealot"},{2651,6483,"Witherbark Hideskinner"},{4465,6508,"Vilebranch Warrior"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local stock=caption..": 0/"..need..(q==2880 and " (20%)" or "")
    assert(row.objectives[1].text==stock,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    if q==2880 then
        local options={}
        MenuUtil={CreateContextMenu=function(_,build)
            build(nil,{CreateButton=function(_,name,action) options[name]=action end})
        end}
        AT.RefreshQuestHUD()
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton") end
        end
        assert(next(options),"modern overflow built from the real buttons")
        local tooltipAvailable={}
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown and i.mobName then tooltipAvailable[i.mobName]=i end
        end
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (tooltipAvailable[name] and function() local i=tooltipAvailable[name];i.scripts.OnClick(i,"LeftButton") end)
            assert(click,"every new named target is genuinely selectable in modern overflow")
            target=nil;click();assert(target==name)
        end
        MenuUtil=nil;AT.RefreshQuestHUD()
    end
    if q==7738 then
        local same=s.GetQuestDropMobNames(18947,7734)
        assert(#same==4 and table.concat(same,","):find("Elder Rage Scar",1,true) and table.concat(same,","):find("Lurking Feral Scar",1,true),"specific Improved Quality hides preserve Elder and add only the verified Lurking source")
        local other=s.GetQuestDropMobNames(item,7733)
        assert(#other==1 and other[1]=="Ferocious Rage Scar","no new generic scope in unrelated hides quest")
    else
        local other=s.GetQuestDropMobNames(item,485)
        assert(#other==11,"no new generic scope in unrelated Hinterlands quest")
    end
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end

end

do
for _,p in ipairs({
    {485,8704,380576,1,"Find OOX-09/HL!","OOX-09/HL Distress Beacon",{2924},
      {{2645,6538,"Vilebranch Shadow Hunter"},{2694,6548,"Highvale Ranger"},{4467,6535,"Vilebranch Soothsayer"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local stock=caption..": 0/"..need.." (1%)"
    assert(row.objectives[1].text==stock,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local prior=s.GetQuestDropMobNames(item,836)
    assert(#prior==1 and prior[1]=="Silvermane Wolf","generic fallback on an unrelated quest remains untouched")
    local localRobot=assert(s.NQTDB.ObservedTurnInNames[q])
    assert(localRobot[1]==7806 and localRobot[2]=="Homing Robot OOX-09/HL")
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end


end

do
for _,v in ipairs({
    {3062,9528,381981,9530,11840,"Dark Heart","Edana's Dark Heart","Hatetalon Horn","Blow the Hatetalon Horn by the Hatetalon stones to summon Edana",8075,974,"Edana Hatetalon"},
    {3528,10662,382655,10465,12346,"The God Hakkar","Filled Egg of Hakkar","Egg of Hakkar","Use the Egg of Hakkar in the Sanctum of the Fallen God"},
})do
    local q,item,oid,tool,spell,title,caption,toolName,instruction,npc,picture,targetName=unpack(v)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestLootPreparationHint","GetQuestObjectiveAcquisitionHint","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","ForeverProvidedQuestUses","ForeverObservedQuestUses","ForeverInstructedQuestUses","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local oldItem,oldContainer,oldOnQuest=C_Item,C_Container,C_QuestLog.IsOnQuest
    local owns,liveSpell=true,spell
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id)return id==tool and owns and 1 or 0 end,
        GetItemIconByID=function(id)if id==tool then return 133 end end,
        GetItemSpell=function(id)if id==tool then return toolName,liveSpell end end},{__index=oldItem or {}})
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text=caption..": 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function found() return row.objectives[1].text:find(instruction,1,true) end
        assert(found() and row.item.shown and row.item.link=="item:"..tool)
        for _,k in ipairs({"objectiveID","objectID","itemID","npcID"})do
            local id=o[k];o[k]=999;AT.RefreshQuestHUD();assert(not found(),"reject contradictory "..k);o[k]=id
        end
        liveSpell=999;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        liveSpell=spell;owns=false;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        owns=true;AT.RefreshQuestHUD();assert(found() and row.item.shown)
        GetLocale=function() return "frFR" end;AT.RefreshQuestHUD();assert(not found())
        GetLocale=function() return "enGB" end;AT.RefreshQuestHUD();assert(found())
    local count=0
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown then
            assert(i.npcID==npc and i.displayID==picture and i.dropItem==item)
            i.scripts.OnClick(i,"LeftButton");assert(target==targetName)
            count=count+1
        end
    end
    assert(count==(npc and 1 or 0),"existing Edana retained; no fake Hakkar drop portrait")
    local stock=caption..": 0/1"..(q==3062 and " (100%)" or "")
    local annotated=stock.."  |cff9bd6d4"..instruction.."|r"
    assert(row.objectives[1].text==annotated,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==annotated,"archived party label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==caption..": 0/1  |cff9bd6d4"..instruction.."|r","rate settings independent from instructions")
    o.finished,o.text=true,caption..": 1/1";AT.RefreshQuestHUD();assert(not found())
    assert(row.objectives[1].text:find("1/1",1,true),"native progress unchanged")
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    C_Item,C_Container,C_QuestLog.IsOnQuest=oldItem,oldContainer,oldOnQuest
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact manual encounter prep and original controls",q)
end

end

do
for _,v in ipairs({
    {272,15885,380044,15883,19720,"Trial of the Sea Lion","Pendant of the Sea Lion","Half Pendant of Aquatic Endurance","Combine both pendant halves at the Shrine of Remulos",nil,nil,nil,15882},
    {94888,nil,469299,265821,1277271,"No Soldier Left Behind","Farholde Scouts rescued","Twilight Cage Key","Use the Twilight Cage Key on a Twilight Cage in Twilight's Shroud",256799,139889,"Twilight Champion",nil},
})do
    local q,item,oid,tool,spell,title,caption,toolName,instruction,npc,picture,targetName,otherItem=unpack(v,1,13)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestCombatSources","GetQuestLootPreparationHint","GetQuestObjectiveAcquisitionHint","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","ForeverProvidedQuestUses","ForeverObservedQuestUses","ForeverInstructedQuestUses","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local oldItem,oldContainer,oldOnQuest=C_Item,C_Container,C_QuestLog.IsOnQuest
    local owns,liveSpell,ownsOther=true,spell,true
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id)return (id==tool and owns or otherItem and id==otherItem and ownsOther) and 1 or 0 end,
        GetItemIconByID=function(id)if id==tool then return 133 end end,
        GetItemSpell=function(id)if id==tool then return toolName,liveSpell end end},{__index=oldItem or {}})
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local need=item and 1 or 5
    local o={type=item and "item" or "monster",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false,npcID=item and nil or 272737}
    if item then o.npcID=nil end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function found() return row.objectives[1].text:find(instruction,1,true) end
        assert(found() and row.item.shown and row.item.link=="item:"..tool)
        for _,k in ipairs({"objectiveID","objectID","itemID","npcID"})do
            local id=o[k];o[k]=999;AT.RefreshQuestHUD();assert(not found(),"reject contradictory "..k);o[k]=id
        end
        liveSpell=999;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        liveSpell=spell;owns=false;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        owns=true;AT.RefreshQuestHUD();assert(found() and row.item.shown)
        if otherItem then
            ownsOther=false;AT.RefreshQuestHUD();assert(not found() and row.item.shown,"existing button alone survives incomplete components")
            ownsOther=true;AT.RefreshQuestHUD();assert(found())
        end
        GetLocale=function() return "frFR" end;AT.RefreshQuestHUD();assert(not found())
        GetLocale=function() return "enGB" end;AT.RefreshQuestHUD();assert(found())
    local count=0
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown then
            assert(i.npcID==npc and i.displayID==picture and i.dropItem==item)
            i.scripts.OnClick(i,"LeftButton");assert(target==targetName)
            count=count+1
        end
    end
    assert(count==(npc and 1 or 0),"existing Champion retained; no fake pendant portrait")
    local annotated=o.text.."  |cff9bd6d4"..instruction.."|r"
    assert(row.objectives[1].text==annotated,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==annotated,"archived party label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==annotated)
    assert(not s.GetQuestObjectiveAcquisitionHint(q==272 and 30 or 94748,item,o),"no new instruction on a separate analogue")
    o.finished,o.text=true,caption..": "..need.."/"..need;AT.RefreshQuestHUD();assert(not found())
    assert(row.objectives[1].text:find(need.."/"..need,1,true),"native progress unchanged")
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    C_Item,C_Container,C_QuestLog.IsOnQuest=oldItem,oldContainer,oldOnQuest
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact manual encounter prep and original controls",q)
end


end

do
for _,p in ipairs({
    {96246,273050,472593,5,"Blackmaw Pouches","Blackmaw Pouch",{247198,250023,255347,255394},{{247195,140708,"Withermaw"}}},
    {97327,273050,475808,5,"Blackmaw Pouches","Blackmaw Pouch",{247198,250023,255347,255394},{{247195,140708,"Withermaw"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    assert(row.objectives[1].text==o.text,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text,"archived group label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local prior=s.GetQuestDropMobNames(item,92070)
    assert(#prior==4 and not table.concat(prior,","):find("Withermaw",1,true),"generic fallback on unrelated Blackmaw quest remains four")
    local oldSource=s.GetQuestDropMobNames(249697,92069)
    assert(#oldSource==1 and oldSource[1]=="Withermaw","previous distinct Withermaw item retains exact source")
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end


end

do
for _,v in ipairs({
    {94748,nil,469111,265821,1277271,"Break Their Chains","Rog'mar Scout rescued","Twilight Cage Key","Use the Twilight Cage Key to free Rog'mar scouts in Twilight's Shroud",256799,139889,"Twilight Champion",nil},
})do
    local q,item,oid,tool,spell,title,caption,toolName,instruction,npc,picture,targetName,otherItem=unpack(v,1,13)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestCombatSources","GetQuestLootPreparationHint","GetQuestObjectiveAcquisitionHint","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","ForeverProvidedQuestUses","ForeverObservedQuestUses","ForeverInstructedQuestUses","SetQuestMobTarget"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    local oldItem,oldContainer,oldOnQuest=C_Item,C_Container,C_QuestLog.IsOnQuest
    local owns,liveSpell,ownsOther=true,spell,true
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({GetItemCount=function(id)return (id==tool and owns or otherItem and id==otherItem and ownsOther) and 1 or 0 end,
        GetItemIconByID=function(id)if id==tool then return 133 end end,
        GetItemSpell=function(id)if id==tool then return toolName,liveSpell end end},{__index=oldItem or {}})
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local need=item and 1 or 5
    local o={type=item and "item" or "monster",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false,npcID=item and nil or 272737}
    if item then o.npcID=nil end
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function found() return row.objectives[1].text:find(instruction,1,true) end
        assert(found() and row.item.shown and row.item.link=="item:"..tool)
        for _,k in ipairs({"objectiveID","objectID","itemID","npcID"})do
            local id=o[k];o[k]=999;AT.RefreshQuestHUD();assert(not found(),"reject contradictory "..k);o[k]=id
        end
        liveSpell=999;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        liveSpell=spell;owns=false;AT.RefreshQuestHUD();assert(not found() and not row.item.shown)
        owns=true;AT.RefreshQuestHUD();assert(found() and row.item.shown)
        if otherItem then
            ownsOther=false;AT.RefreshQuestHUD();assert(not found() and row.item.shown,"existing button alone survives incomplete components")
            ownsOther=true;AT.RefreshQuestHUD();assert(found())
        end
        GetLocale=function() return "frFR" end;AT.RefreshQuestHUD();assert(not found())
        GetLocale=function() return "enGB" end;AT.RefreshQuestHUD();assert(found())
    local count=0
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown then
            assert(i.npcID==npc and i.displayID==picture and i.dropItem==item)
            i.scripts.OnClick(i,"LeftButton");assert(target==targetName)
            count=count+1
        end
    end
    assert(count==(npc and 1 or 0),"existing Champion retained; no fake pendant portrait")
    local annotated=o.text.."  |cff9bd6d4"..instruction.."|r"
    assert(row.objectives[1].text==annotated,"archived solo label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD();assert(row.objectives[1].text==annotated)
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==annotated)
    assert(not s.GetQuestObjectiveAcquisitionHint(94888,item,o),"Horde objective cannot match the Alliance row")
    o.finished,o.text=true,caption..": "..need.."/"..need;AT.RefreshQuestHUD();assert(not found())
    assert(row.objectives[1].text:find(need.."/"..need,1,true),"native progress unchanged")
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    C_Item,C_Container,C_QuestLog.IsOnQuest=oldItem,oldContainer,oldOnQuest
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact manual encounter prep and original controls",q)
end

do
    local q,item,oid,title=7067,17758,383776,"The Pariah's Instructions"
    local amulet,gem=17757,17761
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"GetQuestObjectiveAcquisitionHint","GetQuestDropMobNames","NQTDB","ForeverQuestFacts","ForeverQuestItemNames","ForeverProvidedQuestUses","ForeverObservedQuestUses","ForeverInstructedQuestUses"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local oldItem,oldContainer,oldOnQuest=C_Item,C_Container,C_QuestLog.IsOnQuest
    local holds,gemOwned,amuletSpell,primaryOwned=true,true,21960,false
    C_Container=nil
    C_QuestLog.IsOnQuest=function(id)if id==q then return true end if oldOnQuest then return oldOnQuest(id) end end
    C_Item=setmetatable({
        GetItemCount=function(id)return (id==amulet and holds or id==gem and gemOwned or id==17765 and primaryOwned) and 1 or 0 end,
        GetItemIconByID=function(id)if id==amulet or id==gem then return 133 end end,
        GetItemSpell=function(id)if id==amulet then return "Amulet of Spirits",amuletSpell elseif id==gem or id==17765 then return "Khan gem",21957 end end,
    },{__index=oldItem or {}})
    GetLocale=function()return "enUS" end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Amulet of Union: 0/1",finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function tile(id)
        for i,t in ipairs(row.itemTiles)do if t.shown and t.link=="item:"..id then return i,t end end
    end
    assert(tile(gem)==1,"same existing clickable gem in its first slot")
    local annotated=o.text.."  |cff9bd6d4Use a Khan gem to combine all five gems with the Amulet of Spirits|r"
    assert(row.objectives[1].text==annotated,"prior authored gem completion hint unchanged")
        assert(tile(amulet)==2,"native held manual tool has its own verified tile")
        amuletSpell=999;AT.RefreshQuestHUD();assert(not tile(amulet) and tile(gem)==1)
        amuletSpell=21960;holds=false;AT.RefreshQuestHUD();assert(not tile(amulet) and tile(gem)==1)
        holds=true;gemOwned=false;AT.RefreshQuestHUD();assert(tile(amulet)==1 and not tile(gem))
        gemOwned=true;AT.RefreshQuestHUD();assert(tile(gem)==1 and tile(amulet)==2)
        primaryOwned=true;AT.RefreshQuestHUD();assert(tile(17765)==1 and tile(gem)==2 and tile(amulet)==3,"both verified prior gems remain available before the new tool")
        C_QuestLog.IsOnQuest=function(id)if id==q then return false end end
        AT.RefreshQuestHUD();assert(not tile(amulet),"stale row cannot enable active-use tool")
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no fabricated spirit kill macro") end
    C_Item,C_Container,C_QuestLog.IsOnQuest=oldItem,oldContainer,oldOnQuest
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS native Amulet of Spirits tool and unchanged craft tile/cue",q)
end

end

do
for _,p in ipairs({
    {339,2728,381182,1,"Chapter I","Green Hills of Stranglethorn - Page 4",{667,669,694,780,1907,262397},{{813,637,"Colonel Kurzen"}}},
    {339,2732,381184,1,"Chapter I","Green Hills of Stranglethorn - Page 8",{669,674,694,696,697,939,1096,1907,4506,262397},{{660,4581,"Bloodscalp Witch Doctor"}}},
    {340,2734,380337,1,"Chapter II","Green Hills of Stranglethorn - Page 10",{674,709,937,1907},{{1094,7201,"Venture Co. Miner"}}},
    {340,2738,380339,1,"Chapter II","Green Hills of Stranglethorn - Page 14",{587,667,696,709,782,1565,1907,4505},{{942,4450,"Kurzen Witch Doctor"}}},
    {340,2740,380340,1,"Chapter II","Green Hills of Stranglethorn - Page 16",{595,671,674,697,702,782,1096,1144,1491},{{938,4439,"Kurzen Commando"},{978,4459,"Kurzen Subchief"}}},
    {341,2742,380068,1,"Chapter III","Green Hills of Stranglethorn - Page 18",{672,701,702,780,877,1096,1144,1565,4458,262397},{{1564,4461,"Bloodsail Warlock"}}},
    {341,2744,380069,1,"Chapter III","Green Hills of Stranglethorn - Page 20",{588,660,667,670,696,697,871},{{1142,11567,"Mosh'Ogg Brute"}}},
    {341,2745,380070,1,"Chapter III","Green Hills of Stranglethorn - Page 21",{587,597,667,674,702,780,1096},{{1907,4923,"Naga Explorer"}}},
    {342,2751,380380,1,"Chapter IV","Green Hills of Stranglethorn - Page 27",{669,671,674,701,938,940,1096,262397},{{941,4444,"Kurzen Headshrinker"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local dash="\226\128\147"
    local expectedRates={[2728]="3%"..dash.."5%",[2732]="3%"..dash.."4%",[2734]="1%"..dash.."2%",
        [2738]="3%",[2740]="3%",[2742]="3%",[2744]="3%"..dash.."5%",[2745]="3%",[2751]="1%"..dash.."10%"}
    local stock=o.text.." ("..expectedRates[item]..")"
    assert(row.objectives[1].text==stock,"archived solo numeric label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group numeric label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local inline={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then inline[i.mobName]=i end
    end
    assert(next(options),"real modern overflow populated")
    for _,actor in ipairs(positives)do
        local name=actor[3]
        local click=options[name] or (inline[name] and function() local i=inline[name];i.scripts.OnClick(i,"LeftButton") end)
        assert(click,"each new exact target is selectable in modern overflow")
        target=nil;click();assert(target==name)
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==#priorIds,"unrelated generic page roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"page sources must not leak across quests")
    end
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end


end

do
for _,p in ipairs({
    {3761,11018,380578,20,"Un'Goro Soil","Un'Goro Soil",{6505,6510,6512,6513,6516,6517,6527,6551,6554,9162,9163,9164,9166,9167},{{6518,9010,"Tar Lurker"},{6519,480,"Tar Lord"}}},
    {3764,11018,380640,20,"Un'Goro Soil","Un'Goro Soil",{6505,6510,6512,6513,6516,6517,6527,6551,6554,9162,9163,9164,9166,9167},{{6518,9010,"Tar Lurker"},{6519,480,"Tar Lord"}}},
    {4496,11018,382787,5,"Bungle in the Jungle","Un'Goro Soil",{6505,6510,6512,6513,6516,6517,6527,6551,6554,9162,9163,9164,9166,9167},{{6518,9010,"Tar Lurker"},{6519,480,"Tar Lord"}}},
    {6610,12207,382882,12,"Clamlette Surprise","Giant Egg",{2927,2928,2929,7450,7451,7455,249053,261914,272389},{{7808,12238,"Marauding Owlbeast"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local dash="\226\128\147"
    local expectedRates={[11018]="1%"..dash.."100%",[12207]="31%"..dash.."48%"}
    local stock=o.text.." ("..expectedRates[item]..")"
    assert(row.objectives[1].text==stock,"archived solo numeric label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group numeric label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local inline={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then inline[i.mobName]=i end
    end
    assert(next(options),"real modern overflow populated")
    for _,actor in ipairs(positives)do
        local name=actor[3]
        local click=options[name] or (inline[name] and function() local i=inline[name];i.scripts.OnClick(i,"LeftButton") end)
        assert(click,"each new exact target is selectable in modern overflow")
        target=nil;click();assert(target==name)
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==#priorIds,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"material sources must not leak across quests")
    end
    if q==4496 then
        o.itemID,o.objectiveID,o.numRequired,o.text=11837,382786,1,"Gorishi Scent Gland: 0/1"
        AT.RefreshQuestHUD()
        local sibling,n=collect()
        assert(n==5 and sibling[6551] and sibling[6552] and sibling[6553] and sibling[6554] and sibling[6555])
    elseif q==6610 then
        for _,side in ipairs({{7974,382883,10,"Zesty Clam Meat"},{8932,382884,20,"Alterac Swiss"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=7808,"egg source must not leak") end
        end
    end
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end


end

do
for _,p in ipairs({
    {2848,8153,382251,1,"Wild Leather Shoulders","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2849,8153,382040,1,"Wild Leather Vest","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2850,8153,381952,1,"Wild Leather Helmet","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2851,8153,382174,2,"Wild Leather Boots","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2852,8153,381883,2,"Wild Leather Leggings","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2855,8153,382064,1,"Wild Leather Shoulders","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2856,8153,381872,1,"Wild Leather Vest","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2857,8153,382316,1,"Wild Leather Helmet","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2858,8153,382395,2,"Wild Leather Boots","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {2859,8153,381935,2,"Wild Leather Leggings","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local dash="\226\128\147"
    local expectedRates={[8153]="3%"..dash.."5%"}
    local stock=o.text.." ("..expectedRates[item]..")"
    assert(row.objectives[1].text==stock,"archived solo numeric label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group numeric label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local inline={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then inline[i.mobName]=i end
    end
    assert(next(options),"real modern overflow populated")
    for _,actor in ipairs(positives)do
        local name=actor[3]
        local click=options[name] or (inline[name] and function() local i=inline[name];i.scripts.OnClick(i,"LeftButton") end)
        assert(click,"each new exact target is selectable in modern overflow")
        target=nil;click();assert(target==name)
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==#priorIds,"unrelated generic Wildvine roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"Wildvine sources must not leak across quests")
    end
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Wildvine objective sources and stock controls",q)
end


end

do
for _,p in ipairs({
    {8410,7069,384285,1,"Elemental Mastery","Elemental Air",{2762},{{11576,8714,"Whirlwind Ripper"}}},
    {8411,7069,382618,1,"Mastering the Elements","Elemental Air",{2762},{{11576,8714,"Whirlwind Ripper"}}},
    {82656,8153,450168,1,"Wild Leather Vest","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
    {82657,8153,450171,1,"Wild Leather Vest","Wildvine",{667,669,672,696,781,782,1061,2534,2646,2648,4466,4467,7809},{{2641,6497,"Vilebranch Headhunter"},{2642,6514,"Vilebranch Shadowcaster"},{2643,6493,"Vilebranch Berserker"},{2644,6510,"Vilebranch Hideskinner"},{2647,6540,"Vilebranch Soul Eater"}}},
})do
    local q,item,oid,need,title,caption,priorIds,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    for _,id in ipairs(priorIds)do assert(ids[id],"preserve exact prior source "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==#priorIds+#positives)
    local dash="\226\128\147"
    local expectedRates={[8153]="3%"..dash.."5%",[7069]="1%"..dash.."85%"}
    local stock=o.text.." ("..expectedRates[item]..")"
    assert(row.objectives[1].text==stock,"archived solo numeric label unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"archived group numeric label unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local inline={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then inline[i.mobName]=i end
    end
    if #priorIds>3 then assert(next(options),"real modern overflow populated") end
    for _,actor in ipairs(positives)do
        local name=actor[3]
        local click=options[name] or (inline[name] and function() local i=inline[name];i.scripts.OnClick(i,"LeftButton") end)
        assert(click,"each new exact target is selectable in modern overflow")
        target=nil;click();assert(target==name)
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==#priorIds,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"source must not leak across quests")
    end
    o.itemID=item+999999;AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact elemental air / alternate wildvine source scope",q)
end


end

do
for _,p in ipairs({
    {92553,6889,465053,3,"Restocking the Larders","Small Egg",13,{{259394,10894,"Snapbeak the Quick"}}},
    {96081,4338,472118,20,"Wound Dressings","Mageweave Cloth",197,{{260995,11546,"Ogre Miner"},{263071,143515,"Blademaster Kaijo"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local stock=o.text..(item==6889 and " (47%)" or " (2%\226\128\14725%)")
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    assert(next(options))
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"material sources must not leak across quests")
    end
    if q==92553 then
        o.itemID,o.objectiveID,o.numRequired,o.text=5469,465052,8,"Strider Meat: 0/8"
        AT.RefreshQuestHUD()
        for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=259394,"egg source must not leak to meat") end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact regional sources and stock controls",q)
end


end

do
for _,p in ipairs({
    {103,814,379975,5,"Keeper of the Flame","Flask of Oil",7,{{573,548,"Foe Reaper 4000"}}},
    {117,1274,380131,5,"Thunderbrew","Hops",3,{{573,548,"Foe Reaper 4000"}}},
    {2751,5635,381319,2,"Barbaric Battlements","Sharp Claw",41,{{3276,3218,"Witchwing Harpy"},{3277,2162,"Witchwing Roguefeather"}}},
    {703,3404,380517,4,"Barbecued Buzzard Wings","Buzzard Wing",5,{{4692,1192,"Dread Swoop"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rates={[814]="25%",[1274]="28%"..dash.."38%",[5635]="3%"..dash.."11%",[3404]="23%"..dash.."44%"}
    local stock=o.text.." ("..rates[item]..")"
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        assert(not table.concat(inherited,","):find(actor[3],1,true),"material sources must not leak across quests")
    end
    if q==2751 then
        for _,side in ipairs({{2868,381317,"Patterned Bronze Bracers"},{7957,381318,"Bronze Greatsword"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],2,side[3]..": 0/2"
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or (icon.npcID~=3276 and icon.npcID~=3277),"claw sources must not leak to crafted sibling items") end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact oil / hops / claw / wing sources and controls",q)
end


end

do
for _,p in ipairs({
    {179,750,380100,8,"Dwarven Outfitters","Tough Wolf Meat",2,{{704,11416,"Ragged Timber Wolf"},{705,138618,"Ragged Young Wolf"}}},
    {418,3173,380292,3,"Thelsamar Blood Sausages","Bear Meat",6,{{2163,1006,"Thistle Bear"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rates={[750]="80%",[3173]="33%"}
    local stock=o.text.." ("..rates[item]..")"
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        for _,name in ipairs(inherited)do assert(name~=actor[3],"material sources must not leak across quests") end
    end
    if q==179 then
        local north=s.GetQuestDropMobNames(750,33)
        assert(#north==2)
        assert(north[1]=="Timber Wolf" and north[2]=="Young Wolf","exact Northshire authored wolves unchanged")
        local pic,id=s.GetQuestMobDisplayID(north[1],true,33,750)
        assert(pic==604 and id==69)
        pic,id=s.GetQuestMobDisplayID(north[2],true,33,750)
        assert(pic==447 and id==299)
    elseif q==418 then
        for _,side in ipairs({{3172,"Boar Intestines"},{3174,"Spider Ichor"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],0,3,side[2]..": 0/3"
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=2163,"bear must not leak to other meats") end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact starting wolf and bear material sources and controls",q)
end


end

do
for _,p in ipairs({
    {82,8587,379952,5,"Noxious Lair Investigation","Centipaar Insect Parts",4,{{5457,11107,"Centipaar Swarmer"},{5460,11079,"Centipaar Sandreaver"}}},
    {367,2858,380346,5,"A New Plague","Darkhound Blood",2,{{1549,3916,"Ravenous Darkhound"}}},
    {443,3236,380437,8,"Rot Hide Ichor","Rot Hide Ichor",3,{{1943,10856,"Raging Rot Hide"},{1944,10850,"Rot Hide Bruiser"}}},
    {447,3253,380257,6,"A Recipe For Death","Grizzled Bear Heart",2,{{12432,982,"Old Vicejaw"}}},
    {447,3254,380258,6,"A Recipe For Death","Skittering Blood",2,{{12433,368,"Krethis Shadowspinner"}}},
    {451,3258,380357,1,"A Recipe For Death","Hardened Tumor",2,{{1767,441,"Vile Fin Shredder"},{1768,346,"Vile Fin Tidehunter"},{1908,540,"Vile Fin Oracle"},{1909,757,"Vile Fin Lakestalker"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local solo={[8587]=25,[2858]=35,[3236]=30,[3253]=38,[3254]=55,[3258]=5}
    local party={[8587]=25,[2858]=35,[3236]=30,[3253]=25,[3254]=35,[3258]=15}
    assert(row.objectives[1].text==o.text.." ("..solo[item].."%)","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..party[item].."%)","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        for _,name in ipairs(inherited)do assert(name~=actor[3],"material sources must not leak across quests") end
    end
    local idList={}
    for _,actor in ipairs(positives) do idList[actor[1]]=true end
    local siblings=q==447 and (item==3253 and {{3254,380258,6,"Skittering Blood"}} or {{3253,380257,6,"Grizzled Bear Heart"}})
        or q==451 and {{3256,380355,6,"Lake Skulker Moss"},{3257,380356,6,"Lake Creeper Moss"}} or nil
    for _,side in ipairs(siblings or {})do
        o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
        AT.RefreshQuestHUD()
        for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or not idList[icon.npcID],"no leakage across native item objectives") end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact native Tanaris / Tirisfal / Silverpine targets and mode controls",q)
end


end

do
for _,p in ipairs({
    {209,1524,380022,18,"Skullsplitter Tusks","Skullsplitter Tusk",9,{{780,4616,"Skullsplitter Mystic"}}},
    {576,3897,380540,1,"Keep An Eye Out","Dizzy's Eye",2,{{1562,2561,"Bloodsail Mage"},{1564,4461,"Bloodsail Warlock"},{1565,796,"Bloodsail Sea Dog"},{1653,2563,"Bloodsail Elder Magus"},{2546,797,"Fleet Master Firallon"},{2548,7208,"Captain Keelhaul"},{2550,4873,"Captain Stillwater"},{2545,4641,'"Pretty Boy" Duncan'}}},
    {581,3901,380575,9,"Hunt for Yenniku","Bloodscalp Tusk",8,{{597,4579,"Bloodscalp Berserker"},{660,4581,"Bloodscalp Witch Doctor"},{671,4580,"Bloodscalp Headhunter"}}},
    {600,3917,381268,10,"Venture Company Mining","Singing Blue Crystal",5,{{14492,7232,"Verifonix"}}},
    {621,4016,381248,12,"Zanzil's Secret","Zanzil's Mixture",6,{{2536,987,"Jon-Jon the Crow"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={
        [209]={696,784,783,781,669,782,672,667,670},
        [576]={1561,1563},
        [581]={694,699,595,701,702,588,697,587},
        [600]={4723,675,674,676,677},
        [621]={2537,1489,1491,1490,1488,2534}
    }
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rate={[1524]="14%"..dash.."35%",[3897]="10%",[3901]="37%",[3917]="42%"..dash.."43%",[4016]="33%"}
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..(item==3901 and "43%" or rate[item])..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert((numbers[actor[1]]==true)==(q==209 and actor[1]==780),"unscoped actual exact actor roster unchanged") end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Stranglethorn native material sources and mode controls",q)
end


end

do
for _,p in ipairs({
    {1104,5794,380810,6,"Salt Flat Venom","Salty Scorpid Venom",2,{{5937,10988,"Vile Sting"}}},
    {1176,5848,381378,10,"Load Lightening","Hollow Vulture Bone",1,{{4158,10825,"Salt Flats Vulture"}}},
    {1177,5847,381000,12,"Hungry!","Mirefin Head",3,{{4358,4920,"Mirefin Puddlejumper"},{4360,5243,"Mirefin Warrior"},{4363,5286,"Mirefin Oracle"},{14230,391,"Burgle Eye"}}},
    {1206,5884,381381,40,"Jarl Needs Eyes","Unpopped Darkmist Eye",4,{{4380,2537,"Darkmist Widow"}}},
    {1322,5959,381386,6,"The Black Shield","Acidic Venom Sac",2,{{4412,2546,"Darkfang Creeper"},{4414,2542,"Darkfang Venomspitter"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local solo={[5794]="71%",[5848]="85%",[5847]="33%",[5884]="100%",[5959]="1%"..dash.."25%"}
    local party={[5794]="25%",[5848]="83%"}
    assert(row.objectives[1].text==o.text.." ("..solo[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..(party[item] or solo[item])..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount+#positives>3 and true then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        for _,name in ipairs(inherited)do assert(name~=actor[3],"material sources must not leak across quests") end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Dustwallow / Salt Flats native source and mode controls",q)
end


end

do
for _,p in ipairs({
    {2821,8973,382163,10,"The Mark of Quality","Thick Yeti Hide",4,{{5346,7336,"Bloodroar the Stalker"}}},
    {2822,8973,382119,10,"The Mark of Quality","Thick Yeti Hide",4,{{5346,7336,"Bloodroar the Stalker"}}},
    {4143,11318,383241,5,"Haze of Evil","Atal'ai Haze",2,{{5228,682,"Saturated Ooze"}}},
    {4146,11318,383374,5,"Zapper Fuel","Atal'ai Haze",2,{{5228,682,"Saturated Ooze"}}},
    {4503,11831,382684,8,"Shizzle's Flyer","Webbed Pterrordax Scale",2,{{9165,8410,"Fledgling Pterrordax"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local baseNames=s.GetQuestDropMobNames(item,338)
    assert(#baseNames==priorCount,"preserve all stock base names "..#baseNames)
    for _,name in ipairs(baseNames)do
        local pic,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id and pic then assert(ids[id] and ids[id].displayID==pic,"preserve stock portrait "..name) end
    end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local solo={[2821]="60%",[2822]="30%, party sample: 27 loots",[4143]="40%"..dash.."80%",[4146]="40%"..dash.."80%",[4503]="20%"}
    local party={[2822]="30%"}
    assert(row.objectives[1].text==o.text.." ("..solo[q]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..(party[q] or solo[q])..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    assert(#inherited==priorCount,"unrelated generic material roster stays original")
    for _,actor in ipairs(positives)do
        for _,name in ipairs(inherited)do assert(name~=actor[3],"material sources must not leak across quests") end
    end
    local side=q==4146 and {11319,383373,1,"Unloaded Zapper",5228}
        or q==4503 and {11830,382683,8,"Webbed Diemetradon Scale",9165} or nil
    if side then
        o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
        AT.RefreshQuestHUD()
        for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=side[5],"no source leak across native objectives") end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Feralas / Temple / Shizzle sources and mode controls",q)
end


end

do
for _,p in ipairs({
    {748,4758,380973,6,"Poison Water","Prairie Wolf Paw",2,{{2960,161,"Prairie Wolf Alpha"}}},
    {748,4759,380974,4,"Poison Water","Plainstrider Talon",1,{{2957,1221,"Elder Plainstrider"},{3068,1961,"Mazzranache"}}},
    {761,4769,381115,8,"Swoop Hunting","Trophy Swoop Quill",2,{{2971,10824,"Taloned Swoop"}}},
    {2258,7846,381831,10,"Badlands Reagent Run","Crag Coyote Fang",2,{{2730,161,"Rabid Crag Coyote"}}},
    {2258,7848,381832,5,"Badlands Reagent Run","Rock Elemental Shard",2,{{2752,8550,"Rumbler"},{8278,5781,"Smoldar"}}},
    {2500,7846,381646,10,"Badlands Reagent Run","Crag Coyote Fang",3,{{2730,161,"Rabid Crag Coyote"}}},
    {2500,7848,381647,5,"Badlands Reagent Run","Rock Elemental Shard",2,{{2752,8550,"Rumbler"},{8278,5781,"Smoldar"}}},
    {4061,11266,383275,10,"The Rise of the Machines","Fractured Elemental Shard",1,{{7032,5781,"Greater Obsidian Elemental"},{8981,10802,"Malfunctioning Reaver"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local known={[4758]={2959,2958},[4759]={2956},[4769]={2970,2969},[7848]={2735,92},[11266]={7039}}
    local stockIds=known[item] or (q==2258 and {2727,2729} or {2727,2729,2728})
    assert(#stockIds==priorCount)
    for _,id in ipairs(stockIds)do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rates={[4758]="14%",[4759]="50%",[4769]="70%",[11266]="50%",[7846]="14%"..dash.."25%",[7848]="15%"..dash.."20%"}
    local solo,party=rates[item],rates[item]
    if q==2258 then
        if item==7846 then party="16%" else solo,party="22%, party sample: 33 loots","22%" end
    end
    assert(row.objectives[1].text==o.text.." ("..solo..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..party..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local generics={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then generics[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not generics[actor[1]],"unscoped actor list unchanged") end
    local side=q==748 and (item==4758 and {4759,380974,4,"Plainstrider Talon"} or {4758,380973,6,"Prairie Wolf Paw"})
        or q==2258 and {7847,381830,5,"Buzzard Gizzard"}
        or q==2500 and {7847,381645,5,"Buzzard Gizzard"} or nil
    if side then
        o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
        AT.RefreshQuestHUD()
        local excluded={};for _,actor in ipairs(positives)do excluded[actor[1]]=true end
        for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or not excluded[icon.npcID],"no source leak across native objectives") end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Mulgore / Badlands / Burning Steppes source and modes",q)
end



end

do
for _,p in ipairs({
    {122,1221,379997,6,"Underbelly Scales","Underbelly Whelp Scale",1,{{14272,497,"Snarlflare"}}},
    {127,1467,380037,10,"Selling Fish","Spotted Sunfish",3,{{578,391,"Murloc Scout"},{14270,5243,"Squiddic"}}},
    {791,4870,381150,8,"Carry Your Weight","Canvas Scraps",4,{{5808,9444,"Warlord Kolkanis"},{5809,4592,"Watch Commander Zalaphil"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[122]={441},[127]={422,548,1083},[791]={3119,3120,3129,3128}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rate={[1221]="80%",[1467]="3%"..dash.."34%",[4870]="30%"}
    local stock=o.text.." ("..rate[item]..")"
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not numbers[actor[1]],"unscoped actual exact actor roster unchanged") end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Redridge / Durotar source and mode controls",q)
end


end

do
for _,p in ipairs({
    {1032,5481,380758,16,"Satyr Slaying!","Satyr Horn",11,{{10647,11331,"Prince Raze"}}},
    {1058,5583,380921,1,"Jin'Zil's Forest Magic","Fey Dragon Scale",1,{{4066,8471,"Nal'taszar"}}},
    {1199,5879,381279,10,"Twilight Falls","Twilight Pendant",5,{{4814,2890,"Twilight Elementalist"}}},
    {1486,6443,381767,20,"Deviate Hides","Deviate Hide",6,{{5912,1267,"Deviate Faerie Dragon"}}},
    {6441,5481,382543,16,"Satyr Horns","Satyr Horn",11,{{10647,11331,"Prince Raze"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local ash={3771,3765,3770,3762,3759,3758,3763,3754,3755,3757,3752}
    local expected={[1032]=ash,[1058]={4016},[1199]={4809,4811,4812,4810,4813},[1486]={3630,3632,3641,3633,3634,3631},[6441]=ash}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rate={[5481]="50%",[5583]="80%",[5879]="80%",[6443]="13%"..dash.."27%"}
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..(item==6443 and "23%"..dash.."34%" or rate[item])..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not numbers[actor[1]],"unscoped actual exact actor roster unchanged") end
    if q==1058 then
        for _,side in ipairs({{5582,380918,5,"Stonetalon Sap"},{5584,380919,5,"Twilight Whisker"},{5585,380920,30,"Courser Eye"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=4066,"Fey Dragon Scale source cannot leak to other three objectives") end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Ashenvale / Stonetalon / cave source and mode controls",q)
end


end

do
for _,p in ipairs({
    {388,2909,381266,10,"The Color of Blood","Red Wool Bandana",6,{{1720,2142,"Bruegal Ironknuckle"}}},
    {5212,13174,382779,20,"The Flesh Does Not Lie","Plagued Flesh Sample",7,{{10381,10974,"Ravaged Cadaver"},{10413,9758,"Crypt Beast"},{10414,1693,"Patchwork Horror"},{10416,9760,"Bile Spewer"},{10435,10433,"Magistrate Barthilas"},{10436,10698,"Baroness Anastari"},{10437,9793,"Nerub'enkan"},{10440,10729,"Baron Rivendare"},{10516,10771,"The Unforgiven"},{10558,10482,"Hearthsinger Forresten"}}},
    {7028,17684,383740,25,"Twisted Evils","Theradric Crystal Carving",8,{{11790,11345,"Putridus Satyr"},{11791,11338,"Putridus Trickster"},{11792,2021,"Putridus Shadowstalker"},{11794,12337,"Sister of Celebrian"},{12201,12292,"Princess Theradras"},{12203,12293,"Landslide"},{12206,12309,"Primordial Behemoth"},{12207,6737,"Thessala Hydra"},{12216,2452,"Poison Sprite"},{12221,1145,"Noxious Slime"},{12223,3386,"Cavern Lurker"},{12224,9014,"Cavern Shambler"},{12225,12350,"Celebras the Cursed"},{12236,12334,"Lord Vyletongue"},{12237,9014,"Meshlok the Harvester"},{12258,12389,"Razorlash"},{13596,13589,"Rotgrip"},{13601,7125,"Tinkerer Gizlock"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[388]={1716,1707,1711,1708,1715,1706},[5212]={10412,10407,10406,10382,10405,10463,10417},[7028]={12219,11793,12220,12222,13282,13696,13718,12218}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rate={[2909]="40%"..dash.."80%",[13174]="80%",[17684]="80%"}
    local stock=o.text.." ("..rate[item]..")"
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not numbers[actor[1]],"new exact source must not leak into unrelated quests") end
    if q==5212 then assert(not ids[10439] and not ids[10808] and not ids[11143],"exclude exact unsupported event-only sources")
    elseif q==7028 then assert(not ids[11688],"outdoor Cursed Centaur is out of authored instance scope") end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Stockades, Stratholme and Maraudon source and mode controls",q)
end


end

do
for _,p in ipairs({
    {1366,6067,381234,15,"Centaur Bounty","Centaur Ear",5,{{4632,9447,"Kolkar Centaur"},{4633,9445,"Kolkar Scout"},{4634,4874,"Kolkar Mauler"},{4635,4871,"Kolkar Windchaser"},{4636,9448,"Kolkar Battle Lord"},{4637,9446,"Kolkar Destroyer"},{4639,9428,"Magram Outrunner"},{4643,9430,"Magram Pack Runner"},{4645,4583,"Magram Mauler"},{4646,9420,"Gelkis Outrunner"},{4647,9421,"Gelkis Scout"},{4648,9422,"Gelkis Stamper"},{4649,9423,"Gelkis Windchaser"},{4651,9424,"Gelkis Earthcaller"},{4652,9426,"Gelkis Mauler"},{4653,9425,"Gelkis Marauder"},{4654,9434,"Maraudine Scout"},{4655,9435,"Maraudine Wrangler"},{4656,9436,"Maraudine Mauler"},{4657,9438,"Maraudine Windchaser"},{4658,9440,"Maraudine Stormer"},{4659,9439,"Maraudine Marauder"},{5600,4860,"Khan Dez'hepah"},{5601,9433,"Khan Jehn"},{5602,9427,"Khan Shaka"}}},
    {1387,6067,381331,15,"Centaur Bounty","Centaur Ear",6,{{4632,9447,"Kolkar Centaur"},{4633,9445,"Kolkar Scout"},{4634,4874,"Kolkar Mauler"},{4635,4871,"Kolkar Windchaser"},{4636,9448,"Kolkar Battle Lord"},{4637,9446,"Kolkar Destroyer"},{4643,9430,"Magram Pack Runner"},{4645,4583,"Magram Mauler"},{4646,9420,"Gelkis Outrunner"},{4647,9421,"Gelkis Scout"},{4648,9422,"Gelkis Stamper"},{4649,9423,"Gelkis Windchaser"},{4651,9424,"Gelkis Earthcaller"},{4652,9426,"Gelkis Mauler"},{4653,9425,"Gelkis Marauder"},{4654,9434,"Maraudine Scout"},{4655,9435,"Maraudine Wrangler"},{4656,9436,"Maraudine Mauler"},{4657,9438,"Maraudine Windchaser"},{4658,9440,"Maraudine Stormer"},{4659,9439,"Maraudine Marauder"},{5600,4860,"Khan Dez'hepah"},{5601,9433,"Khan Jehn"},{5602,9427,"Khan Shaka"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[1366]={4644,4638,4642,4641,4640},[1387]={4644,4639,4638,4642,4641,4640}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local dash="\226\128\147"
    local rate={[6067]="17%"..dash.."29%"}
    local stock=o.text.." ("..rate[item]..")"
    assert(row.objectives[1].text==stock,"existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==stock,"existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert((numbers[actor[1]]==true)==(actor[1]==4639),"unscoped ear roster unchanged") end
    assert(not ids[12976] and not ids[12977],"staged-only wave actors are not proven normal sources")
    o.itemID,o.objectiveID,o.numRequired,o.text=254432,466320,5,"Carved Centaur Totem: 0/5"
    AT.RefreshQuestHUD()
    assert(not (s.ObservedQuestCorpseSupplements and s.ObservedQuestCorpseSupplements[q] and s.ObservedQuestCorpseSupplements[q][254432]),"no cross-scope supplement")
    assert(table.concat(s.GetQuestDropMobNames(254432,q),",")==table.concat(s.GetQuestDropMobNames(254432,338),","),"preserve authentic generic totem data")
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Desolace bounty faction source and mode controls",q)
end



end

do
for _,p in ipairs({
    {501,3496,380622,10,"Elixir of Pain","Mountain Lion Blood",2,{{2385,1056,"Feral Mountain Lion"},{2407,2300,"Hulking Mountain Lion"}}},
    {512,3505,380694,7,"Noble Deaths","Alterac Signet Ring",1,{{2247,3729,"Syndicate Enforcer"}}},
    {533,3601,380662,1,"Infiltration","Syndicate Missive",1,{{2240,3706,"Syndicate Footpad"}}},
    {565,3720,380661,10,"Bartolo's Yeti Fur Cloak","Yeti Fur",2,{{2250,1050,"Mountain Yeti"},{2251,6767,"Giant Yeti"},{2452,1078,"Skhowl"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[501]={2406,2384},[512]={2246},[533]={2241},[565]={2248,2249}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rate={[3496]="34%",[3505]="22%",[3601]="6%",[3720]="27%"}
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not numbers[actor[1]],"unscoped actual exact actor roster unchanged") end
    if q==512 then
        for _,id in ipairs({2242,2243,2245,2319,14221})do assert(not ids[id],"uncorroborated actor outside Strahnbrad") end
    elseif q==565 then
        for _,side in ipairs({{2997,380658,"Bolt of Woolen Cloth"},{3719,380660,"Hillman's Cloak"},{2321,380659,"Fine Thread"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],1,side[3]..": 0/1"
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or (icon.npcID~=2250 and icon.npcID~=2251 and icon.npcID~=2452),"no source leak into crafted items") end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Hillsbrad and Alterac typed source and mode controls",q)
end



end

do
for _,p in ipairs({
    {691,4503,381169,10,"Worth Its Weight in Gold","Witherbark Tusk",5,{{2605,4003,"Zalas Witherbark"}}},
    {3783,12366,380368,10,"Are We There, Yeti?","Thick Yeti Fur",1,{{7457,6767,"Rogue Ice Thistle"}}},
    {4101,11503,380779,15,"Cleansing Felwood","Blood Amber",2,{{7104,9013,"Dessecus"}}},
    {4102,11503,381325,15,"Cleansing Felwood","Blood Amber",2,{{7104,9013,"Dessecus"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[691]={2554,218029,2556,2557,2555},[3783]={7458},[4101]={7100,7101},[4102]={7100,7101}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rate={[4503]="13%\226\128\14737%",[12366]="33%",[11503]="80%"}
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local inherited=s.GetQuestDropMobNames(item,338)
    local numbers={}
    for _,name in ipairs(inherited)do
        local _,id=s.GetQuestMobDisplayID(name,true,338,item)
        if id then numbers[id]=true end
    end
    for _,actor in ipairs(positives)do assert(not numbers[actor[1]],"unscoped actual exact actor roster unchanged") end
    if q==691 then
        for _,id in ipairs({2552,2553,2558})do assert(not ids[id],"uncorroborated actors outside the authored camp") end
        for _,side in ipairs({{4522,381170,4,"Witherbark Medicine Pouch"},{5040,381171,1,"Shadow Hunter Knife"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=side[1],side[2],side[3],side[4]..": 0/"..side[3]
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown or icon.npcID~=2605,"tusk source must not contaminate companion objective") end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Arathi, Felwood and Winterspring typed sources",q)
end



end

do
for _,p in ipairs({
    {1153,5842,381089,1,"A New Ore Sample","Unrefined Ore Sample",1,{{4116,774,"Gravelsnout Surveyor"}}},
    {7733,18947,384072,10,"Improved Quality","Rage Scar Yeti Hide",1,{{5297,3209,"Elder Rage Scar"},{5299,3208,"Ferocious Rage Scar"},{7848,3207,"Lurking Feral Scar"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[1153]={4113},[7733]={5296}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rate={[5842]="20%",[18947]="70%\226\128\147100%"}
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rate[item]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==1153 then assert(not ids[14427],"authored sample only names Digger and Surveyor") end
    if q==7733 then
        assert(ids[7848],"exact item source proves a macro target, not a waypoint")
        local horde=s.GetQuestDropMobNames(item,7734)
        assert(#horde==4)
        local hh={}
        for _,name in ipairs(horde)do local _,id=s.GetQuestMobDisplayID(name,true,7734,item);hh[id]=true end
        assert(hh[5296] and hh[5297] and hh[5299] and hh[7848])
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Thousand Needles and Feralas typed source controls",q)
end



end

do
for _,p in ipairs({
    {8365,20519,383948,20,"Pirate Hats Ahoy!","Southsea Pirate Hat",5,{{8203,7509,"Kregg Keelhaul"}}},
    {1419,6166,381583,30,"Coyote Thieves","Coyote Jawbone",3,{{2730,161,"Rabid Crag Coyote"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[8365]={7855,7856,7857,7858,7883},[1419]={2727,2728,2729}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[20519]={"27%","27%"},[6166]={"94%","64%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==8365 then
        local head=s.GetQuestDropMobNames(9246,2875)
        assert(#head==1 and head[1]=="Andre Firebeard")
        local other=s.GetQuestDropMobNames(item,2875) or {}
        for _,name in ipairs(other)do assert(name~="Kregg Keelhaul") end
    else
        local priorFang=s.GetQuestDropMobNames(7846,2258)
        local found=false
        for _,name in ipairs(priorFang)do
            local _,id=s.GetQuestMobDisplayID(name,true,2258,7846)
            if id==2730 then found=true end
        end
        assert(found,"keep separately verified reagent source")
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Tanaris and Badlands typed source controls",q)
end



end

do
for _,p in ipairs({
    {214,915,380017,10,"Red Silk Bandanas","Red Silk Bandana",3,{{636,2314,"Defias Blackguard"},{4417,2440,"Defias Taskmaster"}}},
    {297,2636,380382,8,"Gathering Idols","Carved Stone Idol",2,{{1165,160,"Stonesplinter Geomancer"}}},
    {822,4896,380857,1,"Chen's Empty Keg","Kodo Liver",2,{{3236,1453,"Barrens Kodo"},{3474,1241,"Lakota'mani"},{5827,1308,"Brontus"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    -- This fixture replays historical runtime data as well as the release candidate.
    -- The dedicated fail-first Red Silk fixture requires these two native actors
    -- on the new runtime; the broad HUD verifies their joint presence/absence,
    -- exact icon, tooltip, macro click and menu behavior when supplied.
    if q==214 then
        local hasMiner,hasOverseer=false,false
        for _,name in ipairs(s.GetQuestDropMobNames(915,214) or {}) do
            if name=="Defias Miner" then hasMiner=true end
            if name=="Defias Overseer" then hasOverseer=true end
        end
        assert(hasMiner==hasOverseer,"exact native source pair is all-or-none")
        if hasMiner then
            positives[#positives+1]={598,308,"Defias Miner"}
            positives[#positives+1]={634,2316,"Defias Overseer"}
        end
    end
    local ids,count=collect()
    local expected={[214]={824,1725,1727},[297]={1393,1167},[822]={3234,3237}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[915]={"80%","80%"},[2636]={"80%","80%"},[4896]={"80%","80%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==214 then
        for _,id in ipairs({594,619,1726})do assert(not ids[id],"outside hideout source must remain excluded") end
        local unrelated=s.GetQuestDropMobNames(1019,83) or {}
        for _,name in ipairs(unrelated)do assert(name~="Defias Blackguard" and name~="Defias Taskmaster") end
    elseif q==822 then
        assert(not ids[3235],"no exact corroboration for this candidate yet")
        for _,ob in ipairs({{4898,380855,5,"Lightning Gland"},{4897,380856,1,"Thunderhawk Saliva Gland"}})do
            o.itemID,o.objectiveID,o.numRequired,o.text=ob[1],ob[2],ob[3],ob[4]..": 0/"..ob[3]
            AT.RefreshQuestHUD()
            for _,icon in ipairs(row.objectiveMobIcons)do
                if icon.shown then assert(icon.npcID~=3236 and icon.npcID~=3474 and icon.npcID~=5827,"liver must not contaminate stormhide or thunderhawk rows") end
            end
        end
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Deadmines, Loch Modan and Barrens typed source controls",q)
end



end

do
for _,p in ipairs({
    {559,3716,381400,10,"Farren's Proof","Murloc Head",3,{{2374,1305,"Torn Fin Muckdweller"},{14276,540,"Scargil"}}},
    {546,3692,380516,30,"Souvenirs of Death","Hillsbrad Human Skull",21,{{2264,3610,"Hillsbrad Tailor"}}},
    {587,3910,381086,15,"Up to Snuff","Snuff",12,{{2545,4641,'"Pretty Boy" Duncan'}}},
    {83,1019,379953,6,"Red Linen Goods","Red Linen Bandana",2,{{6846,7849,"Defias Dockmaster"},{6927,2357,"Defias Dockworker"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[559]={2375,2376,2377},[546]={232,2244,2260,2261,2265,2266,2267,2268,2269,2270,2305,2335,2360,2387,2403,2404,2448,2449,2450,2451,2503},[587]={1561,1562,1563,1564,1565,1653,2546,2548,2550,2551,4505,4506},[83]={116,474}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[3716]={"9%–26%","9%–26%"},[3692]={"10%","10%"},[3910]={"10%–25%","10%–25%"},[1019]={"62%","66%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount+#positives>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==83 then
        assert(not ids[583] and not ids[636] and not ids[4417],"unverified actor or Deadmines red silk must remain excluded")
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Hillsbrad, Stranglethorn and Elwynn typed source controls",q)
end



end

do
for _,p in ipairs({
    {515,3509,380394,5,"Elixir of Agony","Daggerspine Scale",3,{{2370,4976,"Daggerspine Screamer"}}},
    {515,3510,380395,5,"Elixir of Agony","Torn Fin Eye",4,{{14276,540,"Scargil"}}},
    {576,3897,380540,1,"Keep An Eye Out","Dizzy's Eye",9,{{2545,4641,'"Pretty Boy" Duncan'}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[3509]={2368,2369,2371},[3510]={2374,2375,2376,2377},[3897]={1561,1562,1563,1564,1565,1653,2546,2548,2550}}
    assert(#expected[item]==priorCount)
    for _,id in ipairs(expected[item])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[3509]={"22%","22%"},[3510]={"80%","80%"},[3897]={"10%","10%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount+#positives>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==515 then
        local scales=s.GetQuestDropMobNames(3509,q) or {}
        assert(table.concat(scales,";")=="Daggerspine Screamer;Daggerspine Shorehunter;Daggerspine Shorestalker;Daggerspine Siren","scales keep their separate exact sources")
        assert(not s.GetQuestDropMobNames(3388,q),"do not attach an elixir to the eye sources")
    else
        local names=s.GetQuestDropMobNames(4027,610) or {}
        assert(#names==1 and names[1]=='"Pretty Boy" Duncan',"preserve the separate exact dagger source")
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS separate exact Torn Fin and Bloodsail item scopes",q)
end



end

do
for _,p in ipairs({
    {896,5097,380720,1,"Miner's Fortune","Cat's Eye Emerald",1,{{3283,7234,"Venture Co. Enforcer"}}},
    {869,5062,381221,12,"Raptor Thieves","Raptor Head",3,{{5842,1337,"Takk the Leaper"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[896]={3286},[869]={3254,3255,3256}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[5097]={"10%","10%"},[5062]={"100%","92%–100%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount+#positives>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    if q==869 then
        local horns=s.GetQuestDropMobNames(5055,865) or {}
        assert(#horns==1 and horns[1]=="Sunscale Scytheclaw","the expressly named horn objective remains separate")
    end
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Boulder Lode and Barrens raptor source controls",q)
end



end

do
for _,p in ipairs({
    {913,5164,380786,1,"Cry of the Thunderhawk","Thunderhawk Wings",2,{{3249,1974,"Greater Thunderhawk"}}},
})do
    local q,item,oid,need,title,caption,priorCount,positives=unpack(p)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(name)target=name end
    entries[5],dest[q]={questID=q,title=title},1
    local o={type="item",itemID=item,objectiveID=oid,numRequired=need,text=caption..": 0/"..need,finished=false}
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function collect()
        local ids,count={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and i.dropItem==o.itemID and not ids[i.npcID]);ids[i.npcID]=i;count=count+1 end
        end
        return ids,count
    end
    local ids,count=collect()
    local expected={[913]={3247,3424}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
    end
    assert(count==priorCount+#positives)
    local rates={[5164]={"50%","50%"}}
    assert(row.objectives[1].text==o.text.." ("..rates[item][1]..")","existing solo rate unchanged")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." ("..rates[item][2]..")","existing party rate unchanged")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD();assert(row.objectives[1].text==o.text)
    local options={}
    MenuUtil={CreateContextMenu=function(_,build)
        build(nil,{CreateButton=function(_,name,action) options[name]=action end})
    end}
    AT.RefreshQuestHUD()
    local one={}
    for _,i in ipairs(row.objectiveMobIcons)do
        if i.shown and i.overflow then i.scripts.OnClick(i,"LeftButton")
        elseif i.shown and i.mobName then one[i.mobName]=i end
    end
    if priorCount+#positives>3 then assert(next(options)) end
    do
        for _,actor in ipairs(positives)do
            local name=actor[3]
            local click=options[name] or (one[name] and function() local i=one[name];i.scripts.OnClick(i,"LeftButton") end)
            target=nil;assert(click)();assert(target==name)
        end
    end
    MenuUtil=nil;AT.RefreshQuestHUD()
    local other=s.GetQuestDropMobNames(4897,822) or {}
    assert(#other==1 and other[1]=="Greater Thunderhawk","unrelated Chen's Empty Keg saliva stays distinct")
    o.itemID,o.objectiveID,o.numRequired,o.text=item+999999,0,1,"Unrelated item: 0/1";AT.RefreshQuestHUD()
    for _,icon in ipairs(row.objectiveMobIcons)do assert(not icon.shown,"no unrelated item inheritance") end
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Greater Thunderhawk wing source control",q)
end



end

do
    local q,item,oid,npc,pic,name,title=65593,190180,423132,185334,105310,"Isaac Pearson","Hearts of the Lovers"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","GetQuestObjectiveNPC","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates=IsInGroup,AT.db.rankQuestDropRates
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(m)target=m end
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Isaac's Heart: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact real quest visible")
    local function visible()
        local icon
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(not icon,"only one verified source");icon=i end
        end
        return icon
    end
    local icon=assert(visible(),"missing exact Isaac Pearson portrait")
    assert(icon.npcID==npc and icon.displayID==pic and icon.mobName==name and icon.dropItem==item)
    icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
    assert(row.objectives[1].text==o.text,"no unverified solo rate")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text and visible(),"no unverified party rate")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text and visible(),"rate toggle must keep portrait")
    assert(not s.GetQuestDropMobNames(item,998777) and not s.GetQuestDropMobNames(190179,q),"no unsupported Isaac or Avelina attribution")
    o.itemID,o.objectiveID,o.text=190179,423131,"Avelina's Heart: 0/1";AT.RefreshQuestHUD();assert(not visible())
    o.itemID,o.objectiveID,o.text=item,oid,"Isaac's Heart: 0/1";AT.RefreshQuestHUD();assert(visible())
    GetLocale=function()return "deDE" end;AT.RefreshQuestHUD();assert(not visible(),"no English labels injected for other locales")
    GetLocale=function()return "enUS" end;AT.RefreshQuestHUD();assert(visible())
    o.finished=true;AT.RefreshQuestHUD();assert(visible() and visible().npcID==npc,"preserve existing collection portrait behavior for completed rows")
    IsInGroup,AT.db.rankQuestDropRates=group,rates
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Isaac Pearson native source portrait, macro, item/quest scope, completion, locale and rate guards")
end

do
    local q,item,oid,title=6161,15878,383684,"Claim Rackmore's Treasure!"
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem","GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements","ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","NQTDB","ClassicQuestDropReferences","ObservedQuestDrops","ForeverQuestFacts","ForeverQuestItemNames","ForeverQuestDropSamples","ForeverGroupedQuestDropSamples","ForeverSoloQuestWindowSamples","ForeverEarlyDropSamples","ForeverPublicDropWindows","ForeverRivergladesDropComparison","ForeverReportedQuestDropReferences","GetQuestObjectiveNPC","GetQuestCombatSources"}
    local saved,s={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",s) end
    for _,k in ipairs(keys)do saved[k],AT[k]=AT[k],s[k] end
    local group,rates,menu=IsInGroup,AT.db.rankQuestDropRates,MenuUtil
    IsInGroup=function()return false end;AT.db.rankQuestDropRates=nil;MenuUtil=nil
    GetLocale=function()return "enUS" end
    local target;AT.SetQuestMobTarget=function(n)target=n end
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text="Rackmore's Silver Key: 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search;for _,box in ipairs(objs)do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row;for _,obj in ipairs(objs)do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact Rackmore quest visible")
    local function icons()
        local out,n={},0
        for _,i in ipairs(row.objectiveMobIcons)do
            if i.shown then assert(i.npcID and not out[i.npcID] and i.dropItem==o.itemID);out[i.npcID]=i;n=n+1 end
        end
        return out,n
    end
    local shown,n=icons()
    assert(shown[11563],"missing exact Drysnap Pincer source portrait")
    assert(n==2 and shown[11562],"silver key must keep its exact Crawler and Pincer, and no unrelated sources")
    local expected={{11562,11371,"Drysnap Crawler"},{11563,3214,"Drysnap Pincer"}}
    for _,e in ipairs(expected)do
        local i=shown[e[1]]
        assert(i.displayID==e[2] and i.mobName==e[3])
        i.scripts.OnClick(i,"LeftButton")
        assert(target==e[3],"incorrect silver-key source macro")
    end
    assert(row.objectives[1].text==o.text.." (15%)","preserve existing solo quest-wide rate")
    IsInGroup=function()return true end;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text.." (15%)","preserve existing grouped quest-wide rate")
    AT.db.rankQuestDropRates=false;AT.RefreshQuestHUD()
    assert(row.objectives[1].text==o.text and icons()[11563],"rate toggle preserves the source")
    -- The established Gold HUD fixture above pins the exact Gold icon and
    -- macro separately. Check the exact source lookup here as well so
    -- enabling Silver cannot leak its sources to the other item.
    local goldNames=table.concat(s.GetQuestDropMobNames(15881,q) or {},";")
    assert(goldNames:find("Slitherblade Oracle",1,true) and not goldNames:find("Drysnap",1,true),
        "preserve the separate Gold source list without Silver names")
    local unrelated=table.concat(s.GetQuestDropMobNames(item,998777) or {},";")
    assert(unrelated=="Drysnap Crawler","preserve generic lookup, without leaking the scoped Pincer")
    IsInGroup,AT.db.rankQuestDropRates,MenuUtil=group,rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys)do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS exact Rackmore silver Pincer and Crawler, independent gold key sources, and existing rate")
end

-- Same-build creature details, observed typed loot, and authored item quests.
for _,proof in ipairs({
    {98326,280426,477401,271587,6767,"Frosthowl","Frosthowl","Sack of Fish"},
    {963,5382,380826,3667,1937,"Anaya Dawnrunner","For Love Eternal","Anaya's Pendant"},
}) do
    local q,item,oid,npc,art,name,title,objectiveName=unpack(proof)
    local old,orig,locale,prior=entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]
    local keys={"SetQuestMobTarget","GetQuestDropMobNames","GetQuestMobDisplayID","GetKnownQuestDropItem",
        "GetQuestLootObjectName","ObservedQuestCorpseSources","ObservedQuestCorpseSupplements",
        "ClassicQuestCollectNPCs","ClassicQuestCreatureProfiles","GetQuestObjectiveNPC","GetQuestCombatSources"}
    local saved,data={},{}
    for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","ClassicQuestDropReferences","EverlootDrops","NQTDB","QuestMobs"}) do
        assert(loadfile("NQT/"..f..".lua"))("NQT",data)
    end
    for _,k in ipairs(keys) do saved[k],AT[k]=AT[k],data[k] end
    local rates,menu=AT.db.rankQuestDropRates,MenuUtil
    AT.db.rankQuestDropRates=false;MenuUtil=nil;GetLocale=function()return "enUS" end
    local target
    AT.SetQuestMobTarget=function(m)target=m end
    local o={type="item",itemID=item,objectiveID=oid,numRequired=1,text=objectiveName..": 0/1",finished=false}
    entries[5],dest[q]={questID=q,title=title},1
    C_QuestLog.GetQuestObjectives=function(id)if id==q then return {o} end return orig(id) end
    AT.RefreshQuestHUD()
    local search
    for _,box in ipairs(objs) do if box.kind=="EditBox" then search=box;break end end
    assert(search):SetText(tostring(q))
    local row
    for _,obj in ipairs(objs) do if obj.qid==q and obj:IsShown() then row=obj;break end end
    assert(row,"exact source quest visible")
    local icon
    for _,i in ipairs(row.objectiveMobIcons) do
        if i.shown and i.npcID==npc then assert(not icon,"duplicate verified portrait");icon=i end
    end
    assert(icon and icon.displayID==art and icon.mobName==name and icon.dropItem==item,"missing exact portrait: "..name)
    icon.scripts.OnClick(icon,"LeftButton");assert(target==name,"incorrect corpse macro")
    assert(row.objectives[1].text==o.text,"disabled rates must not be appended")
    AT.db.rankQuestDropRates,MenuUtil=rates,menu
    search.scripts.OnEscapePressed(search)
    for _,k in ipairs(keys) do AT[k]=saved[k] end
    entries[5],C_QuestLog.GetQuestObjectives,GetLocale,dest[q]=old,orig,locale,prior
    AT.RefreshQuestHUD()
    print("PASS current typed 71139 portrait and macro: "..name)
end
