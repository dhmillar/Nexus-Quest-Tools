-- Exercise every current settings control using the actual /nqt window.
local AT={db={enabled=true,minimapAngle=0},char={}}
UISpecialFrames={};SlashCmdList={}
C_Timer={NewTicker=function()end}
function UnitClass()return "Paladin","PALADIN" end
MenuUtil={CreateContextMenu=function()end}
local frames={}
local function frame(kind,name,parent)
 local f={kind=kind,name=name,parent=parent,hooks={},scripts={},shown=true}
 local function noop()end
 setmetatable(f,{__index=function()return noop end})
 function f:GetName()return self.name end
 function f:CreateFontString()return frame("Font")end
 function f:CreateTexture()return frame("Texture")end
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
assert(AT.OpenSmartBuffSetup())
local function under(f,name)
 while f do
  if f.name==name then return true end
  f=rawget(f,"parent")
 end
end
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

do
    for _,f in ipairs(frames) do assert(f:GetText()~="Weapon stone: Off","other classes do not see the stone preference") end
    local W={db={enabled=true,minimapAngle=0},char={}}
    function UnitClass()return "Warlock","WARLOCK" end
    assert(loadfile("NQT/SmartBuff.lua"))("NQT",W)
    assert(loadfile("NQT/Options.lua"))("NQT",W)
    W.InitOptions()
    SlashCmdList.NEXUSQUESTTOOLSETTINGS("")
    local control
    for _,f in ipairs(frames) do if f:GetText()=="Weapon stone: Off" then control=f end end
    assert(control)
    control:Fire("OnEnter");assert(GameTooltip:IsOwned(control) and #GameTooltip.lines==1)
    local picks={}
    MenuUtil.CreateContextMenu=function(owner,init)
        assert(owner==control)
        init(owner,{CreateTitle=function()end, CreateRadio=function(_,name,selected,click)
            picks[name]={selected=selected,click=click}
        end})
    end
    control:Fire("OnClick")
    assert(picks.Off.selected() and not picks.Spellstone.selected() and not picks.Firestone.selected())
    picks.Spellstone.click();assert(picks.Spellstone.selected() and control:GetText()=="Weapon stone: Spellstone")
    picks.Firestone.click();assert(W.char.smartBuffWarlockStone=="firestone")
    picks.Off.click();assert(control:GetText()=="Weapon stone: Off")
    print("PASS Warlock-only weapon stone selector, help, and persistent exclusive choice")
end
