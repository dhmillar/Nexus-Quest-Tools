-- A legacy profile with map pins enabled must not create any zone markers.
local AT={db={enabled=true,showQuestMapPins=true,showObservedQuestGivers=true}}
local parents={}
local nativePin={shown=true}
local hovering, stitched=false,false
WorldMapFrame={IsVisible=function()return true end}
local view={IsMouseOver=function()return hovering end,GetNormalizedCursorPosition=function()return .3,.4 end,
 GetFrameLevel=function()return 4 end}
WorldMapFrame.ScrollContainer=view
WorldMapFrame.GetCanvas=function()error("cursor module must not inspect or draw on the zone art")end
WorldMapFrame.EnumeratePinsByTemplate=function()error("the addon must not touch native pins")end
OpenMapAPI={IsStitched=function()return stitched end}
Minimap={}
function CreateFrame(_,_,parent)
 local f={parent=parent}
 parents[#parents+1]=f
 local t={SetAllPoints=function()end,SetColorTexture=function()end,SetPoint=function()end,
  SetText=function(self,s)self.value=s end}
 for _, k in ipairs({"SetSize","EnableMouse","SetPoint","SetFrameLevel"}) do f[k]=function()end end
 function f:SetScript(_,tick)self.tick=tick end
 function f:CreateTexture()return t end
 function f:CreateFontString()return t end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 return f
end
assert(loadfile("NQT/MapCoordinates.lua"))("NQT",AT)
assert(not AT.InitQuestMapPins and not AT.GetStandaloneMapPins)
AT.InitMapCoordinates()
local tick=parents[1].tick
tick(nil,.4);assert(#parents==1)
hovering=true
tick(nil,.4)
assert(#parents==2 and parents[2].parent==view and parents[2].text.value=="Cursor: 30.0, 40.0")
stitched=true;tick(nil,.4);assert(not parents[2].shown)
stitched=false;AT.db.enabled=false;tick(nil,.4);assert(not parents[2].shown)
assert(nativePin.shown)
local toc=assert(io.open("NQT/NQT.toc")):read("*a")
assert(toc:find("MapCoordinates.lua",1,true) and not toc:find("QuestMapPins.lua",1,true))
local options=assert(io.open("NQT/Options.lua")):read("*a")
assert(not options:find("showQuestMapPins",1,true))
print("PASS migrated profiles create no map POI frames or native-pin hooks; cursor-only overlay preserved")