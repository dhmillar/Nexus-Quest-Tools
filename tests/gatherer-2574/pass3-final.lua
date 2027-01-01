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
local fighting=false
function InCombatLockdown() return fighting end
local nativeWrites,frames,texCount,framesOnAnchor=0,{},0,0
local guidReads=0
local differentGUID=false
local softNPC=false
local npcPlateExposed=true
local refusal=false
local flipOnAttach=false
local attachedAccess=nil
local function frame(parent,texture)
 local a={parent=parent,shown=true,alpha=1,texture=texture,points={},level=4}
 function a:IsForbidden()return false end
 function a:IsProtected()return false end
 function a:CanBeAccessedInContext()return true end
 function a:GetParent()return self.parent end
 function a:SetParent(p) assert(not self.native);self.parent=p;if p and p.native and flipOnAttach and attachedAccess then attachedAccess() end end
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
 function a:GetAtlas()return nil end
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
local npc=frame(UIParent);npc.native=true
local token="nameplate1"
local kind="herb"
local mouseStyle=0
local contextAccess=true
attachedAccess=function()contextAccess=false end
local flipContextOnLookup=false
local armedContextFlip=false
local gameObject=true
local secretObject=false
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
local nativeComparison=false
local ordinaryIdentity=true
function plate:IsVisible() if nativeForbidden or nativeSecret then restrictedReads=restrictedReads+1;error("forbidden native visibility") end return self.shown end
function plate:IsForbidden()return nativeForbidden end
function plate:CanBeAccessedInContext()return contextAccess end
function plate:IsProtected() if flipContextOnLookup then armedContextFlip=true end return false end
function plate:IsAnchoringSecret() return nativeSecret end
function plate:GetUnit()
 if nativeForbidden or nativeSecret or not contextAccess then restrictedReads=restrictedReads+1;error("attempted unit read on forbidden/secret anchor") end
 return token
end
function plate:GetFrameLevel()
 if nativeForbidden or nativeSecret or not contextAccess then restrictedReads=restrictedReads+1;error("attempted frame access on forbidden/secret anchor") end
 return 5
end
-- A game object is not an ordinary UnitExists unit; a native NPC is.
function UnitExists(u) if u=="softinteract" and softNPC then return true end return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if secretObject then return opaque end
 if u=="softinteract" and softNPC then return false end
 if u=="softinteract" then if soft then return gameObject end;return nil end
 return exposed and gameObject and token~=nil and u==token
end
function UnitGUID(u)guidReads=guidReads+1;assert(ordinaryIdentity);return UnitIsGameObject(u)==true and (differentGUID and u=="softinteract" and "GameObject-0-1-2-3-4-DEF" or "GameObject-0-1-2-3-4-ABC") or nil end
function UnitIsUnit(a,b) if comparisons then return nativeComparison end end
function UnitIsInInteractRange()return true end
C_NamePlate={GetNamePlateForUnit=function(u)
 if u=="softinteract" and softNPC then if npcPlateExposed then return npc end; return nil end
 if armedContextFlip then contextAccess=false;armedContextFlip=false end
 if exposed and (u==token or u=="softinteract" and direct and soft) then return plate end
end,GetNamePlates=function(...)
 assert(select("#",...)==0);censusCalls=censusCalls+1
 if not censusReady then return nil end
 return exposed and {plate} or {}
end}
C_Secrets={CanCompareUnitTokens=function()return comparisons end,ShouldUnitIdentityBeSecret=function()return not ordinaryIdentity end}
C_InputInterfaceStyle={GetCurrentStyle=function()return mouseStyle end}
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
local lueur=false
C_AddOns={IsAddOnLoaded=function()return lueur end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
C_CVar={GetCVar=function(k)return vals[k] end,SetCVar=function(k,v)nativeWrites=nativeWrites+1;vals[k]=v;return true end,AreCVarsLoaded=function()return true end}
function IsPlayerSpell(id)return id==2383 and herb or id==2580 and ore or false end
local skillRow,professionRank,bookKnown,childSkill,secondProf=nil,nil,false,nil,false
C_SkillInfo={GetSkillLineInfoByID=function(i)
 if i==182 then return skillRow elseif i==2944 then return childSkill end
end}
C_SpellBook={IsSpellKnown=function(i,bank)return i==2383 and bookKnown and bank==0 end}
function GetProfessions() if professionRank==nil then return nil,nil end;if secondProf then return nil,3 else return 3,nil end end
function GetProfessionInfo() return "Herbalism",0,professionRank,300,1,1,182 end
C_QuestLog={UnitIsRelatedToActiveQuest=function()return quest end}
function SetUnitCursorTexture(t,u)
 if UnitIsGameObject(u)~=true or cursorRefusal then return false end
 local name=ambient and "UnrelatedTexture" or kind=="herb" and "GatherHerbs" or kind=="ore" and "Mine" or kind=="loot" and "LootAll" or kind=="quest" and "Quest" or "Interact"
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
if scenario=="mixed-profession-combat" then
 AT.db.gathererObjectFeed=false;kind="ore";herb=true;ore=false
 local w=init();assert(not marker(),"untrained mining marked while herbalism learned")
 -- Ordinary trainer event after the player learns Mining.
 ore=true;event(w,"SPELLS_CHANGED");local first=assert(marker(),"new Mining spell missed with Herbalism already active")
 fighting=true;event(w,"PLAYER_REGEN_DISABLED");assert(marker()==first,"combat hid valid learned mining")
 -- A public identity comparison can be false for object aliases. A
 -- positively ordinary matching GameObject GUID independently proves host.
 ordinaryIdentity=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
 assert(not marker(),"negative alias comparison with restricted identity admitted")
 local reads=guidReads
 tick(w,5);assert(not marker() and guidReads==reads,"restricted identity read")
 ordinaryIdentity=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first,"public direct equal GUID not recovered")
 fighting=false;event(w,"PLAYER_REGEN_ENABLED")
 ore=false;event(w,"SKILL_LINES_CHANGED");assert(not marker(),"unlearned mining still marked")
 kind="herb";event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first,"independently learned herbalism lost")
 assert(nativeWrites==0)
 print("PASS mixed professions, trainer learning/unlearning, combat, public equal GUID and identity restriction")
