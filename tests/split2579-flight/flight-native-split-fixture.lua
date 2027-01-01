local ROOT,mode,route,candidate=...
local totalTerrainLoads=0
local splitStates,splitNamespaces={},{}
local mockSide,mockBoost=nil,0
local lateConflict=false
local lateLabelConflict=false
local lateChartConflict=false
local nativeMulti=type(mode)=="string" and mode:match("^nativeMulti")~=nil
local displayOnlyCold=type(mode)=="string" and mode:match("^nativeDisplayCold")~=nil
local providerChanged=mode=="nativeSelectedProviderChanged"
local hoverMode=type(mode)=="string" and mode:match("^nativeHover")~=nil
local modernOnly=type(mode)=="string" and mode:match("^modernOnly")~=nil
local hovered=false
local reloadMode=type(mode)=="string" and (mode:match("^reloadRide")~=nil or mode=="modernOnlyTBDReloadMid")
local mockGUID="Player-1-ABCDEF"; local wallShift=0
local nativeSinglePartial=type(mode)=="string" and mode:match("^nativeSinglePartial")~=nil
local legacyNoGlobal=mode=="nativeLegacyNoGlobal" or mode=="nativeMultiNoGlobal"
local endpointOverride=mode=="nativeMultiEndpointOverride" or mode=="nativeMultiEndpointLabels"
local endpointTBD=mode=="nativeMultiEndpointTBD" or mode=="nativeMultiEndpointTBDEarly"
local endpointFallback=mode=="nativeMultiEndpointMissing"
local chartMulti=mode=="nativeMultiEndpointOverride" or endpointFallback or endpointTBD or mode=="nativeMultiPartial" or mode=="nativeMultiIDs" or mode=="nativeMultiTBD" or mode=="nativeMultiTBDEarly" or mode=="nativeMultiRefusedChart"
local multiCount=(mode=="nativeMultiViaTaurajo" or endpointTBD) and 5 or (mode=="nativeMultiIDs" or mode=="nativeMultiDuplicate") and 4 or 3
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
if legacyNoGlobal then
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
function GetServerTime() return 1800000000+math.floor(now)+wallShift end
function UnitOnTaxi() return taxi end
function UnitFactionGroup() return mockSide or (endpointOverride or endpointTBD or endpointFallback) and 'Alliance' or route and route.side or 'Horde' end
function UnitGUID() return mockGUID end
function UnitIsDeadOrGhost() return false end
function InCombatLockdown() return false end
function issecretvalue(v) return rawequal(v,secret) end
Constants={LegacyConsts={LEGACY_TREE_ADVENTURE_ID=1}}
C_Traits={GetConfigIDByTreeID=function()return 1 end,GetNodeInfo=function()return {activeRank=mockBoost}end}
AutoTrackDB={}
if mode=="modernOnlyMultiSeedPriority" then AutoTrackDB.foreverTaxiTimes={index=1,byRoute={["71619:Horde:0:42>22>23"]={a=80,used=1}}} end
if mode=="modernOnlyTBDAmbiguous" then
 AutoTrackDB.foreverTaxiTimes={index=2,byRoute={
  ["71619:Horde:0:13>3203"]={a=80,used=1},
  ["71619:Horde:0:13>17>3203"]={a=140,used=2}}}
