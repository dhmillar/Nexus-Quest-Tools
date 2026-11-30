-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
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
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},
}
local hostMap=1414
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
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
 HasUserWaypoint=function()return true end,
 GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)}end,
}
function UnitPosition() return x,y,z,world end
local clientBuild="71139"
function GetBuildInfo()return "1.60.1",clientBuild end
function UnitFactionGroup()return side end
function IsIndoors()return indoors end
function IsSwimming()return mode=="swimming" end
function IsInInstance()return instance end
function GetTime()return t end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local callbacks=0
 while #q>0 do callbacks=callbacks+1;assert(callbacks<2500,"cooperative callback cap");table.remove(q,1)()end
 return callbacks
end
function AT.GetQuestNavigationID()return 2605 end -- pin override must win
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
 world=chart[m][2];hostMap=r.view or chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(nav==-1 and d=="waypoint")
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
AT.InitQuestRoute()


local cases={
 {"farholde-4171-0-0-out",2548,-9073.2,-4965.1,41.325496673583984,2548,-8942.2,-4600,387.89046134185907,"dryCell","signed floor","outdoors"},
 {"farholde-4171-0-0-back",2548,-8942.2,-4600,26.17839813232422,2548,-9073.2,-4965.1,387.89046134185907,"dryCell","signed floor","outdoors"},
 {"farholde-23-0-0-out",2548,-9073.2,-4965.1,41.325496673583984,2548,-9112.4,-4158.3,807.7517440402095,"dryCell","signed floor","outdoors"},
 {"farholde-23-0-0-back",2548,-9112.4,-4158.3,24.93851661682129,2548,-9073.2,-4965.1,807.7517440402095,"dryCell","signed floor","outdoors"},
}
local function neutral(q,why,mode,faction,projection)
 local status,p,minimapLines,mapLines=run(q,mode or "outdoors",faction or "Alliance",projection)
 assert(status==why and p==nil and minimapLines==0 and mapLines==0,q[1].." "..tostring(status).." expected "..why)
end
local function ready(q,len)
 local status,p,mini,large,work=run(q,"outdoors","Alliance")
 assert(status=="routed" and p and math.abs(p.yards-len)<.001 and work<=8,q[1].." "..tostring(status).." "..tostring(p and p.yards).." "..work)
 assert(mini>0 and large>0,"both real maps need a visible route")
 local pin=AT.snapshot.selected;local a,b=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-a)+math.abs(pin.y-b)<1e-10)
 local stored=C_Map.GetUserWaypoint();local u,v=stored.position:GetXY()
 assert(stored.uiMapID==q[6] and u==a and v==b)
 return p
end
local stock=os.getenv("NQT_EXPECT_STOCK")=="1"
for _,row in ipairs(cases) do
 if stock then neutral(row,"unreachable")
 else
  local len=row[1]:find("4171",1,true) and 462.935 or 927.620
  ready(row,len)
  row.view=2548;ready(row,len);row.view=nil
 end
 neutral(row,"hostile_settlement",nil,"Horde")
end
if stock then print("PASS reproduces four failed Farholde paths with four unchanged enemy refusals");return end

local hold=cases[1]
neutral(hold,"interior","indoors")
neutral(hold,"interior","instance")
neutral(hold,"not_walking","swimming")
neutral(hold,"projection",nil,"Alliance","not-ready");ready(hold,462.935)
clientBuild="71037";neutral(hold,"unreachable");clientBuild="71139"
local data=AT.NQTDB.MapPinDryLinks[0]
local struck
for _,row in ipairs(data.rows)do
 local pair=row[7]
 if pair and pair[1]==3938 and pair[2]==4171 then struck=row;break end
end
assert(struck and struck[6]==1 and #struck[5]==81)
local scope=struck[8][1];struck[8][1]={0,0,0,0};neutral(hold,"unreachable");struck[8][1]=scope
local gate=struck[5];local i=math.floor(#gate/2);local u,v=gate[i],gate[i+1]
local bx,by=(u[1]+v[1])*.5,(u[2]+v[2])*.5
local h=AT.NQTDB.FactionSettlementHazards;local old=h[0];local add,temp={},{}
for k,v in pairs(h) do temp[k]=v end
for i,v in ipairs(old) do add[i]=v end
add[#add+1]={2,bx-.5,by-.5,bx+.5,by+.5};temp[0]=add
AT.NQTDB.FactionSettlementHazards=temp
-- Force fresh faction cache; no alternative row admitted in this exact endpoint scope.
neutral(hold,"hostile_settlement",nil,"Horde")
neutral(hold,"unreachable",nil,"Alliance")
AT.NQTDB.FactionSettlementHazards=h;neutral(hold,"hostile_settlement",nil,"Horde")
ready(hold,462.935)
print("PASS Riverglades Farholde: four dry routes on both maps, exact pins, four hostile refusals and safety controls")
