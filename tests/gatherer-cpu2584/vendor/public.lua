local source,scenario=...
local now,combat,inside=1,true,true
local secret={}
function issecretvalue(v)return rawequal(v,secret)end
local c={build=0,lock=0,time=0,plate=0,guid=0,timers=0,zero=0,settle=0,other=0,writes=0,hide=0,repaint=0,frames=0,hook=0}
function GetTime()c.time=c.time+1;return now end
function GetBuildInfo()c.build=c.build+1;return "1.60.1","71619"end
function InCombatLockdown()c.lock=c.lock+1;return combat end
function IsInInstance()return inside,"party"end
InputUtil={IsGamepadUIEnabled=function()return false end}
function issecurevariable()return true end
local timers,frames,units,plates={},{},{},{}
local function blank()end
local function obj(parent,kind)
 local f={parent=parent,kind=kind,shown=true,alpha=1,events={},scripts={},points={}}
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible())end
 function f:IsForbidden()return false end
 function f:IsProtected()return false end
 function f:CanBeAccessedInContext()return true end
 function f:GetObjectType()return self.kind end
 function f:GetParent()return self.parent end
 function f:Show()self.shown=true end
 function f:Hide()if self.nativeCursor then assert(combat==false,"native cursor hide while locked");c.hide=c.hide+1 end;self.shown=false end
 function f:SetAlpha(v)self.alpha=v end
 function f:GetAlpha()return self.alpha end
 function f:GetEffectiveAlpha()return self.alpha end
 function f:SetTexture(v)self.texture=v;return true end
 function f:GetTexture()return self.texture end
 function f:GetAtlas()return nil end
 function f:SetPoint(...)self.points={...}end
 function f:GetPoint()return unpack(self.points)end
 function f:ClearAllPoints()self.points={}end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:GetWidth()return self.w or 20 end
 function f:GetHeight()return self.h or 20 end
 function f:CreateTexture(_,layer)local t=obj(self,"Texture");self.art=self.art or {};self.art[#self.art+1]=t;return t end
 function f:CreateFontString()return obj(self,"FontString")end
 function f:RegisterEvent(e)self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:IsEventRegistered(e)return self.events[e]==true end
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:GetScript(k)return self.scripts[k]end
 function f:EnableMouse()end
 function f:SetFrameLevel()end
 function f:GetFrameLevel()return 4 end
 function f:SetFrameStrata()end
 function f:SetTexCoord()end
 function f:SetVertexColor()end
 function f:SetColorTexture()end
 function f:SetText(v)self.text=v end
 function f:GetText()return self.text end
 function f:SetFont()end
 function f:SetTextColor()end
 function f:HookScript()end
 return f
end
UIParent=obj(nil,"Frame")
function CreateFrame(_,_,parent)c.frames=c.frames+1;local f=obj(parent,"Frame");frames[#frames+1]=f;return f end
C_Timer={After=function(dt,fn)
 c.timers=c.timers+1;if dt==0 then c.zero=c.zero+1 elseif dt==.12 then c.settle=c.settle+1 else c.other=c.other+1 end
 timers[#timers+1]={at=now+dt,fn=fn}
end}
local function tick(dt)
 local finish=now+dt
 while true do table.sort(timers,function(a,b)return a.at<b.at end);if not timers[1] or timers[1].at>finish then break end
 local r=table.remove(timers,1);now=math.max(now,r.at);r.fn() end
 now=finish
end
local cv={SoftTargetIconFriend="0",nameplateShowFriendlyNpcs="0",nameplateShowFriends="0"}
C_CVar={GetCVar=function(k)return cv[k]end,SetCVar=function(k,v)assert(combat==false);c.writes=c.writes+1;cv[k]=v;return true end}
NamePlateBaseMixin={GetUnit=function(p)return p.unitToken end}
NamePlateDriverMixin={UpdateSoftTargetIcon=function(_,p)c.repaint=c.repaint+1;p.UnitFrame.SoftTargetFrame.Icon:Show()end,
 UpdateSoftTargetIconInternal=function()end}
NamePlateDriverFrame={UpdateSoftTargetIcon=NamePlateDriverMixin.UpdateSoftTargetIcon,UpdateSoftTargetIconInternal=NamePlateDriverMixin.UpdateSoftTargetIconInternal}
function hooksecurefunc(driver,key,fn)c.hook=c.hook+1;local original=driver[key];driver[key]=function(...)original(...);fn(...)end end
local alias=nil
local function token(u)if u=="softfriend" or u=="softinteract" then return alias end;return u end
local function info(u)return units[token(u)]end
function UnitExists(u)return info(u)~=nil end
function UnitIsPlayer(u)local a=info(u);return a and a.player==true or false end
function UnitCanAttack(_,u)local a=info(u);return a and a.hostile==true or false end
function UnitIsFriend(_,u)local a=info(u);return a and not a.hostile or false end
function UnitPlayerControlled(u)return UnitIsPlayer(u)end
function UnitIsDead()return false end
function UnitIsDeadOrGhost()return false end
function UnitReaction(u)local a=info(u);return a and (a.hostile and 3 or 5)end
function UnitGUID(u)c.guid=c.guid+1;local a=info(u);return a and a.guid end
function UnitName(u)local a=info(u);return a and a.name end
function UnitIsUnit(a,b)return token(a)~=nil and token(a)==token(b)end
function UnitIsGameObject()return false end
C_NamePlate={GetNamePlateForUnit=function(u)c.plate=c.plate+1;return plates[token(u)]end,GetNamePlates=function()return {}end}
C_TooltipInfo={GetUnit=function(u)local a=info(u);if a and a.title then return {lines={{leftText=a.name},{leftText=a.title}}} end end}
local function make(u,hostile,player,withCursor)
 units[u]={hostile=hostile,player=player,name="Ordinary NPC",guid=(player and "Player-1-" or "Creature-0-1-2-3-88-")..u:match("%d+$")}
 local p=obj(nil,"Frame");p.unitToken=u;p.driverFrame=NamePlateDriverFrame;p.unitFrameTemplate="NamePlateUnitFrameTemplate";p.GetUnit=NamePlateBaseMixin.GetUnit
 plates[u]=p
 local stock=obj(p,"Frame");stock.unit=u;p.UnitFrame=stock
 if withCursor then
  local target=obj(stock,"Frame");stock.SoftTargetFrame=target
  local icon=obj(target,"Texture");icon.texture="Interface/Cursor/Quest.blp";icon.nativeCursor=true;target.Icon=icon
  local main=obj(p,"Texture");main.texture="Interface/GossipFrame/AvailableQuestIcon.blp";p.QuestIcon=main
  return p,icon,main
 end
 return p
end
local AT={db={enabled=true,vendorIcons=true,vendorIconsExpandNPCs=false},char={}}
assert(loadfile(source))("NQT",AT);AT.InitVendorIcons()
local f=assert(frames[1])
local function fire(ev,...)assert(f.events[ev],ev);f.scripts.OnEvent(f,ev,...)end
local function zero()for k in pairs(c)do c[k]=0 end end
local function cursor()
 local p,icon,main=make("nameplate1",false,false,true);alias="nameplate1";return p,icon,main
end
if scenario=="mixed-combat-nameplates" then
 tick(2);zero()
 for i=1,300 do local u="nameplate"..(i%12+1);make(u,i%2==0,i%2==1,false)
  fire("NAME_PLATE_UNIT_ADDED",u);tick(.025);fire("NAME_PLATE_UNIT_REMOVED",u);units[u]=nil;plates[u]=nil;tick(.025)
 end
 tick(2);assert(c.hide==0 and c.writes==0)
elseif scenario=="quest-events-in-combat" then
 tick(2);zero()
 for i=1,60 do fire("QUEST_LOG_UPDATE");fire("BAG_UPDATE_DELAYED");tick(.025)end
 tick(1);assert(c.hide==0 and c.writes==0)
elseif scenario=="actual-cursor-regen" then
 local p,icon,main=cursor();fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);assert(icon.shown and main.shown)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown and main.shown and c.hide==1,"regen missed exact duplicate cursor")
elseif scenario=="pending-before-combat" then
 local p,icon,main=cursor();combat=false;fire("PLAYER_SOFT_INTERACT_CHANGED");combat=true;fire("PLAYER_REGEN_DISABLED");tick(.2);assert(icon.shown and c.hide==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown and main.shown)
elseif scenario=="unknown-lockdown" then
 local p,icon,main=cursor();combat=secret;fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);assert(icon.shown and c.hide==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown and main.shown)
