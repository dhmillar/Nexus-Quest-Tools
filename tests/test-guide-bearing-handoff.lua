local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=true}}
local function nop() end
local function vec(x,y) return {GetXY=function() return x,y end} end
CreateVector2D=vec
local now,x,y=.1,.46,.30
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

local pickup=true
C_QuestLog={
 IsOnQuest=function(id)return id==423 and not pickup end,
 ReadyForTurnIn=function()return false end,
 GetNextWaypoint=function(id)if id==423 and not pickup then return 1421,.58,.32 end end,
 GetNextWaypointForMap=function(id,m)if id==423 and m==1421 and not pickup then return .58,.32 end end,
}
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/NQTDB.lua"))("NQT",AT)
assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/Quests.lua"))("NQT",AT)
function AT.GetLevelGuideRoutePoint()if pickup then return 423,1421,.34,.32,"Dalar Dawnweaver" end end
AT.char={}
AT.db.autoFocus=false
for _,name in ipairs({"Route","WorldRoute"})do assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..name..".lua"))("NQT",AT)end
local active=AT.GetQuestNavigationID
function AT.GetQuestNavigationID()
 if pickup then return active() end -- use real Guide selector for pickup
 return 423,"hud" -- same quest accepted and explicitly tracked
end
local solved=false
function AT.GetFocusedQuestWalkingPath(_,origin)
 if not solved then return nil,nil,"offmesh" end
 local target={map=1421,x=pickup and .34 or .58,y=.32}
 return {waypoints={origin,target},yards=122},target,"routed"
end
function AT.IsFactionWalkSegmentSafe()return true end
local world=AT.RenderWorldQuestRoute
local current,status
function AT.RenderWorldQuestRoute(s,id,snap)
 status,current=s,snap
 return world(s,id,snap)
end
local function repaint()
 now=now+.1
 AT.RefreshQuestRoute()
 if solved then assert(status=="routed" and current and current.path,tostring(status))
 else assert((status=="offmesh" or status=="replan") and not current,"missing route must publish no snapshot: "..tostring(status)) end
end
local function direction(parent)
 for _,f in ipairs(frames) do if f.line and f.shown and f.parent.shown and f.parent.parent==parent and f.sx then return f.ex-f.sx end end
end
AT.InitQuestRoute();repaint()
assert(not direction(Minimap) and not direction(canvas),"guide cannot fabricate a route to a known giver")
solved=true;repaint()
assert(direction(Minimap)<0 and direction(canvas)<0,"verified guide walk leads to the giver")
pickup=false;repaint()
assert(direction(Minimap)>0 and direction(canvas)>0,"verified same-ID handoff leads to the new objective")
solved=false;repaint()
assert(not direction(Minimap) and not direction(canvas),"handoff cannot fabricate a route to the held objective")
print("PASS actual same-quest Guide-to-objective handoff without an unverified line")
