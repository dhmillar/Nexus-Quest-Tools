-- Exercise every current settings control using the actual /nqt window.
local AT={db={enabled=true,minimapAngle=0},char={}}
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
local window
local base
for _,f in ipairs(frames) do
 if f.name=="NQTBlessingSetup" then window=f end
 if f.name=="AutoTrackOptionsFrame" then base=f end
end
assert(window:IsShown() and window.width==base.width and window.height==base.height and window.scale==base.scale)
assert(table.concat(window.background,",")==table.concat(base.background,","))
assert(blessingControl:GetText():find("|T3:20:20:0:0|t",1,true))
local menu
MenuUtil.CreateContextMenu=function(_,init)
 menu={}
 init(nil,{CreateTitle=function()end,CreateButton=function(_,label,cb)menu[label]=cb end})
end
blessingControl:Fire("OnClick")
for _,id in pairs(icons) do
 local found=false
 for label in pairs(menu) do if label:find("|T"..id..":16:16:0:0|t",1,true) then found=true end end
 assert(found,"every real blessing menu choice is illustrated")
end
menu["|T1:16:16:0:0|t  Blessing of Kings"]()
assert(AT.GetSmartBuffAssignment("MAGE")=="kings" and blessingControl:GetText():find("|T1:20",1,true))
blessingControl:Fire("OnClick");menu["Reset to default"]()
assert(AT.GetSmartBuffAssignment("MAGE")=="wisdom")
local input, choose, saved
for _,f in ipairs(frames) do
 if under(f,"NQTBlessingSetup") then
  if f.kind=="EditBox" then input=f end
  if f:GetText()=="Choose blessing" then choose=f end
  if f:GetText()=="Saved overrides" then saved=f end
 end
end
input:SetText("Arden Vale");input:Fire("OnTextChanged");choose:Fire("OnClick")
menu["|T2:16:16:0:0|t  Blessing of Might"]()
assert(AT.GetSmartBuffAssignment(nil,"Arden Vale")=="might")
local function hasOverrideText(needle)
 for _,font in ipairs(input.parent.fonts) do
  local caption=font:GetText()
  if caption and caption:find(needle,1,true) then return true end
 end
end
assert(hasOverrideText("|T2:22:22:0:0|t"))
input:SetText("");input:Fire("OnTextChanged");assert(hasOverrideText("Using class default"))
saved:Fire("OnClick");menu["|T2:16:16:0:0|t  Arden Vale  |  Blessing of Might"]()
assert(input:GetText()=="Arden Vale" and hasOverrideText("|T2:22:22:0:0|t"))
choose:Fire("OnClick");menu["Reset to class default"]()
assert(not AT.GetSmartBuffAssignment(nil,"Arden Vale") and hasOverrideText("Using class default"))
assert(button("X",window)):Fire("OnClick");assert(not window:IsShown())
print("PASS shared blessing window shell, spell icons, class defaults, and save/load/reset named overrides")
button("General"):Fire("OnClick")
local counts,buff={},0
local serviceToggle
local captions,optionsByName,controlsByName={},{},{}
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
   controlsByName[GameTooltip.title]=f
   if f.kind=="CheckButton" then optionsByName[GameTooltip.title]=f end
   if GameTooltip.title=="Enable Nearby Services Window" then serviceToggle=f end
   f:Fire("OnHide");assert(not GameTooltip.shown)
   f:Fire("OnEnter");f:Fire("OnLeave");assert(not GameTooltip.shown)
   if under(f,"NQTBlessingSetup") then buff=buff+1 else counts[f.kind]=(counts[f.kind] or 0)+1 end
  end
 end
end
local xpModule=io.open("NQT/PlayerXPBar.lua","rb")
local hasXP=xpModule~=nil
if xpModule then xpModule:close() end
local xpToggle=optionsByName["Show XP Bar Percentage"]
local xpSlider=controlsByName["XP percentage text size"]
assert((xpToggle~=nil)==hasXP and (xpSlider~=nil)==hasXP,"both XP controls and tooltips match the package")
if hasXP then
    assert(xpToggle.kind=="CheckButton" and xpSlider.kind=="Slider" and xpSlider.min==8 and xpSlider.max==28)