elseif scenario=="native-cursor-primary-removed" then
 local p,icon,main=cursor();combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown)
 combat=true;fire("PLAYER_REGEN_DISABLED");main:Hide();fire("QUEST_LOG_UPDATE");tick(.2);assert(not icon.shown and c.repaint==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(icon.shown and c.repaint>=1,"regen did not restore exact previous cursor")
elseif scenario=="hostile-cursor-not-hidden" then
 local p,icon,main=cursor();units.nameplate1.hostile=true
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(icon.shown and main.shown and c.hide==0)
elseif scenario=="actual-native-hook-after-combat" then
 local p,icon,main=cursor();combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown)
 icon:Show();NamePlateDriverFrame:UpdateSoftTargetIconInternal(p,24,false,true,false);tick(.2);assert(not icon.shown and c.hide==2)
elseif scenario=="disabled-master" then
 AT.db.enabled=false;AT.RefreshVendorIcons();local p,icon=cursor()
 combat=false;assert(not f.events.PLAYER_ENTERING_WORLD);f.scripts.OnEvent(f,"PLAYER_ENTERING_WORLD");tick(.2);assert(icon.shown and c.hide==0)
elseif scenario=="friendly-vendor-during-combat" then
 local p=make("nameplate1",false,false,false);units.nameplate1.title="General Goods";fire("NAME_PLATE_UNIT_ADDED","nameplate1")
 tick(.2)
 local function vendor()
  for _,v in ipairs(frames)do for _,a in ipairs(v.art or {})do
   if a.texture and a.texture:find("INV_Crate_01",1,true) and a:IsVisible() then return true end
  end end
 end
 assert(vendor(),"friendly vendor art not visible during combat")
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(vendor(),"vendor art lost on regen")
 fire("NAME_PLATE_UNIT_REMOVED","nameplate1");assert(not vendor(),"vendor art still shown after removal")
