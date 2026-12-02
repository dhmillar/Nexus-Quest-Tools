-- Exercise every current settings control using the actual /nqt window.
local AT={db={enabled=true,minimapAngle=0,playerXPPercent=false,playerXPPercentSize=12},char={}}
UISpecialFrames={};SlashCmdList={}
C_Timer={NewTicker=function()end}
function UnitClass()return "Mage","MAGE" end
MenuUtil={CreateContextMenu=function()end}
local icons={[20217]=1,[19740]=2,[19742]=3,[19977]=4,[20911]=5}
C_Spell={GetSpellTexture=function(id)return icons[id] end}

local frames={}
local function frame(kind,name,parent)
 local f={kind=kind,name=name,parent=parent,hooks={},scripts={},shown=true}
 local function noop()end
 setmetatable(f,{__index=function()return noop end})
 function f:GetName()return self.name end
 function f:CreateFontString()
  local font=frame("Font",nil,self)
  self.fonts=rawget(self,"fonts") or {};table.insert(self.fonts,font)
  return font
 end
 function f:SetSize(w,h)self.width,self.height=w,h end
 function f:SetFont(font,n,flags)self.font={font,n,flags}end
 function f:GetFont()return "Fonts/FRIZQT__.TTF",13,"" end
 function f:SetWidth(w)self.width=w end
 function f:SetHitRectInsets(l,r,t,b)self.hit={l,r,t,b}end
 function f:SetFontString(region)self.label=region end
 function f:SetBackdropColor(...)self.background={...}end
 function f:CreateTexture()return frame("Texture")end
 function f:SetPoint(...) self.point={...} end
 function f:SetText(s)self.value=s end
 function f:GetText()return rawget(self,"value")end
 function f:GetStringWidth()return 120 end
 function f:GetWidth()return 1400 end
 function f:GetHeight()return 900 end
 function f:GetFrameLevel()return 3 end
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:HookScript(k,v)
  self.hooks[k]=self.hooks[k] or {}
  table.insert(self.hooks[k],v)
 end
 function f:Fire(k)
  if self.scripts[k] then self.scripts[k](self) end
  for _,h in ipairs(self.hooks[k] or {})do h(self) end
 end
 function f:SetShown(v)
  if self.shown==v then return end
  self.shown=v;self:Fire(v and "OnShow" or "OnHide")
 end
 function f:Show()self:SetShown(true)end
 function f:Hide()self:SetShown(false)end
 function f:IsShown()return self.shown end
 function f:SetEnabled(v)self.enabled=v end
 function f:SetScale(v)self.scale=v end
 function f:SetMinMaxValues(lo,hi)self.min,self.max=lo,hi end
 function f:GetChecked()return rawget(self,"checked") end
 function f:SetChecked(v)self.checked=v end
 function f:SetMotionScriptsWhileDisabled(v)self.motionDisabled=v end
 return f
end
UIParent=frame("Root");Minimap=frame("Minimap")
function CreateFrame(kind,name,parent)
 local f=frame(kind,name,parent)
 table.insert(frames,f)
 return f
end
GameTooltip={lines={}}
function GameTooltip:SetOwner(frame)self.owner=frame;self.lines={}end
function GameTooltip:SetText(s)assert(type(s)=="string" and #s>0);self.title=s end
function GameTooltip:AddLine(s)assert(type(s)=="string" and #s>10);table.insert(self.lines,s)end
function GameTooltip:IsOwned(frame)return self.owner==frame end
function GameTooltip:Show()self.shown=true end
function GameTooltip:Hide()self.shown=false;self.owner=nil end
assert(loadfile("NQT/SmartBuff.lua"))("NQT",AT)
assert(loadfile("NQT/Options.lua"))("NQT",AT)
local updates=0
AT.RefreshPlayerXPBar=function() updates=updates+1 end
AT.InitOptions()
SlashCmdList.NEXUSQUESTTOOLSETTINGS("")

local function under(f,name)
 while f do
  if f.name==name then return true end
  f=rawget(f,"parent")
 end
end
local function button(label,owner)
 for _,f in ipairs(frames) do
  if f.kind=="Button" and f:GetText()==label and (not owner or f.parent==owner) then return f end
 end
end
local general=assert(button("General"));general:Fire("OnClick")
local checkbox,slider
for _,f in ipairs(frames) do
    if f.kind=="CheckButton" or f.kind=="Slider" then
        f:Fire("OnEnter")
        if GameTooltip:IsOwned(f) and GameTooltip.title=="Show XP Bar Percentage" then checkbox=f end
        if GameTooltip:IsOwned(f) and GameTooltip.title=="XP percentage text size" then slider=f end
        f:Fire("OnLeave")
    end
end
assert(checkbox and slider and checkbox.parent==slider.parent and checkbox.parent:IsShown(),"both controls on General")
assert(slider.min==8 and slider.max==28,"text size range")
assert(checkbox:GetChecked()==false,"initially disabled")
local before=updates
checkbox:SetChecked(true);checkbox:Fire("OnClick")
assert(AT.db.playerXPPercent and updates==before+1,"toggle applies immediately")
slider.scripts.OnValueChanged(slider,21)
assert(AT.db.playerXPPercentSize==21 and updates==before+2,"size slider applies immediately")
checkbox:SetChecked(false);checkbox:Fire("OnClick")
assert(not AT.db.playerXPPercent and updates==before+3,"toggle off restores immediately")
print("PASS exact NQT General XP display options")
