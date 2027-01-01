-- Actual public module initialization and registered native event/OnUpdate entrypoints.
-- Ordinary 71619 API adapter; does not use WoW or saved variables.
local path=assert(arg[1])
local scenario=assert(arg[2])
local representation=arg[3] or "generic"
local opaque={}
function issecretvalue(v)return v==opaque end
local cursorRefusal=false
local lookupCold=false
local zeroBare=false
local lookupCalls=0
local reentrantCallback=nil
local aliasMap=false
local discrepancy="normal"
local useOpaque=false
local ambient=false
local textureIDs={GatherHerbs=10001,Mine=10002,Quest=10003,LootAll=10004,Interact=10005}
function GetFileIDFromPath(path)
 lookupCalls=lookupCalls+1
 if lookupCold then return nil end
 if zeroBare and not path:match("%.blp$") then return 0 end
 local name=path:match("([^\\/]+)$");name=name and name:gsub("%.blp$","");if aliasMap and name=="Mine" then return textureIDs.GatherHerbs end;return textureIDs[name]
end
local tt=10
function GetTime() return tt end
function InCombatLockdown() return false end
local nativeWrites,frames,texCount,framesOnAnchor=0,{},0,0
local refusal=false
local function frame(parent,texture)
 local a={parent=parent,shown=true,alpha=1,texture=texture,points={},level=4}
 function a:IsForbidden()return false end
 function a:IsProtected()return false end
 function a:CanBeAccessedInContext()return true end
 function a:GetParent()return self.parent end
 function a:SetParent(p) assert(not self.native);self.parent=p end
 function a:IsShown()return self.shown end
 function a:IsVisible()return self.shown and (self.parent==nil or self.parent:IsVisible()) end
 function a:SetShown(v)self.shown=v end
 function a:Show()self.shown=true end
 function a:Hide()self.shown=false end
 function a:EnableMouse(v)self.mouse=v end
 function a:GetFrameLevel()return self.level end
 function a:SetFrameLevel(l)self.level=l end
 function a:SetIgnoreParentAlpha(b)self.ignore=b end
 function a:SetAlpha(v)self.alpha=v end
 function a:GetAlpha()return self.alpha end
 function a:GetEffectiveScale()return 1 end
 function a:SetSize(w,h)self.w,self.h=w,h end
 function a:ClearAllPoints()self.points={} end
 function a:SetPoint(p,r,rp,x,y)self.points={p,r,rp,x,y} end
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
 function a:GetAtlas()return self.cursorAtlas end
 function a:SetTexCoord(...)self.uv={...} end
 function a:SetVertexColor(r,g,b,alpha)self.tint={r,g,b,alpha} end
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
local plate=frame(UIParent);plate.native=true
local token="nameplate1"
local kind="herb"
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
 return 5
end
-- A game object is not an ordinary UnitExists unit; a native NPC is.
function UnitExists(u) return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if u=="softinteract" then if soft then return gameObject end;return nil end
 return exposed and gameObject and token~=nil and u==token
