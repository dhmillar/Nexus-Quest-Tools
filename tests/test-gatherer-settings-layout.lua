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
assert(button("Gatherer")):Fire("OnClick")
local style=assert(button("Bouncing arrow"))
local page=parent(style);local viewport=parent(page);local container=parent(viewport)
assert(page:IsVisible())
local function bounds(o)
 local x,y,w,h=rect(o);local px,py=rect(page);local z=scale(page)
 return {(x-px)/z,(y-py)/z,w/z,h/z}
end
local function inside(a,b,pad)
 pad=pad or 0
 return a[1]>=b[1]+pad-.01 and a[2]>=b[2]+pad-.01 and a[1]+a[3]<=b[1]+b[3]-pad+.01 and a[2]+a[4]<=b[2]+b[4]-pad+.01
end
local function overlap(a,b)
 return math.min(a[1]+a[3],b[1]+b[3])-math.max(a[1],b[1])>.01 and math.min(a[2]+a[4],b[2]+b[4])-math.max(a[2],b[2])>.01
end
local cardNames={"Gathering","Marker Style","Live Preview","Object Filters","How It Works"}
local cards={}
for _,o in ipairs(page.children)do
 if o.kind=="Texture" then
  local r=bounds(o)
  if rawget(o,"colorTexture") and (math.abs(r[3]-550)<.01 or math.abs(r[3]-273)<.01 or math.abs(r[3]-267)<.01) and r[4]>60 then cards[#cards+1]=r end
 end
end
assert(#cards==5,"actual card backdrops")
local groups={}
local function add(name,group,o)
 local r=bounds(o);groups[#groups+1]={name=name,group=group,box=r}
 check(inside(r,cards[group],2),name.." outside "..cardNames[group])
 return r
end
local function text(label)
 for _,o in ipairs(objects)do
  if o.kind=="Font" and rawget(o,"value")==label then
   local a=o;while a and a~=page do a=parent(a)end
   if a==page then return o end
  end
 end
end
for _,label in ipairs({"Enable Gatherer","Route Overlays"})do
 local t=assert(text(label));add(label.." hitbox",1,parent(t));add(label,1,t)
end
local styles={"Bouncing arrow",button("Circle",page) and "Circle" or "Red circle",button("Triangle",page) and "Triangle" or "Green triangle"}
local function descendants(o,fn)
 for _,c in ipairs(o.children)do fn(c);descendants(c,fn)end
end
for i,label in ipairs(styles)do
 local b=assert(button(label,page));local buttonBox=add(label.." button",2,b)
 local labelBox=bounds(assert(b:GetFontString()));groups[#groups+1]={name=label.." caption",group=2,box=labelBox};check(inside(labelBox,buttonBox,2),label.." caption outside button")
 local art={};descendants(b,function(o)if o.kind=="Texture" and type(rawget(o,"texture"))=="string" and o.texture:match("Gatherer")then art[#art+1]=o end end)
 assert(#art==3,"real 132px Gatherer atlas layers expected: "..label.." got "..#art)
 for j,o in ipairs(art)do
  local r=bounds(o);groups[#groups+1]={name=label.." atlas "..j,group=2,box=r}
  check(inside(r,buttonBox,2),label.." atlas spills beyond selector")
  check(not overlap(r,labelBox),label.." atlas overlaps its caption")
 end
end
for _,label in ipairs({"Arrow color","Circle color","Triangle color"})do
 local b=assert(button(label,page));local r=add(label,2,b)
 local labelBox=bounds(b:GetFontString());groups[#groups+1]={name=label.." caption",group=2,box=labelBox};check(inside(labelBox,r,2),label.." caption outside button")
end
for _,label in ipairs({"Marker size: 112 px","Vertical position: -58 px"})do
 local t=assert(text(label));add(label,2,t)
end
for _,o in ipairs(page.children)do if o.kind=="Slider" then add("appearance slider",2,o)end end
local preview
for _,o in ipairs(page.children)do if o.kind=="Frame" and n(o,"background",false) and math.abs(n(o,"width",0)-257)<5 then preview=o;break end end
assert(preview,"live preview card")
local previewBox=add("live preview surface",3,preview)
local visual=preview.children[1];assert(visual,"actual live preview")
check(inside(bounds(visual),previewBox,2),"actual live preview frame exceeds card")
descendants(visual,function(o)
 if o.kind=="Texture" and type(rawget(o,"texture"))=="string" then
  local r=bounds(o);groups[#groups+1]={name=o.texture:match("Gatherer") and "preview atlas" or "preview herb",group=3,box=r}
  check(inside(r,previewBox,1),"default live-preview artwork outside surface")
 end
end)
add("Sample node · scaled preview",3,assert(text("Sample node · scaled preview")))
for _,s in ipairs({"Also highlight active quest objects","Also highlight lootable objects","Request native object feed"})do
 local t=assert(text(s));add(s.." hitbox",4,parent(t));add(s,4,t)
end
local feed=assert(text("Feed on - existing plates only"));add("feed status",4,feed)
local align=text("Adjust vertical position to align the marker with the node.") or text("Align the marker with the node")
check(not overlap(bounds(feed),bounds(align)),"status/hint collision");add("alignment hint",4,align)
for _,s in ipairs({"One native Interact target at a time, within about 15 yards.","Does not gather automatically or draw over NPCs.","If Lueur is loaded, Gatherer uses the existing feed; both effects may appear."})do add(s,5,assert(text(s)))end
local content=bounds(page);local viewH=viewport:GetHeight();local maximum=math.max(0,content[4]-viewH)
if settingH>=592 then
 for i=1,4 do check(cards[i][2]+cards[i][4]<=viewH+.01,cardNames[i].." needs scrolling despite standard-size settings window")end
end
for _,r in ipairs(cards)do check(r[1]+r[3]<=content[3]+.01 and r[2]+r[4]<=content[4]+.01,"card outside body")end
local scrollbar
for _,o in ipairs(container.children)do if o.kind=="Slider" then scrollbar=o end end
assert(scrollbar)
check(math.abs(n(scrollbar,"maximum",0)-math.max(1,maximum))<.01,"scrollbar range incorrect")
scrollbar:Fire("OnValueChanged",maximum)
check(math.abs(n(viewport,"offset",0)-maximum)<.01,"scrollbar cannot reach bottom")
check(cards[5][2]+cards[5][4]-maximum<=viewH+.01,"last card remains clipped at maximum scroll")
for _,item in ipairs(groups)do check(item.box[1]>=0 and item.box[1]+item.box[3]<=content[3]+.01,"content overflow "..item.name)end
if output then
 local f=assert(io.open(output,"w"));f:write("C\t",content[3],"\t",content[4],"\t",viewH,"\n")
 for i,r in ipairs(cards)do f:write("B\t",cardNames[i],"\t",table.concat(r,"\t"),"\n")end
 for _,r in ipairs(groups)do f:write("O\t",r.name,"\t",table.concat(r.box,"\t"),"\n")end
 f:close()
end
if #failures>0 then error(table.concat(failures,"\n"))end
local triangle=assert(button(styles[3],page));triangle:Fire("OnClick")
check(AT.db.gathererStyle=="triangle" and triangle.nqtSelected==true,"style selector does not apply preference")
local checkbox=parent(assert(text("Route Overlays")));checkbox:SetChecked(true);checkbox:Fire("OnClick")
check(AT.db.gathererRouteOverlays==true,"route overlay checkbox did not apply preference")
for _,o in ipairs(page.children)do if o.kind=="Slider" and n(o,"minimum",0)==64 then o:Fire("OnValueChanged",160) end end
check(AT.db.gathererMarkerSize==160,"size slider did not update live-preview appearance")
check(page:IsVisible() and triangle:IsVisible(),"changes displaced the selected page")
local count=0
local function intersect(a,b)
 local x,y=math.max(a[1],b[1]),math.max(a[2],b[2])
 return {x,y,math.max(0,math.min(a[1]+a[3],b[1]+b[3])-x),math.max(0,math.min(a[2]+a[4],b[2]+b[4])-y)}
end
for _,key in ipairs({"arrow","circle","triangle"})do
 assert(AT.SetGathererStyle(key))
 for _,size in ipairs({64,160})do for _,offset in ipairs({-110,40})do for _,t in ipairs({math.pi/12,math.pi/4})do
  now=t;AT.db.gathererMarkerSize=size;AT.db.gathererMarkerOffset=offset;AT.RefreshGathererAppearance()
  local shown=0
  descendants(visual,function(o)
   if o.kind=="Texture" and o:IsVisible() and type(rawget(o,"texture"))=="string" and o.texture:match("Gatherer") then
    shown=shown+1;local r=bounds(o);local a=parent(o)
    while a and a~=page do if rawget(a,"clip") then r=intersect(r,bounds(a))end;a=parent(a)end
    check(r[3]==0 or r[4]==0 or inside(r,previewBox,0),"extreme live art leaks outside preview card: "..key.." "..size.." "..offset)
   end
  end)
  check(shown==3,"extreme preview must have three active atlas layers")
  count=count+1
 end end end
end
check(count==24,"extreme preview cases incomplete")
if #failures>0 then error(table.concat(failures,"\n"))end
print(("PASS actual Gatherer settings: %dx%d viewport, window %dx%d, %s offsets; %d measured regions, page %.0fx%.0f, max scroll %.0f"):format(screenW,screenH,settingW,settingH,scaleOffsets and "scaled" or "relative",#groups,content[3],content[4],maximum))
print("PASS 24 live-preview extreme placements; clipping "..(withoutClip and "unavailable fallback" or "enabled"))
