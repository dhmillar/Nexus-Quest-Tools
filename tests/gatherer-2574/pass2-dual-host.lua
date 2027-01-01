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
function InCombatLockdown() return false end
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
 function a:Hide()if deny(self) then return false end;if failOldHide and self==oldLayer or rootHideRefusal and self==failedRoot then return false end;self.shown=false end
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
 function a:SetPoint(p,r,rp,x,y)if deny(self) then return false end;if rootAnchorDrop and self.parent and self.parent.native and not self.texture then return end;self.points={p,r,rp,x,y} end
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
function UnitExists(u) return exposed and not gameObject and (u==token or u=="softinteract" and soft) end
function UnitIsGameObject(u)
 if u=="softinteract" then if soft then return gameObject end;return nil end
 return exposed and gameObject and token~=nil and u==token
end
function UnitGUID(u)return UnitIsGameObject(u)==true and "GameObject-0-1-2-3-4-ABC" or nil end
function UnitIsUnit(a,b) return comparisons and ((a==token and b=="softinteract") or (a=="softinteract" and b==token)) or nil end
function UnitIsInInteractRange()return readyRange end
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


local firstPlate,firstToken=plate,token
local secondPlate=frame(UIParent);secondPlate.native=true;secondPlate.level=0;secondPlate.scale=.4;secondPlate.w=95;secondPlate.h=72
local secondToken="nameplate2"
function secondPlate:GetUnit()return secondToken end
function firstPlate:GetUnit()return firstToken end
function UnitIsGameObject(u)
 return exposed and gameObject and (u==firstToken or u==secondToken or u=="softinteract" and soft)
end
function UnitIsUnit(a,b)
 return comparisons and (a==b or ((a==token and b=="softinteract") or (b==token and a=="softinteract"))) or false
end
function UnitGUID(u)
 return UnitIsGameObject(u)==true and (u==firstToken or u=="softinteract" and token==firstToken) and "GameObject-0-1-2-3-4-ABC"
   or UnitIsGameObject(u)==true and "GameObject-0-1-2-3-4-DEF" or nil
end
C_Secrets.ShouldUnitIdentityBeSecret=function()return false end
C_NamePlate.GetNamePlateForUnit=function(u)
 if not exposed then return nil end
 if u==firstToken then return firstPlate end
 if u==secondToken then return secondPlate end
 if u=="softinteract" and soft then return plate end
end
C_NamePlate.GetNamePlates=function()return {firstPlate,secondPlate}end
local function onNativeHost(p)
 local count=0
 for _,v in ipairs(frames) do
  if v.texture and v.parent and v.parent.parent==p and v:IsVisible()
    and v.textureAssignment and v.textureAssignment:find("Gatherer",1,true) then count=count+1 end
 end
 return count
end
local w=init();local m=exact("arrow",112,-48)
event(w,"NAME_PLATE_UNIT_ADDED",firstToken);event(w,"NAME_PLATE_UNIT_ADDED",secondToken)
for i=1,40 do
 local outgoing=plate
 plate,token=i%2==1 and secondPlate or firstPlate,i%2==1 and secondToken or firstToken
 -- Ordinary host still visible, not recycled or forcibly hidden. Switch
 -- target while both distinct valid physical anchors remain exposed.
 assert(outgoing:IsVisible() and plate:IsVisible())
 event(w,"PLAYER_SOFT_INTERACT_CHANGED","old","new")
 settle(w,3)
 assert(onNativeHost(outgoing)==0,"dual native markers after actual retarget")
 assert(onNativeHost(plate)==3 and marker()==m,"new host missing exact 3 reused layers")
 local p,r,rp,x,y=m:GetPoint()
 assert(p=="CENTER" and r==plate and rp=="CENTER" and x==0 and y==-48)
 assert(m.level==math.max(plate.level-1,0),"depth zero clamp")
 assert(m:GetEffectiveScale()==plate:GetEffectiveScale())
 -- Native target temporary hidden, then visibility restored.
 plate.shown=false;settle(w,3)
 assert(onNativeHost(plate)==0 and onNativeHost(outgoing)==0)
 plate.shown=true;settle(w,3)
 assert(onNativeHost(plate)==3 and marker()==m)
end
assert(texCount==4 and nativeWrites==0,"marker/asset allocation or native setting mutation")
print("PASS 40 alternating ordinary physical native hosts with both visible, zero dual art, native level-zero/scale clamp, repeated temporary visibility transitions, four textures only")
