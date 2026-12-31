-- Actual .lua renderer internals; a public-native drawing adapter records
-- each native mutation, not just the final count. No actual client.
local root=arg[1] or "NQT"
local AT={db={enabled=true,showQuestRoute=true},char={}}
local records={};local hides,creates=0,0
local function nop()end
local function frame(parent,layer)
 local r={parent=parent,shown=true,alpha=1,layer=layer}
 function r:GetParent()return self.parent end
 function r:IsProtected()return false end
 function r:IsForbidden()return false end
 function r:CanBeAccessedInContext()return true end
 function r:IsShown()return self.shown end
 function r:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible()) end
 function r:GetAlpha()return self.alpha end
 function r:GetEffectiveAlpha()return self.alpha end
 function r:GetEffectiveScale()return 1 end
 function r:Show()self.shown=true end
 function r:Hide()if self.shown and self.layer then hides=hides+1 end;self.shown=false end
 function r:SetThickness(n)self.thick=n end
 function r:GetThickness()return self.thick end
 function r:SetColorTexture(...)end
 function r:SetStartPoint(p,h,x,y)self.start={p,h,x,y} end
 function r:SetEndPoint(p,h,x,y)self.finish={p,h,x,y} end
 function r:GetStartPoint()return unpack(self.start) end
 function r:GetEndPoint()return unpack(self.finish) end
 function r:CreateLine(_,l)creates=creates+1;return frame(self,l) end
 records[#records+1]=r
 return r
end
Minimap=frame();local mini=frame(Minimap)
WorldMapFrame=frame();local canvas=frame(WorldMapFrame);local world=frame(canvas)
local native=canvas
function WorldMapFrame:GetCanvas()return native end
function WorldMapFrame:GetMapID()return 19 end
if arg[2]=="openmap-own" then
    -- Model OpenMap's observed source contract: original scroll child
    -- alpha is zero, its own visible canvas holds the route. Load the
    -- real shared surface accessor in the tested package.
    native=frame(WorldMapFrame);native.alpha=0
    local mod={OwnViewOn=function()return true end,OwnCanvas=function()return canvas,1,200,"HIGH" end,
        DungeonViewShown=function()return false end}
    OpenMap={GetModule=function()return mod end}
    OpenMapAPI={major=1,version=7,Showing=function()return "stitched" end,
        IsStitched=function()return true end,ArtTopLevel=function()return 180 end}
    assert(loadfile(root.."/GatherRouteOverlays.lua"))("NQT",AT)
end
function UnitPosition()return 1,2,30,0 end
local function loadtest(file,shim)
 local f=assert(io.open(root.."/"..file..".lua","rb"));local s=f:read("*a");f:close()
 return assert(loadstring(s.."\n"..shim,"@"..file))("NQT",AT)
end
local path={current71542Graph=true,roadAware=false,waypoints={{map=19,x=.1,y=.2},{map=19,x=.9,y=.2}}}
local route=loadtest("Route", [[
return {
 init=function(host,path)
  frame,lines,currentPath,scopeQuest,selectionSource=host,{},path,3,"selected"
  watchedSwitch.ink.livePath=path;watchedSwitch.ink.peak=0;watchedSwitch.ink.allocated=0
 end,
 begin=function(p) currentPath=p;watchedSwitch.ink.begin(p) end,
 add=function(i,x,y,u,v)place(lineFor(i),x,y,u,v)end,
 commit=function(n)return watchedSwitch.ink.commit(n,function()return true end,true)end,
 settle=watchedSwitch.ink.settlePair,
 bank=function()return lines end,
}
]])
local map=loadtest("WorldRoute", [[
return {
 init=function(root,host)
  canvas,overlay,lines=host,root,{}
  lines.visibleHost=true
 end,
 prepare=function(p)
  lines.guard=nil
  if AT.routeInkPair then stockChartInk.stagePair(AT.routeInkPair,p) end
 end,
 stroke=function(i,a,b,c,d,p)
  return line(i,1000,1000,a,b,c,d,false,1,false,{0,1,0,1},p)
 end,
 reveal=function(n)
  for i=1,n do local r=lines[i];if not r.nqtShown then
    assert(stockChartInk.reveal(r.autoTrackGlow));assert(stockChartInk.reveal(r));r.nqtShown=true
  end end
 end,
 metadata=function(p)
  lines.walkPath,lines.walkQuest,lines.chart,lines.canvasHost,lines.chartW,lines.chartH,lines.mapHost=p,3,19,canvas,1000,1000,WorldMapFrame
 end,
 advance=stockChartInk.advanceLeading or function(path,n)
  local r=lines.leading
  if r then local x,y=lines.leadX,lines.leadY;r.autoTrackGlow:SetStartPoint("TOPLEFT",canvas,x,y);
   r:SetStartPoint("TOPLEFT",canvas,x,y);r.nqtX,r.nqtY=x,y;lines.leading=nil end
  return true
 end,
 pair=function(p,n)
  local t=AT.routeInkPair;assert(t and t.confirm(n))
  t.published,t.rollback=true,nil
  stockChartInk.returnOrder(t,lines)
  if t.publish then t.publish() end
 end,
 bank=function()return lines end,
 retire=stockChartInk.retire,
}
]])
route.init(mini,path);map.init(world,canvas)
route.begin(path);route.add(1,-20,0,5,0);route.add(2,5,0,30,8);assert(route.commit(2))
map.prepare(path);assert(map.stroke(1,.10,.2,.30,.2,path));assert(map.stroke(2,.30,.2,.60,.2,path));map.reveal(2);map.metadata(path);map.retire(2)
local b0,b1=route.bank()[1],route.bank()[2];local a0,a1=map.bank()[1],map.bank()[2]
local startingHides,startingCreates=hides,creates
local measureOnly=os.getenv("NQT_ALLOW_CHURN")=="1"
for i=1,360 do
 local v=i*.02
 route.begin(path);route.add(1,-20-v,0,5-v,0);route.add(2,5-v,0,30-v,8)
 assert(route.commit(2),"minimap commit "..i)
 map.prepare(path)
 assert(map.stroke(1,.10+v/1000,.2,.30,.2,path))
 assert(map.stroke(2,.30,.2,.60,.2,path))
 map.reveal(2)
 map.pair(path,2)
 assert(map.advance(path,2))
 map.metadata(path);map.retire(2);route.settle()
 if not measureOnly then
  assert(route.bank()[1]==b0 and route.bank()[2]==b1,"same physical route rebuilt minimap body at tick "..i)
  assert(map.bank()[1]==a0 and map.bank()[2]==a1,"same physical route rebuilt world body at tick "..i)
  assert(b0:IsVisible() and b1:IsVisible() and a0:IsVisible() and a1:IsVisible(),"blank native stroke")
 end
end
if measureOnly then print("motion native retire/allocation:",hides-startingHides,creates-startingCreates);return end
assert(hides==startingHides and creates==startingCreates,
 "same-path motion caused native retire or allocation: "..(hides-startingHides).."/"..(creates-startingCreates))
print("PASS 360 simultaneous same-path movement paints; same exact 4 bodies, zero hide/allocation")
-- A genuinely new route must stage independent bodies on both surfaces;
-- the old remains visible until the real pair confirmation calls publish.
local replacement={roadAware=false,current71542Graph=true,waypoints={{map=19,x=.1,y=.3},{map=19,x=.9,y=.3}}}
route.begin(replacement);route.add(1,-25,2,10,2);route.add(2,10,2,35,3);assert(route.commit(2))
assert(b0:IsVisible() and b1:IsVisible(),"retired mini before world replacement")
map.prepare(replacement);assert(map.stroke(1,.10,.3,.30,.3,replacement));assert(map.stroke(2,.30,.3,.60,.3,replacement));map.reveal(2)
assert(a0:IsVisible() and a1:IsVisible(),"retired world before both staged")
-- A staged world body fails a positive native receipt after Show.
local staged=map.bank()[1];staged.alpha=0
assert(not AT.routeInkPair.confirm(2),"false world visibility confirmed")
route.settle()
assert(b0:IsVisible() and a0:IsVisible() and a1:IsVisible(),"refused replacement retired the old route")
staged.alpha=1
route.begin(replacement);route.add(1,-25,2,10,2);route.add(2,10,2,35,3);assert(route.commit(2))
map.prepare(replacement);assert(map.stroke(1,.10,.3,.30,.3,replacement));assert(map.stroke(2,.30,.3,.60,.3,replacement));map.reveal(2)
assert(b0:IsVisible() and a0:IsVisible())
map.pair(replacement,2);map.metadata(replacement);map.retire(2);route.settle()
assert(not b0:IsShown() and not a0:IsShown(),"surplus prior bank not retired")
assert(route.bank()[1]:IsVisible() and map.bank()[1]:IsVisible(),"new pair not visible")
print("PASS genuinely changed path, both prior banks retained until complete joint confirmation")
