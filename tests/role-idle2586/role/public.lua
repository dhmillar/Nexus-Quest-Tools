-- Real Options.InitOptions + real Gatherer preview construction against a
-- public-frame geometry adapter. No live game, native feed or saved state.
local optionsPath,gatherPath,searchPath,scenario = ...
local screenW,screenH,settingW,settingH=1350,900,900,650
local water=false
if water=="true" then water=true end
local scaleOffsets=true
local withoutClip=false
screenW,screenH,settingW,settingH=tonumber(screenW),tonumber(screenH),tonumber(settingW),tonumber(settingH)
local objects,failures={},{}
local now=10
local function check(v,msg) if not v then failures[#failures+1]=msg end end
local function n(f,k,default) return rawget(f,k) or default end
local function parent(f) return rawget(f,"parent") end
local function noop()end
local factors={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
local function scale(f) return n(f,"scale",1)*(parent(f) and scale(parent(f)) or 1) end
local function textwidth(f) return #n(f,"value","")*n(f,"fontSize",11)*.58 end
local function textheight(f)
 local lines=1
 if n(f,"wordWrap",false) and n(f,"width",0)>0 then lines=math.max(1,math.ceil(textwidth(f)/f.width)) end
 return n(f,"fontSize",11)*1.28*lines
end
local rect
rect=function(f)
 if f.kind=="Root" then return 0,0,screenW,screenH end
 local s=scale(f)
 local w=n(f,"width",f.kind=="Font" and textwidth(f) or 0)*s
 local h=n(f,"height",f.kind=="Font" and textheight(f) or 0)*s
 local points=n(f,"anchors",{})
 if #points==0 then
  if parent(f) then local a,b=rect(parent(f));return a,b,w,h end
  return 0,0,w,h
 end
 local xs,ys={},{}
 for _,p in ipairs(points)do
  local a,b,c,d=rect(p.rel)
  local my,other=factors[p.point],factors[p.relpoint]
  local unit=scaleOffsets and s or scale(p.rel)
  xs[#xs+1]={a+c*other[1]+p.x*unit,my[1]}
  ys[#ys+1]={b+d*other[2]-p.y*unit,my[2]}
 end
 local function solve(a,size,hasSize)
  if not hasSize then
   for i=2,#a do if a[i][2]~=a[1][2] then size=(a[i][1]-a[1][1])/(a[i][2]-a[1][2]);break end end
  end
  return a[1][1]-size*a[1][2],size
 end
 local x,y
 x,w=solve(xs,w,rawget(f,"width")~=nil or f.kind=="Font")
 y,h=solve(ys,h,rawget(f,"height")~=nil or f.kind=="Font")
 return x,y,w,h
end
local methods={}
function methods:GetName()return self.name end
function methods:GetParent()return parent(self) end
function methods:GetEffectiveScale()return scale(self)end
function methods:GetScale()return n(self,"scale",1)end
function methods:SetScale(v)self.scale=v end
function methods:SetFont(_,size)self.fontSize=size end
function methods:GetFont()return "Fonts/FRIZQT__.TTF",n(self,"fontSize",13),"" end
function methods:SetWordWrap(v)self.wordWrap=v end
function methods:SetText(v)self.value=v;if self.kind=="EditBox" then self:Fire("OnTextChanged",false) end end
function methods:GetText()return rawget(self,"value")end
function methods:GetStringWidth()return textwidth(self)end
function methods:GetStringHeight()return textheight(self)end
function methods:SetTextColor(...)self.tint={...}end
function methods:SetColorTexture(...)self.tint={...};self.colorTexture=true;return true end
function methods:SetVertexColor(...)self.tint={...};return true end
function methods:GetVertexColor()return unpack(n(self,"tint",{1,1,1,1}))end
function methods:SetAlpha(v)self.alpha=v;return true end
function methods:GetAlpha()return n(self,"alpha",1)end
function methods:SetTexture(file)self.texture=file;return true end
function methods:GetTexture()return rawget(self,"texture")end
function methods:GetTextureFilePath()return rawget(self,"texture")end
function methods:GetTextureFileID()return nil end
function methods:GetAtlas()return nil end
function methods:IsObjectLoaded()return true end
function methods:SetTexCoord(...)self.uv={...}end
function methods:SetSize(w,h)self.width,self.height=w,h end
function methods:SetWidth(w)self.width=w end
function methods:SetHeight(h)self.height=h end
function methods:GetWidth()local _,_,w=rect(self);return w/scale(self)end
function methods:GetHeight()local _,_,_,h=rect(self);return h/scale(self)end
function methods:GetTop()local _,y=rect(self);return (screenH-y)/scale(self)end
function methods:SetParent(p)self.parent=p end
function methods:ClearFocus()self.focus=false end
function methods:HasFocus()return self.focus==true end
function methods:SetFocus()self.focus=true;self:Fire("OnEditFocusGained")end
function methods:ClearAllPoints()self.anchors={}end
function methods:SetPoint(point,a,b,c,d)
 local rel,relativePoint,x,y
 if type(a)=="table" then rel=a;relativePoint=type(b)=="string" and b or point;x=type(b)=="string" and c or b;y=type(b)=="string" and d or c
 else rel=assert(parent(self));relativePoint=point;x,y=a,b end
 local t={point=point,rel=rel,relpoint=relativePoint,x=x or 0,y=y or 0}
 local points=n(self,"anchors",{})
 for i,p in ipairs(points)do if p.point==point then points[i]=t;return end end
 points[#points+1]=t;self.anchors=points
end
function methods:GetPoint()local p=n(self,"anchors",{})[1];if p then return p.point,p.rel,p.relpoint,p.x,p.y end end
function methods:SetFontString(f)self.label=f end
function methods:GetFontString()return rawget(self,"label")end
function methods:SetBackdropColor(...)self.background={...}end
function methods:SetBackdropBorderColor(...)self.border={...}end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:GetScript(k)return self.scripts[k] end
function methods:HookScript(k,v)self.hooks[k]=self.hooks[k] or {};table.insert(self.hooks[k],v);return true end
function methods:Fire(k,...)if self.scripts[k] then self.scripts[k](self,...)end;for _,h in ipairs(self.hooks[k] or {})do h(self,...)end end
function methods:SetShown(v)if self.shown~=v then self.shown=v;self:Fire(v and "OnShow" or "OnHide")end end
function methods:Show()self:SetShown(true)end
function methods:Hide()self:SetShown(false)end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not parent(self) or parent(self):IsVisible())end
function methods:IsForbidden()return false end
function methods:IsProtected()return false end
function methods:CanBeAccessedInContext()return true end
function methods:GetFrameLevel()return n(self,"level",3)end
function methods:SetFrameLevel(v)self.level=v end
function methods:SetEnabled(v)self.enabled=v end
function methods:IsEnabled()return self.enabled~=false end
function methods:RegisterEvent(e)self.events=self.events or {};self.events[e]=true;return true end
function methods:UnregisterEvent(e)if self.events then self.events[e]=nil end;return true end
function methods:SetChecked(v)self.checked=v end
function methods:GetChecked()return rawget(self,"checked")end
function methods:SetMinMaxValues(a,b)self.minimum,self.maximum=a,b end
function methods:SetValue(v)self.sliderValue=v;self:Fire("OnValueChanged",v)end
function methods:SetScrollChild(f)self.body=f;f:ClearAllPoints();f:SetPoint("TOPLEFT",self,"TOPLEFT",0,0)end
function methods:SetVerticalScroll(v)self.offset=v end
function methods:SetClipsChildren(v)self.clip=v end
local function frame(kind,name,owner)
 local f=setmetatable({kind=kind,name=name,parent=owner,shown=true,anchors={},scripts={},hooks={},children={}}, {__index=function(_,k)if k=="SetClipsChildren" and withoutClip then return nil end;return methods[k] or (type(k)=="string" and k:match("^[A-Z]") and noop or nil) end})
 if owner then owner.children[#owner.children+1]=f end
 if name then _G[name]=f end
 objects[#objects+1]=f
 return f
end
function methods:CreateFontString()return frame("Font",nil,self)end
function methods:CreateTexture(_,layer)return frame("Texture",nil,self)end
function methods:CreateLine()return frame("Line",nil,self)end
UIParent=frame("Root")
function CreateFrame(kind,name,p)return frame(kind,name,p or UIParent)end
-- Public ordinary native role/group event scheduler and UI click adapter.
UISpecialFrames={};SlashCmdList={}
local timers={}
C_Timer={NewTicker=function()return {Cancel=noop}end,After=function(dt,fn)timers[#timers+1]={at=now+dt,fn=fn}end}
local function event(e,...)
 local snapshot={}
 for _,f in ipairs(objects)do if rawget(f,"events") and f.events[e] and f.scripts.OnEvent then snapshot[#snapshot+1]=f end end
 for _,f in ipairs(snapshot)do f:Fire("OnEvent",e,...)end
end
local function advance(dt)
 local to=now+dt
 while true do
  table.sort(timers,function(a,b)return a.at<b.at end)
  if not timers[1] or timers[1].at>to then break end
  local t=table.remove(timers,1);now=t.at;t.fn()
 end
 now=to
end
local combat,restricted,identity,soft,refuse=false,false,false,false,false
local home,instance=true,false
local groupOpaque=false
local assigned="TANK"
local active,saved={tank=true,healer=false,dps=false},{tank=true,healer=false,dps=false}
local requests,finderRequests,blocked,dbmCalls=0,0,0,0
local requested={}
LE_PARTY_CATEGORY_HOME=1;LE_PARTY_CATEGORY_INSTANCE=2
local secret={}
function issecretvalue(v)return rawequal(v,secret)end
function canaccessvalue(v)return not issecretvalue(v)end
function issecurevariable()return true end
function hooksecurefunc(obj,key,hook)
 if type(obj)~="table" or type(obj[key])~="function" then error("unsupported hook")end
 local prev=obj[key]
 obj[key]=function(...)local result={prev(...)};hook(...);return unpack(result)end
end
function UnitClass()return "Druid","DRUID" end
function UnitName(u)if u=="player" then return "Rankor" end;return "Other" end
function UnitIsUnit(a,b)return a==b or (a=="party1" and b=="player") end
function GetTime()return now end
function InCombatLockdown()return combat end
function IsInGroup(cat)if cat==1 then return home elseif cat==2 then return instance elseif groupOpaque then return secret else return home or instance end end
function CanShowSetRoleButton()return true end
C_Scenario={IsInScenario=function()return false end}
function HasLFGRestrictions()return restricted end
function UnitInPartyIsAI()return false end
function AreClassRolesSoftSuggestions()return soft end
function UnitGetAvailableRoles()return true,true,true end
C_Secrets={ShouldUnitIdentityBeSecret=function()return identity end,CanCompareUnitTokens=function()return true end,ShouldUnitComparisonBeSecret=function()return false end}
function UnitGroupRolesAssigned()if identity then return secret else return assigned end end
Enum={LFGRole={Tank=2,Healer=4,Damage=8}}
local enumNames={[2]="TANK",[4]="HEALER",[8]="DAMAGER"}
local function external(key)
 local old=assigned;assigned=key
 if old~=assigned then event("PLAYER_ROLES_ASSIGNED");event("ROLE_CHANGED_INFORM","Rankor","Other",old,key)end
end
function UnitSetRoleEnum(u,role)
 if combat or restricted or identity or not IsInGroup() or u~="player" then blocked=blocked+1;return false end
 requests=requests+1;requested[#requested+1]={at=now,role=enumNames[role]}
 if refuse then return false end
 local old=assigned;assigned=assert(enumNames[role])
 event("PLAYER_ROLES_ASSIGNED")
 if old~=assigned then event("ROLE_CHANGED_INFORM","Rankor","Rankor",old,assigned)end
 return true
end
C_LFGList={HasActiveEntryInfo=function()return false end}
C_LFGListRoles={GetRoles=function()return active end,GetSavedRoles=function()return saved end,
 SetRoles=function(roles,limit)
  if combat or restricted or identity then blocked=blocked+1;return false end
  assert(limit==true)
  finderRequests=finderRequests+1;active=roles;saved={tank=roles.tank,healer=roles.healer,dps=roles.dps}
  event("LFG_LIST_ROLE_UPDATE");return true
 end}
local function dbm()
 DBM={Options={AutoSetRole=true}}
 function DBM:RoleCheck()
   dbmCalls=dbmCalls+1
   if self.Options.AutoSetRole then external("TANK")end
 end
end
dbm()
-- The stock portrait invokes the ordinary native self-menu setter.
for _,pair in ipairs({{"Tank",2},{"Healer",4},{"Dps",8}})do
 local name,role=pair[1],pair[2]
 _G["UnitPopupSetRole"..name.."Button"]={OnClick=function(self,context)return UnitSetRoleEnum(context.unit,role)end}
end
-- Ordinary native role poll setup (stock default is existing group role;
-- checking a new role and accepting is explicit user intent).
RolePollPopup=frame("Frame","RolePollPopup",UIParent);RolePollPopup:Hide()
RolePollPopupAcceptButton=frame("Button","RolePollPopupAcceptButton",RolePollPopup)
RolePollPopup.acceptButton=RolePollPopupAcceptButton
function RolePollPopupAccept_OnClick(self)
 if RolePollPopup.role then UnitSetRoleEnum("player",RolePollPopup.role) end
 RolePollPopup:Hide()
end
RolePollPopupAcceptButton:SetScript("OnClick",RolePollPopupAccept_OnClick)
for _,pair in ipairs({{"Tank",2},{"Healer",4},{"DPS",8}})do
 local row=frame("Frame","RolePollPopupRoleButton"..pair[1],RolePollPopup)
 row.role=pair[2];row.checkButton=frame("CheckButton",nil,row)
 row.checkButton:SetScript("OnClick",function(self)self:SetChecked(true);RolePollPopup.role=row.role end)
end
local function poll()
 RolePollPopup.role=assigned=="DAMAGER" and 8 or assigned=="HEALER" and 4 or 2
 RolePollPopup:Show()
end
local AT={db={enabled=true,gathererEnabled=false,gathererStyle="circle",gathererMarkerSize=112,gathererMarkerOffset=-58,settingsWindowWidth=settingW,settingsWindowHeight=settingH},char={preferredRole="DAMAGER"}}
if scenario=="solo-join" or scenario=="late-group-native-ready" then home=false end
if scenario=="manual-combat-preference" then AT.char.preferredRole="TANK" end
if scenario=="native-combat-deferred" then combat=true end
if scenario=="native-refusal" then refuse=true end
if scenario=="unknown-identity" then identity=true end
assert(loadfile(gatherPath))("NQT",AT)
assert(loadfile(searchPath))("NQT",AT)
assert(loadfile(optionsPath))("NQT",AT)
AT.GetGathererFeedStatus=function()return "Feed on - existing plates only",true end
AT.InitOptions()
local function choose(key)
 local roleCard
 for _,f in ipairs(objects)do if f.events and f.events.ROLE_CHANGED_INFORM then roleCard=f;break end end
 assert(roleCard,"actual role card events absent")
 for _,f in ipairs(objects)do if f.kind=="Button" and parent(f)==roleCard and rawget(f,"value")==key then
   f:Fire("OnClick","LeftButton");return
 end end
 error("actual role settings button missing: "..key)
end
local function expect(key,msg)
 assert(AT.char.preferredRole==key,"saved role mismatch: "..tostring(AT.char.preferredRole))
 assert(assigned==key,msg or ("group assigned "..tostring(assigned)..", expected "..key))
end
local function boot(initial,reload)event("PLAYER_ENTERING_WORLD",initial,reload)end
if scenario=="login" or scenario=="reload" then
 boot(scenario=="login",scenario=="reload");advance(1);expect("DAMAGER")
 advance(4.5);DBM:RoleCheck();advance(1.5);expect("DAMAGER")
elseif scenario=="solo-join" then
 boot(true,false);advance(8);assert(requests==0 and saved.dps and AT.char.preferredRole=="DAMAGER")
 home=true;external("TANK");event("GROUP_JOINED",1,"Party-1");event("GROUP_ROSTER_UPDATE");advance(1);expect("DAMAGER")
elseif scenario=="native-combat-deferred" then
 boot(false,true);advance(8);assert(assigned=="TANK" and requests==0 and blocked==0)
 combat=false;event("PLAYER_REGEN_ENABLED");advance(1);expect("DAMAGER")
elseif scenario=="native-refusal" then
 boot(false,true);advance(8);assert(assigned=="TANK" and requests==1 and AT.char.preferredRole=="DAMAGER")
 DBM:RoleCheck();advance(10);assert(requests==1 and blocked==0,"native refusal must remain final")
elseif scenario=="manual-combat-preference" then
 boot(true,false);advance(8);expect("TANK")
 combat=true;choose("DPS");assert(AT.char.preferredRole=="DAMAGER" and assigned=="TANK" and blocked==0)
 combat=false;event("PLAYER_REGEN_ENABLED");advance(1);expect("DAMAGER","saved explicit combat preference not applied on combat end")
elseif scenario=="active-group-replaced" then
 boot(true,false);advance(8);expect("DAMAGER")
 -- The native active group changes while the home group still exists.
 instance=true;external("TANK");event("GROUP_JOINED",2,"Party-Instance-2");event("GROUP_ROSTER_UPDATE")
 advance(1);expect("DAMAGER","native new party while grouped never started role lifecycle")
elseif scenario=="late-group-native-ready" then
 boot(true,false);advance(8)
 event("GROUP_JOINED",1,"Party-3");advance(.1)
 home=true;event("GROUP_ROSTER_UPDATE");advance(1);expect("DAMAGER")
elseif scenario=="dbm-repeat-override" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER")
 advance(2);DBM:RoleCheck();advance(8.5);expect("DAMAGER","second ordinary delayed DBM writer escaped cooldown and remained Tank")
elseif scenario=="manual-stock-role" then
 boot(true,false);advance(8);expect("DAMAGER")
 UnitPopupSetRoleHealerButton:OnClick({unit="player"});expect("HEALER")
 DBM:RoleCheck();advance(1);expect("HEALER")
elseif scenario=="manual-poll-role" then
 boot(true,false);advance(8);expect("DAMAGER")
 poll();RolePollPopupRoleButtonHealer.checkButton:Fire("OnClick","LeftButton")
 RolePollPopupAcceptButton:Fire("OnClick","LeftButton");expect("HEALER")
elseif scenario=="default-poll-not-manual" then
 boot(true,false);advance(8);expect("DAMAGER")
 external("TANK");poll();RolePollPopupAcceptButton:Fire("OnClick","LeftButton")
 assert(AT.char.preferredRole=="DAMAGER","default native poll overwrote preference")
elseif scenario=="unknown-identity" then
 boot(true,false);advance(8);assert(requests==0 and finderRequests==0 and blocked==0 and AT.char.preferredRole=="DAMAGER")
elseif scenario=="fresh-duplicate-join-receipt" then
 boot(true,false);advance(8);expect("DAMAGER")
 event("GROUP_JOINED",1,"Party-Home-1");advance(8);expect("DAMAGER")
 local n=#timers;local req=requests
 for i=1,50 do event("GROUP_JOINED",1,"Party-Home-1");event("GROUP_ROSTER_UPDATE")end
 assert(#timers==n,"duplicate native party receipt rearmed timers")
 advance(8);expect("DAMAGER");assert(requests==req)
elseif scenario=="fresh-instance-leave-home-remains" then
 boot(true,false);advance(8);expect("DAMAGER")
 event("GROUP_JOINED",1,"Party-Home-1");instance=true;event("GROUP_JOINED",2,"Party-Instance-2");advance(8);expect("DAMAGER")
 instance=false;external("TANK");event("GROUP_LEFT",2,"Party-Instance-2");event("GROUP_ROSTER_UPDATE");advance(1);expect("DAMAGER")
elseif scenario=="fresh-stale-and-opaque-native-group-receipts" then
 boot(true,false);advance(8);expect("DAMAGER")
 event("GROUP_JOINED",1,"Party-New-1");advance(8);expect("DAMAGER");local n=requests
 external("TANK");event("GROUP_LEFT",1,"Party-Former-1");event("GROUP_JOINED",1,secret);event("GROUP_JOINED",999,"Party-Unknown");advance(8)
 assert(assigned=="TANK" and requests==n and AT.char.preferredRole=="DAMAGER","stale/opaque party receipt authorized write")
 event("GROUP_JOINED",1,"Party-Actual-2");advance(1);expect("DAMAGER")
elseif scenario=="fresh-dbm-queue-manual-new-preference" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 choose("Healer");expect("HEALER");local n=requests
 advance(10);expect("HEALER");assert(requests==n,"stale DBM callback overwrote explicit manual choice")
elseif scenario=="fresh-dbm-disabled-before-queued-wake" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 DBM.Options.AutoSetRole=false;local n=requests;advance(10)
 assert(requests==n and AT.char.preferredRole=="DAMAGER","obsolete DBM writer authorized reapply")
 choose("DPS");expect("DAMAGER")
elseif scenario=="fresh-dbm-queued-combat-deferral" then
 boot(false,true);advance(8);expect("DAMAGER")
 DBM:RoleCheck();advance(.5);expect("DAMAGER");advance(2);DBM:RoleCheck();assert(assigned=="TANK")
 combat=true;local n=requests;advance(10);assert(requests==n and blocked==0 and assigned=="TANK")
 combat=false;event("PLAYER_REGEN_ENABLED");advance(1);expect("DAMAGER")
elseif scenario=="fresh-dbm-overrides-coalesced-burst" then
 boot(false,true);advance(8);expect("DAMAGER");local n=requests
 DBM:RoleCheck();advance(.5);expect("DAMAGER")
 for i=1,30 do advance(.1);DBM:RoleCheck();assert(#timers<=1,"DBM cooldown queued repeated wakes")end
 advance(6);expect("DAMAGER");assert(requests-n==2,"DBM burst not bounded to immediate and one coalesced late recheck")
 local q=requests;advance(20);assert(requests==q,"unsolicited repeated DBM reapply")
elseif scenario=="fresh-dbm-native-refusal-final" then
 boot(false,true);advance(8);expect("DAMAGER")
 refuse=true;DBM:RoleCheck();advance(.5);local n=requests
 assert(assigned=="TANK" and AT.char.preferredRole=="DAMAGER")
 for i=1,10 do advance(1);DBM:RoleCheck()end
 advance(10);assert(requests==n and blocked==0,"native refused lifecycle retried")
elseif scenario=="fresh-latest-combat-preference" then
 boot(true,false);advance(8);expect("DAMAGER");local n=requests
 combat=true;choose("Tank");choose("Healer");assert(AT.char.preferredRole=="HEALER" and requests==n)
 combat=false;event("PLAYER_REGEN_ENABLED");advance(1);expect("HEALER")
 assert(requests==n+1,"multiple combat preferences triggered obsolete native writes")
elseif scenario=="fresh-native-join-group-state-unavailable" then
 boot(true,false);advance(8);expect("DAMAGER");local n=requests
 groupOpaque=true;external("TANK");event("GROUP_JOINED",2,"Party-Instance-2");advance(1)
 assert(requests==n and blocked==0)
 groupOpaque=false;instance=true;event("GROUP_ROSTER_UPDATE");advance(1);expect("DAMAGER")
else error("unknown scenario "..scenario) end
assert(blocked==0,"attempted native restricted role write")
print("PASS ROLE",scenario,assigned,AT.char.preferredRole,requests,finderRequests,dbmCalls)
