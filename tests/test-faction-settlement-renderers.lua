-- Both production renderers must fail closed after a failed walk, including a stale straight-line snapshot.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=true},char={}}
local side,x,goal="Horde",.20,.80
local quest,now=42,10
local function v(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=v
function GetTime()return now end
function UnitFactionGroup()return side end
C_Map={GetBestMapForUnit=function()return 1429 end,GetPlayerMapPosition=function()return v(x,.50)end,
 GetMapInfo=function()return {mapType=3,parentMapID=1415}end,GetMapWorldSize=function()return 1200,1200 end,
 GetWorldPosFromMapPos=function(_,p)local a,b=p:GetXY();return 0,v(-10060+a*1200,-500+b*1200)end}
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
local canvas={GetWidth=function()return 1200 end,GetHeight=function()return 900 end,GetFrameLevel=function()return 1 end}
WorldMapFrame={IsVisible=function()return true end,GetCanvas=function()return canvas end,GetMapID=function()return 1429 end}
local function noop()end
local all,mapLines={},{}
local function region()
 return setmetatable({Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end},{__index=function()return noop end})
end
function CreateFrame(_,_,parent)
 local f=region();all[#all+1]=f
 f.CreateTexture=region;f.CreateFontString=region
 f.CreateLine=function(_,_,layer)local l=region();if parent==canvas and layer=="OVERLAY" then mapLines[#mapLines+1]=l end;return l end
 return f
end
function AT.GetWalkingNavigationID()return quest,"test"end
function AT.GetFocusedQuestRoutePoint()return quest,1429,goal,.50 end
function AT.GetNativeQuestRoutePointForMap()return goal,.50 end
function AT.GetFocusedQuestWalkingPath()return nil,nil,"unreachable" end
for _,s in ipairs({"NQTDB","NQTDBWalking","WorldRoute","Route"})do assert(loadfile("NQT/"..s..".lua"))("NQT",AT) end
local real=AT.RenderWorldQuestRoute
local snapshot
AT.RenderWorldQuestRoute=function(status,id,shot)snapshot=shot;return real(status,id,shot)end
AT.InitQuestRoute()
assert(not snapshot,"minimap published a hostile fallback")
local function drawn()for _,l in ipairs(mapLines)do if l.shown then return true end end end
assert(not drawn(),"world map drew an independent hostile fallback")
local a,b={map=1429,x=x,y=.50},{map=1429,x=goal,y=.50}
real("unreachable",quest,{quest=quest,bearing=true,from=a,target=b})
assert(not drawn(),"world map replayed a hostile fallback snapshot")
side="Alliance";now=now+2;AT.RefreshQuestRoute()
assert(snapshot and snapshot.bearing and drawn(),"friendly fallback was suppressed")
side="Horde";x,goal=.20,.25;now=now+2;AT.RefreshQuestRoute()
assert(snapshot and snapshot.bearing and drawn(),"known safe path away from threat was suppressed")
side="Horde";x,goal=.20,.80;now=now+2;AT.RefreshQuestRoute()
assert(not snapshot and not drawn(),"last friendly line leaked when direct route became unsafe")
print("PASS minimap/world direct fallback blocked for hostile crossing but kept for friendly and non-crossing routes")