elseif scenario=="existing-owner-reload" then
 lueur=true;AT.db.gathererObjectFeed=true
 -- In-memory fixture for preexisting reversible NQT lease after prior app reload.
 AT.db.gathererCVarRestore={SoftTargetInteract={original="1",applied="3"},SoftTargetInteractRange={original="7",applied="15"}}
 vals.SoftTargetInteract="2";vals.SoftTargetInteractRange="11"
 local w=init();local first=assert(marker(),"existing ordinary exposed host with late retained lease missing")
 event(w,"PLAYER_ENTERING_WORLD")
 AT.SetGathererObjectFeed(false);assert(marker()==first,"lease toggle affects independent exposed host")
 fighting=true;event(w,"PLAYER_REGEN_DISABLED");assert(marker()==first)
 AT.db.gathererEnabled=false;AT.RefreshGatherer();assert(not marker())
 fighting=false;event(w,"PLAYER_REGEN_ENABLED")
 event(w,"PLAYER_LOGOUT")
 assert(not marker() and nativeWrites==0 and vals.SoftTargetInteract=="2" and vals.SoftTargetInteractRange=="11")
 print("PASS existing Lueur provider, in-memory old lease receipt, opt-out and combat cleanup preserve native values")
elseif scenario=="fallback-readiness" then
 direct=false;comparisons=true;nativeComparison=false;differentGUID=true
 herb=false;ore=true;kind="ore"
 local w=init()
 assert(not marker(),"fallback native positive mismatch accepted")
 nativeComparison=true;differentGUID=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
 assert(marker(),"ordinary positive alias missed after nameplate feed ready")
 local first=marker()
 nativeComparison=false;differentGUID=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(not marker(),"fallback negative alias retained")
 differentGUID=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first,"equal public GameObject GUID did not recover despite generic UnitIsUnit false")
 comparisons=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first,"native comparator legitimately unavailable, independently exposed unique object not admitted")
 comparisons=true;nativeComparison=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first)
 assert(nativeWrites==0)
 print("PASS real fallback alias mismatch, equal ordinary GUID, positive recovery and unavailable comparator")
