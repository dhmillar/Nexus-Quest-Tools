-- Real Route.lua refresh and WorldRoute.lua plus a public-native frame/
-- coordinate adapter; includes actual packaged terrain solves. No live client.
local root,variant,terrain,candidate,attack=...;root=root or "."
local AT={db={enabled=true,showQuestRoute=true,gathererRouteOverlays=false},char={}}
local check=function(b,msg) assert(b,msg) end
local frames,lines,drawWrites,hidden={}, {},0,0
local transitionLog={}
local stock,own,activeCanvas,refuseWorld,validateTransition,refuseViewport,failMode
local blankTransitions,faults=0,0
local actualChart=1411
local function mark(event,widget) transitionLog[#transitionLog+1]={event,widget};if validateTransition then validateTransition(event,widget) end end
local function noop()end
local function obj(parent)
 local f={parent=parent,shown=true,w=1002,h=668,alpha=1,level=5,strata="MEDIUM",children={},scripts={}}
 function f:GetParent()return self.parent end
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible()) end
 function f:GetAlpha()return self.alpha end
 function f:GetEffectiveAlpha()return self.alpha*(self.parent and self.parent:GetEffectiveAlpha() or 1) end
 function f:GetEffectiveScale()return self.scale or 1 end
 function f:GetWidth()if failMode=="canvas-dimensions" and self==activeCanvas then faults=faults+1;return nil end;return self.w end;function f:GetHeight()return self.h end
 function f:GetRect()if refuseViewport and activeCanvas and self==activeCanvas.parent or failMode=="canvas-rectangle" and self==activeCanvas then faults=faults+1;return nil end;return self.l or 0,self.b or 0,self.w,self.h end
 function f:GetFrameLevel()return self.level end;function f:SetFrameLevel(v)self.level=v end
 function f:GetFrameStrata()return self.strata end;function f:SetFrameStrata(v)self.strata=v end
 function f:IsForbidden()return false end;function f:CanBeAccessedInContext()return true end
 function f:IsProtected()return false end;function f:IsAnchoringRestricted()return false end
 function f:SetAllPoints(p)self.anchor=p end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(a,p,b,x,y) self.point,self.relative,self.relpoint,self.x,self.y=a,p,b,x,y;drawWrites=drawWrites+1 end
 function f:ClearAllPoints()end
 function f:Show()local changed=not self.shown
 if changed and self.line and self.parent and ((failMode=="world-reveal" and self.parent.parent==activeCanvas) or (failMode=="minimap-reveal" and self.parent.parent==Minimap)) then faults=faults+1;return end
 self.shown=true;if changed then mark("show",self)end end
 function f:Hide()local changed=self.shown;self.shown=false;if changed then hidden=hidden+1;mark("hide",self) end end
 function f:SetAlpha(a)self.alpha=a end
 function f:SetScript(k,fn)self.scripts[k]=fn end
 function f:SetText(v)self.text=v end;function f:GetText() return self.text or "" end
 function f:SetTextColor(...)self.textColor={...}end
 function f:GetTextColor()return unpack(self.textColor or {1,1,1,1})end
 function f:SetColorTexture(...)self.color={...}end
 function f:SetTexture(s)self.texture=s end
 function f:SetVertexColor(...)self.tint={...}end
 function f:GetVertexColor()return unpack(self.tint or {1,1,1,1})end
 function f:SetThickness(t)self.thickness=t end;function f:GetThickness()return self.thickness or 1 end
 function f:SetStartPoint(a,p,x,y)self.start={a,p,x,y};drawWrites=drawWrites+1 end
 function f:SetEndPoint(a,p,x,y)if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then faults=faults+1;error("refused native world write") end;self.finish={a,p,x,y};drawWrites=drawWrites+1 end
 function f:GetStartPoint()return unpack(self.start or {}) end;function f:GetEndPoint()return unpack(self.finish or {}) end
 f.RegisterEvent=noop;f.UnregisterEvent=noop;f.UnregisterAllEvents=noop;f.GetScript=function(self,k)return self.scripts[k]end;f.GetRegions=function()return end;f.SetMovable=noop;f.RegisterForDrag=noop;f.SetClampedToScreen=noop;f.SetShadowOffset=noop;f.SetShadowColor=noop;f.EnableMouse=noop;f.SetParent=function(self,p)self.parent=p end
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
stock=obj(port);port.Child=stock
local ownport=obj(WorldMapFrame)
own=obj(ownport)
local pad=obj(ownport)
local mapID=1411
function WorldMapFrame:GetMapID()return mapID end
function WorldMapFrame:GetCanvas()return stock end
WorldMapFrame.ScrollContainer=port
Minimap=obj();Minimap.w=170;Minimap.h=170
function CreateVector2D(x,y)return {GetXY=function()return x,y end} end
C_Map={GetMapInfo=function(id)return {mapID=id,mapType=id==947 and 1 or 3,parentMapID=1414}end,
 GetBestMapForUnit=function()return actualChart end,
 GetWorldPosFromMapPos=function(id,p)local x,y=p:GetXY();return 1,CreateVector2D(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(_,p,id)local x,y=p:GetXY();return id,CreateVector2D(x/1000,y/1000)end}
function IsInInstance()return false,"none" end
function InCombatLockdown()return false end
local qid=123
local source="selected"
function AT.GetQuestNavigationID()return qid,source end
AT.GetWalkingNavigationID=AT.GetQuestNavigationID
local showing=false;local ownOn=false;local art=120
activeCanvas=stock
if variant=="openmap-own" then showing="stitched";ownOn=true;stock.alpha=0;activeCanvas=own end
local mod={OwnViewOn=function()return ownOn end,OwnCanvas=function()if ownOn then return own,1,180,"HIGH" end end,
 DungeonViewShown=function()return false end,PadViewShown=function()return showing=="pad" end}
OpenMap={GetModule=function(_,name)check(name=="worldmap","bad module");return mod end}
OpenMapAPI={major=1,version=7,Showing=function()return showing end,
 IsStitched=function()return showing=="stitched" end,ArtTopLevel=function()return art end,
 GetView=function()return .5,.5,1 end,GetPadMap=function()return pad,947,.5,.5,1 end,
 WorldFromMap=function(id,x,y)if id==1411 then return x,y end end,
 MapFromWorld=function(id,x,y)if id==1411 then return x,y end end,
 CanvasFromWorldPos=function(_,x,y)return x/1000,y/1000 end}
local function load(f)
 local src=(candidate and (f=="Route" or f=="WorldRoute")) and candidate or root
 local path=src.."/NQT/"..f..".lua"
 local chunk=loadfile(path)
 if not chunk then chunk=loadfile(root.."/NQT_Database/"..f..".lua") end
 if not chunk then chunk=loadfile(root.."/NQT_Terrain/"..f..".lua") end
 assert(chunk,path)("NQT",AT)
end
load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")

local x,y=.21,.30
local mode="path"
local path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=.21,y=.30},{map=1411,x=.30,y=.33},{map=1411,x=.35,y=.40},{map=1411,x=.42,y=.52}},yards=440}
local goal=path.waypoints[4]
C_Map.GetPlayerMapPosition=function(id)return id==1411 and CreateVector2D(x,y)end
C_Map.GetMapWorldSize=function()return 1000,1000 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
C_QuestLog={IsOnQuest=function(q)return q==qid end,ReadyForTurnIn=function()return false end,IsComplete=function()return false end,GetQuestObjectives=function()return {{text="Quest objective",type="monster",finished=false,numFulfilled=0,numRequired=10}} end,GetNextWaypointForMap=function(q,map)return goal.x,goal.y end,GetNextWaypoint=function()return goal.map,goal.x,goal.y end}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end,IsSuperTrackingUserWaypoint=function()return false end}
function GetBuildInfo()return "1.60.1","71619" end
function UnitGUID()return "Player-0-123456" end
function UnitFactionGroup()return "Horde" end
function UnitPosition()return x*1000,y*1000,30,1 end
function IsIndoors()return false end;function IsSwimming()return false end;function IsFlying()return false end;function IsFalling()return false end;function UnitOnTaxi()return false end;function UnitInVehicle()return false end;function UnitIsDeadOrGhost()return false end
function GetCVarBool()return false end
function GetMinimapShape()return "SQUARE" end
C_Minimap={GetViewRadius=function()return 150 end}
function AT.IsQuestTurnInNavigation()return false end
function AT.GetFocusedQuestRoutePoint()return qid,goal.map,goal.x,goal.y end
function AT.GetFocusedQuestWalkingPath()if mode=="path" then return path,goal,"routed" elseif mode=="pending" then return nil,nil,"planning" else return nil,nil,"offmesh" end end
function AT.CheckPublishedDryWalk(p,q,from)return mode=="path" and p==path and q==qid and from.map==1411 end
function AT.HasPriorityWaypoint()return false end
function AT.GetWalkingTravelSuspension()return nil end
-- Additional integration with a real current-build packaged terrain solve.
-- The recorded source cell is a public Durotar grid coordinate, not the
-- player's position; the native API adapter round-trips the real chart.
local solveTerrain
if terrain then
 local loX,loY,hiX,hiY=-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297
 local function uv(X,Y)return (hiY-Y)/(hiY-loY),(hiX-X)/(hiX-loX) end
 local function worldXY(u,v)return hiX-v*(hiX-loX),hiY-u*(hiY-loY) end
 C_Map.GetWorldPosFromMapPos=function(id,p)local u,v=p:GetXY();return 1,CreateVector2D(worldXY(u,v))end
 C_Map.GetMapPosFromWorldPos=function(w,p,id)local a,b=p:GetXY();return id or 1411,CreateVector2D(uv(a,b))end
 C_Map.GetMapInfo=function(id)return {mapID=id,mapType=id==1411 and 3 or 2,parentMapID=id==1411 and 1414 or 947}end
 C_Map.GetMapWorldSize=function()return hiY-loY,hiX-loX end
 C_Map.GetMapInfoAtPosition=function()return {mapID=1411,mapType=3,parentMapID=1414}end
 local pending={}
 C_Timer={After=function(_,fn)pending[#pending+1]=fn end}
 AT.NQTDB={};load("NQTDB");load("NQTDBRouteTiles");load("NQTDBCurrent71542_1_00")
 for i=1,8 do load(("NQTDBCurrent71542_1_tiles%02d"):format(i))end
 for i=1,4 do load(("NQTDBCurrent71542_1_components%02d"):format(i))end
 load("NQTDBWalking")
 local D=AT.NQTDB.Current71542Worlds[1];local step=(1600/3)/D.cells
 local read=assert(AT.GetCaveWorldReaders(1))
 function UnitPosition()
  local a,b=worldXY(x,y);local _,z=read(math.floor(a/step-D.tx*D.cells),math.floor(b/step-D.ty*D.cells))
  return a,b,z,1
 end
 -- Independently verified connected ordinary cell centers from the
 -- packaged 71542 graph under 71619's explicit compatibility contract.
 x,y=uv(1078.6069651741,-4366.1691542289)
 local u,v=uv(1174.1293532338,-4429.8507462687);goal={map=1411,x=u,y=v}
 function solveTerrain()
  local from={map=1411,x=x,y=y};local api=assert(AT.GetBundledWalkingAPI(from))
  local result,why;assert(api.WalkPath("quest-motion-terrain-fixture",from,goal,function(p,e)result,why=p,e end))
  local n=0;while #pending>0 do local f=table.remove(pending,1);now=now+.03;f();n=n+1;assert(n<1500)end
  assert(result and result.current71542Graph==true and #result.waypoints>=3,why)
  return result
 end
 path=solveTerrain()
 assert(math.abs(path.yards-121.90019502488)<.001 and #path.waypoints==13,"original terrain graph route does not match recorded solve")
end
local function seen(parent)
 local count=0;local first
 for _,l in ipairs(lines)do
    if l.line and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then count=count+1;first=first or l end
 end
 return count,first
end
local realRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(state,q,snap,...)
 AT.lastStatus,AT.lastSnapshot=state,snap
 return realRender(state,q,snap,...)
end
load("Route")
AT.InitQuestRoute()
local function checkRoute(tag)
 local m,ml=seen(Minimap);local w,wl=seen(activeCanvas)
 print(tag,AT.lastStatus,AT.GetQuestRouteStatus(),m,w)
 return m,w,ml,wl
end
local m,w=checkRoute("initial")
assert(m>0 and w>0,"fixture must have actual mini/world route before motion")
validateTransition=function(event,widget)if event=="hide" and (seen(Minimap)==0 or seen(activeCanvas)==0) then blankTransitions=blankTransitions+1 end end

local function refresh(dt)
 now=now+(dt or .3);AT.RefreshQuestRoute()
end
local function oldSet(parent)
 local t={}
 for _,l in ipairs(lines)do
  if l.line and l.parent and l.parent.parent==parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then t[l]=true end
 end
 return t
end
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function sameGeometry()
 x=x+.001;y=y+.0003;refresh()
end
local function replacement()
 path={current71542Graph=true,roadAware=false,waypoints={{map=1411,x=x,y=y},{map=1411,x=.27,y=.33},{map=1411,x=.39,y=.38},goal},yards=445}
end
if attack=="world-body-native-hidden" or attack=="world-all-native-hidden" then
 local before=oldSet(activeCanvas);assert(count(before)>=2)
 validateTransition=nil
 local _,first=seen(activeCanvas)
 if attack=="world-all-native-hidden" then for l in pairs(before)do l:Hide()end else first:Hide()end
 local after=seen(activeCanvas)
 assert(after<count(before),"native loss not exercised")
 validateTransition=function(event,widget)if event=="hide" and (seen(Minimap)==0 or seen(activeCanvas)==0)then blankTransitions=blankTransitions+1 end end
 refresh()
 print("world recovery after first public pulse",seen(activeCanvas),count(before))
 assert(seen(activeCanvas)==count(before),"native hidden world stroke not restored in first accepted public paint")
 assert(seen(Minimap)>0)
elseif attack=="world-parent-fade" or attack=="world-owned-overlay-fade" or attack=="world-owned-overlay-hidden" then
 local oldMini=oldSet(Minimap)
 local _,world=seen(activeCanvas);local target=attack=="world-parent-fade" and activeCanvas or world.parent
 validateTransition=nil
 if attack=="world-owned-overlay-hidden" then target:Hide()else target:SetAlpha(0)end
 replacement()
 local removals=0
 validateTransition=function(event,widget)
  if event=="hide" and oldMini[widget] then removals=removals+1 end
 end
 refresh()
 assert(removals==0,"prior minimap retired while known world front unavailable")
 validateTransition=nil
 if attack=="world-owned-overlay-hidden" then target:Show()else target:SetAlpha(1)end
 refresh()
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,"both surfaces did not recover")
elseif attack=="minimap-parent-fade" or attack=="minimap-parent-hidden" then
 local oldWorld=oldSet(activeCanvas)
 validateTransition=nil
 if attack=="minimap-parent-fade" then Minimap:SetAlpha(0)else Minimap:Hide()end
 replacement()
 local removals=0
 validateTransition=function(event,widget)if event=="hide" and oldWorld[widget]then removals=removals+1 end end
 refresh()
 assert(removals==0,"prior world retired before minimap replacement physically visible")
 validateTransition=nil
 if attack=="minimap-parent-fade" then Minimap:SetAlpha(1)else Minimap:Show()end
 refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0,"both surfaces did not recover")
elseif attack=="world-anchor-native-moved" then
 local _,oldWorld=seen(activeCanvas)
 local a,p,X,Y=oldWorld:GetEndPoint()
 oldWorld:SetEndPoint(a,p,X+6,Y)
 refresh()
 local _,_,u,v=oldWorld:GetEndPoint()
 local still=oldWorld:IsVisible() and oldWorld:GetEffectiveAlpha()>0
 assert((still and math.abs(u-X)<1e-5 and math.abs(v-Y)<1e-5) or not still and seen(activeCanvas)>0,"bad native endpoint persisted while shown")
elseif attack=="world-native-body-alpha" then
 local _,oldWorld=seen(activeCanvas);oldWorld:SetAlpha(0);refresh()
 assert(oldWorld:IsVisible() and oldWorld:GetEffectiveAlpha()>0,"retained world opacity not repaired")
elseif attack=="mini-all-native-hidden" then
 local before=oldSet(Minimap);validateTransition=nil
 for l in pairs(before)do l:Hide()end
 refresh();assert(seen(Minimap)==count(before),"all retained mini bodies not restored in first paint")
elseif attack=="world-native-opaque-anchor" then
 local before=oldSet(Minimap);local _,r=seen(activeCanvas);local getter=r.GetEndPoint
 r.GetEndPoint=function()return nil end
 local writes=drawWrites;refresh()
 assert(drawWrites==writes,"unreadable native anchor must not be rewritten")
 for l in pairs(before)do assert(l:IsVisible(),"unreadable world anchor retired prior mini")end
 r.GetEndPoint=getter;refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0)
elseif attack=="world-foreign-parent" then
 local before=oldSet(Minimap);local _,r=seen(activeCanvas);local oldParent=r.parent
 local foreign=obj(activeCanvas);r:SetParent(foreign)
 local writes=drawWrites;refresh();assert(drawWrites==writes,"foreign-parent region was mutated")
 for l in pairs(before)do assert(l:IsVisible(),"foreign world region retired prior mini")end
 r:SetParent(oldParent);refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0)
