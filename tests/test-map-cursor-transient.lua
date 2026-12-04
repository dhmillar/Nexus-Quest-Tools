local AT={db={enabled=true}}
local tick,label,creates,reads= nil,nil,0,0
local rootMode,viewMode="ok","ok"
local function nop()end
local function guard(v) if v=="throw" then error("permission getter failed") elseif v=="unknown" then return nil end return v=="forbidden" end
local function makeView(x)
  return {IsForbidden=function()return guard(viewMode)end,
     IsMouseOver=function()reads=reads+1;return true end,
     GetNormalizedCursorPosition=function()reads=reads+1; return x,.35 end,
     GetFrameLevel=function()return 7 end}
end
local v1,v2=makeView(.25),makeView(.62)
local root={IsForbidden=function()return guard(rootMode)end,IsVisible=function()reads=reads+1;return true end,ScrollContainer=v1}
function CreateFrame(_,_,parent)
 if not parent then return {SetScript=function(_,_,cb)tick=cb end} end
 creates=creates+1
 label={parent=parent,shown=true,SetSize=nop,EnableMouse=nop,SetFrameLevel=nop,ClearAllPoints=nop,
   SetParent=function(self,p)self.parent=p end,SetPoint=function(self,_,p)self.anchor=p end,
   Hide=function(self)self.shown=false end,Show=function(self)self.shown=true end,
   CreateTexture=function()return {SetAllPoints=nop,SetColorTexture=nop}end,
   CreateFontString=function()return {SetPoint=nop,SetText=function(_,s)label.content=s end}end}
 return label
end
assert(loadfile("NQT/MapCoordinates.lua"))("NQT",AT)
AT.InitMapCoordinates()
local function update() tick(nil,.4) end
WorldMapFrame=root;update();assert(label.shown and label.content=="Cursor: 25.0, 35.0" and creates==1)
for _,phase in ipairs({"unknown","throw","forbidden"}) do
 rootMode=phase;reads=0;update();assert(reads==0 and not label.shown,"unsafe map root was probed: "..phase)
 rootMode="ok";viewMode=phase;reads=0;update();assert(reads==1 and not label.shown,"unsafe scroll container was probed: "..phase)
 viewMode="ok";update();assert(label.shown,"readable map did not recover")
end
for _,sentinel in ipairs({true,1,setmetatable({},{__index=function()error("not ready")end})}) do
 WorldMapFrame=sentinel;reads=0;update();assert(reads==0 and not label.shown)
end
WorldMapFrame=root;root.ScrollContainer=v2;update()
assert(creates==1 and label.shown and label.content=="Cursor: 62.0, 35.0" and label.parent==v2 and label.anchor==v2,"label must move to the new viewport without accumulating frames")
local pad=false
AT.IsOpenMapPadSurfaceActive=function()return pad end
pad=true;reads=0;update();assert(reads==0 and not label.shown)
pad=false;OpenMapAPI={IsStitched=function()return true end};reads=0;update();assert(reads==0 and not label.shown)
OpenMapAPI=nil;AT.db.enabled=false;reads=0;update();assert(reads==0 and not label.shown)
AT.db.enabled=true;update();assert(label.shown and creates==1)
print("PASS map cursor skips unreadable roots/viewports and reanchors without duplicate frames")
