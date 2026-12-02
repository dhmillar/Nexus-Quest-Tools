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
local rank=assert(button("Rank Quest"));rank:Fire("OnClick")
local route,closest
for _,f in ipairs(frames) do
    if f.kind=="CheckButton" then
        f:Fire("OnEnter")
        if GameTooltip:IsOwned(f) and GameTooltip.title=="Routing Engine" then route=f end
        if GameTooltip:IsOwned(f) and GameTooltip.title=="Automatically focus the closest quest" then closest=f end
        f:Fire("OnLeave")
    end
end
assert(route and closest and route~=closest and route.parent==closest.parent and route.parent:IsShown(),"separate routing and auto-focus controls in Rank Quest")
AT.db.autoFocus=true; AT.db.showQuestRoute=true
route:SetChecked(false);route:Fire("OnClick")
assert(not AT.db.showQuestRoute and AT.db.autoFocus,"disable engine without disabling closest quest selection")
closest:SetChecked(false);closest:Fire("OnClick")
assert(not AT.db.showQuestRoute and not AT.db.autoFocus,"closest toggle does not re-enable routing")
route:SetChecked(true);route:Fire("OnClick")
assert(AT.db.showQuestRoute and not AT.db.autoFocus,"manual routing works independently of auto-focus")
print("PASS Routing Engine and Automatically focus the closest quest are independent settings")
