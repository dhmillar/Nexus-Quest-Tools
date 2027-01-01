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
C_AddOns={IsAddOnLoaded=function()return false end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
C_CVar={GetCVar=function(k)return vals[k] end,SetCVar=function(k,v)nativeWrites=nativeWrites+1;vals[k]=v;return true end,AreCVarsLoaded=function()return true end}
function IsPlayerSpell(id)return id==2383 and herb or id==2580 and ore or false end
local skillRow,professionRank,bookKnown=nil,nil,false
C_SkillInfo={GetSkillLineInfoByID=function(i)if i==182 then return skillRow end end}
C_SpellBook={IsSpellKnown=function(i,bank)return i==2383 and bookKnown and bank==0 end}
function GetProfessions() return professionRank~=nil and 3 or nil,nil end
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
if scenario=="input-world" then
 AT.db.gathererObjectFeed=false
 local w=init();local first=assert(marker(),"native user's preexisting feed not observed")
 gameObject=true;mouseStyle=1;event(w,"INPUT_DEVICE_INTERFACE_TRANSITION");assert(not marker(),"gamepad transition left stale marker")
 tick(w,20);assert(not marker(),"gamepad polling drew marker")
 mouseStyle=0;event(w,"INPUT_DEVICE_INTERFACE_TRANSITION");assert(marker()==first,"ordinary mouse style did not recover same marker")
 event(w,"PLAYER_LEAVING_WORLD");assert(not marker())
 for i=1,10 do tt=tt+.12;if w.OnUpdate then w.OnUpdate(w,.12)end end;assert(not marker(),"marker drawn while outside world");assert(w.OnUpdate==nil,"outside-world updater remained active")
 event(w,"PLAYER_ENTERING_WORLD");assert(marker()==first,"world reentry failed to recover")
 AT.db.gathererEnabled=false;AT.RefreshGatherer();assert(not marker() and not w.OnUpdate)
 event(w,"PLAYER_LEAVING_WORLD");event(w,"PLAYER_ENTERING_WORLD");assert(not marker() and not w.OnUpdate)
 AT.db.gathererEnabled=true;AT.RefreshGatherer();assert(marker()==first)
 assert(nativeWrites==0,"user disabled native object feed but settings were changed")
 print("PASS MKB/gamepad transitions, disabled-world reentry, owned marker reuse and zero native writes")
elseif scenario=="context-race" then
 AT.db.gathererObjectFeed=false
 local w=init();assert(marker())
 fighting=true;event(w,"PLAYER_REGEN_DISABLED");assert(marker())
 flipContextOnLookup=true
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
 assert(restrictedReads==0,"read native plate unit after accessibility changed during a fresh nameplate lookup")
 assert(not marker(),"marker remained on host with withdrawn access")
 flipContextOnLookup=false;contextAccess=true;armedContextFlip=false
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);assert(marker())
 assert(nativeWrites==0)
 print("PASS native access loss during public lookup and recovery")
elseif scenario=="rank-provider" or scenario=="finite-rank" then
 AT.db.gathererObjectFeed=false;herb=false
 skillRow={skillID=182,isHeader=false,rank=42,maxRank=300}
 local w=init();assert(marker())
 skillRow={skillID=182,isHeader=false,rank=0/0,maxRank=300};event(w,"SKILL_LINES_CHANGED");assert(not marker())
 skillRow={skillID=182,isHeader=false,rank=30,maxRank=0/0};event(w,"SKILL_LINES_CHANGED");assert(not marker())
 if scenario=="finite-rank" then
  skillRow={skillID=182,isHeader=false,rank=math.huge,maxRank=math.huge};event(w,"SKILL_LINES_CHANGED");assert(not marker(),"nonfinite skill numbers qualified")
  assert(nativeWrites==0)
  print("PASS finite mandatory rank validation")
 else
  skillRow={skillID=182,isHeader=false,rank=1,maxRank=300};event(w,"SKILL_LINES_CHANGED");assert(marker())
  local old=C_SkillInfo.GetSkillLineInfoByID
  C_SkillInfo.GetSkillLineInfoByID=function(id)if id==182 then C_SkillInfo={GetSkillLineInfoByID=function()return nil end} end;return old(id) end
  event(w,"SKILL_LINES_CHANGED");assert(not marker(),"revoked native provider stale row accepted")
  assert(nativeWrites==0)
  print("PASS provider-revocation receipt")
 end
end
