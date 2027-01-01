-- Real Options.InitOptions + real Gatherer preview construction against a
-- public-frame geometry adapter. No live game, native feed or saved state.
local optionsPath,gatherPath,screenW,screenH,settingW,settingH,scaleOffsets,output,withoutClip = ...
screenW,screenH,settingW,settingH=tonumber(screenW),tonumber(screenH),tonumber(settingW),tonumber(settingH)
local objects,failures={},{}
local now=10
local function check(v,msg) if not v then failures[#failures+1]=msg end end
local function n(f,k,default) return rawget(f,k) or default end
local function parent(f) return rawget(f,"parent") end
local function noop()end
local factors={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
local function scale(f) return n(f,"scale",1)*(parent(f) and scale(parent(f)) or 1) end
local function textwidth(f) return #n(f,"value","")*n(f,"fontSize",11)*.58 end
local function textheight(f)
 local lines=1
 if n(f,"wordWrap",false) and n(f,"width",0)>0 then lines=math.max(1,math.ceil(textwidth(f)/f.width)) end
 return n(f,"fontSize",11)*1.28*lines
end
local rect
rect=function(f)
 if f.kind=="Root" then return 0,0,screenW,screenH end
 local s=scale(f)
 local w=n(f,"width",f.kind=="Font" and textwidth(f) or 0)*s
 local h=n(f,"height",f.kind=="Font" and textheight(f) or 0)*s
 local points=n(f,"anchors",{})
 if #points==0 then
  if parent(f) then local a,b=rect(parent(f));return a,b,w,h end
  return 0,0,w,h
 end
 local xs,ys={},{}
 for _,p in ipairs(points)do
  local a,b,c,d=rect(p.rel)
  local my,other=factors[p.point],factors[p.relpoint]
  local unit=scaleOffsets and s or scale(p.rel)
  xs[#xs+1]={a+c*other[1]+p.x*unit,my[1]}
  ys[#ys+1]={b+d*other[2]-p.y*unit,my[2]}
 end
 local function solve(a,size,hasSize)
  if not hasSize then
   for i=2,#a do if a[i][2]~=a[1][2] then size=(a[i][1]-a[1][1])/(a[i][2]-a[1][2]);break end end
  end
  return a[1][1]-size*a[1][2],size
 end
 local x,y
 x,w=solve(xs,w,rawget(f,"width")~=nil or f.kind=="Font")
 y,h=solve(ys,h,rawget(f,"height")~=nil or f.kind=="Font")
 return x,y,w,h
end
local methods={}
function methods:GetName()return self.name end
function methods:GetParent()return parent(self) end
function methods:GetEffectiveScale()return scale(self)end
function methods:GetScale()return n(self,"scale",1)end
function methods:SetScale(v)self.scale=v end
function methods:SetFont(_,size)self.fontSize=size end
function methods:GetFont()return "Fonts/FRIZQT__.TTF",n(self,"fontSize",13),"" end
function methods:SetWordWrap(v)self.wordWrap=v end
function methods:SetText(v)self.value=v end
function methods:GetText()return rawget(self,"value")end
function methods:GetStringWidth()return textwidth(self)end
function methods:GetStringHeight()return textheight(self)end
function methods:SetTextColor(...)self.tint={...}end
function methods:SetColorTexture(...)self.tint={...};self.colorTexture=true;return true end
function methods:SetVertexColor(...)self.tint={...};return true end
function methods:GetVertexColor()return unpack(n(self,"tint",{1,1,1,1}))end
function methods:SetAlpha(v)self.alpha=v;return true end
function methods:GetAlpha()return n(self,"alpha",1)end
function methods:SetTexture(file)self.texture=file;return true end
function methods:GetTexture()return rawget(self,"texture")end
function methods:GetTextureFilePath()return rawget(self,"texture")end
function methods:GetTextureFileID()return nil end
function methods:GetAtlas()return nil end
function methods:IsObjectLoaded()return true end
function methods:SetTexCoord(...)self.uv={...}end
function methods:SetSize(w,h)self.width,self.height=w,h end
function methods:SetWidth(w)self.width=w end
function methods:SetHeight(h)self.height=h end
function methods:GetWidth()local _,_,w=rect(self);return w/scale(self)end
function methods:GetHeight()local _,_,_,h=rect(self);return h/scale(self)end
function methods:ClearAllPoints()self.anchors={}end
function methods:SetPoint(point,a,b,c,d)
 local rel,relativePoint,x,y
 if type(a)=="table" then rel=a;relativePoint=type(b)=="string" and b or point;x=type(b)=="string" and c or b;y=type(b)=="string" and d or c
 else rel=assert(parent(self));relativePoint=point;x,y=a,b end
 local t={point=point,rel=rel,relpoint=relativePoint,x=x or 0,y=y or 0}
 local points=n(self,"anchors",{})
 for i,p in ipairs(points)do if p.point==point then points[i]=t;return end end
 points[#points+1]=t;self.anchors=points
end
function methods:GetPoint()local p=n(self,"anchors",{})[1];if p then return p.point,p.rel,p.relpoint,p.x,p.y end end
function methods:SetFontString(f)self.label=f end
function methods:GetFontString()return rawget(self,"label")end
function methods:SetBackdropColor(...)self.background={...}end
function methods:SetBackdropBorderColor(...)self.border={...}end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:GetScript(k)return self.scripts[k] end
function methods:HookScript(k,v)self.hooks[k]=self.hooks[k] or {};table.insert(self.hooks[k],v)end
function methods:Fire(k,...)if self.scripts[k] then self.scripts[k](self,...)end;for _,h in ipairs(self.hooks[k] or {})do h(self,...)end end
function methods:SetShown(v)if self.shown~=v then self.shown=v;self:Fire(v and "OnShow" or "OnHide")end end
function methods:Show()self:SetShown(true)end
function methods:Hide()self:SetShown(false)end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not parent(self) or parent(self):IsVisible())end
function methods:IsForbidden()return false end
function methods:IsProtected()return false end
function methods:CanBeAccessedInContext()return true end
function methods:GetFrameLevel()return n(self,"level",3)end
function methods:SetFrameLevel(v)self.level=v end
function methods:SetEnabled(v)self.enabled=v end
function methods:SetChecked(v)self.checked=v end
function methods:GetChecked()return rawget(self,"checked")end
function methods:SetMinMaxValues(a,b)self.minimum,self.maximum=a,b end
function methods:SetValue(v)self.sliderValue=v end
function methods:SetScrollChild(f)self.body=f;f:ClearAllPoints();f:SetPoint("TOPLEFT",self,"TOPLEFT",0,0)end
function methods:SetVerticalScroll(v)self.offset=v end
function methods:SetClipsChildren(v)self.clip=v end
local function frame(kind,name,owner)
 local f=setmetatable({kind=kind,name=name,parent=owner,shown=true,anchors={},scripts={},hooks={},children={}}, {__index=function(_,k)if k=="SetClipsChildren" and withoutClip then return nil end;return methods[k] or (type(k)=="string" and k:match("^[A-Z]") and noop or nil) end})
 if owner then owner.children[#owner.children+1]=f end
 if name then _G[name]=f end
 objects[#objects+1]=f
 return f
end
function methods:CreateFontString()return frame("Font",nil,self)end
function methods:CreateTexture(_,layer)return frame("Texture",nil,self)end
function methods:CreateLine()return frame("Line",nil,self)end
UIParent=frame("Root")
function CreateFrame(kind,name,p)return frame(kind,name,p or UIParent)end
UISpecialFrames={};SlashCmdList={};C_Timer={NewTicker=function()return {Cancel=noop}end}
function UnitClass()return "Mage","MAGE" end
function GetTime()return now end
function InCombatLockdown()return false end
local AT={db={enabled=true,gathererEnabled=false,gathererStyle="circle",gathererMarkerSize=112,gathererMarkerOffset=-58,settingsWindowWidth=settingW,settingsWindowHeight=settingH},char={}}
assert(loadfile(gatherPath))("NQT",AT)
assert(loadfile(optionsPath))("NQT",AT)
AT.GetGathererFeedStatus=function()return "Feed on - existing plates only",true end -- longest ordinary feed caption
AT.InitOptions()
SlashCmdList.NEXUSQUESTTOOLSETTINGS("")
local function button(label,owner)
 for _,o in ipairs(objects)do if o.kind=="Button" and rawget(o,"value")==label and (not owner or parent(o)==owner) then return o end end
end

local calls=0
AT.db.nexusAutoAcceptShared=false
AT.RefreshNexusSharedQuestAcceptance=function()calls=calls+1 end
assert(button("Nexus Quest")):Fire("OnClick")
local textRegion
for _,f in ipairs(objects)do
 if f.kind=="Font" and rawget(f,"value")=="Accept all Shared Quests from Nexus" then textRegion=f;break end
end
assert(textRegion,"Nexus Quest settings option is absent")
local check=parent(textRegion)
assert(check.kind=="CheckButton" and check:IsVisible(),"option not visible in Nexus page")
assert(not check:GetChecked(),"setting default not off")
check:SetChecked(true);check:Fire("OnClick")
assert(AT.db.nexusAutoAcceptShared==true and calls==1,"setting did not apply immediately")
check:SetChecked(false);check:Fire("OnClick")
assert(AT.db.nexusAutoAcceptShared==false and calls==2,"setting did not turn off")
local _,bottom,_,height=rect(textRegion)
local _,topY,_,topH=rect(check)
assert(bottom+height<=topY+topH+30 and bottom>=topY-30,"label layout too tall")
print("PASS actual Nexus Quest settings checkbox and immediate refresh at",screenW,screenH)

local warnings=0
AT.db.groupEscortConfirm=true
AT.RefreshEscortConfirm=function()warnings=warnings+1 end
assert(button("General")):Fire("OnClick")
local label,near
for _,f in ipairs(objects)do
 if f.kind=="Font" and rawget(f,"value")=="Escort and event quest warnings" then label=f end
 if f.kind=="Font" and rawget(f,"value")=="Enable LFG Filters" then near=f end
end
assert(label and near,"escort or neighboring LFG settings missing")
local check=parent(label)
assert(check.kind=="CheckButton" and check:IsVisible() and check:GetChecked(),"default-on warning control not visible/checked")
local x,y,w,h=rect(label);local a,b,c,d=rect(near)
assert(x>=a-1 and x+w<=a+c+1,"warning label horizontally escaped its column")
assert(y>=b+d-0.01 or b>=y+h-0.01,"warning label overlaps LFG label")
check:SetChecked(false);check:Fire("OnClick")
assert(AT.db.groupEscortConfirm==false and warnings==1)
check:SetChecked(true);check:Fire("OnClick")
assert(AT.db.groupEscortConfirm==true and warnings==2)
print("PASS actual escort and event warning label, default-on state and immediate toggle, no neighboring label overlap at",screenW,screenH)
