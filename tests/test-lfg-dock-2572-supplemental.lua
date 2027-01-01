-- Actual .2571+ public feature entry, independently modeled native 71619 anchors.
local src=assert(arg[1]);local scenario=arg[2] or "outer"
local frames,methods={},{};local now,combat=100,false
local AT={db={enabled=true,dungeonFinderTools=true},char={},Say=function() end}
local writes=0;local forbiddenWrites=0
local function frame(k,n,parent,t)
 local f={kind=k,template=t,parent=parent,children={},points={},events={},scripts={},hooks={},shown=true,enabled=true,scale=1,w=0,h=0,text=""}
 if parent then table.insert(parent.children,f) end; frames[#frames+1]=f
 setmetatable(f,{__index=function(self,k) return methods[k] end})
 if n then _G[n]=f end
 if t=="BasicFrameTemplateWithInset" then f.TitleText=frame("FontString",nil,f);f.CloseButton=frame("Button",nil,f) end
 return f
end
CreateFrame=frame
function methods:GetParent()return self.parent end
function methods:GetID()return self.id end
function methods:IsForbidden()return self.forbidden==true end
function methods:CanBeAccessedInContext()return self.unreadable~=true end
function methods:IsProtected()return self.protected==true end
function methods:CanChangeProtectedState()return self.protected~=true and self.refuse~=true end
function methods:IsAnchoringRestricted()return self.restricted==true end
function methods:IsAnchoringSecret()return false end
function methods:SetPoint(a,b,c,x,y)
 if self.native then
  if self.protected or self.restricted or self.unreadable or self.refuse then forbiddenWrites=forbiddenWrites+1;error("restricted native write") end
  if self.denyPoint then self.denyCount=(self.denyCount or 0)+1;return false end
  assert(self.id==1,"only ListingTab may be reanchored");writes=writes+1
 end
 local point={a,b or self.parent,c or a,x or 0,y or 0}
 for i,p in ipairs(self.points)do if p[1]==a then self.points[i]=point;if self.denyAfterPoint and x>0 then return false end;return end end
 self.points[#self.points+1]=point
end
function methods:ClearAllPoints()assert(not self.native);self.points={}end
function methods:GetNumPoints()return #self.points end
function methods:GetPoint(i)return unpack(self.points[i]) end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w)self.w=w end
function methods:SetHeight(h)self.h=h end
function methods:GetWidth()return self.w end
function methods:GetHeight()return self.h end
function methods:SetScale(scale)assert(not self.native);self.scale=scale end
function methods:GetScale()return self.scale end
function methods:GetEffectiveScale()return self.scale*(self.parent and self.parent:GetEffectiveScale() or 1)end
local function point(a,x,y,w,h)
 if a:find("RIGHT") then x=x+w elseif not a:find("LEFT") then x=x+w/2 end
 if a:find("TOP") then y=y+h elseif not a:find("BOTTOM") then y=y+h/2 end
 return x,y
end
local function rect(f)
 local scale=f:GetEffectiveScale();local w,h=f.w*scale,f.h*scale
 if not f.parent then return 0,0,w,h end
 local a,b,c,x,y=f:GetPoint(1)
 if not a then return 0,0,w,h end
 local bx,by,bw,bh=rect(b);bx,by=point(c,bx,by,bw,bh)
 local ax,ay=point(a,0,0,w,h)
 return bx+x*scale-ax,by+y*scale-ay,w,h
end
function methods:GetRight()local x,_,w=rect(self);return (x+w)/self:GetEffectiveScale()end
function methods:GetLeft()local x=rect(self);return x/self:GetEffectiveScale()end
function methods:GetTop()local _,y,_,h=rect(self);return(y+h)/self:GetEffectiveScale()end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible())end
function methods:Show()if self.shown then return end;self.shows=(self.shows or 0)+1;self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self)end;if self.hooks.OnShow then self.hooks.OnShow(self)end end
function methods:Hide()if not self.shown then return end;self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self)end;if self.hooks.OnHide then self.hooks.OnHide(self)end end
function methods:SetShown(v)if v then self:Show()else self:Hide()end end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:GetScript(k)return self.scripts[k]end
function methods:HookScript(k,v)self.hooks[k]=v end
function methods:RegisterEvent(k)self.events[k]=true end
function methods:IsEventRegistered(k)return self.events[k]==true end
function methods:UnregisterAllEvents()self.events={}end
function methods:CreateTexture()return frame("Texture",nil,self)end
function methods:CreateFontString()return frame("FontString",nil,self)end
function methods:GetFontString()self.fontstring=self.fontstring or self:CreateFontString();return self.fontstring end
function methods:GetFont()return "font",14,""end
function methods:SetText(v)self.text=v end
function methods:GetText()return self.text end
function methods:SetTextColor(...)self.textColor={...}end
function methods:SetAtlas(s)self.atlas=s end
function methods:SetColorTexture(...)self.color={...}end
function methods:SetChecked(v)self.checked=v end
function methods:GetChecked()return self.checked end
function methods:SetEnabled(v)self.enabled=v end
function methods:IsEnabled()return self.enabled end
function methods:Enable()self.enabled=true end
function methods:Disable()self.enabled=false end
function methods:SetValue(v)self.value=v end
function methods:GetValue()return self.value end
function methods:SetAllPoints()end
function methods:SetupMenu(fn)self.menu=fn end
function methods:GenerateMenu()end
function methods:ClearFocus()end
for _,k in ipairs({"EnableMouse","EnableMouseWheel","SetFont","SetJustifyH","SetWordWrap","SetAutoFocus","SetMaxLetters","SetHitRectInsets","SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetMinMaxValues"})do methods[k]=function()end end
GetBuildInfo=function()return "1.60.1","71619" end
GetTime=function()return now end
InCombatLockdown=function()return combat end
issecurevariable=function()return true end
C_Texture={GetAtlasInfo=function(name)return {width=52,height=52}end}
C_ChatInfo={InChatMessagingLockdown=function()return false end}
C_LFGList={GetFilteredSearchResults=function()return 1,{1}end,GetSearchResultInfo=function()return {searchResultID=1,leaderName="Solo",partyGUID="group-1",numMembers=1,hasSelf=false,isDelisted=false,censored=false,activityIDs={13},age=1}end,GetSearchResultPlayerInfo=function()return {name="Solo",classFilename="WARRIOR",isLeader=true,isLeaver=false,areaName="Tanaris",lfgRoles={tank=true}}end,GetActivityInfoTable=function()return {categoryID=2,fullName="Blackmaw Hold"}end,GetActiveEntryInfo=function()return {activityIDs={13}}end}
UIParent=frame("Frame");UIParent:SetSize(1440,900)
local function native(x,y,scale)
 local p=frame("Frame",nil,UIParent);p:SetSize(458,535); p.scale=scale;p:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/p:GetEffectiveScale(),y/p:GetEffectiveScale())
 local previous
 for i,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"})do
   local t=frame("Frame",nil,p);t:SetSize(56,54);t.id=i
   if i==1 then t:SetPoint("TOPLEFT",p,"TOPRIGHT",0,-60)else t:SetPoint("TOPLEFT",previous,"BOTTOMLEFT",0,-2)end
   t.native=true;t.Background=frame("Texture",nil,t);t.Background:SetWidth(60);p[key]=t;previous=t
 end
 local b=frame("Frame",nil,p);b.CategoryDropdown={GetValue=function()return 2 end};b.searching=false;b.searchFailed=false
 return p,b
