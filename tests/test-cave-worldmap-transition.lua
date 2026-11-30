local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local player,view,clock=20,20,0
local inside,instance,blob,task,visible=false,false,false,false,false
local manual,focus,gate=nil,nil,"no_path"
local noPos,clears,routeReads=0,0,0
local function nop()end
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local frames={}
local function obj()
 local f={shown=false,SetAllPoints=nop,SetPoint=nop,ClearAllPoints=nop,SetSize=nop,
  SetFrameLevel=nop,SetFrameStrata=nop,EnableMouse=nop,SetScript=nop,RegisterEvent=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,
  SetStartPoint=nop,SetEndPoint=nop}
 function f:SetText(t)self.text=t end
 function f:SetParent(p)self.parent=p end
 function f:GetWidth()return 100 end
 function f:GetHeight()return 100 end
 function f:GetFrameLevel()return 1 end
 function f:IsVisible()return self.shown end
 function f:IsShown()return self.shown end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 return f
end
function CreateFrame(_,_,parent)
 local f=obj();f.parent=parent
 function f:CreateLine(_,layer)
   local line=obj();line.line=layer=="OVERLAY";line.owner=self;frames[#frames+1]=line;return line
 end
 function f:CreateFontString()local l=obj(); l.owner=self;frames[#frames+1]=l;return l end
 function f:CreateTexture()return obj()end
 frames[#frames+1]=f;return f
end
Minimap=obj();Minimap:Show()
UIParent=obj()
local canvas=obj();canvas:Show()
WorldMapFrame={IsVisible=function()return visible end,GetMapID=function()return view end,GetCanvas=function()return canvas end}
local worldFor={[20]=1,[21]=2,[22]=1}
C_Map={
 GetBestMapForUnit=function()return player end,
 GetMapInfo=function(m)return {mapType=m==22 and 5 or 3} end,
 GetMapWorldSize=function()return 1000,1000 end,
 GetPlayerMapPosition=function()if noPos==0 then return vec(.4,.5) end end,
 GetWorldPosFromMapPos=function(m,v)return worldFor[m],v end,
 GetMapPosFromWorldPos=function(w,v,m)if w==worldFor[m] then return m,v end end,
 GetUserWaypoint=function()if manual then return {uiMapID=manual.map,position=vec(manual.x,manual.y)}end end,
 HasUserWaypoint=function()return manual~=nil end,
 ClearUserWaypoint=function()clears=clears+1;manual=nil end,
}
C_Minimap={GetViewRadius=function()return 150 end,IsInsideQuestBlob=function()return blob end}
C_QuestLog={GetNextWaypointForMap=function(id,m)if focus==id and m==20 then return .55,.55 end end}
function GetTime()return clock end
function IsIndoors()return inside end
function IsInInstance()return instance end
function GetTaskInfo()return task end
function AT.GetQuestNavigationID()if focus then return focus,"nearby" end end
function AT.GetFocusedQuestRoutePoint()if focus then return focus,20,.55,.55 end end
function AT.IsFactionWalkSegmentSafe()return true end
for _,name in ipairs({"Route","Walking","WorldRoute"})do assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..name..".lua"))("NQT",AT)end
AT.GetFocusedQuestWalkingPath=function(q,o)
 routeReads=routeReads+1
 if gate=="no_path" then return nil,nil,"unreachable" end
 local target=q==-1 and manual or {map=20,x=.54,y=.55}
 return {waypoints={{map=20,x=.4,y=.5},{map=20,x=.42,y=.54},target},yards=148},target,"routed"
end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,q,snapshot)
 AT.lastWorldStatus,AT.lastWorldQuest,AT.lastSnapshot=status,q,snapshot
 worldRender(status,q,snapshot)
end
local function visibleLines(parent)
 local n=0
 for _,f in ipairs(frames) do if f.line and f.shown and f.owner.shown and f.owner.parent==parent then n=n+1 end end
 return n
end
local function tick(want)
 clock=clock+.3
 AT.RefreshQuestRoute()
 local status,_,detail=AT.GetQuestRouteStatus()
 assert(not detail:find("rendering error:",1,true),detail)
 if want then assert(status==want,("expected %s, got %s"):format(want,tostring(status))) end
end
AT.InitQuestRoute()
visible=true;view=21;tick("no_quest")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0)
view=20
manual={map=20,x=.55,y=.55};gate="route";tick("routed")
assert(visibleLines(canvas)>0 and visibleLines(Minimap)>0 and AT.lastWorldQuest==-1)
view=21;tick("routed")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)>0 and clears==0)
view=20
gate="no_path";tick("unreachable")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0 and manual)
manual=nil;focus=981;inside=true;blob=true
local reads=routeReads
tick("interior")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0 and routeReads==reads and clears==0)
inside=false;player=22;view=22;task=true
tick("interior")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0 and routeReads==reads)
player=20;view=20;task=false;blob=false;gate="route";tick("routed")
assert(visibleLines(canvas)>0 and visibleLines(Minimap)>0 and AT.lastWorldQuest==981)
print("PASS real RefreshQuestRoute + Walking selection + WorldRoute: cold noncurrent/no goal, pin path, noncurrent chart, no path, cave blob, floor/task, recover to different automatically focused quest, no stale lines or pin writes")
-- Outdoor task area (outside, actual zone) must still report arrival.
blob=true
tick();clock=clock+.7;tick("arrival")
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0 and not AT.lastSnapshot)
blob=false;gate="route";tick("routed")
-- Existing foreign pin with no geometry, then cold native map state. Exercise
-- arrival updater too; refresh never counts a stale snapshot as arrival.
local external={map=20,x=.93,y=.73}
manual=external;gate="no_path";tick("unreachable")
for _=1,3 do AT.UpdateNativeWaypointArrival() end
assert(manual==external and clears==0 and not AT.lastSnapshot)
local mapInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function() return nil end
local bestMap=C_Map.GetBestMapForUnit
C_Map.GetBestMapForUnit=function() return nil end
view=nil
clock=clock+3
tick("position")
for _=1,3 do AT.UpdateNativeWaypointArrival() end
assert(manual==external and clears==0 and not AT.lastSnapshot)
assert(visibleLines(canvas)==0 and visibleLines(Minimap)==0)
C_Map.GetBestMapForUnit=bestMap;C_Map.GetMapInfo=mapInfo;view=20
tick("unreachable")
assert(clears==0 and manual==external)
print("PASS real outdoor area arrival, cold GetBestMapForUnit/MapInfo, explicit arrival updater, and external pin remains unchanged")
