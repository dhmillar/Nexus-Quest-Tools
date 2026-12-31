-- Render actual module through ordinary public native-frame adapter,
-- not a screenshot or live client. Track actual authored texture calls.
local path=assert(arg[1])
local f=assert(io.open(path,"rb"));local src=f:read("*a");f:close()
local code=assert(loadstring(src..[[
return {evaluate=evaluate,tick=tick,world=world,refresh=AT.RefreshGatherer,style=AT.SetGathererStyle,reset=world.reset}
]],"@"..path))
local tt=10
function GetTime() return tt end
function InCombatLockdown() return false end
local nativeWrites,frames,texCount,framesOnAnchor=0,{},0,0
local refusal=arg[2]=="refusal"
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
 function a:GetTextureFilePath()return nil end
 function a:GetTextureFileID()return self.textureValue end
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
local plate=frame(UIParent);plate.native=true;plate.shown=true
function plate:GetUnit()return "nameplate1" end
function plate:GetEffectiveAlpha()return 1 end
function plate:GetFrameLevel()return 5 end
local objectCurrent=true
local direct=true
local compare=true
local extra,extraKind,extraPlate,noneSoft
local censusCalls=0
function UnitExists(unit)if noneSoft and unit=="softinteract" then return nil end;return false end
function UnitIsGameObject(u)
 if u=="softinteract" and noneSoft then return nil end
 if u=="nameplate2" then return extra==true end
 return objectCurrent and (u=="softinteract" or u=="nameplate1")
end
function UnitIsUnit(a,b)
 if a==b then return true end
 if not compare then return nil end
 return a=="nameplate1" and b=="softinteract" or a=="softinteract" and b=="nameplate1"
end
function UnitGUID(u)return objectCurrent and "GameObject-0-1-2-3-4-ABC" or nil end
function UnitIsInInteractRange()return true end
C_NamePlate={GetNamePlateForUnit=function(u)
 if u=="nameplate2" and extra then return extraPlate end
 if objectCurrent and (u=="nameplate1" or u=="softinteract" and direct) then return plate end
end,
GetNamePlates=function(...) assert(select("#",...)==0);censusCalls=censusCalls+1;return extra and {plate,extraPlate} or {plate} end}