end
function UnitGUID(u)return UnitIsGameObject(u)==true and "GameObject-0-1-2-3-4-ABC" or nil end
function UnitIsUnit(a,b) return comparisons and ((a==token and b=="softinteract") or (a=="softinteract" and b==token)) or nil end
function UnitIsInInteractRange()return true end
C_NamePlate={GetNamePlateForUnit=function(u)
 if exposed and (u==token or u=="softinteract" and direct and soft) then return plate end
end,GetNamePlates=function(...)
 assert(select("#",...)==0);censusCalls=censusCalls+1
 if not censusReady then return nil end
 return exposed and {plate} or {}
end}
C_Secrets={CanCompareUnitTokens=function()return comparisons end}
C_InputInterfaceStyle={GetCurrentStyle=function()return 0 end}
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
C_AddOns={IsAddOnLoaded=function()return false end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
C_CVar={GetCVar=function(k)return vals[k] end,SetCVar=function(k,v)nativeWrites=nativeWrites+1;vals[k]=v;return true end,AreCVarsLoaded=function()return true end}
function IsPlayerSpell(id)return id==2383 and herb or id==2580 and ore or false end
C_QuestLog={UnitIsRelatedToActiveQuest=function()return quest end}
function SetUnitCursorTexture(t,u)
 if UnitIsGameObject(u)~=true or cursorRefusal then return false end
 local name=ambient and "UnrelatedTexture" or kind=="herb" and "GatherHerbs" or kind=="ore" and "Mine" or kind=="loot" and "LootAll" or kind=="quest" and "Quest" or "Interact"
 t.cursorPath=nil;t.cursorFileID=nil
 if representation=="path" then t.textureValue=useOpaque and opaque or nil;t.cursorPath="Interface/Cursor/"..name..".blp"
 elseif representation=="fileID" then t.textureValue=useOpaque and opaque or nil;t.cursorFileID=textureIDs[name] or 999999
 else t.textureValue=useOpaque and opaque or name end
 if discrepancy=="genericPath" then t.textureValue="GatherHerbs";t.cursorPath="Interface/Cursor/Mine.blp";t.cursorFileID=textureIDs.Mine
 elseif discrepancy=="pathID" then t.textureValue=nil;t.cursorPath="Interface/Cursor/GatherHerbs.blp";t.cursorFileID=textureIDs.Mine
 elseif discrepancy=="atlasConflict" then t.textureValue="GatherHerbs";t.cursorAtlas="Mine";t.cursorFileID=textureIDs.Mine
 elseif discrepancy=="opaquePath" then t.textureValue="GatherHerbs";t.cursorPath=opaque
 elseif discrepancy=="opaqueID" then t.textureValue="GatherHerbs";t.cursorFileID=opaque
 elseif discrepancy=="empty" then t.textureValue=nil;t.cursorPath="";t.cursorFileID=0
 elseif discrepancy=="unknownID" then t.textureValue=nil;t.cursorPath="Interface/Cursor/GatherHerbs.blp";t.cursorFileID=999999
 end
 if discrepancy~="atlasConflict" then t.cursorAtlas=nil end
 if reentrantCallback then local f=reentrantCallback;reentrantCallback=nil;f()end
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
if scenario=="census" then
 direct=false;comparisons=false;censusReady=false
 local w=init()
 assert(not marker(),"unavailable native provider nevertheless drew")
 tick(w,1)
 censusReady=true
 tick(w,20)
 assert(marker(),"ordinary positive census became ready but permanently missed before a NAME_PLATE_UNIT_ADDED event")
 local calls=censusCalls
 tick(w,100);assert(marker() and censusCalls==calls,"steady marker re-runs full census")
 print("PASS cold provider ready later: native GetNamePlates() recovery, zero repeated census when steady")
elseif scenario=="npc-recycle" or scenario=="npc-recycle-exposed" then
 if scenario=="npc-recycle-exposed" then direct=false;comparisons=false end
 gameObject=false
 local w=init()
 event(w,"NAME_PLATE_UNIT_ADDED",token);assert(not marker(),"initial native NPC drawn")
 event(w,"NAME_PLATE_UNIT_REMOVED",token)
 token="nameplate2";gameObject=true
 event(w,"NAME_PLATE_UNIT_ADDED",token)
 local first=assert(marker(),"positively native herb on old NPC frame was not marked")
 event(w,"NAME_PLATE_UNIT_REMOVED",token);assert(not marker())
 token="nameplate3";gameObject=false
 event(w,"NAME_PLATE_UNIT_ADDED",token);tick(w,2);assert(not marker(),"NPC on old herb frame drawn")
 event(w,"NAME_PLATE_UNIT_REMOVED",token)
 token="nameplate4";gameObject=true;nativeForbidden=true
 event(w,"NAME_PLATE_UNIT_ADDED",token);tick(w,2);assert(not marker(),"forbidden native host drawn")
 nativeForbidden=false;nativeSecret=true
 tick(w,2);assert(not marker(),"secret anchor was read or drawn")
 nativeSecret=false;tick(w,2)
 assert(marker()==first,"new positive native herb after mixed herb/NPC recycle not admitted")
 assert(restrictedReads==0,"native restricted anchor was read")
 assert(nativeWrites==0 and plate.parent==UIParent and plate.alpha==1,"native settings or plate changed")
 print("PASS old NPC -> herb -> NPC -> herb, forbidden/secret anchor refused before ordinary native recovery")
elseif scenario=="direct-no-add" then
 local w=init();local first=assert(marker())
 event(w,"NAME_PLATE_UNIT_REMOVED",token)
 assert(not marker())
 -- Even the soft target event itself is ordinary evidence when both
 -- independent native tokens now positively identify the same new frame.
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","old")
 assert(not marker(),"removed stale token shown")
 token="nameplate2"
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new")
 assert(marker()==first,"fresh direct native token was not admitted")
 assert(nativeWrites==0)
 print("PASS direct soft retarget on distinct positively current native object token without new roster event")
elseif scenario=="recycle" or scenario=="exposed-recycle" then
 if scenario=="exposed-recycle" then direct=false;comparisons=false end
 local w=init()
 event(w,"NAME_PLATE_UNIT_ADDED",token)
 local first=assert(marker(),"initial eligible native object")
 event(w,"NAME_PLATE_UNIT_REMOVED",token)
 assert(not marker(),"native remove must retire the released plate")
 -- Native frame gets rebound by the Blizzard SetUnit lifecycle. The old
 -- token does not return, but the new positive native object owns same frame.
 token="nameplate2"
 event(w,"NAME_PLATE_UNIT_ADDED",token)
 tick(w,1)
 assert(marker()==first,"fresh positively identified game-object token is permanently blocked by recycled physical frame")
 -- Delayed native activation: ADD precedes SetUnit/plate identity becoming readable.
 event(w,"NAME_PLATE_UNIT_REMOVED",token);assert(not marker())
 exposed=false
 token=nil
 event(w,"NAME_PLATE_UNIT_ADDED","nameplate3")
 tick(w,1);assert(not marker())
 token="nameplate3";exposed=true
 tick(w,2);assert(marker()==first,"new token did not recover once native host receipt became readable")
 -- Never draw a hostile/player non-object or a removed stale host.
 event(w,"NAME_PLATE_UNIT_REMOVED",token);assert(not marker())
 tick(w,3);assert(not marker(),"old token without a new ADD was reused")
 exposed=false;soft=false
 tick(w,2);assert(not marker(),"non-object acquired")
 assert(nativeWrites==0,"renderer touched native settings")
 print("PASS same-frame native object replacement and delayed positive token receipt; removed and non-object remain hidden")
elseif scenario=="alias-map" then
 representation="fileID";ore=true;aliasMap=true
 local w=init();tick(w,3)
 assert(not marker(),"ambiguous numeric-only ID mapped to two categories nevertheless drew")
 representation="path";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(marker(),"independently ordinary path lost because numeric alias ambiguous")
 print("PASS ambiguous runtime numeric alias rejected; independent path retained")
elseif scenario=="provider-replace" then
 representation="fileID";local w=init();assert(marker())
 GetFileIDFromPath=function(path)
  local name=path:match("([^\\/]+)$");name=name and name:gsub("%.blp$","")
  if name=="Mine" then return textureIDs.GatherHerbs end
  if name=="GatherHerbs" then return 777001 end
  return textureIDs[name]
 end
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,20)
 assert(not marker(),"revoked lookup provider retained stale herb classification")
 representation="path";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(marker(),"separate ordinary path not accepted after lookup provider replacement")
 print("PASS provider replacement invalidates stale ID proof")