elseif scenario=="gamepad-then-mouse-after-combat" then
 local p,icon,main=cursor();InputUtil.IsGamepadUIEnabled=function()return true end
 fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2)
 assert(icon.shown and c.hide==0)
 InputUtil.IsGamepadUIEnabled=function()return false end;fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);assert(not icon.shown and main.shown)
elseif scenario=="cursor-changed-in-combat" then
 local p,icon,main=cursor();combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown)
 combat=true;fire("PLAYER_REGEN_DISABLED");alias=nil
 local replacement=make("nameplate2",false,false,true);alias="nameplate2";local nextIcon=replacement.UnitFrame.SoftTargetFrame.Icon
 fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);assert(nextIcon.shown)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not nextIcon.shown and c.hide==2)
elseif scenario=="cold-world-combat-then-enter" then
 local p,icon,main=cursor();fire("PLAYER_ENTERING_WORLD");tick(.3);assert(icon.shown and c.hide==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.3);assert(not icon.shown and main.shown)
elseif scenario=="current-ordinary-nil-lockdown" then
 local p,icon,main=cursor();combat=nil;fire("PLAYER_SOFT_INTERACT_CHANGED");tick(.2);assert(icon.shown and c.hide==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown and main.shown)
elseif scenario=="native-turnin-art" then
 local p,icon,main=cursor();icon.texture="Interface/Cursor/QuestTurnIn.blp";main.texture="Interface/GossipFrame/ActiveQuestIcon.blp"
 fire("QUEST_TURNED_IN",100);tick(.3);assert(icon.shown and c.hide==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(not icon.shown and main.shown)
else error("unknown")end
print("PASS",scenario,c.build,c.lock,c.time,c.plate,c.guid,c.timers,c.zero,c.settle,c.other,c.writes,c.hide,c.repaint,c.frames,c.hook)
