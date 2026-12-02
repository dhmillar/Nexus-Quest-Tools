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
C_Timer.After=nil
do
for _,p in ipairs({
    {214,915,380017,10,"Red Silk Bandanas","Red Silk Bandana",5,{{598,308,"Defias Miner"},{634,2316,"Defias Overseer"}}},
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
    local expected={[214]={824,1725,1727,636,4417},[297]={1393,1167},[822]={3234,3237}}
    assert(#expected[q]==priorCount)
    for _,id in ipairs(expected[q])do assert(ids[id],"preserve exact stock portrait "..id) end
    for _,actor in ipairs(positives)do
        local id,pic,name=unpack(actor)
        if PROBE then
            local ok,why=pcall(function()assert(ids[id],"verified portrait missing: "..name)end)
            assert(not ok,"stock already supports "..name);print("STOCK_FAIL",q,id,why)
        else
            local icon=assert(ids[id],"exact native portrait expected: "..name)
            assert(icon.displayID==pic and icon.mobName==name)
            icon.scripts.OnClick(icon,"LeftButton");assert(target==name)
            icon.scripts.OnEnter(icon)
            local tip;for _,child in ipairs(objs)do if child.portrait and child.owner==icon then tip=child end end
            assert(tip and tip.shown and tip.instruction.text=="Click to set Auto Macro")
            icon.scripts.OnLeave(icon)
        end
    end
    assert(count==priorCount+(PROBE and 0 or #positives))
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
    if not PROBE then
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
    print("PASS verified Defias Miner and Overseer source controls for Red Silk Bandanas",q)
end



end
