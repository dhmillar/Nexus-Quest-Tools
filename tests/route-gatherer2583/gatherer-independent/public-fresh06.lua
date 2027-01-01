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
local aliasUnknown=false
local aliasExists=false
local protectedHost=false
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
function plate:IsProtected()return protectedHost end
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
function UnitExists(u) if aliasExists and u=="softinteract" then return true end; if directSoftNPC and u=="softinteract" then return true end;return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if u=="softinteract" then if aliasUnknown then return nil end;if directSoftNPC then return false end;if soft then return gameObject end;return nil end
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
local function wait(w,n)for i=1,n do if not w.OnUpdate then break end;tick(w,1)end end
local function refresh(w)event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)end
local function borrow()
 aliasUnknown=true;censusReady=false
end
if scenario=="borrowed-direct-census-cold" then
 borrow()
 local w=init();exact("arrow",112,-48)
 for i=1,15 do tick(w,1);assert(marker())end
 assert(nativeWrites==0 and restrictedReads==0)
elseif scenario=="borrowed-positive-ordinary-npc" then
 borrow();aliasExists=true
 local w=init();assert(#visibleLayers()==0)
 aliasExists=false;refresh(w);exact("arrow",112,-48)
 aliasExists=true;refresh(w);assert(#visibleLayers()==0)
 wait(w,6);assert(#visibleLayers()==0)
elseif scenario=="borrowed-protected-host-combat" then
 borrow();combat=true;protectedHost=true
 local w=init();assert(#visibleLayers()==0)
 protectedHost=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,2);exact("arrow",112,-48)
 protectedHost=true;combat=true;refresh(w);assert(#visibleLayers()==0)
 assert(nativeWrites==0 and restrictedReads==0)
elseif scenario=="borrowed-forbidden-before-first-proof" then
 borrow();nativeForbidden=true
 local w=init();assert(#visibleLayers()==0 and restrictedReads==0)
 nativeForbidden=false;refresh(w);exact("arrow",112,-48);assert(restrictedReads==0)
elseif scenario=="borrowed-known-identity-mismatch" then
 local secret=false
 C_Secrets.ShouldUnitIdentityBeSecret=function()return secret end
 local same=true
 function UnitIsUnit()return same end
 function UnitGUID(u)if secret then error("secret GUID query")end;return "GameObject-0-1-2-3-4-"..u end
 local w=init();exact("arrow",112,-48)
 same=false;refresh(w);assert(#visibleLayers()==0)
 secret=true;comparisons=false;borrow();refresh(w);wait(w,4)
 assert(#visibleLayers()==0,"known mismatched direct alias resurrected via borrowed token")
 borrow();token="nameplate2";event(w,"NAME_PLATE_UNIT_ADDED",token);wait(w,8)
 exact("arrow",112,-48)
elseif scenario=="borrowed-lost-soft-receipt-during-cursor" then
 borrow()
 local w=init();exact("arrow",112,-48)
 local native=SetUnitCursorTexture
 local done=false
 function SetUnitCursorTexture(t,u)
  local old=native(t,u)
  if not done and u==token then direct=false;soft=false;aliasUnknown=false;done=true end
  return old
 end
 refresh(w);assert(done and #visibleLayers()==0,"stale borrowed host survived loss of direct receipt during cursor read")
 wait(w,3)
 -- Independent current object fallback may choose this ordinary token
 -- if the soft target is unknown; an explicit ordinary no-target must not.
 direct=true;soft=true;aliasUnknown=true;refresh(w);exact("arrow",112,-48)
elseif scenario=="startup-getter-generation-swap" or scenario=="full-disable-getter-generation-swap" then
 local full=scenario=="full-disable-getter-generation-swap"
 vals[key]="6"
 local w
 if full then
  AT.db.gathererNativePreferences={[key]=true}
  w=init();AT.SetGathererObjectFeed(true);wait(w,5)
  assert(vals[key]=="15" and nativeWrites==1)
 end
 local provider=C_CVar;local old=provider.GetCVar;local reads=0
 provider.GetCVar=function(k)
  local v=old(k)
  if k==key then
   reads=reads+1
   if reads==(full and 1 or 2)then vals[key]="9";provider.GetCVar=old end
  end
  return v
 end
 if full then AT.db.gathererEnabled=false;AT.RefreshGatherer()
 else w=init() end
 assert(reads==(full and 1 or 2),"native getter switch did not execute")
 assert(vals[key]=="9","stale ordinary range read caused startup/disable to overwrite newer native setting: "..tostring(vals[key]))
 assert(nativeWrites==(full and 1 or 0))
elseif scenario=="deferred-restore-getter-generation-swap" then
 vals[key]="6";AT.db.gathererNativePreferences={[key]=true}
 local w=init();AT.SetGathererObjectFeed(true);wait(w,5);assert(vals[key]=="15" and nativeWrites==1)
 combat=true;AT.SetGathererObjectFeed(false);wait(w,5)
 local provider=C_CVar;local old=provider.GetCVar;local reads=0
 provider.GetCVar=function(k)
  local v=old(k)
  if k==key then reads=reads+1;if reads==2 then vals[key]="9";provider.GetCVar=old end end
  return v
 end
 combat=false;event(w,"PLAYER_REGEN_ENABLED");wait(w,8)
 assert(reads==2 and vals[key]=="9" and nativeWrites==1,"deferred restore overwrote newer getter-generation value")
else error("unknown fresh06 case")end
print("PASS GATHERER V6 FRESH",scenario)
