-- Exercise every current settings control using the actual /nqt window.
local AT={db={enabled=true,minimapAngle=0},char={}}
UISpecialFrames={};SlashCmdList={}
C_Timer={NewTicker=function()end}
function UnitClass()return "Mage","MAGE" end
MenuUtil={CreateContextMenu=function()end}
local frames={}
local function frame(kind,name,parent)
 local f={kind=kind,name=name,parent=parent,hooks={},scripts={},shown=true}
 local function noop()end
 setmetatable(f,{__index=function()return noop end})
 function f:GetName()return self.name end
 function f:CreateFontString()return frame("Font")end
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
local classes=assert(button("Classes"))
classes:Fire("OnClick")
local smart=assert(button("Smart Buff"))
local hunter=assert(button("Hunter",smart.parent))
local paladin=assert(button("Paladin",smart.parent))
local warlock=assert(button("Warlock",smart.parent))
assert(smart.point[2]<hunter.point[2] and hunter.point[2]<paladin.point[2] and paladin.point[2]<warlock.point[2])
assert(smart.nqtSelected and not hunter.nqtSelected and not paladin.nqtSelected and not warlock.nqtSelected)
local macro=assert(button("Place Smart Buff macro"))
local blessings=assert(button("Blessing assignments"))
local stone=assert(button("Weapon stone: Off"))
local function selected(tab,shown,hidden)
 tab:Fire("OnClick");assert(tab.nqtSelected)
 for _,control in ipairs(shown) do assert(control.parent:IsShown()) end
 for _,control in ipairs(hidden) do assert(not control.parent:IsShown()) end
end
selected(paladin,{blessings},{stone,macro})
blessings:Fire("OnClick")  -- a mage can open the real blessing editor
local blessingControl
for _,f in ipairs(frames) do
 if f.kind=="Button" and under(f,"NQTBlessingSetup") then
  f:Fire("OnEnter")
  if GameTooltip.title=="MAGE blessing" then blessingControl=f end
  f:Fire("OnLeave")
 end
end
assert(blessingControl,"Paladin setup opened from a Mage")
button("General"):Fire("OnClick")
local counts,buff={},0
local serviceToggle
local captions,optionsByName={},{}
local settingsFrame,rankTab,dungeonsTab
for _,f in ipairs(frames) do
    if f.name=="AutoTrackOptionsFrame" then settingsFrame=f end
    if f.kind=="Button" and f:GetText()=="Rank Quest" then rankTab=f end
    if f.kind=="Button" and f:GetText()=="Dungeons" then dungeonsTab=f end
end
assert(settingsFrame and settingsFrame.scale==1.3 and rankTab)
for _,f in ipairs(frames)do
 if f.kind=="Button" or f.kind=="CheckButton" or f.kind=="EditBox" or f.kind=="Slider" then
  if under(f,"AutoTrackOptionsFrame") or under(f,"NQTBlessingSetup") then
   assert(f.motionDisabled==true)
   f:Fire("OnEnter")
   assert(GameTooltip.shown and GameTooltip:IsOwned(f) and #GameTooltip.lines==1)
   captions[GameTooltip.title]=GameTooltip.lines[1]
   if f.kind=="CheckButton" then optionsByName[GameTooltip.title]=f end
   if GameTooltip.title=="Enable Nearby Services Window" then serviceToggle=f end
   f:Fire("OnHide");assert(not GameTooltip.shown)
   f:Fire("OnEnter");f:Fire("OnLeave");assert(not GameTooltip.shown)
   if under(f,"NQTBlessingSetup") then buff=buff+1 else counts[f.kind]=(counts[f.kind] or 0)+1 end
  end
 end
end
assert(counts.CheckButton>=25 and counts.Slider==9 and counts.EditBox==1 and counts.Button>=20 and buff>=12, table.concat({counts.CheckButton, counts.Slider, counts.EditBox, counts.Button, buff},","))
assert(captions["Show my position"] and captions["Mute target macro sounds"] and captions["Saved overrides"])
assert(captions["Place primary macro"]:find("current enemy",1,true))
local resets=0
function AT.ResetTownServicesPosition()resets=resets+1 end
assert(serviceToggle)
serviceToggle:SetChecked(true);serviceToggle:Fire("OnClick");assert(resets==1)
serviceToggle:SetChecked(false);serviceToggle:Fire("OnClick");assert(resets==1)
serviceToggle:SetChecked(true);serviceToggle:Fire("OnClick");assert(resets==2)
local moved={"Automatically focus the closest quest","Untrack ready-to-turn-in quests","Show minimap walking route"}
for _,name in ipairs(moved) do assert(not optionsByName[name].parent:IsShown(),"no moved setting in General") end
rankTab:Fire("OnClick")
for _,name in ipairs(moved) do assert(optionsByName[name].parent:IsShown(),"settings accessible in Rank Quest") end
assert(not serviceToggle.parent:IsShown())
assert(dungeonsTab)
dungeonsTab:Fire("OnClick")
assert(not captions["Open Dungeon Map"] and not captions["Minimap check"])
for _, f in ipairs(frames) do
    assert(f:GetText()~="Open Dungeon Map" and f:GetText()~="Minimap check")
end
for _, name in ipairs({"Show minimap on dungeon map","Boss Target Marking","Also ping the boss"}) do
    assert(optionsByName[name].parent:IsShown(),name.." remains available in Dungeons")
end
local minimapReport
function AT.Say(message)minimapReport=message end
function AT.CheckDungeonMinimapRender()return "Minimap diagnostic report" end
SlashCmdList.NEXUSQUESTTOOLSETTINGS("minimap")
assert(minimapReport=="Minimap diagnostic report","slash diagnostic still works")
print("PASS Dungeons buttons removed, other controls and slash diagnostic preserved")
settingsFrame:Hide()
UIParent.GetWidth=function()return 900 end
UIParent.GetHeight=function()return 700 end
SlashCmdList.NEXUSQUESTTOOLSETTINGS("")
assert(math.abs(settingsFrame.scale-876/800)<.0001,"scale caps to the actual available screen")
print("PASS settings help coverage, Rank Quest option placement, 130% sizing and small-screen cap")

classes:Fire("OnClick")
selected(hunter,{optionsByName["Hunter Deadzone"],optionsByName["Pet Bar"]},{macro,blessings,stone})
local bowPreview=assert(button("Preview / Move",optionsByName["Hunter Deadzone"].parent))
local bow=false
function AT.IsHunterDeadzonePreview()return bow end
function AT.SetHunterDeadzonePreview(show)bow=show end
bowPreview:Fire("OnClick");assert(bow)
selected(warlock,{stone},{macro,blessings,optionsByName["Pet Bar"]})
assert(not bow,"changing tabs exits the preview")
local picks={}
MenuUtil.CreateContextMenu=function(owner,init)
    assert(owner==stone)
    init(owner,{CreateTitle=function()end, CreateRadio=function(_,name,selected,click)
        picks[name]={selected=selected,click=click}
    end})
end
stone:Fire("OnClick")
assert(picks.Off.selected() and not picks.Spellstone.selected() and not picks.Firestone.selected())
picks.Spellstone.click();assert(picks.Spellstone.selected() and stone:GetText()=="Weapon stone: Spellstone")
picks.Firestone.click();assert(AT.db.smartBuffWarlockStone=="firestone" and not AT.char.smartBuffWarlockStone)
picks.Off.click();assert(stone:GetText()=="Weapon stone: Off")
print("PASS Classes tab order and visibility, real non-class access, Warlock selector, and preview cleanup")
