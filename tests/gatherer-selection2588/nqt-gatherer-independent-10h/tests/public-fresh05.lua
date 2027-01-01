-- Actual public module initialization and registered native event/OnUpdate entrypoints.
-- Ordinary 71619 API adapter; does not use WoW or saved variables.
local path=assert(arg[1])
local scenario=assert(arg[2])
local representation=arg[3] or "generic"
local opaque={}
function issecretvalue(v)return v==opaque end
local cursorRefusal=false
local useOpaque=false
local ambient=false
local textureIDs={GatherHerbs=10001,Mine=10002,Quest=10003,LootAll=10004,Interact=10005}
function GetFileIDFromPath(path) local name=path:match("([^\\/]+)$");name=name and name:gsub("%.blp$",""); return textureIDs[name] end
local tt=10
function GetTime() return tt end
local combat=false
function InCombatLockdown() return combat end
local nativeWrites,frames,texCount,framesOnAnchor=0,{},0,0
local refusal=false
local failLevel,failOldHide,failSize=false,false,false
local oldLayer=nil
local failedRoot=nil
local rootHideRefusal,rootShowRefusal,layerShowRefusal,firstSizeRefusal=false,false,false,false
local hideBeforeDraw=false
local switchOnShow=false
local hideOnFrameLevel=false
local readyRange=true
local locked=false
local rootAnchorDrop=false
local rootHideCount,rootAnchorCount=0,0
local directSoftNPC=false
local inaccessibleChild=nil
local inappropriateWrites=0
local function deny(obj) if obj==inaccessibleChild then inappropriateWrites=inappropriateWrites+1;return true end end
local function frame(parent,texture)
 local a={parent=parent,shown=true,alpha=1,texture=texture,points={},level=4}
 function a:IsForbidden()return false end
 function a:IsProtected()return false end
 function a:CanBeAccessedInContext()return self~=inaccessibleChild end
 function a:GetParent()return self.parent end
 function a:SetParent(p) assert(not self.native);self.parent=p end
 function a:IsShown()return self.shown end
 function a:IsVisible()return self.shown and (self.parent==nil or self.parent:IsVisible()) end
 function a:SetShown(v)self.shown=v end
 function a:Show()
  if self==failedRoot and rootShowRefusal then return false end
  if self.texture and self.textureAssignment and self.textureAssignment:lower():find("circle",1,true) and self.layer=="ARTWORK" and layerShowRefusal then return false end
  self.shown=true
 end
 function a:Hide()if not self.texture and self.parent and self.parent.native then rootHideCount=rootHideCount+1 end;if deny(self) then return false end;if failOldHide and self==oldLayer or rootHideRefusal and self==failedRoot then return false end;self.shown=false end
 function a:EnableMouse(v)self.mouse=v end
 function a:GetFrameLevel()return self.level end
 function a:SetFrameLevel(l)if failLevel and not self.native then return false end;self.level=l;if hideOnFrameLevel and self.parent and self.parent.native then self.parent.shown=false end end
 function a:SetIgnoreParentAlpha(b)self.ignore=b end
 function a:SetAlpha(v)self.alpha=v end
 function a:GetAlpha()return self.alpha end
 function a:GetEffectiveScale()return (self.scale or 1)*(self.parent and self.parent:GetEffectiveScale() or 1) end
 function a:GetEffectiveAlpha()return self.alpha*(self.parent and not self.ignore and self.parent:GetEffectiveAlpha() or 1) end
 function a:SetSize(w,h)if deny(self) then return false end;if (failSize or firstSizeRefusal) and self.texture and self.textureAssignment and self.textureAssignment:find("Gatherer",1,true) then return false end;self.w,self.h=w,h end
 function a:ClearAllPoints()self.points={} end
 function a:SetPoint(p,r,rp,x,y)if not self.texture and self.parent and self.parent.native then rootAnchorCount=rootAnchorCount+1 end;if deny(self) then return false end;if rootAnchorDrop and self.parent and self.parent.native and not self.texture then return end;self.points={p,r,rp,x,y} end
 function a:GetPoint()return unpack(self.points) end
 function a:SetScale(v)self.scale=v end
 function a:GetScale()return self.scale end
 function a:SetScript(k,v)self[k]=v end
 function a:GetScript(k)return self[k] end
 function a:RegisterEvent(k)self["event-"..k]=true end
 function a:UnregisterEvent(k)self["event-"..k]=nil end
 function a:SetTexture(file)
   if file and file:match("Gatherer") and refusal then return false end
   self.textureAssignment=file
   -- 71619 returns boolean; the normal file handle is not necessarily a
   -- Lua path. Simulate an ordinary numeric handle and blank path read.
   self.textureValue=file and 786543 or nil;return true
 end
 function a:GetTexture()return self.textureValue end
 function a:GetTextureFilePath()return self.cursorPath end
 function a:GetTextureFileID()return self.cursorFileID or self.textureValue end
 function a:GetAtlas()return nil end
 function a:SetTexCoord(...)self.uv={...} end
 function a:SetVertexColor(r,g,b,alpha)if deny(self) then return false end;self.tint={r,g,b,alpha} end
 function a:GetVertexColor()return unpack(self.tint or {1,1,1,1}) end
 function a:SetBlendMode(mode)self.blend=mode end
 function a:CreateTexture(_,layer)
   texCount=texCount+1;local t=frame(self,true);t.layer=layer;return t
 end
 frames[#frames+1]=a
 return a
end
UIParent=frame(nil); UIParent.w,UIParent.h=1920,1080
function CreateFrame(_,_,parent) return frame(parent) end
local plate=frame(UIParent);plate.native=true;plate.level=17;plate.scale=.75;plate.w,plate.h=50,30
local token="nameplate1"
local kind="herb"
local cursorKinds={}
local gameObject=true
local nativeForbidden,nativeSecret=false,false
local restrictedReads=0
local exposed=true
local direct=true
local soft=true
local herb,ore=true,false
local quest,loot=false,false
local censusReady=true
local censusCalls=0
local comparisons=true
function plate:IsForbidden() return nativeForbidden end
function plate:IsAnchoringSecret() return nativeSecret end
function plate:GetUnit()
 if nativeForbidden or nativeSecret then restrictedReads=restrictedReads+1;error("attempted unit read on forbidden/secret anchor") end
 return token
end
function plate:GetFrameLevel()
 if nativeForbidden or nativeSecret then restrictedReads=restrictedReads+1;error("attempted frame access on forbidden/secret anchor") end
 return self.level
end
-- A game object is not an ordinary UnitExists unit; a native NPC is.
function UnitExists(u) if directSoftNPC and u=="softinteract" then return true end;return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if u=="softinteract" then if directSoftNPC then return false end;if soft then return gameObject end;return nil end
 return exposed and gameObject and token~=nil and u==token
end
function UnitGUID(u)return UnitIsGameObject(u)==true and "GameObject-0-1-2-3-4-ABC" or nil end
function UnitIsUnit(a,b) return comparisons and ((a==token and b=="softinteract") or (a=="softinteract" and b==token)) or nil end
function UnitIsInInteractRange()return readyRange end
C_NamePlate={GetNamePlateForUnit=function(u)
 if exposed and (u==token or u=="softinteract" and direct and soft and not directSoftNPC) then return plate end
end,GetNamePlates=function(...)
 assert(select("#",...)==0);censusCalls=censusCalls+1
 if not censusReady then return nil end
 return exposed and {plate} or {}
end}
C_Secrets={CanCompareUnitTokens=function()return comparisons end}
C_InputInterfaceStyle={GetCurrentStyle=function()return 0 end}
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
local lueur=false
C_AddOns={IsAddOnLoaded=function(name)return name=="Lueur" and lueur or false end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
local log={};local clamp=nil;local opaqueKey=nil
C_CVar={GetCVar=function(k)if opaqueKey==k then return opaque end;return vals[k] end,SetCVar=function(k,v)assert(not combat and not lueur,"restricted native CVar write");nativeWrites=nativeWrites+1;log[#log+1]={k,v};vals[k]=k=="SoftTargetInteractRange" and clamp and tonumber(v)>clamp and tostring(clamp)or v;return true end,AreCVarsLoaded=function()return true end}
function IsPlayerSpell(id)return id==2383 and herb or id==2580 and ore or false end
C_QuestLog={UnitIsRelatedToActiveQuest=function()return quest end}
function SetUnitCursorTexture(t,u)
 if UnitIsGameObject(u)~=true or cursorRefusal then return false end
 local kind=cursorKinds[u] or kind
 local name=ambient and "UnrelatedTexture" or kind=="herb" and "GatherHerbs" or kind=="ore" and "Mine" or kind=="loot" and "LootAll" or kind=="quest" and "Quest" or "Interact"
 if locked then name="Unable"..name end
 t.cursorPath=nil;t.cursorFileID=nil
 if representation=="path" then t.textureValue=useOpaque and opaque or nil;t.cursorPath="Interface/Cursor/"..name..".blp"
 elseif representation=="fileID" then t.textureValue=useOpaque and opaque or nil;t.cursorFileID=textureIDs[name] or 999999
 else t.textureValue=useOpaque and opaque or name end
 return true
end
local AT={db={enabled=true,gathererEnabled=true,gathererObjectFeed=true},Say=function()end}
local function marker()
 for _,v in ipairs(frames)do if not v.texture and not v.native and v.parent==plate and v:IsVisible() then
  local count=0
  for _,tex in ipairs(frames)do
   if tex.texture and tex.parent==v and tex:IsVisible() and tex.textureAssignment and tex.textureAssignment:find("Gatherer",1,true) then
    count=count+1
   end
  end
  if count==3 then return v end
 end end
end
local function init()
 assert(loadfile(path))("NQT",AT)
 AT.InitGatherer()
 for _,v in ipairs(frames)do if v["event-NAME_PLATE_UNIT_ADDED"] then return v end end
 error("registered native event frame missing")
end
local function event(w,e,...)
 assert(w["event-"..e], "event not registered "..e)
 w.OnEvent(w,e,...)
end
local function tick(w,times)
 for i=1,times do tt=tt+.12;assert(w.OnUpdate);w.OnUpdate(w,.12) end
end

local function visibleLayers()
 local out={}
 for _,v in ipairs(frames) do
    if v.texture and v.parent and v.parent.parent==plate and v:IsVisible()
       and v.textureAssignment and v.textureAssignment:find("Gatherer",1,true) then out[#out+1]=v end
 end
 return out
end
local function exact(style,size,offset)
 local m=assert(marker(),"no marker")
 local layers=visibleLayers()
 assert(#layers==3,"marker does not have exactly 3 visible layers: "..#layers)
 assert(m.level==plate.level-1,"native depth not honored: "..m.level.." instead of "..(plate.level-1))
 local pt,relative,rp,x,y=m:GetPoint()
 assert(pt=="CENTER" and relative==plate and rp=="CENTER" and x==0 and y==offset,"incorrect native-relative anchor")
 assert(m:GetEffectiveAlpha()==1,"native zero alpha unexpectedly suppresses owned glow")
 assert(m:GetEffectiveScale()==plate:GetEffectiveScale(),"inherited scale mismatch")
 assert(m.w==1 and m.h==1 and m.mouse==false,"owned marker interferes with native input")
 for _,v in ipairs(layers) do
    assert(v.textureAssignment:lower():find(style,1,true),"stale style texture")
    assert(math.abs(v.w-size*1.32)<.001 and v.w==v.h,"configured dimensions mismatch")
    local p,r,rp,x,y=v:GetPoint()
    assert(p=="CENTER" and r==m and rp=="CENTER" and x==0,"wrong texture anchor")
    if style=="arrow" then assert(y>=v.h*.345-.001 and y<=v.h*.495+.001,"arrow animation outside prescribed range") else assert(y==0,"static ring/triangle offset") end
    assert(v.tint[4]>0 and v.tint[4]<=1,"visible art opacity invalid")
 end
 return m,layers
end



local function settle(w,n)
 for i=1,n do if not w.OnUpdate then break end;tick(w,1) end
end




local key="SoftTargetInteractRange"
local function manual()
 vals[key]="6"
 AT.db.gathererNativePreferences={[key]=true}
end
local function expectValue(v)assert(vals[key]==v,"native CVar expected "..v..", got "..tostring(vals[key]))end
local function wait(w,n) for i=1,n do if not w.OnUpdate then break end;tick(w,1)end end
local function off(w)AT.db.gathererEnabled=false;AT.RefreshGatherer()end
local function click(w,v)AT.SetGathererObjectFeed(v);wait(w,6)end
if scenario=="deferred-disable-before-regen" then
 manual();local w=init();expectValue("6");assert(nativeWrites==0)
 combat=true;click(w,true);expectValue("6");assert(nativeWrites==0)
 off(w);combat=false;event(w,"PLAYER_REGEN_ENABLED");expectValue("6");assert(nativeWrites==0)
 AT.db.gathererEnabled=true;AT.RefreshGatherer();wait(w,8)
 expectValue("6");assert(nativeWrites==0)
elseif scenario=="deferred-profile-switch" then
 manual();local w=init();local old=AT.db
 combat=true;click(w,true);expectValue("6")
 AT.db={enabled=true,gathererEnabled=true,gathererObjectFeed=true,gathererNativePreferences={[key]=true}}
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 expectValue("6");assert(nativeWrites==0 and not old.gathererCVarRestore[key],"old profile's deferred explicit action crossed profile boundary")
elseif scenario=="old-saved-feed-lease-restore" then
 vals[key]="15"
 AT.db.gathererCVarRestore={[key]={original="6",applied="15",feedLease=true,feedLeaseOriginalPreference=true}}
 local w=init();expectValue("6")
 assert(AT.db.gathererNativePreferences[key]==true,"previous manual range preference lost during saved ledger recovery")
 assert(nativeWrites==1,"unexpected writes after restoring old saved lease")
 wait(w,20);expectValue("6");assert(nativeWrites==1)
elseif scenario=="accepted-clamp-no-background-retry" then
 manual();clamp=8;local w=init();expectValue("6")
 click(w,true);expectValue("8")
 assert(nativeWrites==1,"game clamp caused repeated feed writes")
 local a,ready=AT.GetGathererFeedStatus();assert(a:find("game%-limited") and not ready,a)
 for i=1,8 do click(w,true)end
 wait(w,20);expectValue("8");assert(nativeWrites==1)
 click(w,false);expectValue("6");assert(nativeWrites==2 and AT.db.gathererNativePreferences[key]==true)
elseif scenario=="manual-change-during-deferred-rearm" then
 manual();local w=init();combat=true;click(w,true)
 vals[key]="10";event(w,"CVAR_UPDATE",key)
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 expectValue("10");assert(nativeWrites==0,"newer manual change overwritten by stale deferred click")
 assert(AT.db.gathererNativePreferences[key]==true)
elseif scenario=="manual-change-during-deferred-restore" then
 manual();local w=init();click(w,true);expectValue("15");assert(nativeWrites==1)
 combat=true;click(w,false);expectValue("15")
 vals[key]="9";event(w,"CVAR_UPDATE",key)
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 expectValue("9");assert(nativeWrites==1,"deferred restore overrode newer manual preference")
 assert(AT.db.gathererNativePreferences[key]==true)
elseif scenario=="deferred-opaque-original" then
 manual();local w=init();combat=true;click(w,true)
 opaqueKey=key;combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 expectValue("6");assert(nativeWrites==0,"opaque native range was written")
 opaqueKey=nil;wait(w,10);expectValue("6");assert(nativeWrites==0,"unverified deferred write was replayed after ordinary result")
 click(w,true);expectValue("15");assert(nativeWrites==1)
elseif scenario=="deferred-lueur-ownership" then
 manual();local w=init();combat=true;click(w,true)
 lueur=true;combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 expectValue("6");assert(nativeWrites==0)
 lueur=false;wait(w,10);expectValue("6");assert(nativeWrites==0,"stale deferred request resumed after Lueur ownership ended")
 click(w,true);expectValue("15");assert(nativeWrites==1)

elseif scenario=="deferred-getter-generation-swap" then
 manual();local w=init();combat=true;click(w,true)
 local provider=C_CVar;local oldGet=provider.GetCVar;local reads=0
 provider.GetCVar=function(k)
  local result=oldGet(k)
  if k==key then
   reads=reads+1
   if reads==2 then vals[key]="9";provider.GetCVar=oldGet end
  end
  return result
 end
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 assert(reads==2,"native generation swap not exercised")
 expectValue("9");assert(nativeWrites==0,"native getter generation changed during deferred consent; stale read overwritten new value")
elseif scenario=="deferred-provider-generation-swap" then
 manual();local w=init();combat=true;click(w,true)
 local provider=C_CVar;local oldGet=provider.GetCVar;local reads=0
 provider.GetCVar=function(k)
  local result=oldGet(k)
  if k==key then
   reads=reads+1
   if reads==2 then vals[key]="9";C_CVar={GetCVar=oldGet,SetCVar=provider.SetCVar,AreCVarsLoaded=provider.AreCVarsLoaded} end
  end
  return result
 end
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,10)
 assert(reads==2,"native provider swap not exercised")
 expectValue("9");assert(nativeWrites==0,"native provider generation changed during deferred consent; stale read overwritten new value")
else error("unknown fresh05 case")end
print("PASS GATHERER V5 FRESH",scenario)