elseif scenario=="cold-lookup" then
 representation="fileID";lookupCold=true
 local w=init();assert(not marker(),"cold unknown ID should not invent category")
 tick(w,35);assert(not marker())
 local reads=lookupCalls
 lookupCold=false;tick(w,300)
 assert(marker(),"ordinary native ID never classified after cold lookup readiness")
 assert(lookupCalls-reads<=2*lookupCalls/3,"unbounded mapping lookup storm")
 local stable=lookupCalls;tick(w,100);assert(marker() and lookupCalls==stable,"mapped cursor keeps reloading ID lookup")
 print("PASS delayed native mapping recovery with bounded retry and stable no rescan",lookupCalls)
elseif scenario=="zero-bare" then
 representation="fileID";zeroBare=true
 local w=init();tick(w,3)
 assert(marker(),"zero lookup blocked valid native suffixed path ID")
 print("PASS zero fallback path lookup")
elseif scenario=="reentrant-target" then
 representation="generic";local w=init();assert(marker())
 reentrantCallback=function()
  kind="ore";token="nameplate2";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new")
 end
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new")
 assert(not marker(),"ordinary reentrant native retarget retained stale marker")
 kind="herb";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3);assert(marker())
 print("PASS reentrant native selection and ordinary recovery")
elseif scenario=="ordinary-object-alias" then
 if arg[5]=="fallback" then direct=false end
 function UnitIsUnit(a,b)return false end
 local identityReads,restrictedIdentityReads=0,0
 C_Secrets.ShouldUnitIdentityBeSecret=function(u)return arg[4]=="secret" or arg[4]=="partial-secret" and u==token end
 if arg[4]=="provider-revoked" then
  C_Secrets.ShouldUnitIdentityBeSecret=function(u)
    C_Secrets.ShouldUnitIdentityBeSecret=function()return true end
    return false
  end
 end
 function UnitGUID(u)
   identityReads=identityReads+1
   if C_Secrets.ShouldUnitIdentityBeSecret(u) then restrictedIdentityReads=restrictedIdentityReads+1;error("identity preflight revoked") end
   if u=="softinteract" or arg[4]=="same" then return "GameObject-0-1-2-3-4-ABC" end;return "GameObject-0-1-2-3-4-DEF"
 end
 local w=init();event(w,"NAME_PLATE_UNIT_ADDED",token);tick(w,2)
 if arg[4]=="same" then assert(marker(),"same ordinary native game-object GUID rejected")
 else assert(not marker(),"different or unverified object identity marked") end
 if arg[4]=="secret" then assert(identityReads==0,"queried secret-identity token")end
 assert(restrictedIdentityReads==0,"queried identity after native preflight provider was revoked")
 assert(nativeWrites==0 and restrictedReads==0)
