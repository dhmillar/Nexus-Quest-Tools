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
 if t=="WowStyle1DropdownTemplate" then f.h=22 end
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
 for i,p in ipairs(self.points)do if p[1]==a then self.points[i]=point;return end end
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
function methods:GetFrameStrata()return self.strata or "MEDIUM" end
function methods:SetFrameStrata(v)self.strata=v end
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
function methods:GetFont()return self.font or "font",self.fontSize or 14,self.fontFlags or "" end
function methods:SetFont(name,size,flags)self.font,self.fontSize,self.fontFlags=name,size,flags end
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
for _,k in ipairs({"EnableMouse","EnableMouseWheel","SetJustifyH","SetWordWrap","SetAutoFocus","SetMaxLetters","SetHitRectInsets","SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetMinMaxValues"})do methods[k]=function()end end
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
 for i,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"})do
   local tab=p[key];local handler=function(self) self.nativeHits=(self.nativeHits or 0)+1;if i==2 then b:Show() else b:Hide() end end
   tab:SetScript("OnMouseUp",handler);tab.nativeHandler=handler
 end
 return p,b
end
LFGParentFrame,LFGBrowseFrame=native(20,800,1)
if scenario=="wide" then UIParent:SetSize(1920,1080);LFGParentFrame.scale=.85 end
if scenario=="narrow" then UIParent:SetSize(950,720);LFGParentFrame.scale=.72;LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",5,-10) end
if scenario:find("exact") then UIParent:SetSize(950,720);LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",scenario:find("center") and 246 or 20,-10) end
if scenario=="exactProtected" or scenario=="exactcenterProtected" then LFGParentFrame.ListingTab.protected=true end
if scenario=="exactRefused" or scenario=="exactcenterRefused" then LFGParentFrame.ListingTab.denyPoint=true end
if scenario=="left" then LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",850,-10) end
if scenario=="protected" then LFGParentFrame.ListingTab.protected=true end
if scenario=="restricted" then LFGParentFrame.ListingTab.restricted=true end
if scenario=="refused" then LFGParentFrame.ListingTab.denyPoint=true end
assert(loadfile(src))("NQT",AT)
AT.InitDungeonFinderTools()
local panel,watch
for _,f in ipairs(frames)do if f.template=="BasicFrameTemplateWithInset" then panel=f end;if f.events.PLAYER_REGEN_ENABLED then watch=f end end
local centered=scenario:find("center")~=nil
local function findLauncher()
 for _,f in ipairs(frames)do if f.kind=="Button" and f.parent==UIParent and f.text=="Filters" then return f end end
end
if centered then
 assert(panel and not panel:IsShown(),"narrow centered fresh Init must not cover native Browse")
 local launcher=assert(findLauncher(),"centered Filters affordance")
 local x,y,w,h=rect(launcher);assert(w>=100 and h>=32 and x+w<=UIParent:GetWidth(),"centered launcher reachable")
 for _,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"})do local tx,ty,tw,th=rect(LFGParentFrame[key]);assert(x+w<=tx or x>=tx+tw or y+h<=ty or y>=ty+th,"launcher overlays native tab")end
 launcher.scripts.OnClick(launcher);assert(panel:IsShown() and launcher:GetText()=="Back to Browse","explicit Filters open")
 launcher.scripts.OnClick(launcher);assert(not panel:IsShown() and launcher:GetText()=="Filters","Back to Browse")
 local selection=panel.selected
 panel.rows[1].scripts.OnClick(panel.rows[1]);assert(panel.selected==selection,"hidden page row cannot act")
 assert(not panel.rows[1]:IsVisible() and not panel.search:IsVisible(),"hidden page has no visible interactive cover")
 launcher.scripts.OnClick(launcher);assert(panel:IsShown(),"reopen by explicit Filters")
