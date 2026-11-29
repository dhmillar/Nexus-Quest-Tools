local AT={db={enabled=true,dungeonFinderTools=true},Say=function(s) error(s) end}
local root=M
local widgets={}
local function frame(kind,name,parent)
    local o={shown=true,enabled=true,text="",events={},hooks={},scripts={},children={},kind=kind}
    o.parent,o.points=parent,{}
    if parent and parent.children then parent.children[#parent.children+1]=o end
    if name then _G[name]=o end
    widgets[#widgets+1]=o
    return setmetatable(o,{__index=function(_,k)
        local methods={
            CreateFontString=function(self)return frame("font",nil,self)end,
            CreateTexture=function(self)return frame("texture",nil,self)end,
            SetScale=function(self,s)self.scale=s end,GetScale=function(self)return rawget(self,"scale") or 1 end,
            SetFont=function(self,...)self.font={...}end,GetFont=function(self)return unpack(rawget(self,"font") or {"test.ttf",10,""})end,
            SetColorTexture=function(self,...)self.colorTexture={...}end,
            SetTextColor=function(self,...)self.textColor={...}end,GetTextColor=function(self)return unpack(rawget(self,"textColor") or {1,1,1,1})end,
            SetAtlas=function(self,v)self.atlas=v end,
            SetText=function(self,s)self.text=s end,GetText=function(self)return self.text end,
            SetParent=function(self,p)self.parent=p end,GetParent=function(self)return self.parent end,
            SetAlpha=function(self,a)self.alpha=a end,GetAlpha=function(self)return rawget(self,"alpha") or 1 end,
            EnableMouse=function(self,a)self.mouse=a end,IsMouseEnabled=function(self)return rawget(self,"mouse")~=false end,
            ClearAllPoints=function(self)self.points={}end,
            SetPoint=function(self,...)
                local p={...}
                for i,old in ipairs(self.points) do if old[1]==p[1] then self.points[i]=p;return end end
                self.points[#self.points+1]=p
            end,
            SetJustifyH=function(self,v)self.justify=v end,GetJustifyH=function(self)return rawget(self,"justify") or "LEFT" end,
            SetChecked=function(self,v)self.checked=v end,GetChecked=function(self)return self.checked end,
            GetNumPoints=function(self)return #self.points end,GetPoint=function(self,i)return unpack(self.points[i]) end,
            SetSize=function(self,w,h)self.w,self.h=w,h;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,w,h) end end,
            GetWidth=function(self)if #self.points==2 and self.points[1][2]==self.parent then return self.parent:GetWidth() end return self.w end,
            GetHeight=function(self)if #self.points==2 and self.points[1][2]==self.parent then return self.parent:GetHeight() end return self.h end,
            GetRight=function(self)return rawget(self,"right") end,GetLeft=function(self)return self.left end,GetTop=function(self)return self.top end,
            GetEffectiveScale=function()return 1 end,
            GetFrameLevel=function()return 10 end,GetFrameStrata=function(self)return rawget(self,"strata") or "MEDIUM" end,SetFrameStrata=function(self,v)self.strata=v end,
            SetResizeBounds=function(self,...)self.bounds={...}end,
            SetWidth=function(self,w)self.w=w end,SetHeight=function(self,h)self.h=h end,
            StartMoving=function(self)self.drag="move" end,
            StartSizing=function(self,direction)self.drag=direction end,
            StopMovingOrSizing=function(self)self.drag=nil end,
            Show=function(self)if not self.shown then self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self) end;if self.hooks.OnShow then self.hooks.OnShow(self) end end end,
            Hide=function(self)if self.shown then self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end;if self.hooks.OnHide then self.hooks.OnHide(self) end end end,
            SetShown=function(self,b)if b then self:Show() else self:Hide() end end,
            SetEnabled=function(self,b)self.enabled=b end,IsEnabled=function(self)return self.enabled end,
            IsVisible=function(self)return self.shown end,IsShown=function(self)return self.shown end,
            RegisterEvent=function(self,e)self.events[e]=true end,
            HookScript=function(self,e,f)self.hooks[e]=f end,
            SetScript=function(self,e,f)self.scripts[e]=f end,GetScript=function(self,e)return self.scripts[e] end,
            Click=function(self)if self.enabled and self.scripts.OnClick then self.scripts.OnClick(self) end end,
        }
        return methods[k] or function()end
    end})
end
CreateFrame=frame
UIParent=frame("Frame")
UIParent:SetSize(1440,900)
LFGParentFrame=frame("Frame",nil,UIParent)
LFGParentFrame:SetSize(457,530);LFGParentFrame.left,LFGParentFrame.top=15,800
LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",15,-100)
for _,k in ipairs({"Tab1","Tab2","Tab3","ListingTab","BrowsingTab","WhoListingTab"}) do LFGParentFrame[k]=false end
LFGParentFrame.ListingTab=frame("Frame",nil,LFGParentFrame)
LFGParentFrame.ListingTab:SetPoint("TOPLEFT",LFGParentFrame,"TOPRIGHT",0,-60)
LFGListingFrame=frame("Frame",nil,LFGParentFrame);LFGListingFrame:Hide()
local categoryView=frame("Frame",nil,LFGListingFrame)
LFGListingFrame.CategoryView=categoryView
categoryView.CategoryButtons={}
local function categoryBar()
    local b=frame("Button",nil,categoryView);b:SetSize(412,58)
    b.Cover=frame("Texture",nil,b);b.Cover:SetWidth(408)
    b.HighlightTexture=frame("Texture",nil,b);b.HighlightTexture:SetWidth(412)
    categoryView.CategoryButtons[#categoryView.CategoryButtons+1]=b
    return b
end
local bar=categoryBar()
function LFGListingCategorySelection_UpdateCategoryButtons(view) end
LFGWhoListFrame=frame("Frame",nil,LFGParentFrame);LFGWhoListFrame:Hide()
LFGParentFramePortrait=frame("Frame",nil,LFGParentFrame)
LFGParentFramePortrait:SetPoint("CENTER",LFGParentFrame,"TOPLEFT",25,-22)
HideUIPanel=function(frame)frame:Hide() end
LFGBrowseFrame=frame("Frame",nil,LFGParentFrame)
LFGBrowseFrame.searching=false;LFGBrowseFrame.searchFailed=false
function LFGVanilla_ShowFrame(tab)
    LFGParentFrame:Show()
    LFGParentFrame.selectedTab=tab
    LFGBrowseFrame:SetShown(tab==2)
    LFGListingFrame:SetShown(tab==1)
    LFGWhoListFrame:SetShown(tab==3)
end
function LFGVanilla_ToggleFrame()
    if LFGParentFrame:IsShown() then LFGParentFrame:Hide() else LFGVanilla_ShowFrame(2) end
end
local refreshed=0
function LFGBrowse_DoSearch() refreshed=refreshed+1;LFGBrowseFrame.searching=true end
function LFGBrowseCategoryButton_OnClick()
    LFGBrowseFrame.ActivityDropdown.selectedValues={}
    LFGBrowse_DoSearch()
end
function LFGBrowseSearchEntry_SetSelection(self,selected) self.Selected:SetShown(selected) end
local menus={}
MenuUtil={CreateContextMenu=function(_,init)
    menus={};init(nil,{CreateRadio=function(_,s,checked,select)menus[s]={checked=checked,select=select}end})
end}
local allIDs={1,2,3,4,5,6,7,8,9,10,11,1}
local item={
    [1]={1,"Strong Tarin",false,false,{13,14},3},
    [2]={1,"Lume-Ruleset",false,false,{13},8},
    [3]={1,"Frost",false,false,{14},2},
    [4]={1,"Elsewhere",false,false,{99},5},
    [5]={2,"Formed",false,false,{13},1},
    [6]={1,"Me",true,false,{13},7},
    [7]={1,"Gone",false,true,{13},11},
    [8]={1,"Sable",false,false,{13},14},
    [9]={1,"Crow",false,false,{14},4},
    [10]={1,"|Tbad",false,false,{13},5},
    [11]={1,"Tidal",false,false,{13},3},
}
local members={
    [1]={"WARRIOR",{tank=true,dps=true}},[2]={"PRIEST",{healer=true}},
    [3]={"MAGE",{dps=true}},[8]={"DRUID",{healer=true,tank=true}},
    [9]={"ROGUE",{dps=true}},[11]={"SHAMAN",{tank=true,dps=true}},
}
local own={activityIDs={13}}
local locked,at=false,100
local sent={}
function GetTime()return at end
C_ChatInfo={
    InChatMessagingLockdown=function()return locked end,
    SendChatMessage=function(...)sent[#sent+1]={...};return true end
}
function AT.GetDungeonEntranceZone(name)
    if name=="Zul'Farrak" then return 1446,"Tanaris" end
    if name=="Maraudon" then return 1443,"Desolace" end
end
local zone="Tanaris"
function GetRealZoneText() return zone end
local playerAreas={[1]="Tanaris (Gadgetzan)",[2]="Feralas",[3]="The Noxious Lair",[5]="Zul\226\128\153Farrak"}
C_LFGList={
    GetSearchResultLeaderInfo=function(id) return {areaName=playerAreas[id]} end,
    GetFilteredSearchResults=function()return #allIDs,allIDs end,
    GetActiveEntryInfo=function()return own end,
    GetActivityInfoTable=function(id)
        return {categoryID=id==99 and 3 or 2,fullName=({[13]="Blackmaw Hold",[14]="Scarlet Monastery", [42]="Zul\'Farrak", [43]="Maraudon", [99]="Onyxia"})[id]}
    end,
    GetSearchResultInfo=function(id)
        local a=item[id]; return {numMembers=a[1],leaderName=a[2],hasSelf=a[3],isDelisted=a[4],activityIDs=a[5],age=a[6]}
    end,
    GetSearchResultPlayerInfo=function(id,index)
        assert(index==1);local m=members[id];if m then return {classFilename=m[1],lfgRoles=m[2],level=45} end
    end,
}
assert(loadfile("NQT/DungeonFinderTools.lua"))("NQT",AT)
local function has(t,k)for _,v in ipairs(t) do if v==k then return true end end end
local rows,classes=AT.GetDungeonFinderSnapshot("ALL","ALL","",false)
assert(#rows==6 and #classes==10 and rows[1].name=="Frost")
rows,classes=AT.GetDungeonFinderSnapshot("TANK","ALL","",false)
assert(#rows==3 and has(classes,"WARRIOR") and has(classes,"SHAMAN") and not has(classes,"MAGE"))
rows,classes=AT.GetDungeonFinderSnapshot("HEALER","ALL","Blackmaw",false)
assert(#rows==2 and has(classes,"PRIEST") and not has(classes,"WARRIOR"))
rows=AT.GetDungeonFinderSnapshot("ALL","ALL","",true)
assert(#rows==4 and rows[1].destination.id==13)
rows=AT.GetDungeonFinderSnapshot("ALL","ALL","strong",false)
assert(#rows==1 and rows[1].destination.name=="Blackmaw Hold")
rows=AT.GetDungeonFinderSnapshot("ALL","ALL","Scarlet",false)
assert(#rows==3 and rows[1].destination==nil)
own=nil
rows=AT.GetDungeonFinderSnapshot("ALL","ALL","strong",false)
assert(#rows==1 and rows[1].destination==nil)
rows=AT.GetDungeonFinderSnapshot("ALL","ALL","scarlet",false)
assert(rows[3].destination.id==14)
own={activityIDs={13}}
local function tree()
    local t={nodes={}}
    function t:Insert(data)
        local n=tree();n.data=data;self.nodes[#self.nodes+1]=n;return n
    end
    return t
end
CreateTreeDataProvider=tree
LFGVanillaBrowseDividerType={CategorySolo=1,CategoryGroup=2}
ScrollBoxConstants={RetainScrollPosition=1}
function hooksecurefunc(o,k,hook)
    if type(o)=="string" then hook,k,o=k,o,_G end
    local old=o[k];o[k]=function(self,...)old(self,...);hook(self,...)end
end
local browse=LFGBrowseFrame
C_LFGList.GetAvailableCategories=function()return {2,11,25,99} end
C_LFGList.GetLfgCategoryInfo=function(id)
    return {name=({[2]="Dungeons",[11]="Quests & Zones",[25]="Battlegrounds",[99]="Custom"})[id]}
end
browse.ScrollBar=false
browse.RefreshButton=frame("Button",nil,browse)
local view={}
function view:SetElementExtentCalculator(f) self.calculate=f end
function view:GetElementExtentCalculator() return self.calculate end
function view:HasElementExtent() return false end
function view:GetTemplateExtentFromElementData(node) return node.extent end
function LFGBrowseSearchEntry_Update(row) row.ActivityName:SetTextColor(.61,.61,.61,1) end
browse.BackgroundArt=frame("Texture",nil,browse)
browse.BackgroundArt:SetPoint("TOPLEFT",browse,"TOPLEFT",4,-80)
browse.BackgroundArt:SetPoint("BOTTOMRIGHT",browse,"BOTTOMRIGHT",-4,3)
local stock
browse.results=false
browse.ActivityDropdown=false
browse.CategoryDropdown={GetValue=function(self)return self.value end,SetValue=function(self,v)self.value=v end,value=2}
browse.ScrollBox=frame("Frame",nil,browse)
browse.ScrollBox.AnchorOffsetTop=-112
local nativeBar=frame("Texture",nil,browse)
browse.ScrollBox:SetPoint("TOPLEFT",nativeBar,"TOPLEFT",0,10)
browse.ScrollBox:SetPoint("BOTTOMRIGHT",browse,"BOTTOMRIGHT",-22,40)
browse.ScrollBox.GetView=function() return view end
browse.ScrollBox.SetDataProvider=function(self,p)self.provider=p end
browse.ScrollBox.GetFrameLevel=function()return 1 end
browse.SendMessageButton=frame("Button",nil,browse)
browse.SendMessageButton.GetHeight=function()return 28 end
browse.GroupInviteButton=frame("Button",nil,browse)
local originalMessage,originalInvite=browse.SendMessageButton,browse.GroupInviteButton
local selected
browse.selectionBehavior={GetSelectedElementData=function()return selected and {{data={resultID=selected}}} or {}end,ClearSelections=function()selected=nil;browse:UpdateButtonState()end}
browse.UpdateButtonState=function(self)
    self.SendMessageButton:SetEnabled(selected~=nil)
    self.GroupInviteButton:SetEnabled(selected~=nil)
end
browse.UpdateResults=function(self)
    selected=nil;stock=tree();stock:Insert({resultID=5});self.ScrollBox:SetDataProvider(stock)
    self.totalResults=#allIDs;self:UpdateButtonState()
end
function frameMenu(w)
    local menu={}
    w.init(nil,{CreateRadio=function(_,s,checked,choose)menu[s]={checked=checked,select=choose}end})
    return menu
end
local create=CreateFrame
CreateFrame=function(k,n,p,t)
    local w=create(k,n,p);w.Instructions=false;w.template=t
    if k=="DropdownButton" then
        w.SetupMenu=function(self,f)self.init=f end
        w.GenerateMenu=function(self)self.menu=frameMenu(self)end
    end
    return w
end
AT.InitDungeonFinderTools()
local shell=assert(NQTDungeonFinderWindow)
local grip=shell.grip
assert(shell:GetFrameStrata()=="HIGH" and LFGParentFrame:GetFrameStrata()=="MEDIUM")
assert(shell.backing.colorTexture[4]==1 and shell.backing:GetNumPoints()==2)
assert(select(2,shell.backing:GetPoint(1))==shell and select(2,shell.backing:GetPoint(2))==shell)
assert(LFGParentFrame:GetParent()==UIParent and LFGParentFrame:GetAlpha()==0 and not LFGParentFrame:IsMouseEnabled())
assert(LFGBrowseFrame:GetParent()==shell and LFGListingFrame:GetParent()==shell and LFGWhoListFrame:GetParent()==shell)
assert(LFGParentFramePortrait:GetParent()==shell and select(2,LFGParentFrame.ListingTab:GetPoint(1))==shell)
assert(shell.shown and grip.shown and not LFGListingFrame.shown and not LFGWhoListFrame.shown)
assert(shell.bounds[1]==596 and shell.bounds[2]==530)
assert(bar:GetWidth()==548 and bar.Cover:GetWidth()==544 and bar:GetHeight()==58)
assert(shell.titleDrag.shown)
shell.titleDrag.scripts.OnDragStart()
assert(shell.drag=="move")
shell.left,shell.top=220,790
shell.titleDrag.scripts.OnDragStop()
assert(AT.db.dungeonFinderWindow.x==220 and AT.db.dungeonFinderWindow.y==790 and not rawget(shell,"drag"))
grip.scripts.OnDragStart()
assert(shell.drag=="BOTTOMRIGHT")
shell:SetSize(640,680)
assert(bar:GetWidth()==592 and bar.Cover:GetWidth()==588)
local lateBar=categoryBar()
LFGListingCategorySelection_UpdateCategoryButtons(categoryView)
assert(lateBar:GetWidth()==592 and lateBar.HighlightTexture:GetWidth()==592)
assert(LFGBrowseFrame:GetWidth()==640 and LFGBrowseFrame:GetHeight()==680)
assert(LFGParentFrame:GetWidth()==457 and LFGParentFrame:GetHeight()==530,"stock controller is never resized")
grip.scripts.OnDragStop()
assert(not rawget(shell,"drag") and AT.db.dungeonFinderWindow.w==640 and AT.db.dungeonFinderWindow.h==680)
shell.close:Click()
assert(not shell.shown and not LFGParentFrame.shown and LFGBrowseFrame:GetParent()==LFGParentFrame)
assert(bar:GetWidth()==412 and bar.Cover:GetWidth()==408 and lateBar:GetWidth()==412)
assert(LFGParentFrame:GetAlpha()==1 and LFGParentFrame:IsMouseEnabled())
LFGVanilla_ShowFrame(2)
assert(shell.shown and LFGBrowseFrame:GetParent()==shell and shell:GetWidth()==640 and shell:GetHeight()==680)
local _,_,_,x,y=shell:GetPoint(1)
assert(x==220 and y==790,"dragged position must survive resize and reopen")
local controls,ready
for _,w in ipairs(browse.children) do
    if rawget(w,"role") then controls=w end
    if w.text=="Ask to join" then ready=w end
end
assert(controls and ready and not NQTDungeonFinderTools)
assert(controls.role:GetWidth()==100 and controls.class:GetWidth()==114)
assert(select(5,browse.BackgroundArt:GetPoint(1))==-148 and select(5,browse.ScrollBox:GetPoint(1))==-160)
assert(select(2,browse.ScrollBox:GetPoint(1))==browse and select(5,browse.ScrollBox:GetPoint(2))==40)
assert(controls.totalsBacking.colorTexture[4]==1 and select(5,controls.totalsBacking:GetPoint(2))==-150)
-- Simulate the native scrollbar reapplying implicit-parent anchors.
browse.ScrollBox:SetPoint("TOPLEFT",nil,"TOPLEFT",7,-112)
browse:UpdateButtonState()
assert(select(5,browse.ScrollBox:GetPoint(1))==-160)
assert(view.calculate(1,{data={resultID=1,category=1},extent=72})==44)
assert(view.calculate(1,{data={resultID=2},extent=52})==44,"flat native results must get the same compact height")
assert(view.calculate(1,{data={dividerType=1},extent=36})==36)
local listing=frame("Button",nil,browse.ScrollBox)
listing.DataDisplay=false
listing.PartyIcon=frame("Texture",nil,listing)
listing.PartyIcon:SetPoint("TOPLEFT",listing,"TOPLEFT",8,-14)
listing.PlaystyleLabel=frame("FontString",nil,listing)
listing.ActivityName=frame("FontString",nil,listing)
listing.resultID=1
listing.PlaystyleLabel:SetPoint("TOPLEFT",listing.ActivityName,"BOTTOMLEFT",0,-2)
listing.GetElementData=function()return {data={category=1}}end
LFGBrowseSearchEntry_Update(listing)
assert(select(5,listing.PartyIcon:GetPoint(1))==-5)
local flatRow=frame("Button",nil,browse.ScrollBox);flatRow.resultID=2
flatRow.DataDisplay=false
LFGBrowseSearchEntryTooltip=frame("Frame")
local hoverCalls=0
local function stockHover(self)
    hoverCalls=hoverCalls+1
    assert(C_LFGList.GetSearchResultInfo(self.resultID).numMembers)
    LFGBrowseSearchEntryTooltip:Show()
end
flatRow:SetScript("OnEnter",stockHover)
flatRow.GetElementData=function()return {data={resultID=2}}end
flatRow.ActivityName=frame("FontString",nil,flatRow)
flatRow.PartyIcon=frame("Texture",nil,flatRow)
flatRow.PlaystyleLabel=false
flatRow.PartyIcon:SetPoint("TOPLEFT",flatRow,"TOPLEFT",8,-14)
LFGBrowseSearchEntry_Update(flatRow)
assert(select(5,flatRow.PartyIcon:GetPoint(1))==-5,"flat rows without a playstyle label must reflow too")
flatRow:GetScript("OnEnter")(flatRow)
assert(hoverCalls==1 and LFGBrowseSearchEntryTooltip:IsShown())
local getResult=C_LFGList.GetSearchResultInfo
C_LFGList.GetSearchResultInfo=function()return nil end
flatRow:GetScript("OnEnter")(flatRow)
assert(hoverCalls==1 and not LFGBrowseSearchEntryTooltip:IsShown(),"stale listings must not call the native tooltip")
C_LFGList.GetSearchResultInfo=getResult
local label=listing.PlaystyleLabel
assert(label:GetJustifyH()=="RIGHT" and select(3,label:GetPoint(2))=="TOPRIGHT" and select(5,label:GetPoint(2))==-5)
local point,relative=controls.search:GetPoint(1)
assert(point=="LEFT" and relative==controls.class and controls.search:GetNumPoints()==2)
assert(select(2,controls.search:GetPoint(2))==controls)
local anchor,parent,_,inset=controls.zone:GetPoint(1)
assert(anchor=="LEFT" and parent==browse.RefreshButton and inset==4)
assert(84+(28+20)*1.2<148,"both addon rows must sit above the results area")
assert(browse.RefreshButton:GetScale()==1.2 and controls.search:GetScale()==1.2)
assert(controls.role:GetScale()==1.2 and controls.class:GetScale()==1.2 and controls.zone:GetScale()==1.2)
GameTooltip={
    SetOwner=function() end, Show=function() end,
    SetText=function(_,s,...) assert(type(s)=="string" and select("#",...)==0,"Forever uses the text-only tooltip overload here") end,
}
controls.zone.scripts.OnEnter(controls.zone)
ready.scripts.OnEnter(ready)
GameTooltip=nil
assert(controls.role.menu["All roles"].checked() and controls.class.menu["All classes"].checked())
assert(browse.ScrollBox.provider==stock and stock.nodes[1].data.resultID==5)
assert(browse.SendMessageButton==originalMessage and browse.GroupInviteButton==originalInvite)
assert(controls.totals.TANK:GetText()=="Tanks: 3")
for key,atlas in pairs({TANK="tank",DAMAGER="dps",HEALER="heal"}) do
    local b=controls.totals[key]
    assert(rawget(b,"template")==nil and b:GetScale()==1.2)
    local icon=b.children[1]
    assert(icon.atlas=="groupfinder-icon-role-large-"..atlas and icon:GetWidth()==19)
    assert(select(2,b.children[2]:GetPoint(1))==icon)
end
assert(controls.totals.DAMAGER:GetText()=="DPS: 4")
assert(controls.totals.HEALER:GetText()=="Healers: 2")
controls.totals.TANK:Click()
assert(controls.role.menu.Tank.checked() and controls.totals.TANK.nqtSelected and controls.totals.HEALER:GetText()=="Healers: 2")
controls.totals.TANK:Click()
assert(controls.role.menu["All roles"].checked() and browse.ScrollBox.provider==stock)
controls.totals.TANK:Click()
assert(browse.ScrollBox.provider~=stock and #browse.ScrollBox.provider.nodes[1].nodes==3)
assert(controls.class.menu.Warrior and controls.class.menu.Shaman and not controls.class.menu.Mage)
controls.class.menu.Warrior.select()
local rows=browse.ScrollBox.provider.nodes[1].nodes
assert(#rows==1 and rows[1].data.resultID==1 and rows[1].data.category==1 and #sent==0)
selected=1;browse:UpdateButtonState()
assert(ready:IsEnabled() and originalMessage:IsEnabled() and originalInvite:IsEnabled())
ready:Click()
assert(#sent==1 and sent[1][2]=="WHISPER" and sent[1][4]=="Strong Tarin" and sent[1][1]:find("Blackmaw Hold",1,true))
ready:Click();assert(#sent==1)
at=131;locked=true;ready:Click();assert(#sent==1);locked=false
allIDs={2,3};ready:Click();assert(#sent==1)
controls.role.menu["All roles"].select()
controls.class.menu["All classes"].select()
assert(browse.ScrollBox.provider==stock)
browse.CategoryDropdown.value=3;browse:UpdateResults()
assert(browse.RefreshButton:GetScale()==1 and not controls.shown and not ready.shown and browse.ScrollBox.provider==stock)
browse.CategoryDropdown.value=2;browse:UpdateResults()
assert(controls.shown and ready.shown)
assert(not controls.zone:GetChecked())
allIDs={1,2,3,4,5,8}
controls.zone:SetChecked(true);controls.zone:Click()
local filtered=browse.ScrollBox.provider.nodes
assert(#filtered==2 and filtered[1].data.dividerType==2 and filtered[1].nodes[1].data.resultID==5)
local _,_,_,_,_,scopedTotals=AT.GetDungeonFinderSnapshot("ALL","ALL","strong",false,true)
assert(scopedTotals.TANK==1 and scopedTotals.DAMAGER==1 and scopedTotals.HEALER==0)
local report=AT.GetDungeonFinderZoneReport()
assert(report.same==3 and report.other==1 and report.missing==2)
local sameZone=filtered[2].nodes
assert(#sameZone==2 and sameZone[1].data.resultID==3 and sameZone[2].data.resultID==1)
local zoneWatcher
for _,w in ipairs(widgets) do if w.events.ZONE_CHANGED_NEW_AREA then zoneWatcher=w end end
zone="Feralas";zoneWatcher.scripts.OnEvent(zoneWatcher,"ZONE_CHANGED_NEW_AREA")
assert(#browse.ScrollBox.provider.nodes[1].nodes==1 and browse.ScrollBox.provider.nodes[1].nodes[1].data.resultID==2)
zone="Stormwind City";zoneWatcher.scripts.OnEvent(zoneWatcher,"ZONE_CHANGED_NEW_AREA")
assert(#browse.ScrollBox.provider.nodes==0 and controls.empty.shown)
controls.zone:SetChecked(false);controls.zone:Click()
assert(browse.ScrollBox.provider==stock)
-- Native sends a single-listing change without calling UpdateResults.
local watch
for _,w in ipairs(widgets) do if w.events.LFG_LIST_SEARCH_RESULT_UPDATED then watch=w end end
assert(watch)
local function updated(id)watch.scripts.OnEvent(watch,"LFG_LIST_SEARCH_RESULT_UPDATED",id)end
allIDs={2,3}
controls.role.menu.Healer.select()
local current=browse.ScrollBox.provider
assert(#current.nodes[1].nodes==1)
selected=2;browse:UpdateButtonState();updated(2)
assert(browse.ScrollBox.provider==current and selected==2,"unchanged membership retains provider and selection")
members[3][2]={healer=true};updated(3)
assert(#browse.ScrollBox.provider.nodes[1].nodes==2)
members[2][2]={dps=true};updated(2)
assert(#browse.ScrollBox.provider.nodes[1].nodes==1 and browse.ScrollBox.provider.nodes[1].nodes[1].data.resultID==3)
selected=3;browse:UpdateButtonState()
item[3][4]=true;updated(3)
assert(selected==nil and not ready:IsEnabled() and #browse.ScrollBox.provider.nodes==0 and controls.empty.shown)
controls.role.menu["All roles"].select();assert(browse.ScrollBox.provider==stock and not controls.empty.shown)
-- Multiple shared dungeons require a unique selection. Use the native exact recipient.
allIDs={1};own={activityIDs={13,14}};item[1][2]="Strong Tarin-MyRealm"
browse.ActivityDropdown={selectedValues={13,14}}
browse:UpdateResults();selected=1;browse:UpdateButtonState()
assert(not ready:IsEnabled() and #sent==1,"two plausible dungeons cannot send")
browse.ActivityDropdown.selectedValues={14};browse:UpdateButtonState();assert(ready:IsEnabled())
ready:Click()
assert(#sent==2 and sent[2][4]=="Strong Tarin-MyRealm" and sent[2][1]=="Hi! Are you ready to join a group for Scarlet Monastery?")
-- Home Filter applies on fresh toggles and preserves a manual switch.
AT.db.dungeonFinderHomeEnabled=true
AT.db.dungeonFinderHomeTab="listing"
LFGVanilla_ToggleFrame();LFGVanilla_ToggleFrame()
assert(LFGParentFrame.selectedTab==1 and LFGListingFrame.shown)
LFGVanilla_ShowFrame(3)
assert(LFGParentFrame.selectedTab==3,"explicit tab choice wins")
AT.db.dungeonFinderHomeTab="who"
LFGVanilla_ToggleFrame();LFGVanilla_ToggleFrame()
assert(LFGParentFrame.selectedTab==3 and LFGWhoListFrame.shown)
AT.db.dungeonFinderHomeTab="browser"
for _,pair in ipairs({{"quests",11},{"battlegrounds",25},{"custom",99},{"dungeons",2}}) do
    AT.db.dungeonFinderHomeCategory=pair[1]
    local before=refreshed
    browse.searching=false
    LFGVanilla_ToggleFrame();LFGVanilla_ToggleFrame()
    assert(LFGParentFrame.selectedTab==2 and browse.CategoryDropdown.value==pair[2] and refreshed==before+1)
end
browse.searching=false
listing.DataDisplay=frame("Frame",nil,listing);listing.DataDisplay.left=250
listing.ActivityName.right=100
listing.resultID=1
item[1][5]={42}
LFGBrowseSearchEntry_Update(listing)
local zoneLabel=listing.children[#listing.children]
assert(zoneLabel:GetText()=="Tanaris (Gadgetzan)" and zoneLabel.shown)
assert(select(2,zoneLabel:GetPoint(1))==listing.ActivityName and select(2,zoneLabel:GetPoint(2))==listing.DataDisplay)
assert(select(2,listing.ActivityName:GetTextColor())==.91)
assert(select(2,listing.ActivityName:GetFont())==11 and select(2,zoneLabel:GetFont())==11)
playerAreas[1]="Gadgetzan"
LFGBrowseSearchEntry_Update(listing)
assert(select(2,listing.ActivityName:GetTextColor())==.91)
item[1][5]={43}
LFGBrowseSearchEntry_Update(listing)
assert(select(2,listing.ActivityName:GetTextColor())==.61,"Tanaris player is not in Maraudon's zone")
item[1][5]={42,43}
LFGBrowseSearchEntry_Update(listing)
assert(select(2,listing.ActivityName:GetTextColor())==.61,"mixed dungeon listings have no single destination")
item[1][5]={42}
playerAreas[1]=nil
LFGBrowseSearchEntry_Update(listing)
assert(select(2,listing.ActivityName:GetTextColor())==.61)
assert(not zoneLabel.shown and zoneLabel:GetText()=="")
assert(select(2,listing.ActivityName:GetFont())==11,"row refresh must not compound the font scale")
playerAreas[1]="Tanaris"
listing.DataDisplay.left=125
LFGBrowseSearchEntry_Update(listing)
assert(not zoneLabel.shown,"no overdraw when the native role region is close")
listing.DataDisplay.left=250
LFGBrowseSearchEntry_Update(listing)
assert(zoneLabel.shown)
local outlineRow=frame("Button",nil,browse)
outlineRow.Selected=frame("texture",nil,outlineRow);outlineRow.Selected:SetAlpha(.65)
LFGBrowseSearchEntry_SetSelection(outlineRow,true)
assert(outlineRow.Selected:GetAlpha()==0 and #outlineRow.children==5 and outlineRow.children[2].shown)
LFGBrowseSearchEntry_SetSelection(outlineRow,false)
assert(outlineRow.Selected:GetAlpha()==.65 and not outlineRow.children[2].shown)
LFGBrowseSearchEntry_SetSelection(outlineRow,true)
AT.db.dungeonFinderTools=false;AT.RefreshDungeonFinderTools()
assert(outlineRow.Selected:GetAlpha()==.65 and not outlineRow.children[2].shown)
assert(not zoneLabel.shown and select(2,listing.ActivityName:GetTextColor())==.61)
assert(select(2,listing.ActivityName:GetFont())==10)
assert(browse.RefreshButton:GetScale()==1 and not controls.shown and not ready.shown and browse.ScrollBox.provider==stock)
assert(not view.calculate and select(5,listing.PartyIcon:GetPoint(1))==-14)
assert(select(5,flatRow.PartyIcon:GetPoint(1))==-14 and flatRow:GetScript("OnEnter")==stockHover)
assert(label:GetNumPoints()==1 and label:GetJustifyH()=="LEFT" and select(2,label:GetPoint(1))==listing.ActivityName)
assert(select(5,browse.BackgroundArt:GetPoint(1))==-80 and select(5,browse.ScrollBox:GetPoint(1))==-112)
assert(select(2,browse.ScrollBox:GetPoint(1))==nil)
assert(not shell.shown and LFGParentFrame:GetNumPoints()==1 and LFGBrowseFrame:GetParent()==LFGParentFrame)
assert(LFGListingFrame:GetParent()==LFGParentFrame and LFGWhoListFrame:GetParent()==LFGParentFrame)
assert(select(2,LFGParentFrame.ListingTab:GetPoint(1))==LFGParentFrame)
print("PASS original Browse list, stock actions and All defaults; native row factory receives filtered solo entries; checked whisper, stale protection and disabling")
print("PASS owned resizable Finder shell, native child size, persisted dimensions, close/reopen, original layout restored on disable")