elseif attack=="disable-hidden-mini" then
 validateTransition=nil;Minimap:Hide();AT.db.showQuestRoute=false;refresh()
 Minimap:Show();assert(seen(Minimap)==0 and seen(activeCanvas)==0,"explicit disable must retire both")
elseif attack=="true-map-close" then
 validateTransition=nil;WorldMapFrame:Hide();replacement();refresh()
 assert(seen(Minimap)>0,"closed world suppressed minimap")
 WorldMapFrame:Show();refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0,"genuine reopening failed")
elseif attack=="route-end-pin-hidden" then
 local _,r=seen(activeCanvas);local pin
 for _,c in ipairs(r.parent.children)do if c.texture and c.texture:find("LevelGuideQuestCircle",1,true) then pin=c;break end end
 assert(pin and pin:IsVisible(),"native route end ring absent");pin:Hide();refresh()
 assert(pin:IsVisible(),"native route end ring not restored")
elseif attack=="taxi-visible-pair" then
 validateTransition=nil;local provider=AT.GetFocusedQuestWalkingPath;local calls=0
 AT.GetFocusedQuestWalkingPath=function(...)calls=calls+1;return provider(...)end
 function UnitOnTaxi()return true end
 refresh();local before=calls
 for i=1,40 do refresh()end
 assert(calls==before,"on taxi continued walking provider requests")
 assert(seen(Minimap)==0 and seen(activeCanvas)==0,"taxi still renders walking route")