elseif scenario=="direct-unbound-visible-later" then
 local original=plate.GetUnit
 plate.GetUnit=function()return nil end
 plate.shown=false;C_Secrets.CanCompareUnitTokens=nil
 function UnitGUID()error("direct lookup needs no GUID")end
 local w=init();assert(not marker(),"native hidden parent displayed marker")
 plate.shown=true;tick(w,3);local first=assert(marker(),"ordinary direct positive host requires native bound token unnecessarily")
 plate.GetUnit=original;event(w,"NAME_PLATE_UNIT_ADDED",token);tick(w,3);assert(marker()==first)
 assert(nativeWrites==0 and restrictedReads==0)
elseif scenario=="ordinary-fallback-no-comparator" then
 direct=false;plate.shown=false;C_Secrets.CanCompareUnitTokens=nil;UnitIsUnit=nil
 function UnitGUID()error("sole exposed native object does not require GUID")end
 local w=init();event(w,"NAME_PLATE_UNIT_ADDED",token);assert(not marker())
 plate.shown=true;tick(w,7);assert(marker(),"ordinary sole exposed fallback missed late native visibility")
 assert(nativeWrites==0 and restrictedReads==0)
elseif scenario=="coherence" then
 local w=init();assert(marker(),"initial positive herb absent");kind="ore"
 discrepancy=arg[4] or "genericPath"
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(not marker(),"conflicting or opaque native view kept stale marker: "..discrepancy)
 discrepancy="normal";kind="herb";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(marker(),"ordinary native herb failed to recover")
 assert(nativeWrites==0 and restrictedReads==0)
 print("PASS conflict/refusal coherent native selection",arg[4])
elseif scenario=="unknown-id-positive" then
 local w=init();assert(marker());discrepancy="unknownID"
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(marker(),"unknown file ID incorrectly blocked independently ordinary path")
 assert(nativeWrites==0)
 print("PASS unknown numeric ID never invents category, independent positive path retained")
elseif scenario=="negatives" then
 local w=init();assert(marker(),"initial positive marker absent")
 cursorRefusal=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(not marker(),"stale previous positive cursor accepted after native refusal")
 cursorRefusal=false;ambient=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(not marker(),"unknown/ambient cursor classified as gathering")
 ambient=false;useOpaque=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(not marker(),"opaque generic cursor with file path/id incorrectly accepted")
 useOpaque=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(marker(),"ordinary positive cursor did not recover")
 gameObject=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");tick(w,3)
 assert(not marker(),"non-object wrongly marked")
 assert(nativeWrites==0 and restrictedReads==0)
 print("PASS native assignment refusal/stale, ambient, opaque, recovery and NPC exclusion")
elseif scenario=="eligibility" then
 local w=init();assert(marker(),"trained herb absent")
 kind="ore";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new")
 assert(not marker(),"untrained mining object drawn")
 ore=true;event(w,"SPELLS_CHANGED");assert(marker(),"learned mining object missing")
 herb=false;kind="herb";event(w,"SPELLS_CHANGED");assert(not marker(),"untrained herbalism object drawn")
 kind="quest";quest=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");assert(not marker(),"unchecked quest object drawn")
 AT.db.gathererQuestObjects=true;AT.RefreshGatherer();assert(marker(),"enabled native quest-related game object missing")
 quest=false;kind="loot";event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");assert(not marker(),"unchecked loot object drawn")
 AT.db.gathererLootables=true;AT.RefreshGatherer();assert(marker(),"enabled native loot object missing")
 exposed=false;soft=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new");assert(not marker(),"non-object drawn")
 assert(nativeWrites==0)
 print("PASS native herb and mining learning, optional quest and loot gates, non-object exclusion")
else error("unknown scenario")end