end
assert(panel and panel:IsShown(),"actual panel must open via public InitDungeonFinderTools")
local function verify(p)
 local pl,py,pw,ph=rect(panel);local rx,ry,rw,rh=rect(p)
 assert(pl>=-0.01 and py>=-0.01 and pl+pw<=UIParent:GetWidth()*UIParent:GetEffectiveScale()+.01,"panel viewport")
 if not panel.pageMode then assert(pl>=rx+rw-.001 or pl+pw<=rx+.001,"native content overlap") end
 for _,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"})do
  local tx,ty,tw,th=rect(p[key]);assert(tx+tw<=pl+.01 or tx>=pl+pw-.01,"native tab overlays filter pane: "..key)
  assert(p[key].scripts.OnMouseUp==p[key].nativeHandler,"native tab handler changed")
  assert(p[key]:IsVisible(),"native tab remains visible")
  assert(tx+tw<=UIParent:GetWidth()*UIParent:GetEffectiveScale()+.01,"native rail viewport")
 end
 if scenario:find("exact") then
   print(string.format("GEOMETRY %s panel %.1f %.1f %.1f %.1f scale %.3f ",scenario,pl,py,pw,ph,panel:GetScale()))
   for _,e in ipairs({{"role",panel.role},{"class",panel.class},{"search",panel.search},{"Tank",panel.buttons.TANK.button},{"DPS",panel.buttons.DAMAGER.button},{"Healer",panel.buttons.HEALER.button}})do local x,y,w,h=rect(e[2]);print(e[1],x,y,w,h)end
 end
 if scenario=="outer" or scenario=="narrow" or scenario=="wide" or scenario=="exact" or scenario=="transition" then assert(select(5,p.ListingTab:GetPoint(1))==-60 and select(4,p.ListingTab:GetPoint(1))>0,"outer native rail not positioned")
 else assert(select(4,p.ListingTab:GetPoint(1))==0,"gutter/left must leave native point unchanged")end
 -- All interactive own controls stay entirely within pane, including role and class menus.
 for _,widget in ipairs({panel.role,panel.class,panel.search,panel.zone,panel.ready,panel.invite,panel.rows[1]})do
  local x,y,w,h=rect(widget);assert(x>=pl-.01 and x+w<=pl+pw+.01,"control overflows pane")
 end
 assert(panel.rows[1]:IsShown() and panel.rows[1].caption:GetText()=="Solo","actual listing paint")
end
verify(LFGParentFrame)
if scenario=="transition" then
 local function tick()now=now+.3;watch.scripts.OnUpdate(watch,.3)end
 UIParent:SetSize(950,720);LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20,-10);tick()
 assert(panel:IsShown() and panel.compact and panel:GetScale()==1 and panel:GetWidth()==392,"live wide to compact reflow")
 LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",246,-10);tick()
 assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"compact to narrow explicit handoff")
 assert(findLauncher()).scripts.OnClick(assert(findLauncher()));assert(panel:IsShown() and panel.pageMode,"open compact page")
 UIParent:SetSize(1440,900);LFGParentFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20,-100);tick()
 assert(panel:IsShown() and not panel.compact and not panel.pageMode and panel:GetWidth()==684 and panel:GetScale()==1,"page to wide dock")
 assert(not panel.pageButton:IsShown() and panel:GetFrameStrata()=="MEDIUM","launcher hidden and original strata restored")
end
if scenario:find("exact") then
 -- Rendered modeled pointer center must fall inside each actual enabled control.
 local controls={panel.role,panel.class,panel.search,panel.buttons.TANK.button,panel.buttons.DAMAGER.button,panel.buttons.HEALER.button}
 for _,f in ipairs(controls) do
   local x,y,w,h=rect(f)
   assert(w>=90 and h>=24,"unreadably small effective pointer rect")
   if f.kind=="EditBox" then assert(select(2,f:GetFont())*f:GetEffectiveScale()>=12,"unreadably small search font")end
   for _,other in ipairs(controls)do if other~=f then local ox,oy,ow,oh=rect(other);assert(x+w/2<ox or x+w/2>ox+ow or y+h/2<oy or y+h/2>oy+oh,"control center overlaps another hit target")end end
 end
 local function clickRole(key)
   local button=panel.buttons[key].button
   assert(button:IsEnabled() and button:IsVisible())
   button.scripts.OnClick(button)
 end
 clickRole("DAMAGER");assert(not panel.rows[1]:IsShown(),"DPS count button must change actual filter")
 clickRole("DAMAGER");assert(panel.rows[1]:IsShown(),"DPS count toggle back")
 clickRole("HEALER");assert(not panel.rows[1]:IsShown(),"Healer count actual filter")
 clickRole("HEALER");assert(panel.rows[1]:IsShown(),"Healer count toggle back")
 clickRole("TANK");assert(panel.rows[1]:IsShown(),"Tank count actual filter")
 clickRole("TANK")
 local function choose(button,label)
   local root={};function root:CreateRadio(name,checked,fn)if name==label then self.action=fn end end
   button.menu(button,root);assert(root.action,"menu option "..label);root.action()
 end
 choose(panel.role,"Healer");assert(not panel.rows[1]:IsShown(),"role menu callback")
 choose(panel.role,"All roles");assert(panel.rows[1]:IsShown(),"role menu reset")
 choose(panel.class,"Warrior");assert(panel.rows[1]:IsShown(),"class menu callback");choose(panel.class,"All classes")
 panel.search:SetText("missing");panel.search.hooks.OnTextChanged(panel.search);assert(not panel.rows[1]:IsShown(),"search input")
 panel.search:SetText("");panel.search.hooks.OnTextChanged(panel.search);assert(panel.rows[1]:IsShown(),"search reset")