elseif attack=="mini-anchor-native-moved" then
 local _,r=seen(Minimap);local a,p,X,Y=r:GetEndPoint()
 r:SetEndPoint(a,p,X+8,Y)
 refresh();local _,_,u,v=r:GetEndPoint()
 assert((r:IsVisible() and math.abs(u-X)<1e-5 and math.abs(v-Y)<1e-5) or not r:IsVisible() and seen(Minimap)>0,"bad native minimap endpoint persisted visibly")
elseif attack=="mini-native-body-alpha" then
 local _,r=seen(Minimap);r:SetAlpha(0);refresh()
 assert(r:IsVisible() and r:GetEffectiveAlpha()>0,"retained mini opacity not repaired")
elseif attack=="all-visible-before-retire" then
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas)
 local prior={} for r in pairs(oldMini)do prior[r]=true end;for r in pairs(oldWorld)do prior[r]=true end
 local n=0
 validateTransition=function(event,widget)
  if event=="hide" and prior[widget]then
   local m,w=0,0
   for _,r in ipairs(lines)do if r.line and not prior[r] and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then
    if r.parent.parent==Minimap then m=m+1 elseif r.parent.parent==activeCanvas then w=w+1 end
   end end
   assert(m>=2 and w>=3,"old body retired before both complete new visible: "..m.."/"..w);n=n+1
  end
 end
 replacement();refresh();assert(n>=4,"replacement retirement not exercised")