elseif scenario=="late-learn-npc-selection" then
 AT.db.gathererObjectFeed=false
 herb=false;ore=false;kind="ore";direct=false;comparisons=true;nativeComparison=false
 C_SpellBook={IsSpellKnown=function()return false end}
 local w=init();assert(not marker(),"unlearned mining marked before native profession data settles")
 C_SpellBook={IsSpellKnown=function(i,bank)return i==2580 and bank==0 end}
 event(w,"SPELLS_CHANGED");local first=assert(marker(),"learned ore native fallback via equal public GUID missed")
 softNPC=true;nativeComparison=false
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(not marker(),"explicit NPC soft target retained unrelated ore marker")
 tick(w,6);assert(not marker(),"fallback reselected ore despite explicit direct NPC")
 softNPC=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first)
 -- Lose direct fallback receipt while moving zones, keep learned spell.
 event(w,"PLAYER_LEAVING_WORLD");assert(not marker())
 exposed=false;soft=false;event(w,"PLAYER_ENTERING_WORLD");assert(not marker())
 exposed=true;soft=true;token="nameplate19";event(w,"NAME_PLATE_UNIT_ADDED",token);assert(marker()==first,"late learned mining after zone ADD missed")
 assert(nativeWrites==0)
 print("PASS late learned Mining from C_SpellBook, explicit NPC selection exclusion, restored host on zone ADD")
elseif scenario=="quest-filter-npc-without-plate" then
 AT.db.gathererObjectFeed=false;herb=false;ore=false;kind="quest";quest=true
 AT.db.gathererQuestObjects=true
 softNPC=true;npcPlateExposed=false;direct=false;comparisons=false
 local w=init();assert(not marker(),"known NPC with no exposed nameplate selected unrelated active-quest object")
 tick(w,8);assert(not marker())
 fighting=true;event(w,"PLAYER_REGEN_DISABLED");assert(not marker())
 softNPC=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
 local first=assert(marker(),"ordinary unique native quest object without learned professions missed")
 quest=false;tick(w,2);assert(not marker(),"completed quest retained stale marker after polling")
 kind="loot";AT.db.gathererLootables=true;AT.RefreshGatherer();assert(marker()==first,"enabled native loot object missed")
 softNPC=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(not marker(),"known NPC without plate selected unrelated loot")
 softNPC=false;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker()==first)
 AT.db.gathererLootables=false;AT.RefreshGatherer();assert(not marker())
 fighting=false;event(w,"PLAYER_REGEN_ENABLED");assert(not marker())
 assert(nativeWrites==0)
 print("PASS known NPC without plate excludes unrelated quest/loot objects, eligible optional filters recover and poll retires completed quest")
elseif scenario=="native-off-on-through-zone" then
 vals.SoftTargetInteract="0";vals.SoftTargetIconGameObject="0"
 local w=init();local first=assert(marker(),"initial native output after explicit opt-in")
 assert(vals.SoftTargetInteract=="3" and vals.SoftTargetIconGameObject=="1" and nativeWrites>0)
 local before=nativeWrites
 -- The player changes native settings directly, withdrawing the game object feed.
 vals.SoftTargetInteract="0";exposed=false;soft=false;event(w,"CVAR_UPDATE","SoftTargetInteract")
 vals.SoftTargetIconGameObject="0";event(w,"CVAR_UPDATE","SoftTargetIconGameObject")
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(not marker())
 fighting=true;event(w,"PLAYER_REGEN_DISABLED")
 event(w,"PLAYER_LEAVING_WORLD");event(w,"PLAYER_ENTERING_WORLD")
 fighting=false;event(w,"PLAYER_REGEN_ENABLED");tick(w,12)
 assert(not marker() and nativeWrites==before,"native off choice reacquired across combat/world")
 assert(vals.SoftTargetInteract=="0" and vals.SoftTargetIconGameObject=="0")
 -- Player directly re-enables the game's side independently of NQT.
 vals.SoftTargetInteract="3";event(w,"CVAR_UPDATE","SoftTargetInteract")
 vals.SoftTargetIconGameObject="1";event(w,"CVAR_UPDATE","SoftTargetIconGameObject")
 exposed=true;soft=true;token="nameplate27";event(w,"NAME_PLATE_UNIT_ADDED",token);assert(marker()==first)
 tick(w,6);assert(nativeWrites==before,"user restored native feed but NQT attempted to acquire it")
 AT.db.gathererEnabled=false;AT.RefreshGatherer();assert(not marker())
 assert(vals.SoftTargetInteract=="3" and vals.SoftTargetIconGameObject=="1" and nativeWrites==before,"disable rolled back player's current setting")
 print("PASS explicit native feed opt-in, player manual off across combat and zone, manual on and disable preserve user preference")
end