end
Enum={UIMapSystem={Taxi=1},FlightPathState={Current=0,Reachable=1,Unreachable=2}}
C_Timer={After=function(delay,fn) timers[#timers+1]={at=now+delay,fn=fn} end}
local ids={23,22,25}; local names={'Orgrimmar, Durotar','Thunder Bluff, Mulgore','Crossroads, The Barrens'}; if route then ids={route.from,route.to,999900}; names={route.fromName,route.toName,'Other Station'} end; if mode=="tbd" or mode=="tbdEarly" or mode=="nativeSinglePartialTBD" then ids[1]=13; ids[2]=3203; names[1]="Tarren Mill, Hillsbrad"; names[2]="Rog'mar, Riverglades" end
if modernOnly and mode:match("TBD") then ids={13,3203,25}; names={"Tarren Mill, Hillsbrad","Rog'mar, Riverglades","Crossroads, The Barrens"} end
if providerChanged then ids={23,48,25}; names={'Orgrimmar, Durotar','Bloodvenom Post, Felwood','Crossroads, The Barrens'} end
if hoverMode or modernOnly and mode:match("Multi") then ids={42,23,22};names={'Camp Mojache, Feralas','Orgrimmar, Durotar','Thunder Bluff, Mulgore'} end
if displayOnlyCold and mode=='nativeDisplayColdMulti' then ids={42,23,22};names={'Camp Mojache, Feralas','Orgrimmar, Durotar','Thunder Bluff, Mulgore'} end
if route and modernOnly then ids={route.from,route.to,route.mid or 999900};names={route.fromName,route.toName,route.midName or "Other Station"} end
if nativeMulti then
 ids={42,23,22,999900};names={'Camp Mojache, Feralas','Orgrimmar, Durotar','Thunder Bluff, Mulgore','Other Station'}
 if mode=="nativeMultiDuplicate" then names[4]=names[3] end
 if mode=="nativeMultiCrossroads" then ids[3]=25;names[3]="Crossroads, The Barrens";ids[1]=77;names[1]="Camp Taurajo, The Barrens" end
 if mode=="nativeMultiMixed" then ids[3]=25;names[3]="Crossroads, The Barrens" end
 if endpointOverride or endpointFallback then ids={28,32,26};names={"Astranaar, Ashenvale","Theramore, Dustwallow Marsh","Auberdine, Darkshore"};if endpointFallback then ids[3]=999900;names[3]="Unmeasured Station" end end
 if endpointTBD then ids={2,74,5,3276,71};names={"Stormwind, Elwynn","Thorium Point, Searing Gorge","Lakeshire, Redridge","Farholde Keep, Riverglades","Morgan's Vigil, Burning Steppes"} end
 if mode=="nativeMultiViaTaurajo" then ids={42,23,30,77,25};names={"Camp Mojache, Feralas","Orgrimmar, Durotar","Freewind Post, Thousand Needles","Camp Taurajo, The Barrens","Crossroads, The Barrens"} end
 if mode=="nativeMultiTBD" or mode=="nativeMultiTBDEarly" then ids={17,3203,21,999900};names={"Hammerfall, Arathi","Rog'mar, Riverglades","Kargath, Badlands","Other Station"} end
end
function GetTaxiMapID() if lateChartConflict then return 1415 end;if (mode=="nativeLabelsOnly" or legacyNoGlobal or nativeMulti and not chartMulti) then return nil end; if board and not mute then return visibleChart end; if mode=='long' or mode=='status' or mode=='partial' or mode=='contradict' or mode=='wrongscope' or mode=='opaque' or mode=='alias' or mode=='tbd' or mode=='tbdEarly' or mode=='classic' or mode=='classicalias' or mode=='classicambiguous' or mode=='multihop' or mode=='hopconflict' then return visibleChart end end
function NumTaxiNodes() if modernOnly then return 0 end; return board and not mute and (nativeMulti and multiCount or 3) or 0 end
function TaxiNodeName(slot) if lateLabelConflict and slot==2 then return "Wrong Station" end;if modernOnly then return nil end; if board and not mute then return (mode=="alias" or mode=="classicalias") and names[slot]:match("^[^,]+") or names[slot] end return nil end
function TaxiNodeGetType(slot) if modernOnly then return mode=="modernOnlyConflict" and slot==2 and board and "UNREACHABLE" or "NONE" end; if board and not mute then return slot==1 and 'CURRENT' or slot==3 and mode=='nativeMultiDistant' and 'DISTANT' or 'REACHABLE' end return 'NONE' end
function GetNumRoutes(slot) if modernOnly then
 if mode=="modernOnlyOpaque" and board then return secret end
 if lateConflict and slot==2 then return 2 end
 if mode=="modernOnlyMultiPartialLate" and board and slot==2 then return now>=1000.1 and 2 or 0 end
 if board and slot==2 and mode:match("Multi") then
  if not mode:match("Hover") or hovered then return 2 end
 end
 if board and slot==2 and mode:match("TBDExact") then return 1 end
 return 0
 end; if hoverMode and slot==2 then return board and hovered and 2 or 0 end; if displayOnlyCold and slot==2 and board and mode=='nativeDisplayColdNoCount' then return 0 end; if displayOnlyCold and slot==2 and board and mode=='nativeDisplayColdMulti' then return 2 end; if nativeMulti and slot==2 then if not board then return mode=="nativeMultiConflict" and 1 or 0 end;return (mode=="nativeMultiViaTaurajo" or endpointTBD) and 4 or 2 end; if mode=="hopconflict" and mute and slot==2 then return 1 end; if board and not mute and slot>1 and mode~='partial' and mode~='tbd' and mode~='tbdEarly' then return (mode=="multihop" or mode=="hopconflict") and slot==2 and 2 or 1 end return 0 end
function TaxiGetNodeSlot(slot,leg,source)
 if modernOnly then
  if lateConflict and slot==2 then return source and 2 or 3 end
  if board and slot==2 and mode:match("Multi") then
   if mode:match("Conflict") and leg==1 and source then return 3 end
   if mode=="modernOnlyMultiZeroRedundant" and leg==1 and not source then return 0 end
   if mode=="modernOnlyMultiOpaqueLeg" and leg==1 and not source then return secret end
   if mode=="modernOnlyMultiUnknown" or mode=="modernOnlyMultiUnknownEarly" or mode=="modernOnlyMultiPartialKnown" or mode=="modernOnlyMultiPartialConflict" or mode=="modernOnlyMultiPartialLate" then
    if leg==1 and not source or leg==2 and source then return nil end
   end
   if mode:match("Missing") and leg==1 and not source then return nil end
   if leg==1 then return source and 1 or 3 else return source and 3 or 2 end
  end
  if board and slot==2 and mode:match("TBDExact") then return source and 1 or 2 end
  return nil
 end
 if hoverMode and slot==2 then if board and hovered then if leg==1 then return source and 1 or 3 else return source and 3 or 2 end end;return nil end
 if displayOnlyCold and slot==2 and board then
  if mode=='nativeDisplayColdConflict' then return source and 3 or 2 end
  if mode=='nativeDisplayColdMulti' then if leg==1 then return source and 1 or 3 else return source and 3 or 2 end end
  if mode=='nativeDisplayColdNoCount' then return nil end
 end
 if nativeSinglePartial and slot==2 and board and mode=='nativeSinglePartialHopConflict' then return source and 3 or 2 end; if nativeMulti and slot==2 and board then
 if mode=='nativeMultiViaTaurajo' or endpointTBD then local order={1,3,4,5,2};return source and order[leg] or order[leg+1] end
 if mode=='nativeMultiSecret'  and leg==1 and not source then return secret end
 if mode=='nativeMultiMissing' and (leg==1 and not source or leg==2 and source) then return nil end
 if mode=='nativeMultiZeroMissing' and (leg==1 and not source or leg==2 and source) then return 0 end
 if mode=='nativeMultiZeroRedundant' and leg==1 and not source then return 0 end
 if leg==1 then return source and 1 or 3 else return source and 3 or 2 end end; if board and not mute and mode~='partial' and mode~='tbd' and mode~='tbdEarly' then if (mode=="multihop" or mode=="hopconflict") and slot==2 then if leg==1 then return source and 1 or 3 else return source and 3 or 2 end end;return source and 1 or slot end end
C_TaxiMap={GetAllTaxiNodes=function(map)
 if displayOnlyCold then return mode=='nativeDisplayColdOpaque' and secret or {} end
 if nativeSinglePartial then
  if not board then return {} end
  if mode=="nativeSinglePartialOpaque" then return secret end
  local row={nodeID=ids[3],slotIndex=3,name=names[3],state=1,isMapLayerTransition=false}
  if mode=="nativeSinglePartialIDConflict" then
   return {{nodeID=ids[3],slotIndex=1,name=names[1],state=0,isMapLayerTransition=false}}
  end
  if mode=="nativeSinglePartialNameConflict" then
   return {{nodeID=ids[1],slotIndex=1,name=names[3],state=0,isMapLayerTransition=false}}
  end
  if mode=="nativeSinglePartialMissingDest" then
   return {{nodeID=ids[1],slotIndex=1,name=names[1],state=0,isMapLayerTransition=false},row}
  end
  if mode=="nativeSinglePartialMissingOrigin" then
   return {{nodeID=ids[2],slotIndex=2,name=names[2],state=1,isMapLayerTransition=false},row}
  end
  if mode=="nativeSinglePartialDuplicate" then return {row,row} end
  if mode=="nativeSinglePartialEmpty" then return {} end
  return {row}
 end
 if mode=="opaque" and mute or mode=="nativeMultiRefusedChart" then return secret end;local r={}; if board and not mute and mode~='classic' and mode~='classicalias' and mode~='classicambiguous' then for s=1,(endpointTBD and 5 or 3) do r[s]={nodeID=ids[s],slotIndex=s,name=names[s],state=s==1 and 0 or 1,isMapLayerTransition=false} end end; if (mode=="nativePartial" or mode=="nativeMultiPartial") and board and not mute then r[3]={state=2} end; if mode=="nativeMultiIDs" and board and not mute then r[4]={state=2} end; if (mode=="nativeMultiTBD" or mode=="nativeMultiTBDEarly") and board and not mute then r[4]={state=2} end;return r end, GetTaxiNodesForMap=function(map) if displayOnlyCold then return {} end; local r={}; for s=1,3 do r[s]={nodeID=ids[s],name=names[s],faction=UnitFactionGroup()=='Horde' and 1 or 2} end; if mode=='classicambiguous' then r[4]={nodeID=3203,name=names[2],faction=1} end; return r end}
local function event(e,... ) for _,f in ipairs(frames) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...) end end end
function TakeTaxiNode(slot) if mode=='normal' or modernOnly or reloadMode or hoverMode or displayOnlyCold or providerChanged or mode=='nativeLabelsOnly' or mode=='nativePartial' or mode=='nativeLegacyNoGlobal' or nativeMulti or nativeSinglePartial then board=false;event('TAXIMAP_CLOSED');if mode=='modernOnlyMultiPartialConflict' then lateConflict=true elseif mode=='modernOnlyTBDLateLabelConflict' then lateLabelConflict=true elseif mode=='modernOnlyTBDLateChartConflict' then lateChartConflict=true end elseif (mode=='status' or mode=='statusnochart') then mute=true;event('TAXI_NODE_STATUS_CHANGED');board=false;event('TAXIMAP_CLOSED') elseif mode=='long' or mode=='nochart' or mode=='partial' or mode=='contradict' or mode=='alias' or mode=='wrongscope' or mode=='opaque' or mode=='tbd' or mode=='tbdEarly' or mode=='classic' or mode=='classicalias' or mode=='classicambiguous' or mode=='multihop' or mode=='hopconflict' then mute=true; if mode=='wrongscope' then visibleChart=1415 end; if mode=='contradict' then mute=false; ids[2]=80; names[2]='Ratchet, The Barrens' end end end
function TaxiRequestEarlyLanding()end
local unhookedTake,unhookedLanding=TakeTaxiNode,TaxiRequestEarlyLanding
function hooksecurefunc(a,b,c) if a=="TakeTaxiNode" and legacyNoGlobal then return false end; if type(a)=='string' then local old=_G[a]; _G[a]=function(...) old(...); b(...) end else local old=a[b];a[b]=function(...) old(...);c(...) end end end

local modernPin
if hoverMode or modernOnly then
 FlightMapFrame=create();FlightMapFrame:Show()
 function FlightMapFrame:GetMapID()return board and visibleChart or nil end
 function FlightMapFrame:SetMapID(id)visibleChart=id end
 FlightMap_FlightPointPinMixin={OnMouseEnter=function()hovered=true end,OnClick=function(self,mouse)if mouse=="LeftButton" then TakeTaxiNode(self.taxiNodeData.slotIndex)end end}
 modernPin=create();modernPin:Show();function modernPin:IsVisible()return board end
 modernPin.isMapLayerTransition=false
 modernPin.taxiNodeData={slotIndex=2,nodeID=ids[2],name=names[2],state=1,isMapLayerTransition=false}
 local provider={slotIndexToPin={[2]=modernPin},GetMap=function()return FlightMapFrame end}
 modernPin.owner=provider
 if mode=="nativeHoverCopy" then modernPin.OnMouseEnter=FlightMap_FlightPointPinMixin.OnMouseEnter;modernPin.OnClick=FlightMap_FlightPointPinMixin.OnClick
 else modernPin.OnMouseEnter=function(self)return FlightMap_FlightPointPinMixin.OnMouseEnter(self) end;modernPin.OnClick=function(self,mouse)return FlightMap_FlightPointPinMixin.OnClick(self,mouse)end end
 function FlightMapFrame:EnumeratePinsByTemplate(template)
  local visited=false
  return function()if not visited then visited=true;return modernPin end end,nil,nil
 end
end
-- Native dependency and one-shot attachment in the real package order.
-- This is an ordinary C_AddOns adapter, not the game client.
function IsInInstance()return false,"none" end
local function manifest(name)
 local file=assert(io.open(ROOT.."/"..name.."/"..name..".toc"))
 local files={}
 for line in file:lines()do
  if line:match("%.lua%s*$") then files[#files+1]=line:match("^%s*(.-)%s*$") end
 end
 file:close()
 return files
end
local function nativeLoad(name)
 assert(not splitStates[name],"native double load")
 splitStates[name]="loading"
 local ns={};splitNamespaces[name]=ns
 for _,file in ipairs(manifest(name))do
  assert(loadfile(ROOT.."/"..name.."/"..file))(name,ns)
 end
 splitStates[name]="loaded"
 return true
end
local function loadFlightRuntime()
 splitStates,splitNamespaces={},{}
 C_AddOns={
  IsAddOnLoaded=function(name)return splitStates[name]~=nil,splitStates[name]=="loaded" end,
  DoesAddOnHaveLoadError=function()return false end,
  IsAddOnLoadOnDemand=function(name)return name=="NQT_Database" or name=="NQT_Terrain" end,
  IsAddOnLoadable=function()return true end,
  LoadAddOn=function(name)
   assert(name=="NQT_Terrain" and splitStates.NQT=="loaded","invalid native load")
   totalTerrainLoads=totalTerrainLoads+1
   return nativeLoad(name)
  end,
 }
 nativeLoad("NQT_Database")
 local db=splitNamespaces.NQT_Database
 local originalSeed=db.GetSuppliedTaxiEstimate
 local atlas=db.NQTDB
 assert(type(originalSeed)=="function" and type(db.ForeverSuppliedTaxiRows)=="table"
  and db.NQTDatabaseModuleReady==true and type(_G.NQTInternalDatabaseAttach)=="function")
 splitStates.NQT="loading"
 assert(loadfile(ROOT.."/NQT/NamespaceBridge.lua"))("NQT",A)
 assert(A.NQTDatabaseModuleReady==true and A.NQTDB==atlas and db.NQTDB==atlas
  and rawequal(A.GetSuppliedTaxiEstimate,originalSeed) and rawget(db,"GetSuppliedTaxiEstimate")==nil
  and getmetatable(db).__index==A and _G.NQTInternalDatabaseAttach==nil,"split DB canonical attachment failed")
 assert(loadfile(ROOT.."/NQT/TerrainLoader.lua"))("NQT",A)
 assert(not A.IsTerrainLoaded() and not splitStates.NQT_Terrain and A.NQTDB.RouteWorlds==nil)
 assert(loadfile(ROOT.."/NQT/FlightCountdown.lua"))("NQT",A)
 splitStates.NQT="loaded"
 if mode=="modernOnlyMultiMissingWarmTerrain" then
  assert(A.EnsureTerrainLoaded()==true,"explicit native ground demand failed")
  assert(A.IsTerrainLoaded() and A.NQTDB==atlas and A.NQTDB.RouteWorlds)
 end
end
local function verifyTaxiTerrain()
 if mode=="modernOnlyMultiMissingWarmTerrain" then
  assert(A.IsTerrainLoaded() and totalTerrainLoads==1 and splitStates.NQT_Terrain=="loaded")
 else
  assert(not A.IsTerrainLoaded() and not splitStates.NQT_Terrain and totalTerrainLoads==0)
  assert(A.EnsureTerrainLoaded()==false,"positive taxi incorrectly initiated a terrain load")
  assert(not A.IsTerrainLoaded() and totalTerrainLoads==0,"flight or explicit taxi receipt loaded Terrain")
 end
 assert(_G.NQTInternalDatabaseAttach==nil and _G.NQTInternalTerrainAttach==nil)
end
loadFlightRuntime()
A.RefreshFlightTimer()
board=true; event('TAXIMAP_OPENED',1)
for i=1,10 do now=now+.1; for _,j in ipairs(timers) do if j.at<=now and not j.done then j.done=true;j.fn()end end end
if mode=='long' or mode=='status' or mode=='nochart' or mode=='statusnochart' or mode=='alias' then now=now+30 end
if mode=='noclick' then board=false;event('TAXIMAP_CLOSED'); now=now+.3;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.3) end end; for _,f in ipairs(frames) do assert(type(f.text)~='string' or not f.text:find('Flying to',1,true)) end; return 'no request' end
if legacyNoGlobal then
 local nativeButton=_G["TaxiButton"..selectSlot]
 if nativeButton.scripts.PreClick then nativeButton.scripts.PreClick(nativeButton,"LeftButton") end
 TakeTaxiNode(selectSlot)
 if nativeButton.scripts.PostClick then nativeButton.scripts.PostClick(nativeButton,"LeftButton") end
elseif hoverMode or modernOnly then
 if mode~="nativeHoverNever" and mode~="modernOnlyMultiPartialLate" then modernPin:OnMouseEnter() end
 modernPin:OnClick("LeftButton")
else TakeTaxiNode(selectSlot) end
if mode=='duplicate'  then TakeTaxiNode(3) end
if board then board=false;event('TAXIMAP_CLOSED') end
if providerChanged then C_TaxiMap.GetAllTaxiNodes=function()return {} end end
now=now+.05; taxi=true;event('PLAYER_CONTROL_LOST')
now=now+.2; for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end
verifyTaxiTerrain()
if mode=="modernOnlyCountdown" or mode=="modernOnlyMultiMissingCountdown" or mode=="nativeSinglePartialCountdown" then now=now+10; for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end end
if mode=="nativeMultiExpired" then now=now+477; for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end end

if reloadMode then
 local function update(dt)now=now+dt;for _,f in ipairs(frames)do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2)end end end
 update(30)
 if mode=="reloadRideEarly" then TaxiRequestEarlyLanding() end
 if mode=="reloadRideLogoutFirst" then event("PLAYER_LOGOUT");event("PLAYER_LEAVING_WORLD")
 else event("PLAYER_LEAVING_WORLD");event("PLAYER_LOGOUT") end
 local function serial(t)
  local out={};for k,v in pairs(t)do if type(v)=="table" then out[k]=serial(v)
    elseif type(v)=="string" or type(v)=="boolean" or type(v)=="number" then out[k]=v
    else error("nonserializable addon character value "..type(v)) end end
  return out
 end
 local saved=serial(A.char)
 if mode=="reloadRideOtherOwner" then mockGUID="Player-1-DEAD" end
 if mode=="reloadRideClockJump" then wallShift=120 end
 if mode=="reloadRideStale" then now=now+181 end
 if mode=="reloadRideNoTaxi" or mode=="reloadRideInitiallyFalse" then taxi=false
 elseif mode=="reloadRideCold" then taxi=nil end
 frames={};timers={};TakeTaxiNode=unhookedTake;TaxiRequestEarlyLanding=unhookedLanding
 A={char=saved,db={enabled=true,flightTimerEnabled=true}}
 loadFlightRuntime()
 A.RefreshFlightTimer()
 event("PLAYER_ENTERING_WORLD",mode=="reloadRideNormalLogin",mode~="reloadRideNormalLogin")
 if mode=="reloadRideCold" or mode=="reloadRideInitiallyFalse" then taxi=true end
 update(.2)
 if taxi==true then verifyTaxiTerrain() end
 local function display()local t={};for _,f in ipairs(frames)do if type(f.text)=="string" then t[#t+1]=f.text end end;return table.concat(t," | ")end
 local first=display()
 update(10)
 local second=display()
 taxi=false;event("PLAYER_CONTROL_GAINED");update(.6)
 local savedKeys={}; for k in pairs(AutoTrackDB.foreverTaxiTimes and AutoTrackDB.foreverTaxiTimes.byRoute or {})do savedKeys[#savedKeys+1]=k end
 return first.." / next "..second.." / saved "..table.concat(savedKeys,",").." / active "..tostring(A.char.foreverTaxiActiveRide~=nil)
end
local texts={};for _,f in ipairs(frames) do if type(f.text)=='string' then texts[#texts+1]=f.text end end
local result=table.concat(texts,' | ')
if modernOnly or hoverMode or displayOnlyCold or providerChanged or nativeSinglePartial or mode=='tbd' or mode=='tbdEarly' or mode=='nativeMultiTBD' or mode=='nativeMultiTBDEarly' or mode=='nativeMultiIDs' or mode=='nativeMultiLabelLearning' or endpointTBD then
 if mode=='modernOnlyMultiUnknownEarly' or mode=='modernOnlyTBDEarly' or mode=='modernOnlyTBDExactEarly' or mode=='tbdEarly' or mode=='nativeMultiTBDEarly' or mode=='nativeMultiEndpointTBDEarly' then TaxiRequestEarlyLanding() end
 now=now+80; taxi=false;event('PLAYER_CONTROL_GAINED')
 for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end
 now=now+.6;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.6) end end
 local rows=AutoTrackDB.foreverTaxiTimes and AutoTrackDB.foreverTaxiTimes.byRoute
 local keys={};for k,v in pairs(rows or {}) do keys[#keys+1]=k..'='..v.a end
 assert(totalTerrainLoads==(mode=='modernOnlyMultiMissingWarmTerrain' and 1 or 0),'unexpected Terrain demand during flight or landing')
 result=result..' / saved '..table.concat(keys,',')
 if (mode=="modernOnlyTBDExact" or mode=="tbd" or mode=="nativeMultiTBD" or mode=="nativeMultiEndpointTBD"
        or mode=="modernOnlyTBD" or mode=="modernOnlyTBDReverse" or mode=="modernOnlyTBDFaction"
        or mode=="modernOnlyTBDBoost" or mode=="modernOnlyMultiUnknown" or mode=="modernOnlyMultiPartialLate" or mode=="modernOnlyTBDExactToCold" or mode=="modernOnlyTBDColdToExact") and #keys==1 then
  local function serial(t)
   local out={};for k,v in pairs(t)do if type(v)=="table" then out[k]=serial(v)
    elseif type(v)=="string" or type(v)=="boolean" or type(v)=="number" then out[k]=v
    else error("nonserializable database value "..type(v)) end end;return out
  end
  AutoTrackDB=serial(AutoTrackDB); local character=serial(A.char)
  frames={};timers={};TakeTaxiNode=unhookedTake;TaxiRequestEarlyLanding=unhookedLanding
  A={char=character,db={enabled=true,flightTimerEnabled=true}}
  if mode=="modernOnlyTBDReverse" then ids[1],ids[2]=ids[2],ids[1];names[1],names[2]=names[2],names[1] end
  if mode=="modernOnlyTBDFaction" then mockSide="Alliance";mockGUID="Player-1-DEAD" end
  if mode=="modernOnlyTBDBoost" then mockBoost=1 end
  if mode=="modernOnlyTBDExactToCold" then mode="modernOnlyTBD" elseif mode=="modernOnlyTBDColdToExact" then mode="modernOnlyTBDExact" end
  loadFlightRuntime()
  A.RefreshFlightTimer()
  event("PLAYER_ENTERING_WORLD",false,true)
  mute=false;board=true;event('TAXIMAP_OPENED',1);TakeTaxiNode(2);if board then board=false;event('TAXIMAP_CLOSED')end
  now=now+.05;taxi=true;event('PLAYER_CONTROL_LOST');now=now+.2;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2)end end
  verifyTaxiTerrain()
  local nextTexts={};for _,f in ipairs(frames) do if type(f.text)=='string' then nextTexts[#nextTexts+1]=f.text end end
  result=result..' / next '..table.concat(nextTexts,' | ')
 end
 return result
end
return result