elseif attack=="same-path-closed-reopen" then
 validateTransition=nil;WorldMapFrame:Hide();refresh()
 assert(seen(Minimap)>0 and seen(activeCanvas)==0)
 WorldMapFrame:Show();refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="explicit-owner-lost-during-fade" then
 validateTransition=nil;activeCanvas:SetAlpha(0);qid=nil;refresh()
 activeCanvas:SetAlpha(1);assert(seen(Minimap)==0 and seen(activeCanvas)==0)
elseif attack=="incompatible-chart" then
 validateTransition=nil;actualChart=1412;mapID=1412;mode="pending";refresh()
 assert(seen(Minimap)==0 and seen(activeCanvas)==0)
elseif attack=="stationary-churn" then
 local w=drawWrites;local h=hidden;local n=#lines
 for i=1,100 do refresh()end
 assert(seen(Minimap)>0 and seen(activeCanvas)>0)
 return drawWrites-w,hidden-h,#lines-n
elseif attack=="zoom-rotation" then
 local radius=150;local facing=0;local rotating=false
 C_Minimap.GetViewRadius=function()return radius end
 function GetCVarBool(name)return name=="rotateMinimap" and rotating or false end
 function GetPlayerFacing()return facing end
 for i=1,60 do radius=(i%2==0 and 150 or 180);rotating=i%3==0;facing=i*.05
  x=x+.0001;y=y+.000033;refresh()
  assert(seen(Minimap)>0 and seen(activeCanvas)>0,"zoom/rotation blank "..i)
 end
 assert(blankTransitions==0)