end
local c=writes;local paint=panel.shows;local denies=LFGParentFrame.ListingTab.denyCount
for _=1,10 do now=now+.3;watch.scripts.OnUpdate(watch,.3) end
assert(writes==c and panel.shows==paint and LFGParentFrame.ListingTab.denyCount==denies,"steady idle reanchor/flash or refused retry")
local atlas={};for _,f in ipairs(frames)do if f.atlas then atlas[f.atlas]=true end end
for _,name in ipairs({"groupfinder-background","groupfinder-Stat-StoneBG","groupfinder-ScrollLine","groupfinder-highlightbar","groupfinder-highlightbar-yellow"})do assert(atlas[name],"missing native Group Finder theme atlas "..name) end
-- User dismisses addon pane, actual native point returns. Reopen through public entry.
panel.CloseButton.scripts.OnClick(panel.CloseButton)
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"dismiss must restore native tab")
if centered then assert(findLauncher(),"close returns to native Browse with Filters affordance") end
AT.OpenDungeonFinderTools();verify(LFGParentFrame)
-- Native Browse-to-other-tab and reopen. Same controls must move with ownership.
LFGParentFrame.ListingTab.scripts.OnMouseUp(LFGParentFrame.ListingTab);now=now+.3;watch.scripts.OnUpdate(watch,.3)
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"native tab handoff restore")
assert(not panel.pageButton or not panel.pageButton:IsShown(),"launcher hidden on native tab handoff")
LFGParentFrame.BrowsingTab.scripts.OnMouseUp(LFGParentFrame.BrowsingTab);now=now+.3;watch.scripts.OnUpdate(watch,.3)
if centered then assert(not panel:IsShown(),"native Browse return requires fresh explicit choice");local launcher=assert(findLauncher());launcher.scripts.OnClick(launcher) end
verify(LFGParentFrame)
LFGParentFrame.WhoListingTab.scripts.OnMouseUp(LFGParentFrame.WhoListingTab);now=now+.3;watch.scripts.OnUpdate(watch,.3)
assert(not panel:IsShown() and not(panel.pageButton and panel.pageButton:IsShown()),"Who tab handoff closes page")
LFGParentFrame.BrowsingTab.scripts.OnMouseUp(LFGParentFrame.BrowsingTab);now=now+.3;watch.scripts.OnUpdate(watch,.3)
if centered then assert(not panel:IsShown(),"Who return requires explicit Filters");assert(findLauncher()) end
assert(LFGParentFrame.ListingTab.nativeHits==1 and LFGParentFrame.BrowsingTab.nativeHits==2 and LFGParentFrame.WhoListingTab.nativeHits==1,"native click handlers all reached")
AT.db.dungeonFinderTools=false;AT.RefreshDungeonFinderTools()
assert(not panel:IsShown() and select(4,LFGParentFrame.ListingTab:GetPoint(1))==0,"disable restore")
assert(not panel.pageButton or not panel.pageButton:IsShown(),"launcher retired on disable")
assert(forbiddenWrites==0,"restricted write attempted")
print("PASS",scenario,"actual Init/observe/close/reopen/handoff/disable, native writes",writes)
