local base,scenario=...
local secret={}
function issecretvalue(v)return v==secret end
local now,combat,cursor,learned,playerClass=100,false,nil,true,"DRUID"
local group,raid=true,false
local party={{guid="Player-1-BBBB",name="Mira",realm="Other Realm",connected=true},{guid="Player-1-CCCC",name="Kara",realm="Home",connected=true}}
local own={guid="Player-1-AAAA",name="Rankor",realm="",connected=true}
local slots,actions,frames,notices={}, {},{},{}
local create,edit,pickup,casts,opened=0,0,0,{},0
local function normalize(r)return r.name.."-"..(r.realm=="" and "Home" or r.realm:gsub("%s",""))end
local function row(u)
 if u=="player" then return own end
 if u:match("^party%d+$") then return party[tonumber(u:sub(6))] end
 if u:match("^raid%d+$") then return tonumber(u:sub(5))==1 and own or party[tonumber(u:sub(5))-1] end
 for _,r in ipairs(party)do if group and normalize(r)==u and r.connected then return r end end
end
function UnitClass()return "Druid",playerClass end
function GetBuildInfo()return "1.60.1","71619",nil,16001 end
function InCombatLockdown()return combat end
function GetCursorInfo()return cursor end
function GetTime()return now end
function IsInRaid()return raid end
function IsInGroup()return group end
function GetNumGroupMembers()return #party+1 end
function GetNumSubgroupMembers()return #party end
function UnitGUID(u)local r=row(u);return r and r.guid end
function UnitFullName(u)local r=row(u);return r and r.name,r and r.realm end
function GetNormalizedRealmName()return "Home" end
function UnitIsConnected(u)local r=row(u);return r and r.connected or false end
C_SpellBook={IsSpellKnown=function(id)return id==29166 and learned end}
C_Spell={GetSpellName=function(id)return id==29166 and "Innervate" end}
Constants={MacroConsts={MAX_ACCOUNT_MACROS=5,MAX_CHARACTER_MACROS=4}}
function GetMacroInfo(i)local a=slots[i];if a then return a.label,a.icon,a.body end end
function CreateMacro(label,icon,body,char)
 assert(not combat and char and #label<=16 and #body<=255);create=create+1
 for i=6,9 do if not slots[i] then slots[i]={label=label,icon=icon,body=body};return i end end
end
function EditMacro(i,label,icon,body)
 assert(not combat and slots[i] and slots[i].label==label);edit=edit+1
 slots[i].body=body;return i
end
function PickupMacro(i)assert(not combat and not cursor and slots[i]);pickup=pickup+1;cursor="macro";actions[1]=i end
function GetActionInfo(i)if actions[i] then return "macro",29166,"spell" end end
C_ActionBar={GetActionText=function(i)return slots[actions[i]] and slots[actions[i]].label end}
function CreateFrame()
 local f={events={}}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:SetScript(k,fn)self[k]=fn end
 frames[#frames+1]=f;return f
end
local function dispatch(e,...)
 for _,f in ipairs(frames)do if f.events[e] and f.OnEvent then f.OnEvent(f,e,...)end end
end
local button={action=1}
GameTooltip={lines={}}
function GameTooltip:GetOwner()return self.owner end
function GameTooltip:AddLine(t)self.lines[#self.lines+1]=t end
function GameTooltip:Show()end
ActionBarActionButtonMixin={}
function ActionBarActionButtonMixin.OnClick(self,mouse,down)
 if down then return end
 -- Only mock the stock native macro condition, never addon cast.
 if mouse=="LeftButton" and actions[self.action] then
  local t=slots[actions[self.action]].body:match("/cast %[%s*btn:1,@([^,]+),help,nodead%] Innervate")
  if t and row(t) then casts[#casts+1]=row(t).guid end
 end
end
function ActionBarActionButtonMixin.SetTooltip(self)GameTooltip.owner=self;GameTooltip.lines={"Native tooltip"}end
button.SetTooltip=ActionBarActionButtonMixin.SetTooltip -- stock CreateFromMixins copied before addon login
ActionBarButtonEventsFrame={frames={button}}
function ActionBarButtonEventsFrame:ForEachFrame(fn) for _,f in ipairs(self.frames)do fn(f)end end
function ActionBarButtonEventsFrame:RegisterFrame(f)self.frames[#self.frames+1]=f end
function KeybindFrames_InQuickKeybindMode()return false end
function hooksecurefunc(obj,key,hook)
 local original=obj[key];obj[key]=function(...)original(...);hook(...)end
end
local menu
MenuUtil={CreateContextMenu=function(owner,build)
 opened=opened+1
 menu={items={}}
 function menu:CreateTitle()end
 function menu:CreateButton(label,fn)
  local entry={fn=fn,enabled=true}
  function entry:SetEnabled(v)self.enabled=v end
  menu.items[label]=entry;return entry
 end
 build(owner,menu)
end}
local AT={db={enabled=true},char={},Say=function(s)notices[#notices+1]=s end}
local module=loadfile(base.."/NQT/SmartInnervate.lua")
if scenario=="baseline" then assert(not module);return "RED frozen baseline has no Innervate macro settings runtime" end
assert(module)
if scenario=="bootstrap" then
    AutoTrackDB={enabled=true};AutoTrackCharDB={};SlashCmdList={}
    DEFAULT_CHAT_FRAME={AddMessage=function()end}
    assert(loadfile(base.."/NQT/Core.lua"))("NQT",AT)
    module("NQT",AT)
    dispatch("ADDON_LOADED","NQT");dispatch("PLAYER_LOGIN")
else module("NQT",AT);AT.InitSmartInnervate() end
local function place()
 local ok,why=AT.PickupSmartInnervateMacro();assert(ok,why);cursor=nil
end
local function right()
 ActionBarActionButtonMixin.OnClick(button,"RightButton",true)
 ActionBarActionButtonMixin.OnClick(button,"RightButton",false)
end
local function left()
 ActionBarActionButtonMixin.OnClick(button,"LeftButton",false)
end
local function choose(name)
 local e=assert(menu.items[name],name);assert(e.enabled,"disabled choice");e.fn()
end
local function selectMira()
 place();right();assert(opened==1);choose("Mira-OtherRealm");assert(AT.char.smartInnervateTarget.guid==party[1].guid)
end
local function tooltip()
 button:SetTooltip()
 return table.concat(GameTooltip.lines," | ")
end
if scenario=="primary" or scenario=="bootstrap" then
 place();assert(create==1 and pickup==1 and #casts==0);left();assert(#casts==0)
 right();assert(opened==1 and #casts==0);choose("Mira-OtherRealm")
 assert(edit==1 and #casts==0);left();assert(#casts==1 and casts[1]==party[1].guid)
 assert(tooltip():find("Mira%-OtherRealm") and #GameTooltip.lines==3);tooltip();assert(#GameTooltip.lines==3)
elseif scenario=="keyboard" then selectMira();combat=true;left();assert(#casts==1 and casts[1]=="Player-1-BBBB");right();assert(opened==1 and edit==1)
elseif scenario=="raid-reorder" then raid=true;selectMira();party[1],party[2]=party[2],party[1];dispatch("GROUP_ROSTER_UPDATE");left();assert(casts[1]=="Player-1-BBBB" and edit==1)
elseif scenario=="departed" then selectMira();table.remove(party,1);dispatch("GROUP_ROSTER_UPDATE");left();assert(#casts==0 and edit==2 and tooltip():find("inactive",1,true))
elseif scenario=="departed-combat" then selectMira();combat=true;table.remove(party,1);dispatch("GROUP_ROSTER_UPDATE");left();assert(#casts==0 and edit==1 and tooltip():find("unavailable",1,true));combat=false;dispatch("PLAYER_REGEN_ENABLED");assert(edit==2)
elseif scenario=="stale-selection" then place();right();table.remove(party,1);choose("Mira-OtherRealm");assert(edit==0 and #casts==0)
elseif scenario=="combat-selection" then place();right();combat=true;choose("Mira-OtherRealm");assert(edit==0)
elseif scenario=="clear" then selectMira();right();choose("Clear target");left();assert(#casts==0 and AT.char.smartInnervateTarget==nil)
elseif scenario=="same-name" then slots[1]={label="Smart Innervate",body="/say unrelated"};place();assert(slots[1].body=="/say unrelated" and slots[6].label=="NQT Innervate")
elseif scenario=="both-names" then slots[1]={label="Smart Innervate",body="/say unrelated"};slots[2]={label="NQT Innervate",body="/say unrelated"};assert(not AT.PickupSmartInnervateMacro());assert(create==0)
elseif scenario=="full-bank" then for i=6,9 do slots[i]={label="Other"..i,body="/say unrelated"} end;assert(not AT.PickupSmartInnervateMacro() and pickup==0)
elseif scenario=="manual-edit" then selectMira();slots[6].body=slots[6].body.."\n/say changed";dispatch("UPDATE_MACROS");right();assert(opened==1);assert(not AT.PickupSmartInnervateMacro());assert(edit==1)
elseif scenario=="manual-retarget" then selectMira();slots[6].body=slots[6].body:gsub("Mira%-OtherRealm","Kara-Home");dispatch("UPDATE_MACROS");assert(not AT.PickupSmartInnervateMacro());assert(edit==1)
elseif scenario=="unrelated-action" then slots[6]={label="Other",body="/say unrelated"};actions[1]=6;right();assert(opened==0 and #casts==0)
elseif scenario=="ambiguous-roster" then place();party[2].name=party[1].name;party[2].realm=party[1].realm;right();assert(not menu.items["Mira-OtherRealm"] and edit==0)
elseif scenario=="secret-roster" then place();party[1].guid=secret;right();assert(not menu.items["Mira-OtherRealm"] and edit==0)
elseif scenario=="unresolved-name" then place();local normal=UnitGUID;UnitGUID=function(u)if u=="Mira-OtherRealm"then return nil end;return normal(u)end;right();assert(not menu.items["Mira-OtherRealm"].enabled)
elseif scenario=="not-learned" then learned=false;assert(not AT.PickupSmartInnervateMacro());assert(create==0)
elseif scenario=="wrong-class" then playerClass="MAGE";assert(not AT.PickupSmartInnervateMacro());assert(create==0)
elseif scenario=="cursor" then cursor="item";assert(not AT.PickupSmartInnervateMacro() and create==0)
elseif scenario=="secret-cursor" then cursor=secret;assert(not AT.PickupSmartInnervateMacro() and create==0)
elseif scenario=="right-release-only" then place();ActionBarActionButtonMixin.OnClick(button,"RightButton",true);assert(opened==0 and #casts==0);ActionBarActionButtonMixin.OnClick(button,"RightButton",false);assert(opened==1 and #casts==0)
elseif scenario=="menu-macro-replaced" then place();right();slots[6].body="/say unrelated";choose("Mira-OtherRealm");assert(edit==0)
elseif scenario=="menu-character-replaced" then place();right();AT.char={};choose("Mira-OtherRealm");assert(edit==0)
elseif scenario=="macro-reentrant-combat" then place();right();local editor=EditMacro;EditMacro=function(...)local r=editor(...);combat=true;return r end;choose("Mira-OtherRealm");assert(edit==1 and AT.char.smartInnervateTarget.guid=="Player-1-BBBB");left();assert(#casts==1)
elseif scenario=="stale-preference" then selectMira();table.remove(party,1);dispatch("GROUP_ROSTER_UPDATE");assert(AT.char.smartInnervateTarget.guid=="Player-1-BBBB");place();assert(AT.char.smartInnervateTarget.guid=="Player-1-BBBB" and tooltip():find("inactive",1,true))
elseif scenario=="duplicate-macro-label" then place();slots[1]={label=slots[6].label,body="/say unrelated"};dispatch("UPDATE_MACROS");right();assert(opened==0 and not AT.PickupSmartInnervateMacro())
elseif scenario=="secret-realm" then place();party[1].realm=secret;right();assert(not menu.items["Mira-OtherRealm"])
elseif scenario=="precreated-tooltip" then selectMira();assert(tooltip():find("Mira%-OtherRealm"),tooltip())
elseif scenario=="quick-keybind" then place();function KeybindFrames_InQuickKeybindMode()return true end;right();assert(opened==0)
elseif scenario=="quick-keybind-opaque" then place();function KeybindFrames_InQuickKeybindMode()return secret end;right();assert(opened==0)
elseif scenario=="occupied-right-click" then place();cursor="item";right();assert(opened==0)
elseif scenario=="new-stock-button-tooltip" then selectMira();local new={action=1,SetTooltip=ActionBarActionButtonMixin.SetTooltip};ActionBarButtonEventsFrame:RegisterFrame(new);new:SetTooltip();assert(table.concat(GameTooltip.lines,"|"):find("Mira%-OtherRealm"))
elseif scenario=="renamed-owned" then selectMira();slots[6].label="My Innervate";dispatch("UPDATE_MACROS");place();right();assert(opened==2 and tooltip():find("Mira%-OtherRealm"))
elseif scenario=="disconnect" then selectMira();party[1].connected=false;dispatch("UNIT_CONNECTION","party1",false);assert(edit==2 and tooltip():find("inactive",1,true))
elseif scenario=="disconnect-combat" then selectMira();combat=true;party[1].connected=false;dispatch("UNIT_CONNECTION","party1",false);assert(edit==1);combat=false;dispatch("PLAYER_REGEN_ENABLED");assert(edit==2)
elseif scenario=="unrelated-disconnect" then selectMira();party[2].connected=false;dispatch("UNIT_CONNECTION","party2",false);assert(edit==1)
elseif scenario=="settings" then place();assert(AT.OpenSmartInnervateMenu(button));choose("Mira-OtherRealm");assert(edit==1)
else error("unknown case "..scenario) end
return "PASS "..scenario