elseif attack=="mini-owned-overlay-hidden" or attack=="mini-owned-overlay-fade" then
 local _,r=seen(Minimap);local layer=r.parent;validateTransition=nil
 if attack=="mini-owned-overlay-hidden" then layer:Hide()else layer:SetAlpha(0)end
 refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0,"local minimap painter never recovered its own overlay")
elseif attack=="mini-opaque-anchor" then
 local oldWorld=oldSet(activeCanvas);local _,r=seen(Minimap);local read=r.GetEndPoint
 r.GetEndPoint=function()return nil end
 local writes=drawWrites;refresh();assert(drawWrites==writes,"unreadable mini native anchor rewritten")
 for l in pairs(oldWorld)do assert(l:IsVisible(),"unreadable mini retired previous world")end
 r.GetEndPoint=read;refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="mini-foreign-anchor" then
 local oldWorld=oldSet(activeCanvas);local _,r=seen(Minimap);local a,p,x,y=r:GetEndPoint()
 r:SetEndPoint(a,UIParent,x,y);local writes=drawWrites;refresh()
 assert(drawWrites==writes,"foreign mini anchor rewritten")
 for l in pairs(oldWorld)do assert(l:IsVisible(),"foreign mini anchor retired previous world")end
 r:SetEndPoint(a,p,x,y);refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="native-world-art-change" then
 WorldMapFrame.mapArtID=9001;refresh()
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,"same native map ID art update lost route")
elseif attack=="stock-canvas-clone" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap)
 local prior=activeCanvas
 local nextCanvas=obj(port);port.Child=nextCanvas;stock=nextCanvas;activeCanvas=nextCanvas
 local retired=0
 validateTransition=function(event,widget)
  if event=="hide" and (oldWorld[widget] or oldMini[widget]) then
   assert(seen(activeCanvas)>0 and seen(Minimap)>0,"visible old surface retired before clone complete")
   retired=retired+1
  end
 end
 replacement();refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0,"stock canvas clone not drawn in first paint")
 assert(retired>0 and seen(prior)==0,"old canvas not retired after successful clone")
elseif attack=="openmap-handoff" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap)
 local prior=activeCanvas
 showing="stitched";ownOn=true;activeCanvas=own
 local retired=0
 validateTransition=function(event,widget)
  if event=="hide" and (oldWorld[widget] or oldMini[widget]) then
   assert(seen(activeCanvas)>0 and seen(Minimap)>0,"visible old route retired before OpenMap handoff")
   retired=retired+1
  end
 end
 replacement();refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0,"OpenMap handoff failed first paint")
 assert(retired>0 and seen(prior)==0)
elseif attack=="replacement-new-alpha-zero" then
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap)
 replacement();local faults2=0
 validateTransition=function(event,widget)
  if event=="show" and widget.line and widget.parent.parent==activeCanvas and not oldWorld[widget]then widget:SetAlpha(0);faults2=faults2+1 end
  if event=="hide" and (oldWorld[widget] or oldMini[widget])then error("prior body retired with transparent new art")end
 end
 refresh();assert(faults2>0,"new alpha fault did not execute")
 for l in pairs(oldWorld)do assert(l:IsVisible())end
 for l in pairs(oldMini)do assert(l:IsVisible())end
 validateTransition=nil
 for _,r in ipairs(lines)do if r.line and not oldWorld[r] and r.parent.parent==activeCanvas then r:SetAlpha(1)end end
 refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0)
elseif attack=="clone-failed-viewport" or attack=="clone-failed-world-reveal" or attack=="clone-failed-creation"
    or attack=="clone-faded-new-host" or attack=="clone-map-only-callback" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap)
 local prior=activeCanvas
 local nextCanvas=obj(port);port.Child=nextCanvas;stock=nextCanvas;activeCanvas=nextCanvas
 local originalCreate=CreateFrame
 local nativeFaults=0
 if attack=="clone-failed-viewport" then failMode="canvas-rectangle"
 elseif attack=="clone-failed-world-reveal" then failMode="world-reveal"
 elseif attack=="clone-failed-creation" then
  function CreateFrame(kind,name,p)if p==nextCanvas then nativeFaults=nativeFaults+1;error("native canvas allocation refused")end;return originalCreate(kind,name,p)end
 elseif attack=="clone-faded-new-host" then nextCanvas:SetAlpha(0) end
 validateTransition=function(event,widget)if event=="hide" and (oldWorld[widget] or oldMini[widget])then error("old visible front retired during refused clone")end end
 if attack=="clone-map-only-callback" then
  AT.RenderWorldQuestRoute(AT.lastStatus,qid,AT.lastSnapshot)
 else replacement();refresh()end
 if attack=="clone-failed-viewport" or attack=="clone-failed-world-reveal" then assert(faults>0,"native fault not exercised")
 elseif attack=="clone-failed-creation" then assert(nativeFaults>0,"native creation fault not exercised")end
 for l in pairs(oldWorld)do assert(l:IsVisible(),"old world native front lost during clone fault")end
 for l in pairs(oldMini)do assert(l:IsVisible(),"old mini native front lost during clone fault")end
 failMode=nil;CreateFrame=originalCreate;nextCanvas:SetAlpha(1);validateTransition=nil
 refresh()
 assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0,"clone did not recover both and retire old host")
