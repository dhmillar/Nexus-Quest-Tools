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
local inputStyle=0
C_InputInterfaceStyle={GetCurrentStyle=function()return inputStyle end}
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
local lueur=false
C_AddOns={IsAddOnLoaded=function(name)return name=="Lueur" and lueur or false end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
local log={};local clamp=nil;local opaqueKey=nil;local cvarsReady=true
C_CVar={GetCVar=function(k)if opaqueKey==k then return opaque end;return vals[k] end,SetCVar=function(k,v)assert(not combat and not lueur and inputStyle==0,"restricted native CVar write");nativeWrites=nativeWrites+1;log[#log+1]={k,v};vals[k]=k=="SoftTargetInteractRange" and clamp and tonumber(v)>clamp and tostring(clamp)or v;return true end,AreCVarsLoaded=function()return cvarsReady end}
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
local function click(w,v)AT.SetGathererObjectFeed(v);wait(w,8);exact("arrow",112,-48)end
local function borrow()aliasUnknown=true;censusReady=false end
local function setNative()
 vals.SoftTargetInteract="1";vals[key]="6";vals.SoftTargetInteractArc="1";vals.SoftTargetInteractOnlyInRange="1";vals.nameplateGameObjectMaxDistance="10"
 vals.SoftTargetIconGameObject="1";vals.SoftTargetNameplateInteract="0"
end
local function original()
 assert(vals.SoftTargetInteract=="1" and vals[key]=="6" and vals.SoftTargetInteractArc=="1" and vals.SoftTargetInteractOnlyInRange=="1" and vals.nameplateGameObjectMaxDistance=="10")
end
local npc="SoftTargetNameplateInteract"
local function migration()
 AT.db.gathererObjectFeed=false;setNative();vals[npc]="1"
 AT.db.gathererCVarRestore={[npc]={original="0",applied="1"}}
end
local function oneRollback()
 assert(nativeWrites==1 and log[1][1]==npc and log[1][2]=="0" and vals[npc]=="0","expected exactly one owned retired rollback")
end
-- Count native boundary calls independently without changing native semantics.
local reads={plate=0,exists=0,object=0,cursor=0}
local pGet,eGet,oGet,cGet=C_NamePlate.GetNamePlateForUnit,UnitExists,UnitIsGameObject,SetUnitCursorTexture
C_NamePlate.GetNamePlateForUnit=function(...)reads.plate=reads.plate+1;return pGet(...)end
UnitExists=function(...)reads.exists=reads.exists+1;return eGet(...)end
UnitIsGameObject=function(...)reads.object=reads.object+1;return oGet(...)end
SetUnitCursorTexture=function(...)reads.cursor=reads.cursor+1;return cGet(...)end
AT.db.gathererObjectFeed=false;setNative()
local function fallback()
 direct=false;soft=false;comparisons=false;censusReady=false
end
local function startLoading()
 local w=init()
 event(w,"PLAYER_LEAVING_WORLD");assert(#visibleLayers()==0)
 return w
end
local function finish(w)
 event(w,"PLAYER_ENTERING_WORLD");wait(w,8)
end
local function seen()exact("arrow",112,-48)end
local function pendingPressure(w,n)
 exposed=false
 for i=1,n do event(w,"NAME_PLATE_UNIT_REMOVED","nameplate"..i) end
end
local function knownPressure(w,n)
 exposed=true
 for i=1,n do token="nameplate"..i;event(w,"NAME_PLATE_UNIT_ADDED",token);event(w,"NAME_PLATE_UNIT_REMOVED",token) end
end
local function add(w,t)
 token=t;exposed=true;event(w,"NAME_PLATE_UNIT_ADDED",token)
end
local function remove(w)event(w,"NAME_PLATE_UNIT_REMOVED",token)end
local function blank()assert(#visibleLayers()==0,"removed/unadmitted object visible")end

local function directStart()
 direct=true;soft=true;comparisons=false;censusReady=false
 local w=init();seen();return w
end
local function loseAlias(w)
 direct=false;soft=false;comparisons=false
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,5)
end
local function restoreAlias(w)
 direct=true;soft=true
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4)
end
local native={addons=0,ready=0,lock=0,input=0,read=0}
local af,rf,lf,ifi,cf=C_AddOns.IsAddOnLoaded,C_CVar.AreCVarsLoaded,InCombatLockdown,C_InputInterfaceStyle.GetCurrentStyle,C_CVar.GetCVar
C_AddOns.IsAddOnLoaded=function(...)native.addons=native.addons+1;return af(...)end
C_CVar.AreCVarsLoaded=function(...)native.ready=native.ready+1;return rf(...)end
InCombatLockdown=function(...)native.lock=native.lock+1;return lf(...)end
C_InputInterfaceStyle.GetCurrentStyle=function(...)native.input=native.input+1;return ifi(...)end
C_CVar.GetCVar=function(...)native.read=native.read+1;return cf(...)end
local function zero()
 for k in pairs(native)do native[k]=0 end
 for k in pairs(reads)do reads[k]=0 end
end
local function evidence()
 print("COUNTS",scenario,native.addons,native.ready,native.lock,native.input,native.read,reads.plate,reads.exists,reads.object,reads.cursor,nativeWrites,texCount)
end
if scenario=="foreign-ready-event-storm" then
 local w=init();seen();zero()
 for i=1,600 do event(w,"CVAR_UPDATE",i%2==0 and "cameraDistanceMaxZoomFactor" or "nameplateShowEnemies")end
 seen();assert(nativeWrites==0);evidence()
elseif scenario=="idle-explicit-off-stationary" then
 local w=init();seen();zero()
 for i=1,600 do tick(w,1);seen()end
 assert(nativeWrites==0 and texCount==4 and censusCalls==0);evidence()
elseif scenario=="explicit-off-empty-ledger-stationary" then
 AT.db.gathererCVarRestore={}
 local w=init();seen();zero()
 wait(w,100);seen();assert(nativeWrites==0);evidence()
elseif scenario=="enabled-owned-rollback-ready-on-foreign-wake" then
 migration();cvarsReady=false;local w=init();seen();wait(w,8);assert(nativeWrites==0)
 cvarsReady=true;event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor");wait(w,8);seen();oneRollback();evidence()
elseif scenario=="disabled-owned-rollback-foreign-event" then
 migration();combat=true;local w=init();assert(nativeWrites==0)
 AT.db.gathererEnabled=false;AT.RefreshGatherer();assert(nativeWrites==0)
 combat=false;event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor");assert(nativeWrites==1 and vals[npc]=="0")
 wait(w,4);assert(#visibleLayers()==0);oneRollback();evidence()
elseif scenario=="ordinary-managed-key-mixed-case" then
 local w=init();seen();AT.SetGathererObjectFeed(true);wait(w,12);assert(vals[key]=="15")
 vals[key]="9";local n=nativeWrites;event(w,"CVAR_UPDATE","sOfTtArGeTiNtErAcTrAnGe");wait(w,8)
 assert(vals[key]=="9" and nativeWrites==n,"ordinary native choice overwritten")
 AT.SetGathererObjectFeed(false);wait(w,8);assert(vals[key]=="9");seen();evidence()
elseif scenario=="unknown-and-opaque-notice-owned-lease" then
 local w=init();seen();AT.SetGathererObjectFeed(true);wait(w,12);assert(vals[key]=="15")
 vals[key]="9";local n=nativeWrites
 event(w,"CVAR_UPDATE",opaque);event(w,"CVAR_UPDATE",nil);wait(w,8)
 assert(vals[key]=="9" and nativeWrites==n)
 AT.SetGathererObjectFeed(false);wait(w,8);assert(vals[key]=="9");seen();evidence()
elseif scenario=="explicit-enable-after-idle" then
 local w=init();seen();wait(w,160);assert(nativeWrites==0)
 AT.SetGathererObjectFeed(true);wait(w,12);assert(vals[key]=="15" and AT.GetGathererFeedChoice())
 AT.SetGathererObjectFeed(false);wait(w,12);original();seen()
 local n=nativeWrites;wait(w,160);assert(nativeWrites==n);evidence()
elseif scenario=="lueur-ownership-with-old-disabled-receipt" then
 migration();lueur=true;local w=init();seen();wait(w,10);assert(nativeWrites==0)
 event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor");wait(w,10);assert(nativeWrites==0 and vals[npc]=="1")
 AT.db.gathererEnabled=false;AT.RefreshGatherer();event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor")
 assert(nativeWrites==0 and AT.db.gathererCVarRestore[npc].applied=="1");evidence()
elseif scenario=="enabled-cold-native-recovery-foreign-then-ready" then
 AT.db.gathererObjectFeed=true;cvarsReady=false
 local w=init();seen();for i=1,20 do event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor");tick(w,1)end
 assert(nativeWrites==0)
 cvarsReady=true;event(w,"CVAR_UPDATE","cameraDistanceMaxZoomFactor");wait(w,12);assert(vals[key]=="15");seen();evidence()
else error("unknown idle case")end
print("PASS GATHERER IDLE CPU",scenario)