end
assert(counts.CheckButton>=25 and counts.Slider==(hasXP and 11 or 10) and counts.EditBox==3 and counts.Button>=20 and buff>=12, table.concat({counts.CheckButton, counts.Slider, counts.EditBox, counts.Button, buff},","))
assert(captions["Show my position"] and captions["Mute target macro sounds"] and captions["Saved overrides"])
assert(captions["Place primary macro"]:find("current enemy",1,true))
assert(not controlsByName["Vendor name"] and controlsByName["Vendor icon"] and captions["Vendor Icons"]:find("fixed-size NPC names",1,true))
assert(not optionsByName["Overhead Quest Icons"] and not controlsByName["Quest icon"])
assert(optionsByName["Enable Companion"],"restore the Companion settings tab and toggle")
assert(not optionsByName["Friendly NPC Names"] and not optionsByName["Compact NPC names"])
local npcSlider=controlsByName["NPC Name Scale"]
assert(npcSlider and npcSlider.min==7 and npcSlider.max==24)
npcSlider.scripts.OnValueChanged(npcSlider,13)
assert(AT.db.friendlyNPCNameSize==13)
local friendlySlider=controlsByName["Name size"]
assert(friendlySlider.kind=="Slider" and friendlySlider.min==0 and friendlySlider.max==26)
AT.db.friendlyNames=true;AT.db.friendlyBars=true
friendlySlider.scripts.OnValueChanged(friendlySlider,0)
assert(AT.db.friendlyNameSize==0 and AT.db.friendlyNames and AT.db.friendlyBars)
local resets=0
function AT.ResetTownServicesPosition()resets=resets+1 end
assert(serviceToggle)
serviceToggle:SetChecked(true);serviceToggle:Fire("OnClick");assert(resets==1)
serviceToggle:SetChecked(false);serviceToggle:Fire("OnClick");assert(resets==1)
serviceToggle:SetChecked(true);serviceToggle:Fire("OnClick");assert(resets==2)
local routingLabel=optionsByName["Routing Engine"] and "Routing Engine" or "Show minimap walking route"
local moved={"Automatically focus the closest quest","Untrack ready-to-turn-in quests",routingLabel,"Suggest flights and ferries"}
for _,name in ipairs(moved) do assert(not optionsByName[name].parent:IsShown(),"no moved setting in General") end
rankTab:Fire("OnClick")
for _,name in ipairs(moved) do assert(optionsByName[name].parent:IsShown(),"settings accessible in Rank Quest") end
assert(not serviceToggle.parent:IsShown())
local tracking={"Enable Rank Quest","Automatically focus the closest quest","Untrack ready-to-turn-in quests",routingLabel,"Suggest flights and ferries"}
local details={"Quest Party Progress","Announce quest completion in party chat","Mark leftover quest items in bags","Quest-starting item popup","Show item drop rates","Use Classic drop rates"}
local function checkColumn(names,x)
 local previous=0
 for _,name in ipairs(names)do
  local f=assert(optionsByName[name])
  local label=assert(f.fonts[1])
  assert(f.parent:IsShown() and f.point[2]==x and previous-f.point[3]>=30)
  assert(f.width==30 and f.height==30 and label.font[2]==11 and label.width==233)
  assert(x+f.width-f.hit[2]<=586)
  assert(x==307 or x+f.width-f.hit[2]<307,"left column does not steal clicks from the right")
  previous=f.point[3]
 end
end
checkColumn(tracking,14);checkColumn(details,307)
assert(rankTab.label.font[2]==12 and rankTab.width==146 and rankTab.height==42)
assert(input.font[2]==10)
assert(button("Bags")):Fire("OnClick")
for _,label in ipairs({"Lock Bag Items","Show Gear Item Levels"})do
 local ctrl=assert(optionsByName[label]);assert(ctrl.parent:IsShown())