elseif attack=="canvas-repeated-alternation" then
 if variant~="stock" then return end
 local stockHost=stock;local ownHost=own
 validateTransition=nil
 local n=#lines
 for i=1,20 do
  ownOn=i%2==1;showing=ownOn and "stitched" or false;activeCanvas=ownOn and ownHost or stockHost
  refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0,"alternating canvas lost route "..i)
  assert(seen(ownOn and stockHost or ownHost)==0,"prior canvas remained visible "..i)
 end
 assert(#lines-n<20,"alternate surfaces allocated unbounded native strokes")
elseif attack=="first-open-no-route" then
 validateTransition=nil;WorldMapFrame:Hide();qid=nil;refresh()
 assert(seen(activeCanvas)==0 and seen(Minimap)==0)
 qid=123;refresh();assert(seen(Minimap)>0)
 WorldMapFrame:Show();refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0)
elseif attack=="replacement-mini-width-once" or attack=="closed-map-mini-width-once" then
 local oldMini=oldSet(Minimap);local oldWorld=oldSet(activeCanvas)
 if attack=="closed-map-mini-width-once" then validateTransition=nil;WorldMapFrame:Hide();refresh()end
 local injected=0;local retired=0
 validateTransition=function(event,r)
  if event=="show" and r.line and r.parent.parent==Minimap and not oldMini[r]then r:SetThickness(.1);injected=injected+1 end
  if event=="hide" and oldMini[r]then retired=retired+1 end
 end
 replacement();refresh()
 assert(injected>0)
 assert(retired==0,"old mini retired despite physically wrong staged width")
 validateTransition=nil;refresh()
 assert(seen(Minimap)>0 and (attack=="closed-map-mini-width-once" or seen(activeCanvas)>0))
 for r in pairs(oldMini)do assert(not r:IsVisible(),"one-time staged mini width fault did not recover")end
elseif attack=="world-width-opaque" or attack=="mini-width-opaque" then
 local host=attack=="world-width-opaque" and activeCanvas or Minimap
 local _,r=seen(host);local before=drawWrites;local getter=r.GetThickness
 r.GetThickness=function()return nil end
 refresh();assert(drawWrites==before,"unreadable native width mutated")
 r.GetThickness=getter;refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="clone-failure-100" then
 if variant~="stock" then return end
 local oldWorld=oldSet(activeCanvas);local oldMini=oldSet(Minimap)
 local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
 replacement();failMode="world-reveal";local n=#lines
 for i=1,100 do refresh();for r in pairs(oldWorld)do assert(r:IsVisible())end;for r in pairs(oldMini)do assert(r:IsVisible())end end
 assert(#lines-n<24,"failed clone allocated unbounded native bodies")
 failMode=nil;refresh();assert(seen(Minimap)>0 and seen(clone)>0)
elseif attack=="retained-world-width-zoom" then
 local _,r=seen(activeCanvas);local original=r:GetThickness()
 r:SetThickness(original*.5);activeCanvas.scale=1.25;refresh()
 assert(seen(activeCanvas)>0 and seen(Minimap)>0,"retained width and zoom blank")
 for _,l in ipairs(lines)do if l.line and l.parent.parent==activeCanvas and l:IsVisible()then assert(math.abs(l:GetThickness()-1.65/1.25)<.001,"wrong width after zoom")end end
elseif attack=="reentrant-retirement-world-lost" then
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas)
 local triggered=false;local invalidRetire=0
 validateTransition=function(event,r)
  if event=="hide" and oldMini[r] and not triggered then
   triggered=true
   for _,l in ipairs(lines)do if l.line and l.parent.parent==activeCanvas and not oldWorld[l]then l:SetAlpha(0)end end
  elseif event=="hide" and oldWorld[r] and triggered and seen(activeCanvas)==0 then invalidRetire=invalidRetire+1 end
 end
 replacement();refresh()
 assert(triggered,"reentrant retirement fault not exercised")
 assert(seen(activeCanvas)>0 and seen(Minimap)>0 and invalidRetire==0,"reentrant native visibility loss retired final world front")
