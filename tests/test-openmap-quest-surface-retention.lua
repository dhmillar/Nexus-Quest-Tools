-- Actual WorldRoute.lua + QuestMenu.lua against a source-modeled OpenMap
-- alpha-zero stock child takeover. No WoW client or saved-state access.
local _,root=...;root=root or "."
local AT={db={enabled=true,showQuestRoute=true,gathererRouteOverlays=false},char={}}
local check=function(b,msg) assert(b,msg) end
local frames,lines,drawWrites,hidden={}, {},0,0
local function noop()end
local function obj(parent)
 local f={parent=parent,shown=true,w=1002,h=668,alpha=1,level=5,strata="MEDIUM",children={},scripts={}}
 function f:GetParent()return self.parent end
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible()) end
 function f:GetAlpha()return self.alpha end
 function f:GetEffectiveAlpha()return self.alpha*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
 function f:GetEffectiveScale()return self.scale or 1 end
 function f:GetWidth()return self.w end;function f:GetHeight()return self.h end
 function f:GetRect()return self.l or 0,self.b or 0,self.w,self.h end
 function f:GetFrameLevel()return self.level end;function f:SetFrameLevel(v)self.level=v end
 function f:GetFrameStrata()return self.strata end;function f:SetFrameStrata(v)self.strata=v end
 function f:IsForbidden()return false end;function f:CanBeAccessedInContext()return true end
 function f:IsProtected()return false end;function f:IsAnchoringRestricted()return false end
 function f:SetAllPoints(p)self.anchor=p end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(a,p,b,x,y) self.point,self.relative,self.relpoint,self.x,self.y=a,p,b,x,y;drawWrites=drawWrites+1 end
 function f:ClearAllPoints()end
 function f:Show()self.shown=true end
 function f:Hide()if self.shown then hidden=hidden+1 end;self.shown=false end
 function f:SetAlpha(a)self.alpha=a end
 function f:SetScript(k,fn)self.scripts[k]=fn end
 function f:SetText(v)self.text=v end;function f:GetText() return self.text or "" end
 function f:SetTextColor(...)self.textColor={...}end
 function f:GetTextColor()return unpack(self.textColor or {1,1,1,1})end
 function f:SetColorTexture(...)self.color={...}end
 function f:SetTexture(s)self.texture=s end
 function f:SetVertexColor(...)self.tint={...}end
 function f:SetThickness(t)self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)self.start={a,p,x,y};drawWrites=drawWrites+1 end
 function f:SetEndPoint(a,p,x,y)self.finish={a,p,x,y};drawWrites=drawWrites+1 end
 function f:GetStartPoint()return unpack(self.start or {}) end;function f:GetEndPoint()return unpack(self.finish or {}) end
 f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)self.parent=p end
 function f:CreateFontString()local a=obj(self);a.font=true;self.children[#self.children+1]=a;return a end
 function f:CreateTexture()local a=obj(self);a.textureRegion=true;self.children[#self.children+1]=a;return a end
 function f:CreateLine(_,layer)local a=obj(self);a.line=layer=="OVERLAY";self.children[#self.children+1]=a;lines[#lines+1]=a;return a end
 return f
end
function CreateFrame(_,_,p)local f=obj(p);frames[#frames+1]=f;if p then p.children[#p.children+1]=f end;return f end
local now=10
function GetTime()return now end
UIParent=obj()
WorldMapFrame=obj()
local port=obj(WorldMapFrame)
local stock=obj(port);port.Child=stock
local ownport=obj(WorldMapFrame)
local own=obj(ownport)
local pad=obj(ownport)
local mapID=1411
function WorldMapFrame:GetMapID()return mapID end
function WorldMapFrame:GetCanvas()return stock end
WorldMapFrame.ScrollContainer=port
Minimap=obj()
function CreateVector2D(x,y)return {GetXY=function()return x,y end} end
C_Map={GetMapInfo=function(id)return {mapID=id,mapType=id==947 and 1 or 3,parentMapID=1414}end,
 GetBestMapForUnit=function()return 1411 end,
 GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(_,p,id)local x,y=p:GetXY();return id,CreateVector2D(x/1000,y/1000)end}
function IsInInstance()return false,"none" end
function InCombatLockdown()return false end
local qid=123
function AT.GetQuestNavigationID()return qid,"nearby" end
local showing=false;local ownOn=false;local art=120
local mod={OwnViewOn=function()return ownOn end,OwnCanvas=function()if ownOn then return own,1,180,"HIGH" end end,
 DungeonViewShown=function()return false end,PadViewShown=function()return showing=="pad" end}
OpenMap={GetModule=function(_,name)check(name=="worldmap","bad module");return mod end}
OpenMapAPI={major=1,version=7,Showing=function()return showing end,
 IsStitched=function()return showing=="stitched" end,ArtTopLevel=function()return art end,
 GetView=function()return .5,.5,1 end,GetPadMap=function()return pad,947,.5,.5,1 end,
 WorldFromMap=function(id,x,y)if id==1411 then return x,y end end,
 MapFromWorld=function(id,x,y)if id==1411 then return x,y end end,
 CanvasFromWorldPos=function(_,x,y)return x/1000,y/1000 end}
local function load(f)assert(loadfile(root.."/NQT/"..f..".lua"))("NQT",AT)end
load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")
local path={waypoints={{map=1411,x=.21,y=.3},{map=1411,x=.3,y=.33},{map=1411,x=.35,y=.4},{map=1411,x=.42,y=.52}},yards=440}
local snap={quest=qid,path=path,selected=path.waypoints[4],segment=1,fraction=0}
local function ink(parent)
 local owner,n=nil,0
 for _,l in ipairs(lines) do if l.line and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then
   owner=l.parent;n=n+1
 end end
 return owner,n
end
local function tick()
 now=now+.3
 AT.RenderWorldQuestRoute("routed",qid,snap)
end
tick();local stockOwner,n=ink(stock)
check(stockOwner and n>=2,"initial stock quest route missing")
check(AT.HasWorldRouteBank(path,qid),"initial actual world bank not verified")
-- Model installed OwnViewStart(): stock stays shown but alpha zero.
showing="stitched";ownOn=true;stock.alpha=0
-- Already sourced numerical chart route does not need a fresh live
-- world-position conversion merely to display it on OpenMap.
C_Map.GetWorldPosFromMapPos=function()return nil end
tick();local ownOwner,m=ink(own)
check(ownOwner and m>=2 and not ink(stock),"quest route invisible after own-map takeover")
check(AT.HasWorldRouteBank(path,qid),"current OpenMap quest bank denied as non-stock")
check(ownOwner:GetFrameStrata()=="HIGH" and ownOwner:GetFrameLevel()>art,"route under OpenMap art")
local endpoint=nil
for _,c in ipairs(ownOwner.children)do if c.texture=="Interface\\AddOns\\NQT\\LevelGuideQuestCircle" then endpoint=c end end
check(endpoint and endpoint:IsShown(),"route endpoint pin absent on visible host")
-- Update same-route positions and art level while own map stays open.
local oldCount=#lines;art=220
for i=1,50 do snap.fraction=i*.01;tick();check(ink(own)==ownOwner,"same route vanished during movement")end
check(#lines==oldCount and ownOwner:GetFrameLevel()>art,"same-route movement allocated ink or art covered it")
-- Source-modeled passive quest marker on the same actual visible owner.
load("QuestMenu")
function AT.GetClassRiteMapMarkers(id)if id==1411 then return {{x=.4,y=.45,kind="search",quest=123,label="Verified pickup"},{x=.45,y=.5,kind="trigger",quest=123,label="Verified trigger",rx=.015,ry=.02}} end end
function AT.GetStitchedPickupApproaches()return {}end
local function annotation(parent)
 for _,f in ipairs(frames) do if f.parent==parent and f:IsVisible() and f:GetEffectiveAlpha()>0 then
  for _,v in ipairs(f.children)do for _,c in ipairs(v.children)do if c.text=="Verified pickup" and c:IsVisible() then return f,v,c end end end
 end end
end
AT.RefreshTrialLakeMapMarkers();local mark,markChild=annotation(own)
check(mark and markChild,"existing quest annotation missing on OpenMap own map")
local before=#frames
for i=1,30 do AT.RefreshTrialLakeMapMarkers();check(annotation(own)==mark,"same quest marker vanished")end
check(#frames==before,"stationary map pin pool allocated")
-- Pan the own map; the existing parent-bound pin remains visible until
-- the next ordinary repaint, no stale ownership retirement on pan alone.
own.l=-25;own.b=-15
local on=mark.scripts.OnUpdate;if on then on(mark,.1)end
check(annotation(own)==mark,"panning withdrew same-surface map pin")
own.l,own.b=0,0
showing=false;ownOn=false;stock.alpha=1
C_Map.GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end
tick();check(ink(stock)==stockOwner and not ink(own),"return to stock failed")
AT.RefreshTrialLakeMapMarkers();check(annotation(stock) and not annotation(own),"quest marker failed returning to stock")
showing="stitched";ownOn=true;stock.alpha=0
tick();check(ink(own)==ownOwner,"reopening own chart allocated replacement world owner")
AT.RefreshTrialLakeMapMarkers();check(annotation(own)==mark,"return to observed map pin host allocated")
AT.RenderWorldQuestRoute("disabled",qid,nil);check(not ink(own),"explicit stop preserved incorrect route")
AT.db.enabled=false;AT.RefreshTrialLakeMapMarkers();check(not annotation(own),"disabled kept quest overlay pin")
print("PASS actual route renderer and annotations: stock-to-own visible OpenMap surface, public projection, native bank, persistent motion/pin, art level and stock return; explicit withdrawal")