end
LFGParentFrame,LFGBrowseFrame=native(20,800,1)
if scenario=="wide" then UIParent:SetSize(1920,1080);LFGParentFrame.scale=.85 end
if scenario=="narrow" then UIParent:SetSize(950,720);LFGParentFrame.scale=.72;LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",5,-10) end
if scenario=="left" then LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",850,-10) end
if scenario=="protected" then LFGParentFrame.ListingTab.protected=true end
if scenario=="restricted" then LFGParentFrame.ListingTab.restricted=true end
if scenario=="refused" then LFGParentFrame.ListingTab.denyPoint=true end
if scenario=="partialRefusal" then LFGParentFrame.ListingTab.denyAfterPoint=true end
assert(loadfile(src))("NQT",AT)
AT.InitDungeonFinderTools()
local panel,watch
for _,f in ipairs(frames)do if f.template=="BasicFrameTemplateWithInset" then panel=f end;if f.events.PLAYER_REGEN_ENABLED then watch=f end end
assert(panel and panel:IsShown(),"actual panel must open via public InitDungeonFinderTools")
local function verify(p)
 local pl,py,pw,ph=rect(panel);local rx,ry,rw,rh=rect(p)
 assert(pl>=-0.01 and py>=-0.01 and pl+pw<=UIParent:GetWidth()*UIParent:GetEffectiveScale()+.01,"panel viewport")
 assert(pl>=rx+rw-.001 or pl+pw<=rx+.001,"native content overlap")
 for _,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"})do
  local tx,ty,tw,th=rect(p[key]);assert(tx+tw<=pl+.01 or tx>=pl+pw-.01,"native tab overlays filter pane: "..key)
  assert(tx+tw<=UIParent:GetWidth()*UIParent:GetEffectiveScale()+.01,"native rail viewport")
 end
 if scenario=="outer" or scenario=="narrow" or scenario=="wide" or scenario=="lateRestricted" or scenario=="replace" then assert(select(5,p.ListingTab:GetPoint(1))==-60 and select(4,p.ListingTab:GetPoint(1))>0,"outer native rail not positioned")
 else assert(select(4,p.ListingTab:GetPoint(1))==0,"gutter/left must leave native point unchanged")end
 -- All interactive own controls stay entirely within pane, including role and class menus.
 for _,widget in ipairs({panel.role,panel.class,panel.search,panel.zone,panel.ready,panel.invite,panel.rows[1]})do
  local x,y,w,h=rect(widget);assert(x>=pl-.01 and x+w<=pl+pw+.01,"control overflows pane")
 end
 assert(panel.rows[1]:IsShown() and panel.rows[1].caption:GetText()=="Solo","actual listing paint")