elseif attack=="reentrant-world-retire-mini-lost" then
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas);local triggered=false
 validateTransition=function(event,r)
  if event=="hide" and oldWorld[r] and not triggered then
   triggered=true
   for _,l in ipairs(lines)do if l.line and l.parent.parent==Minimap and not oldMini[l]then l:SetAlpha(0)end end
  end
 end
 replacement();refresh();assert(triggered,"world retirement fault not exercised")
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,"old world retirement lost physical mini front")
elseif attack=="reentrant-clone-retire-world-lost" then
 if variant~="stock" then return end
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas);local prior=activeCanvas
 local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
 local _,_old=next(oldWorld);local oldLayer
 for l in pairs(oldWorld)do oldLayer=l.parent;break end
 local triggered=false
 validateTransition=function(event,r)
  if event=="hide" and (r==oldLayer or oldWorld[r]) and not triggered then
   triggered=true
   for _,l in ipairs(lines)do if l.line and l.parent.parent==clone then l:SetAlpha(0)end end
  end
 end
 replacement();refresh();assert(triggered,"clone retirement fault not exercised")
 assert(seen(Minimap)>0 and (seen(clone)>0 or seen(prior)>0),"clone native retirement lost both world fronts")
elseif attack=="old-mini-hide-refused" or attack=="old-world-hide-refused" then
 local host=attack=="old-mini-hide-refused" and Minimap or activeCanvas
 local _,r=seen(host);local hide=r.Hide
 r.Hide=function()end
 replacement();refresh()
 assert(seen(Minimap)>0 and seen(activeCanvas)>0,"old native refusal blanked prior front")
 r.Hide=hide;refresh()
 assert(not r:IsVisible(),"old native refusal cached false and leaked visible old stroke")
 assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="late-native-owner-loss" then
 local oldMini=oldSet(Minimap);local triggered=false
 validateTransition=function(event,r)
  if event=="hide" and oldMini[r] and not triggered then triggered=true;qid=nil end
 end
 replacement();refresh();assert(triggered)
 refresh();assert(seen(Minimap)==0 and seen(activeCanvas)==0,"explicit owner loss retained stale after next public sample")
elseif attack=="failed-replacement-recovery-churn" then
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas);replacement();failMode="minimap-reveal"
 local n=#lines
 for i=1,100 do refresh();for r in pairs(oldMini)do assert(r:IsVisible())end;for r in pairs(oldWorld)do assert(r:IsVisible())end end
 assert(#lines-n<20,"repeated mini failure allocated unbounded native bodies")
 failMode=nil;refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="retained-world-zero-width" or attack=="retained-mini-zero-width" then
 local host=attack=="retained-world-zero-width" and activeCanvas or Minimap
 local _,r=seen(host);local expected=r:GetThickness();r:SetThickness(0)
 refresh();assert(not r:IsVisible() or math.abs(r:GetThickness()-expected)<.001,"zero native body width remains")
elseif attack=="retained-world-vertex-alpha" or attack=="retained-mini-vertex-alpha" then
 local host=attack=="retained-world-vertex-alpha" and activeCanvas or Minimap
 local _,r=seen(host);r:SetVertexColor(1,1,1,0);refresh()
 local _,_,_,a=r:GetVertexColor();assert(not r:IsVisible() or a>0,"visible route body has transparent vertex color")
elseif attack=="replacement-world-vertex-alpha" or attack=="replacement-mini-vertex-alpha" then
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap);local injected=0;local retired=0
 local host=attack=="replacement-world-vertex-alpha" and activeCanvas or Minimap
 validateTransition=function(event,r)
  if event=="show" and r.line and r.parent.parent==host and not oldWorld[r] and not oldMini[r]then r:SetVertexColor(1,1,1,0);injected=injected+1 end
  if event=="hide" and (oldWorld[r] or oldMini[r])then retired=retired+1 end
 end
 replacement();refresh();assert(injected>0)
 assert(retired==0,"old pair retired while staged vertex color transparent")
 validateTransition=nil;refresh()
 for r in pairs(oldWorld)do assert(not r:IsVisible(),"new transparent world draft did not recover")end
 for r in pairs(oldMini)do assert(not r:IsVisible(),"new transparent mini draft did not recover")end
