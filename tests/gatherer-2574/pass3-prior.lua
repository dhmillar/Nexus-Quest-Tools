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
function UnitExists(u) return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if secretObject then return opaque end
 if u=="softinteract" then if soft then return gameObject end;return nil end
 return exposed and gameObject and token~=nil and u==token
end
function UnitGUID(u)return UnitIsGameObject(u)==true and "GameObject-0-1-2-3-4-ABC" or nil end
function UnitIsUnit(a,b) return comparisons and ((a==token and b=="softinteract") or (a=="softinteract" and b==token)) or nil end
function UnitIsInInteractRange()return true end
C_NamePlate={GetNamePlateForUnit=function(u)
 if armedContextFlip then contextAccess=false;armedContextFlip=false end
 if exposed and (u==token or u=="softinteract" and direct and soft) then return plate end
end,GetNamePlates=function(...)
 assert(select("#",...)==0);censusCalls=censusCalls+1
 if not censusReady then return nil end
 return exposed and {plate} or {}
end}
C_Secrets={CanCompareUnitTokens=function()return comparisons end}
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
if scenario=="partial-native-readiness" then
 herb=false;ore=false;AT.db.gathererObjectFeed=false
 skillRow={skillID=182,isHeader=true,rank=5,maxRank=300}
 local w=init();assert(not marker(),"unlearned header row qualified")
 childSkill={skillID=2944,isHeader=false,rank=50,maxRank=300}
 event(w,"SKILL_LINES_CHANGED");local first=assert(marker(),"positive expansion skill line failed after native readiness")
 childSkill=nil;event(w,"SKILL_LINES_CHANGED");assert(not marker())
 -- Ordinary primary profession can exist only in second slot.
 secondProf=true;professionRank=75;event(w,"SKILL_LINES_CHANGED")
 assert(marker()==first,"second-slot positive primary profession missed")
 professionRank=nil;event(w,"SKILL_LINES_CHANGED");assert(not marker())
 herb=true;event(w,"SPELLS_CHANGED");assert(marker()==first,"tracking spell learned after primary provider loss missed")
 assert(nativeWrites==0)
 print("PASS ordinary delayed child skill, second-slot primary profession, learned spell recovery")
elseif scenario=="zoning-combat" then
 AT.db.gathererObjectFeed=false
 local w=init();local first=assert(marker())
 event(w,"PLAYER_LEAVING_WORLD");assert(not marker())
 exposed=false;soft=false
 fighting=true;event(w,"PLAYER_REGEN_DISABLED");assert(not marker())
 event(w,"PLAYER_ENTERING_WORLD");assert(not marker(),"old zone marker survived entry")
 exposed=true;soft=true;token="nameplate42"
 event(w,"NAME_PLATE_UNIT_ADDED",token);assert(marker()==first,"ordinary eligible game object missed while in combat after zone change")
 AT.db.gathererEnabled=false;AT.RefreshGatherer();assert(not marker())
 fighting=false;event(w,"PLAYER_REGEN_ENABLED");assert(not marker())
 event(w,"PLAYER_LEAVING_WORLD");event(w,"PLAYER_ENTERING_WORLD");assert(not marker())
 AT.db.gathererEnabled=true;AT.RefreshGatherer();assert(marker()==first)
 assert(nativeWrites==0)
 print("PASS zoning during combat, delayed native object ADD, disabled combat exit and reentry")
elseif scenario=="lueur-late-handoff" then
 vals.SoftTargetInteract="1";vals.SoftTargetIconGameObject="0";vals.SoftTargetInteractRange="7"
 local w=init();assert(marker(),"public host missed before late Lueur load")
 assert(vals.SoftTargetInteract=="3" and vals.SoftTargetIconGameObject=="1" and nativeWrites>0,"expected explicit NQT-owned feed receipt missing")
 local before=nativeWrites
 lueur=true
 -- Existing native addon takes control; user settings events now have a foreign owner.
 vals.SoftTargetInteract="2";event(w,"CVAR_UPDATE","SoftTargetInteract")
 vals.SoftTargetIconGameObject="0";event(w,"CVAR_UPDATE","SoftTargetIconGameObject")
 vals.SoftTargetInteractRange="11";event(w,"CVAR_UPDATE","SoftTargetInteractRange")
 tick(w,10)
 assert(nativeWrites==before,"NQT wrote native CVar after late Lueur owner")
 assert(marker(),"valid existing native host disappeared under Lueur ownership")
 fighting=true;event(w,"PLAYER_REGEN_DISABLED")
 event(w,"PLAYER_LEAVING_WORLD");event(w,"PLAYER_ENTERING_WORLD")
 AT.db.gathererEnabled=false;AT.RefreshGatherer()
 fighting=false;event(w,"PLAYER_REGEN_ENABLED");event(w,"PLAYER_LOGOUT")
 assert(not marker() and nativeWrites==before)
 assert(vals.SoftTargetInteract=="2" and vals.SoftTargetIconGameObject=="0" and vals.SoftTargetInteractRange=="11")
 print("PASS late Lueur ownership handoff: zero subsequent writes through combat/zoning/disable/logout")
end
