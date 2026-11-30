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
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
}
local hostMap=1415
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
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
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
 {{"ferwood0-out",1444,-5066.666666666667,1962.189054726368,178.947647094727,1444,-5042.786069651742,1994.029850746269},{"ferwood0-back",1444,-5042.786069651742,1994.029850746269,173.375717163086,1444,-5066.666666666667,1962.189054726368},{-5059.375,1978.125},46.94724101717},
 {{"ferwood1-out",1444,-5050.746268656717,1994.029850746269,166.726745605469,1444,-5074.626865671642,1986.069651741294},{"ferwood1-back",1444,-5074.626865671642,1986.069651741294,153.098785400391,1444,-5050.746268656717,1994.029850746269},{-5063.541666666668,1992.708333333334},27.958838981152},
 {{"ferwood3-out",1444,-5066.666666666667,1962.189054726368,178.947647094727,1444,-5034.825870646766,1986.069651741294},{"ferwood3-back",1444,-5034.825870646766,1986.069651741294,170.303894042969,1444,-5066.666666666667,1962.189054726368},{-5055.208333333332,1980.208333333334},51.658302406817},
 {{"ferwood4-out",1444,-5050.746268656717,1994.029850746269,166.726745605469,1444,-5082.587064676617,1986.069651741294},{"ferwood4-back",1444,-5082.587064676617,1986.069651741294,152.37614440918,1444,-5050.746268656717,1994.029850746269},{-5067.708333333332,1992.708333333334},36.007055966139},
 {{"ferwood11-out",1444,-5042.786069651742,1954.228855721393,188.705490112305,1444,-5074.626865671642,1986.069651741294},{"ferwood11-back",1444,-5074.626865671642,1986.069651741294,153.098785400391,1444,-5042.786069651742,1954.228855721393},{-5067.708333333332,1965.625},58.153925816063},
 {{"ferwood13-out",1444,-5042.786069651742,1938.308457711443,184.448287963867,1444,-5074.626865671642,1986.069651741294},{"ferwood13-back",1444,-5074.626865671642,1986.069651741294,153.098785400391,1444,-5042.786069651742,1938.308457711443},{-5065.625,1961.458333333334},67.981916703089},
}

local before=(...)=="before" or os.getenv("NQT_FERALAS_RIDGE_BEFORE")=="1"
local restored=0
for _,pair in ipairs(cases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    AT.db.routeStraightFallback=true;blank(shifted);AT.db.routeStraightFallback=false
    local movedStart={unpack(r)};movedStart[4]=movedStart[4]+.1;blank(movedStart)
    local parentGoal={unpack(r)};parentGoal[6]=1414;blank(parentGoal)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    restored=restored+1
   end
  end
 end
end
assert(restored==(before and 0 or 24))
print("PASS Feralas western ridge exact signed dry native pin recoveries="..restored)