C_Secrets={CanCompareUnitTokens=function()return compare end}
C_InputInterfaceStyle={GetCurrentStyle=function()return 0 end}
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
C_AddOns={IsAddOnLoaded=function()return false end}
local vals={SoftTargetInteract="3",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",nameplateGameObjectMaxDistance="60"}
C_CVar={GetCVar=function(k)return vals[k] end,SetCVar=function(k,v)nativeWrites=nativeWrites+1;vals[k]=v;return true end,AreCVarsLoaded=function()return true end}
function IsPlayerSpell(id)return id==2383 end
function SetUnitCursorTexture(t,u)
 if u=="nameplate2" then
  if not extra then return false end
  t.textureValue=extraKind=="herb" and "GatherHerbs" or "Interact";return true
 end
 if not objectCurrent then return false end;t.textureValue="Interface\\Cursor\\GatherHerbs";return true
end
local AT={db={enabled=true,gathererEnabled=true,gathererObjectFeed=true},Say=function()end}
local x=code("NQT",AT)
AT.InitGatherer()
x.evaluate()
if arg[2]=="exposed" then
 -- Direct softinteract host is unavailable; UnitIsUnit is not comparable.
 -- A public event-owned game-object plate is not an inferred alias.
 direct,compare,noneSoft=false,false,true
 x.reset()
 x.world.change("nameplate1",true)
 x.evaluate()
 assert(x.world.receipt and x.world.receipt.unit=="nameplate1" and x.world.activeRoot:GetParent()==plate,
   "unique exposed herb is rejected: "..x.world.stage)
 -- A second visible ordinary game object with a non-gather cursor must not block a herb.
 extra,extraKind=true,"other";extraPlate=frame(UIParent);extraPlate.native=true
 function extraPlate:GetUnit()return "nameplate2" end
 x.world.change("nameplate2",true)
 x.evaluate()
 assert(x.world.receipt and x.world.receipt.unit=="nameplate1","non-herb interfered")
 -- Two eligible distinct objects with no public alias are ambiguous.
 extraKind="herb";x.evaluate()
 assert(not x.world.receipt,"ambiguous objects arbitrarily assigned")
 -- Native explicit comparable identity restores priority.
 compare=true;x.evaluate()
 assert(x.world.receipt and x.world.receipt.unit=="nameplate1","positive alias lost")
 compare=false;extra=false;x.world.change("nameplate2",false)
 x.evaluate();assert(x.world.receipt)
 x.world.change("nameplate1",false)
 x.evaluate();assert(not x.world.receipt,"removed object was rendered")
 -- On enable/reload, already-visible exposed native objects need not
 -- emit another add event. A one-time native census seeds the token.
 x.reset();x.evaluate();assert(x.world.receipt and x.world.receipt.unit=="nameplate1",
  "visible native object on reload was not seeded")
 plate.shown=false;x.evaluate()
 assert(not x.world.receipt,"hidden nonalias object was rendered")
 plate.shown=true;x.evaluate()
 assert(x.world.receipt,"same visible object did not recover")
 local censusBefore=censusCalls
 for i=1,300 do tt=tt+.016;x.tick(nil,.016) end
 assert(censusCalls==censusBefore,"fallback repeated native census")
 plate.IsForbidden=function()return true end;x.evaluate()
 assert(not x.world.receipt,"forbidden object was attached")
 plate.IsForbidden=function()return false end
 plate.CanBeAccessedInContext=function()return false end;x.evaluate()
 assert(not x.world.receipt,"inaccessible object was attached")
 plate.CanBeAccessedInContext=function()return true end
 x.evaluate();assert(x.world.receipt,"ordinary accessible object did not recover")
 assert(nativeWrites==0,"native CVar changed in independent object lookup")
 print("PASS direct gap, noncomparable token, independent visible game-object plate, ambiguity and removal, exact census; no native writes")
 return
end
if arg[2]=="refusal" then
 assert(not x.world.receipt,"refused texture became visible")
 local initial=texCount
 for i=1,600 do tt=tt+.016;x.tick(nil,.016);assert(not x.world.receipt) end
 assert(texCount==initial,"refused assignment leaked texture frames")
 refusal=false
 for i=1,90 do tt=tt+.016;x.tick(nil,.016) end
 assert(x.world.activeRoot and x.world.stage=="marker-visible","native accepted assignment did not recover")
 print("PASS explicit native refusal never published, no leaked frames; later ordinary success recovered")
 return
end
local function check(label,test)
 local ok,err=pcall(test);print(ok and "PASS" or "FAIL",label,not ok and err or "");return ok
end
local fail=0
local function requireCase(label,fn)if not check(label,fn)then fail=fail+1 end end
requireCase("actual in-world frame on native object, own art assigned and visible",function()
 assert(x.world.receipt and x.world.stage=="marker-visible",x.world.stage)
 local m=assert(x.world.activeRoot);assert(m:GetParent()==plate and m:IsVisible() and m.ignore)
 local count=0
 for _,v in ipairs(frames)do if v.texture and v.parent==m and v.textureAssignment and v.textureAssignment:match("GathererArrowHD") and v:IsVisible() then count=count+1 end end
 assert(count==3,"visible glow/core/highlight layers: "..count)
end)
requireCase("repeated moving frames use one marker and no more native texture allocations",function()
 local m=assert(x.world.activeRoot);local initial=texCount
 for i=1,600 do tt=tt+.016;x.tick(nil,.016);assert(x.world.activeRoot==m and m:IsVisible()) end
 assert(texCount==initial,"new textures during animation: "..(texCount-initial))
end)
requireCase("switch to circle and triangle on same parent; do not touch native plate",function()
 local m=assert(x.world.activeRoot)
 for _,key in ipairs({"circle","triangle"})do
  AT.SetGathererStyle(key);assert(x.world.activeRoot==m and m:IsVisible())
  local count=0; for _,v in ipairs(frames)do if v.texture and v.parent==m and v.textureAssignment and v.textureAssignment:lower():find(key,1,true) and v:IsVisible() then count=count+1 end end
  assert(count==3,key.." visible "..count)
 end
 assert(plate.alpha==1 and plate.parent==UIParent and nativeWrites==0)
end)
requireCase("native hidden plate remains the only anchor, restores when shown",function()
 local m=assert(x.world.activeRoot);plate.shown=false;x.evaluate();assert(x.world.activeRoot==m)
 assert(not m:IsVisible() and m:GetParent()==plate)
 tt=tt+.2;x.tick(nil,.2);assert(x.world.activeRoot==m)
 plate.shown=true;x.evaluate();assert(m:IsVisible())
end)
requireCase("native disappearance retires marker and never shows stale layer",function()
 local m=assert(x.world.activeRoot);objectCurrent=false;x.evaluate()
 assert(not x.world.receipt and not m:IsShown())
 objectCurrent=true;refusal=true;AT.SetGathererStyle("arrow")
 -- Already assigned arrow art may legitimately be reused; verify new frame
 -- refusals separately using fresh state in an independent fixture.
end)
os.exit(fail==0 and 0 or 1)