end
verify(LFGParentFrame)
local c=writes;local paint=panel.shows;local denies=LFGParentFrame.ListingTab.denyCount
for _=1,10 do now=now+.3;watch.scripts.OnUpdate(watch,.3) end
assert(writes==c and panel.shows==paint and LFGParentFrame.ListingTab.denyCount==denies,"steady idle reanchor/flash or refused retry")
local atlas={};for _,f in ipairs(frames)do if f.atlas then atlas[f.atlas]=true end end
for _,name in ipairs({"groupfinder-background","groupfinder-Stat-StoneBG","groupfinder-ScrollLine","groupfinder-highlightbar","groupfinder-highlightbar-yellow"})do assert(atlas[name],"missing native Group Finder theme atlas "..name) end
-- User dismisses addon pane, actual native point returns. Reopen through public entry.
panel.CloseButton.scripts.OnClick(panel.CloseButton)
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"dismiss must restore native tab")
AT.OpenDungeonFinderTools();verify(LFGParentFrame)
-- Native Browse-to-other-tab and reopen. Same controls must move with ownership.
LFGBrowseFrame:Hide();now=now+.3;watch.scripts.OnUpdate(watch,.3)
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"native tab handoff restore")
LFGBrowseFrame:Show();now=now+.3;watch.scripts.OnUpdate(watch,.3);verify(LFGParentFrame)
if scenario=="replace" then
 local prior=LFGParentFrame
 LFGParentFrame,LFGBrowseFrame=native(30,790,.95)
 now=now+.3;watch.scripts.OnUpdate(watch,.3);verify(LFGParentFrame)
 assert(select(4,prior.ListingTab:GetPoint(1))==0,"prior native point was not restored on replacement")
end
if scenario=="lateRestricted" then
 combat=true;LFGParentFrame.ListingTab.protected=true
 AT.db.dungeonFinderTools=false;AT.RefreshDungeonFinderTools()
 assert(not panel:IsShown() and watch:IsEventRegistered("PLAYER_REGEN_ENABLED"),"restricted restore must remain armed")
 combat=false;LFGParentFrame.ListingTab.protected=false
 watch.scripts.OnEvent(watch,"PLAYER_REGEN_ENABLED")
 assert(not watch:IsEventRegistered("PLAYER_REGEN_ENABLED"),"regen restoration retires listener")
end
AT.db.dungeonFinderTools=false;AT.RefreshDungeonFinderTools()
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"disable restore")
assert(forbiddenWrites==0,"restricted write attempted")
print("PASS",scenario,"actual Init/observe/close/reopen/handoff/disable, native writes",writes)