end
assert(not optionsByName["Enable Rank Quest"].parent:IsShown())
assert(not optionsByName["Straight-Line Fallback"],"removed option must not be shown on any tab")
assert(optionsByName["Suggest flights and ferries"],"flight advice setting remains in Rank Quest")
print("PASS Rank Quest two-column bounds, checkbox interaction, and compact fonts without shrinking controls")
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
local petControls={}
for _,name in ipairs({"Pet Bar","Show %","Extended range","Pet Bar width","Pet Bar height","Friendly pet names","Add","Save list"}) do
 local control=assert(controlsByName[name],name)
 assert(control.parent==macro.parent,name.." belongs on Smart Buff")
 assert(control.point[3]>-429,name.." must fit in the shared tab")
 petControls[#petControls+1]=control
end
selected(smart,petControls,{optionsByName["Hunter Deadzone"],blessings,stone})
local petXP=assert(optionsByName["Pet XP Bar"])
assert(petXP.point[3]>-429 and controlsByName["Pet XP Bar"]==petXP)
selected(hunter,{optionsByName["Hunter Deadzone"],petXP},petControls)
local bowPreview=assert(button("Preview / Move",optionsByName["Hunter Deadzone"].parent))
local bow=false
function AT.IsHunterDeadzonePreview()return bow end
function AT.SetHunterDeadzonePreview(show)bow=show end
bowPreview:Fire("OnClick");assert(bow)
selected(warlock,{stone},{macro,blessings,optionsByName["Pet Bar"]})
assert(not bow,"changing tabs exits the preview")
local low=assert(optionsByName["Low Ammo Icon"])
local near=assert(optionsByName["Nearby Ammo Vendor Alert"])
local lowInput=assert(controlsByName["Low Ammo Icon threshold"])
local nearInput=assert(controlsByName["Ammo Vendor threshold"])
local ammoScale=assert(controlsByName["Icon size"])
selected(hunter,{low,near,lowInput,nearInput,ammoScale},petControls)
assert(lowInput:GetText()=="200" and nearInput:GetText()=="400")
for _,f in ipairs({low,near,lowInput,nearInput,ammoScale}) do
 assert(f.point[3]-f.height>=-439,"ammo controls keep within the Hunter panel")
end
local preview,lowRefresh,vendorRefresh=false,0,0
AT.HunterAmmo={IsPreview=function()return preview end, SetPreview=function(v)preview=v end, Refresh=function()lowRefresh=lowRefresh+1 end}
AT.RefreshHunterAmmoVendor=function()vendorRefresh=vendorRefresh+1 end
for _,f in ipairs({low,near}) do f:SetChecked(true);f:Fire("OnClick") end
assert(AT.db.hunterAmmoAlertEnabled and AT.db.hunterAmmoVendorEnabled)
lowInput:SetText("0");lowInput:Fire("OnEditFocusLost")
nearInput:SetText("729");nearInput:Fire("OnEditFocusLost")
ammoScale.scripts.OnValueChanged(ammoScale,146)
assert(AT.db.hunterAmmoAlertThreshold==0 and AT.db.hunterAmmoVendorThreshold==729 and AT.db.hunterAmmoAlertScale==146)
assert(lowRefresh==4 and vendorRefresh==3,"every committed change refreshes the proper warning")
local ammoPreview
for _,f in ipairs(frames) do if f~=bowPreview and f.kind=="Button" and f.parent==low.parent and f:GetText()=="Preview / Move" then ammoPreview=f end end
assert(ammoPreview):Fire("OnClick");assert(preview and ammoPreview:GetText()=="Done Moving")
selected(warlock,{stone},{low,near});assert(not preview)
print("PASS Hunter options, independent thresholds, scaling, preview entry point and cleanup")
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
button("Dungeon Finder"):Fire("OnClick")
local master=assert(optionsByName["Enable Dungeon Finder Tools"])
local home=assert(optionsByName["Enable Home Filter"])
local defaultTab=assert(button("Default tab: Group Browser"))
local defaultCategory=assert(button("Default category: Dungeons"))
assert(not home.enabled and not defaultTab:IsShown() and not defaultCategory:IsShown())
master:SetChecked(true);master:Fire("OnClick")
home:SetChecked(true);home:Fire("OnClick")
assert(defaultTab:IsShown() and defaultCategory:IsShown())
local homePicks={}
MenuUtil.CreateContextMenu=function(owner,init)
    homePicks={}
    init(owner,{CreateRadio=function(_,name,checked,click)homePicks[name]={checked=checked,click=click}end})
end
defaultCategory:Fire("OnClick")
assert(homePicks.Dungeons.checked() and homePicks["Quests & Zones"] and homePicks.Battlegrounds and homePicks.Custom)
homePicks["Quests & Zones"].click()
assert(AT.db.dungeonFinderHomeCategory=="quests" and defaultCategory:GetText()=="Default category: Quests & Zones")
defaultTab:Fire("OnClick")
assert(homePicks["Group Browser"].checked() and homePicks["Who List"])
homePicks["Create Listing"].click()
assert(AT.db.dungeonFinderHomeTab=="listing" and defaultTab:IsShown() and not defaultCategory:IsShown())
home:SetChecked(false);home:Fire("OnClick")
assert(not defaultTab:IsShown() and not defaultCategory:IsShown())
print("PASS Dungeon Finder home toggle, tab menus, conditional category menu, and saved settings")
