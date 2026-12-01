-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
function CreateFrame(_,_,parent)
 local f=widget()
 f.parent=parent
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
-- Published chart rectangles for WoW Forever build 71139. Test points
-- independently sampled from dry terrain; not a claim about a live pin.
local chart={
 [1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},
 [1437]={1437,0,3,1415,-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
}
local hostMap=1415
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=2548,0,0,0,2548,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
local exposeWaypoint,missingHeight=true,false
local function norm(i,X,Y)
 local a=chart[i];if a then return (a[8]-Y)/(a[8]-a[6]),(a[7]-X)/(a[7]-a[5])end
end
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local function onMap(i,X,Y)
 local u,v=norm(i,X,Y)
 if u and u>=0 and u<=1 and v>=0 and v<=1 then return vec(u,v)end
end
C_Map={
 GetBestMapForUnit=function()return m end,
 GetMapInfo=function(i)local a=chart[i];if a then return {mapType=a[3],parentMapID=a[4]}end end,
 GetMapWorldSize=function(i)local a=chart[i];if a then return a[8]-a[6],a[7]-a[5]end end,
 GetPlayerMapPosition=function(i)return onMap(i,x,y)end,
 GetMapPosFromWorldPos=function(w,p,i)
  local X,Y=p:GetXY()
  if crossProject=="not-ready" then return end
  if i then
   if not chart[i] or chart[i][2]~=w then return end
   return i,onMap(i,X,Y)
  end
  local best,vec
  for k,r in pairs(chart) do
   local v=r[2]==w and r[3]==3 and onMap(k,X,Y)
   if v and (not best or k<best) then best,vec=k,v end
  end
  return best,vec
 end,
 GetWorldPosFromMapPos=function(i,p)
  local a=chart[i];if not a then return end
  local U,V=p:GetXY();return a[2],vec(a[7]-(a[7]-a[5])*V,a[8]-(a[8]-a[6])*U)
 end,
 HasUserWaypoint=function()return exposeWaypoint end,
 GetUserWaypoint=function()if exposeWaypoint then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end,
}
function UnitPosition() if missingHeight then return x,y,nil,world end;return x,y,z,world end
local clientBuild="71139"
function GetBuildInfo()return "1.60.1",clientBuild end
function UnitFactionGroup()return side end
function IsIndoors()return indoors end
function IsInInstance()return instance end
function GetTime()return t end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local callbacks=0
 while #q>0 do callbacks=callbacks+1;assert(callbacks<2500,"cooperative callback cap");table.remove(q,1)()end
 return callbacks
end
function AT.IsQuestTurnInNavigation()return type(N)=="string" and N:sub(1,6)=="return" end
local actualID=549
function AT.GetQuestNavigationID()return actualID end -- pin override must win
function AT.GetFocusedQuestRouteTargets()local a,b=norm(tm,tx,ty);return actualID,{{map=tm,x=a,y=b}},{}end
for _,f in ipairs({"Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end
local function run(r,flag,faction,project)
 N,m,x,y,z,tm,tx,ty=r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(exposeWaypoint and nav==-1 and d=="waypoint" or not exposeWaypoint and nav==actualID)
 local prev=called
 local n=update()
 local status,path=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local miniLines,worldLines=0,0
 for _,a in ipairs(widgetList) do
  if a.isLine and a.shown and a.parent.shown then
   if a.parent.parent==worldCanvas then worldLines=worldLines+1 else miniLines=miniLines+1 end
  end
 end
 local cs={}
 if path then
  local goal=AT.snapshot.selected;assert(goal and goal.map==tm,"cross-zone selected pin replaced or lost")
  assert(path.cumulativeYards[#path.waypoints]==path.yards,"path and measured distance must agree")
  for i,p in ipairs(path.waypoints) do
   cs[p.map]=true
   if i>1 then
    assert(path.cumulativeYards[i]>path.cumulativeYards[i-1],"strict progress")
    assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],p),"verified path cannot cross blocked settlements")
   end
  end
 elseif indoors or instance then assert(called==prev and status=="interior","open dry or cave guard bypassed") end
 return status,path,miniLines,worldLines,n
end


local rows={{549,'Horde',1424,-448.8,-1418.7,97.3776016235352,-36.5,-928.4,54.4772872924805},{470,'Alliance',1437,-2872.8,-2249,27.9982509613037,-3748,-874.3,10.3581199645996}}
AT.InitQuestRoute()
for _,v in ipairs(rows)do local id,side,m,ax,ay,az,bx,by,bz=unpack(v);actualID=id
 for _,pin in ipairs({true,false})do exposeWaypoint=pin
  for _,r in ipairs({{"return",m,ax,ay,az,m,bx,by},{"outbound",m,bx,by,bz,m,ax,ay}})do
   local s,p,M,W,n=run(r,"outdoors",side);print(id,pin and "pin" or "quest",r[1],s,p and p.yards,M,W,n)
  end
 end
end
local row=rows[2];local id,side,m,ax,ay,az,bx,by,bz=unpack(row);actualID=id
local db=assert(AT.NQTDB.NativeSurveyLegs[1437])
for _,pin in ipairs({true,false})do exposeWaypoint=pin
 for _,r in ipairs({{"return",m,ax,ay,az,m,bx,by},{"outbound",m,bx,by,bz,m,ax,ay}})do
  local function callone(r,mode,side,build,value)
   AT.NQTDB.NativeSurveyLegs[1437]=value;clientBuild=build or "71139"
   local s,p,m,w,n=run(r,mode or "outdoors",side or "Alliance");return {s,p and p.yards,m,w,n}
  end
  local function touch(r,mode,side,build)
   local a=callone(r,mode,side,build,nil);local b=callone(r,mode,side,build,db);for i=1,5 do assert(a[i]==b[i],"guard regression at "..i)end
  end
  touch(r,nil,"Horde");touch(r,nil,"Unknown");touch(r,"indoors");touch(r,"instance");touch(r,nil,nil,"71140");
  local high={unpack(r)};high[5]=high[5]+15;touch(high);local leg=db.legs[1];local tile=1600/3;local cell=tile/256
  local function padInfo(v)
   local i,j=math.floor((32*tile-v[8])/cell),math.floor((32*tile-v[7])/cell)
   local key=i*16384+j
   local pad=assert(leg.pinPads)[v[1]=="return" and 2 or 1]
   local cx,cy=32*tile-(j+.5)*cell,32*tile-(i+.5)*cell
   local offset=(v[7]-cx)^2+(v[8]-cy)^2
   return pad[key]~=nil and offset<=.8^2,key,math.sqrt(offset)
  end
  local shifted={unpack(r)};shifted[7]=shifted[7]+10
  local signed,key,delta=padInfo(shifted)
  print("shifted guard classification",pin,r[1],signed,key,delta)
  assert(signed and key==(r[1]=="return" and 141092610 or 151905630),"original displaced coordinates should be signed")
  if pin then
   local old=callone(shifted,nil,nil,nil,nil);local new=callone(shifted,nil,nil,nil,db)
   assert(old[2] and new[1]=="routed" and old[2]-new[2]>400 and new[3]>0 and new[4]>0)
  else touch(shifted) end
  local wrong={unpack(r)};wrong[7]=wrong[7]+24
  assert(not padInfo(wrong),"negative control must be outside signed destination footprint")
  touch(wrong)
  local old=callone(r,nil,nil,nil,nil);local new=callone(r,nil,nil,nil,db);assert(old[1]=="routed" and old[2]>2350 and new[1]=="routed" and new[2]<1871 and new[2]>1860 and new[3]>0 and new[4]>0)
 end
end
print("PASS 30 stock-equivalence controls, 2 intended signed-pin acceptances, and 4 improvement comparisons")