elseif attack=="unique-stock-clones" then
 if variant~="stock" then return end
 local first=#lines;validateTransition=nil
 for i=1,20 do
  local prior=activeCanvas;local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
  refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0,"new native clone route failed "..i)
 end
 assert(#lines-first<=24,"fresh native canvas replacements retained unbounded route regions "..(#lines-first))
elseif attack=="opaque-world-vertex" or attack=="opaque-mini-vertex" then
 local host=attack=="opaque-world-vertex" and activeCanvas or Minimap
 local _,r=seen(host);local original=r.GetVertexColor;local changed=0
 local setter=r.SetVertexColor;local secret={}
 function issecretvalue(v)return v==secret end
 r.GetVertexColor=function()return 1,1,1,secret end
 r.SetVertexColor=function(...)changed=changed+1;return setter(...)end
 local oldMini,oldWorld=oldSet(Minimap),oldSet(activeCanvas)
 refresh();assert(changed==0,"opaque native vertex caused write")
 for l in pairs(oldMini)do assert(l:IsVisible())end;for l in pairs(oldWorld)do assert(l:IsVisible())end
 r.GetVertexColor=original;refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="optional-no-vertex-read" then
 for _,r in ipairs(lines)do if r.line then r.GetVertexColor=function()end end end
 refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="reparent-refusal-bounded" or attack=="reparent-combat-bounded" or attack=="reparent-anchor-refusal" then
 if variant~="stock" then return end
 validateTransition=nil
 for i=1,2 do local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone;refresh();assert(seen(clone)>0)end
 local prior=activeCanvas
 local oldWorld,oldMini=oldSet(prior),oldSet(Minimap)
 local originals={}
 if attack=="reparent-combat-bounded" then function InCombatLockdown()return true end
 else
  for _,f in ipairs(frames)do
   if f.parent and f.parent.parent==port and not f:IsShown() then
    originals[f]=attack=="reparent-anchor-refusal" and f.SetAllPoints or f.SetParent
    if attack=="reparent-anchor-refusal" then f.SetAllPoints=function()return false end else f.SetParent=function()return false end end
   end
  end
 end
 local n=#lines
 for i=1,10 do
  local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
  refresh()
  for l in pairs(oldWorld)do assert(l:IsVisible(),"refused private reparent retired old world")end
  for l in pairs(oldMini)do assert(l:IsVisible(),"refused private reparent retired old mini")end
 end
 assert(#lines==n,"refused reparent allocated unbounded extra pools")
 if attack=="reparent-combat-bounded" then function InCombatLockdown()return false end
 else for f,method in pairs(originals)do if attack=="reparent-anchor-refusal" then f.SetAllPoints=method else f.SetParent=method end end end
 refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0,"native private reparent fault failed recovery")
elseif attack=="partial-native-allocation" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap);local prior=activeCanvas
 local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
 local nativeCreate=CreateFrame;local allocations=0
 function CreateFrame(kind,name,parent)
  local f=nativeCreate(kind,name,parent)
  if parent==clone then allocations=allocations+1;f.CreateFontString=function()error("native font allocation refused")end end
  return f
 end
 replacement();validateTransition=nil
 for i=1,30 do refresh();for l in pairs(oldWorld)do assert(l:IsVisible())end;for l in pairs(oldMini)do assert(l:IsVisible())end end
 assert(allocations<=3,"partial native overlay allocation leak "..allocations)
 CreateFrame=nativeCreate
 for _,f in ipairs(frames)do if f.parent==clone then f.CreateFontString=obj().CreateFontString end end
 refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0,"partial overlay didn't recover")
elseif attack=="partial-new-hosts-bounded" or attack=="caption-point-refusal" or attack=="new-layer-anchor-refusal" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap);local prior=activeCanvas
 local nativeCreate=CreateFrame;local allocations=0;local captionAlloc=0;local refs={}
 function CreateFrame(kind,name,parent)
  local f=nativeCreate(kind,name,parent)
  if parent==activeCanvas and parent~=prior then
   allocations=allocations+1;refs[#refs+1]=f
   if attack=="new-layer-anchor-refusal" then f.SetAllPoints=function()return false end
   else
    local original=f.CreateFontString
    f.CreateFontString=function(self,...)
     if attack=="partial-new-hosts-bounded" then error("native font refused")end
     captionAlloc=captionAlloc+1
     local t=original(self,...);local setter=t.SetPoint
     t.SetPoint=function()return false end
     t.originalPoint=setter
     return t
    end
   end
  end
  return f
 end
 validateTransition=nil
 for i=1,20 do
  if i==1 or attack=="partial-new-hosts-bounded" then local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone end
  refresh()
  for l in pairs(oldWorld)do assert(l:IsVisible(),"new partial native surface prematurely retired old world")end
  for l in pairs(oldMini)do assert(l:IsVisible(),"new partial native surface prematurely retired old mini")end
 end
 assert(allocations<=2,"partial native host allocation count unbounded "..allocations)
 if attack=="caption-point-refusal" then assert(captionAlloc==1,"native caption allocation not retained")end
 CreateFrame=nativeCreate
 for _,f in ipairs(refs)do
  f.CreateFontString=obj().CreateFontString;f.SetAllPoints=obj().SetAllPoints
  for _,child in ipairs(f.children)do if child.originalPoint then child.SetPoint=child.originalPoint end end
 end
 refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0,"new partial native surface did not recover")
elseif attack=="clone-overlay-hide-refusal" then
 if variant~="stock" then return end
 local oldWorld,oldMini=oldSet(activeCanvas),oldSet(Minimap);local prior=activeCanvas
 local _,r=seen(activeCanvas);local oldLayer=r.parent;local nativeHide=oldLayer.Hide;oldLayer.Hide=function()end
 local clone=obj(port);port.Child=clone;stock=clone;activeCanvas=clone
 replacement();refresh()
 for l in pairs(oldWorld)do assert(l:IsVisible(),"old world not restored after own layer native Hide refusal")end
 for l in pairs(oldMini)do assert(l:IsVisible(),"old mini not restored after old layer native Hide refusal")end
 oldLayer.Hide=nativeHide;refresh();assert(seen(activeCanvas)>0 and seen(Minimap)>0 and seen(prior)==0)
elseif attack=="negative-world-width" or attack=="negative-mini-width" then
 local host=attack=="negative-world-width" and activeCanvas or Minimap;local _,r=seen(host);local getter=r.GetThickness
 r.GetThickness=function()return -1 end
 local n=0;local setter=r.SetThickness;r.SetThickness=function(...)n=n+1;return setter(...)end
 refresh();assert(n==0,"invalid negative native width forcibly overwritten")
 r.GetThickness=getter;refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
elseif attack=="initial" then
 refresh();assert(seen(Minimap)>0 and seen(activeCanvas)>0)
else error("unknown sweep1 case "..tostring(attack))end
print("PASS SWEEP01",variant,attack)
