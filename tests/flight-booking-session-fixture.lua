local ROOT,mode,route=...
local now=1000; local taxi=false; local board=false; local mute=false; local opened=true; local saved={}; local timers={}; local frames={}; local hooks={}; local visibleChart=1414;local secret={}; local selectSlot=2
local A={char={}, db={enabled=true,flightTimerEnabled=true}}
local Obj={}
Obj.__index=function(t,k) if Obj[k] then return Obj[k] end; if k:match("^Set[A-Z]") or k:match("^Enable[A-Z]") or k:match("^Register[A-Z]") or k=="ClearAllPoints" or k=="StartMoving" or k=="StopMovingOrSizing" then return function() end end end
function Obj:SetScript(k,v) self.scripts[k]=v end
function Obj:GetScript(k) return self.scripts[k] end
function Obj:RegisterEvent(k) self.events[k]=true end
function Obj:UnregisterEvent(k) self.events[k]=nil end
function Obj:IsEventRegistered(k) return self.events[k]==true end
function Obj:SetText(v) self.text=v end
function Obj:GetText() return self.text end
function Obj:Show() self.shown=true end
function Obj:Hide() self.shown=false end
function Obj:IsShown() return self.shown end
function Obj:GetSize() return self.w,self.h end
function Obj:SetSize(w,h) self.w,self.h=w,h end
function Obj:SetWidth(w) self.w=w end
function Obj:SetHeight(h) self.h=h end
function Obj:GetWidth() return self.w end
function Obj:GetHeight() return self.h end
function Obj:GetValue() return self.value end
function Obj:SetValue(v) self.value=v end
function Obj:GetStringHeight() return 17 end
function Obj:GetFont() return 'font',14 end
local function create()
 local o=setmetatable({scripts={},events={},shown=false},Obj); frames[#frames+1]=o; return o
end
function Obj:CreateTexture() return create() end
function Obj:CreateFontString() return create() end
CreateFrame=create; UIParent=create(); UIParent:SetSize(1920,1080)
TaxiFrame=create(); FlightMapFrame=nil
if mode=="nativeLegacyNoGlobal" then
 TaxiFrame:Show()
 TaxiRouteMap=create();function TaxiRouteMap:GetParent() return TaxiFrame end
 for slot=1,3 do
  local b=create();_G["TaxiButton"..slot]=b;b:Show()
  function b:GetParent()return TaxiRouteMap end
  function b:GetID()return slot end
  function b:IsVisible()return self:IsShown() end
  function b:HookScript(e,fn) local old=self.scripts[e];self.scripts[e]=function(...)if old then old(...) end;fn(...) end end
 end
end
function GetLocale() return 'enUS' end
function GetBuildInfo() return '1.60.1','71619','',16001 end
function GetTime() return now end; GetTimePreciseSec=GetTime
function UnitOnTaxi() return taxi end
function UnitFactionGroup() return route and route.side or 'Horde' end
function UnitGUID() return 'Player-1-ABCDEF' end
function UnitIsDeadOrGhost() return false end
function InCombatLockdown() return false end
function issecretvalue(v) return rawequal(v,secret) end
Constants={LegacyConsts={LEGACY_TREE_ADVENTURE_ID=1}}
C_Traits={GetConfigIDByTreeID=function()return 1 end,GetNodeInfo=function()return {activeRank=0}end}
AutoTrackDB={}
Enum={UIMapSystem={Taxi=1},FlightPathState={Current=0,Reachable=1,Unreachable=2}}
C_Timer={After=function(delay,fn) timers[#timers+1]={at=now+delay,fn=fn} end}
local ids={23,22,25}; local names={'Orgrimmar, Durotar','Thunder Bluff, Mulgore','Crossroads, The Barrens'}; if route then ids={route.from,route.to,999900}; names={route.fromName,route.toName,'Other Station'} end; if mode=="tbd" or mode=="tbdEarly" then ids[1]=13; ids[2]=3203; names[1]="Tarren Mill, Hillsbrad"; names[2]="Rog'mar, Riverglades" end
function GetTaxiMapID() if (mode=="nativeLabelsOnly" or mode=="nativeLegacyNoGlobal") then return nil end; if board and not mute then return visibleChart end; if mode=='long' or mode=='status' or mode=='partial' or mode=='contradict' or mode=='wrongscope' or mode=='opaque' or mode=='alias' or mode=='tbd' or mode=='tbdEarly' or mode=='classic' or mode=='classicalias' or mode=='classicambiguous' or mode=='multihop' or mode=='hopconflict' then return visibleChart end end
function NumTaxiNodes() return board and not mute and 3 or 0 end
function TaxiNodeName(slot) if board and not mute then return (mode=="alias" or mode=="classicalias") and names[slot]:match("^[^,]+") or names[slot] end return nil end
function TaxiNodeGetType(slot) if board and not mute then return slot==1 and 'CURRENT' or 'REACHABLE' end return 'NONE' end
function GetNumRoutes(slot) if mode=="hopconflict" and mute and slot==2 then return 1 end; if board and not mute and slot>1 and mode~='partial' and mode~='tbd' and mode~='tbdEarly' then return (mode=="multihop" or mode=="hopconflict") and slot==2 and 2 or 1 end return 0 end
function TaxiGetNodeSlot(slot,leg,source) if board and not mute and mode~='partial' and mode~='tbd' and mode~='tbdEarly' then if (mode=="multihop" or mode=="hopconflict") and slot==2 then if leg==1 then return source and 1 or 3 else return source and 3 or 2 end end;return source and 1 or slot end end
C_TaxiMap={GetAllTaxiNodes=function(map) if mode=="opaque" and mute then return secret end;local r={}; if board and not mute and mode~='classic' and mode~='classicalias' and mode~='classicambiguous' then for s=1,3 do r[s]={nodeID=ids[s],slotIndex=s,name=names[s],state=s==1 and 0 or 1,isMapLayerTransition=false} end end; if mode=="nativePartial" and board and not mute then r[3]={state=2} end; return r end, GetTaxiNodesForMap=function(map) local r={}; for s=1,3 do r[s]={nodeID=ids[s],name=names[s],faction=UnitFactionGroup()=='Horde' and 1 or 2} end; if mode=='classicambiguous' then r[4]={nodeID=3203,name=names[2],faction=1} end; return r end}
local function event(e,... ) for _,f in ipairs(frames) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...) end end end
function TakeTaxiNode(slot) if mode=='normal' or mode=='nativeLabelsOnly' or mode=='nativePartial' or mode=='nativeLegacyNoGlobal' then board=false;event('TAXIMAP_CLOSED') elseif (mode=='status' or mode=='statusnochart') then mute=true;event('TAXI_NODE_STATUS_CHANGED');board=false;event('TAXIMAP_CLOSED') elseif mode=='long' or mode=='nochart' or mode=='partial' or mode=='contradict' or mode=='alias' or mode=='wrongscope' or mode=='opaque' or mode=='tbd' or mode=='tbdEarly' or mode=='classic' or mode=='classicalias' or mode=='classicambiguous' or mode=='multihop' or mode=='hopconflict' then mute=true; if mode=='wrongscope' then visibleChart=1415 end; if mode=='contradict' then mute=false; ids[2]=80; names[2]='Ratchet, The Barrens' end end end
function TaxiRequestEarlyLanding()end
function hooksecurefunc(a,b,c) if a=="TakeTaxiNode" and mode=="nativeLegacyNoGlobal" then return false end; if type(a)=='string' then local old=_G[a]; _G[a]=function(...) old(...); b(...) end else local old=a[b];a[b]=function(...) old(...);c(...) end end end
assert(loadfile(ROOT..'/NQT/ForeverTaxiMeasured.lua'))('NQT',A)
assert(loadfile(ROOT..'/NQT/FlightCountdown.lua'))('NQT',A)
A.RefreshFlightTimer()
board=true; event('TAXIMAP_OPENED',1)
for i=1,10 do now=now+.1; for _,j in ipairs(timers) do if j.at<=now and not j.done then j.done=true;j.fn()end end end
if mode=='long' or mode=='status' or mode=='nochart' or mode=='statusnochart' or mode=='alias' then now=now+30 end
if mode=='noclick' then board=false;event('TAXIMAP_CLOSED'); now=now+.3;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.3) end end; for _,f in ipairs(frames) do assert(type(f.text)~='string' or not f.text:find('Flying to',1,true)) end; return 'no request' end
if mode=="nativeLegacyNoGlobal" then
 local nativeButton=_G["TaxiButton"..selectSlot]
 if nativeButton.scripts.PreClick then nativeButton.scripts.PreClick(nativeButton,"LeftButton") end
 TakeTaxiNode(selectSlot)
 if nativeButton.scripts.PostClick then nativeButton.scripts.PostClick(nativeButton,"LeftButton") end
else TakeTaxiNode(selectSlot) end
if mode=='duplicate' then TakeTaxiNode(3) end
if board then board=false;event('TAXIMAP_CLOSED') end
now=now+.05; taxi=true;event('PLAYER_CONTROL_LOST')
now=now+.2; for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end
local texts={};for _,f in ipairs(frames) do if type(f.text)=='string' then texts[#texts+1]=f.text end end
local result=table.concat(texts,' | ')
if mode=='tbd' or mode=='tbdEarly' then
 if mode=='tbdEarly' then TaxiRequestEarlyLanding() end
 now=now+80; taxi=false;event('PLAYER_CONTROL_GAINED')
 for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end
 now=now+.6;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.6) end end
 local rows=AutoTrackDB.foreverTaxiTimes and AutoTrackDB.foreverTaxiTimes.byRoute
 local keys={};for k,v in pairs(rows or {}) do keys[#keys+1]=k..'='..v.a end
 result=result..' / saved '..table.concat(keys,',')
 if mode=='tbd' and #keys==1 then
  mute=false;board=true;event('TAXIMAP_OPENED',1);TakeTaxiNode(2);if board then board=false;event('TAXIMAP_CLOSED')end
  now=now+.05;taxi=true;event('PLAYER_CONTROL_LOST');now=now+.2;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2)end end
  local nextTexts={};for _,f in ipairs(frames) do if type(f.text)=='string' then nextTexts[#nextTexts+1]=f.text end end
  result=result..' / next '..table.concat(nextTexts,' | ')
 end
 return result
end
return result
