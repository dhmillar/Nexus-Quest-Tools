local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false}}
local function nop() end
local function vec(x,y) return {GetXY=function() return x,y end} end
CreateVector2D=vec
local now,x,y=.1,.36,.30
local position=true
local secret=setmetatable({}, {__mul=function() error("secret arithmetic") end})
function issecretvalue(o) return rawequal(o,secret) end
function GetTime() return now end
local width,radius,mode=100,100,"ok"
local function obj(parent)
 local f={parent=parent,shown=true,SetAllPoints=nop,SetPoint=nop,ClearAllPoints=nop,SetSize=nop,
   SetFrameLevel=nop,SetFrameStrata=nop,EnableMouse=nop,SetScript=nop,RegisterEvent=nop,
   SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetText=nop}
 function f:SetStartPoint(_,_,u,v) self.sx,self.sy=u,v end
 function f:SetEndPoint(_,_,u,v) self.ex,self.ey=u,v end
 function f:SetParent(p)self.parent=p end
 function f:GetWidth()return self==Minimap and width or 100 end
 function f:GetHeight()return 100 end
 function f:GetFrameLevel()return 1 end
 function f:IsVisible()return self.shown end
 function f:IsShown()return self.shown end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 return f
end
local frames={}
function CreateFrame(_,_,parent)
 local f=obj(parent)
 function f:CreateLine(_,layer) local line=obj(self);line.line=layer=="OVERLAY";frames[#frames+1]=line;return line end
 f.CreateFontString=function() return obj(f) end
 f.CreateTexture=function() return obj(f) end
 return f
end
Minimap=obj();UIParent=obj()
local canvas,port=obj(),obj()
local pan,cs,viewport=0,1,"ok"
function canvas:GetRect()return 0,0,100,100 end
function canvas:GetEffectiveScale()return cs end
function port:GetRect()
 if viewport=="secret" then return secret,0,100,100 end
 if viewport=="throw" then error("temporarily unavailable") end
 return pan,0,100,200
end
function port:GetEffectiveScale()return 1 end
function port:IsForbidden()return viewport=="forbidden" end
WorldMapFrame={IsVisible=function() return true end,GetMapID=function()return 1421 end,GetCanvas=function()return canvas end,
 ScrollContainer=port}
C_Map={
 GetBestMapForUnit=function()return 1421 end, GetMapInfo=function()return {mapType=3} end,
 GetMapWorldSize=function()return 1000,1000 end, GetPlayerMapPosition=function()if position then return vec(x,y) end end,
 GetWorldPosFromMapPos=function(_,v)return 1,v end, GetMapPosFromWorldPos=function(w,v,m)if w==1 then return m,v end end,
 ClearUserWaypoint=function()error("must not clear external pins")end
}
C_Minimap={GetViewRadius=function()
 if mode=="secret" then return secret end
 if mode=="throw" then error("temporarily unavailable") end
 if mode~="nil" then return radius end
end}
local completed,ready=false,false
local side="Horde"
function UnitFactionGroup() return side end
C_QuestLog={
 IsOnQuest=function(id)return id==423 end,
 ReadyForTurnIn=function()return ready end,
 GetQuestObjectives=function()return {
   {type="item",itemID=3157,numRequired=3,finished=completed},
   {type="item",itemID=3156,numRequired=6,finished=false},
 } end
}
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/NQTDB.lua"))("NQT",AT)
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/Quests.lua"))("NQT",AT)
local scope, nav, toReturn="nearby",423,false
function AT.GetQuestNavigationID()return nav,scope end
function AT.IsQuestTurnInNavigation()return toReturn end
function AT.GetFocusedQuestRoutePoint()return 423,1421,.4429,.3165 end
function AT.IsFactionWalkSegmentSafe()return true end
local path={waypoints={{map=1421,x=.36,y=.30},{map=1421,x=.41,y=.3},{map=1421,x=.4429,y=.3165}},yards=87}
function AT.GetFocusedQuestWalkingPath()return path,path.waypoints[3],"routed" end
for _,name in ipairs({"Route","WorldRoute"})do assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..name..".lua"))("NQT",AT) end
local function tick()
 now=now+.3
 AT.RefreshQuestRoute()
 local status,_,detail=AT.GetQuestRouteStatus()
 assert(status=="routed" and not detail:find("rendering error:",1,true),detail)
end
local function lines(parent)
 local n,furthest,first=0,0,math.huge
 for _,f in ipairs(frames) do
   if f.line and f.shown and f.parent.shown and f.parent.parent==parent and f.ex then
     n=n+1;furthest=math.max(furthest,math.abs(f.ex));first=math.min(first,f.sx,f.ex)
   end
 end
 return n,furthest,first
end
local function close(a,b) return math.abs(a-b)<.001 end
local function state()
 now=now+.1;AT.RefreshQuestRoute();return AT.GetQuestRouteStatus()
end
AT.InitQuestRoute()
assert(state()=="routed" and lines(Minimap)>0 and lines(canvas)>0)
position=false;assert(state()=="routed" and lines(Minimap)>0,"ordinary position-only hold must remain")
completed=true;side="Alliance"
assert(AT.IsCompletedNativeQuestObjectivePoint(423,1421,.4429,.3165)==false)
assert(state()=="routed" and lines(Minimap)>0,"foreign phase identity must not remove an independently verified route")
side="Horde"
assert(AT.IsCompletedNativeQuestObjectivePoint(423,1421,.4429,.3165)==true,"exact live native objective phase must be positively verified")
assert(state()=="position" and lines(Minimap)==0 and lines(canvas)==0,"do not hold route to positively completed objective during loss of player position")
position=true
path={waypoints={{map=1421,x=.36,y=.30},{map=1421,x=.40,y=.27},{map=1421,x=.445,y=.255}},yards=95}
assert(state()=="routed" and lines(Minimap)>0 and lines(canvas)>0,"new live objective must be able to replan normally")
print("PASS Arugal's Folly #423 phase change in Silverpine Forest suppresses stale projected geometry and resumes onto new path")


local point={map=1421,x=.4429,y=.3165}
path={waypoints={{map=1421,x=.36,y=.30},{map=1421,x=.41,y=.3},point},yards=87}
-- Explicitly tracked start and a user waypoint can legitimately have the same
-- coordinates as a completed objective; don't run invalidation for those flows.
scope="guide";position=true
assert(state()=="routed" and lines(canvas)>0)
position=false;assert(state()=="routed" and lines(canvas)>0)
function AT.GetSelectedUserWaypoint()return point end
scope="waypoint";nav=-1;position=true
assert(state()=="routed" and lines(canvas)>0)
position=false;assert(state()=="routed" and lines(canvas)>0)
-- Normal turn-in routing remains independent of earlier item credit.
scope="nearby";nav=423;toReturn=true;ready=true;position=true
assert(state()=="routed" and lines(canvas)>0)
position=false;assert(state()=="routed" and lines(canvas)>0)
print("PASS Guide start, selected native pin and ordinary return scopes retain valid held geometry")
