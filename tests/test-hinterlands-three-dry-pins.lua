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
 [1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531,727,0.2689499887855783},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484,246,0.28330640894539805},
 [1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121,1639,0.3718568312733518},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828,254,0.20980271784970964},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656,975,0.20829408287375095},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766,1055,0.1857263344630187},
 [1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766,1304,0.201169361076995},
 [1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828,737,0.163304284595139},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531,3203,0.34466993840724724},
 [1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125,386,0.25351075803812434},
 [1412]={1412.0,1.0,3.0,1414.0,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413.0,1.0,3.0,1414.0,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414.0,1.0,2.0,947.0,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415.0,0.0,2.0,947.0,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1416]={1416.0,0.0,3.0,1415.0,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},
 [1417]={1417.0,0.0,3.0,1415.0,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1420]={1420.0,0.0,3.0,1415.0,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
 [1421]={1421.0,0.0,3.0,1415.0,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
 [1425]={1425.0,0.0,3.0,1415.0,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1438]={1438.0,1.0,3.0,1414.0,8437.5,-1277.0832519531,11831.25,3814.5832519531},
 [1439]={1439.0,1.0,3.0,1414.0,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},
 [1441]={1441.0,1.0,3.0,1414.0,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
 [1444]={1444.0,1.0,3.0,1414.0,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
 [1448]={1448.0,1.0,3.0,1414.0,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},
 [1452]={1452.0,1.0,3.0,1414.0,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},
 [1456]={1456.0,1.0,3.0,1414.0,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},
 [1457]={1457.0,1.0,3.0,1414.0,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},
 [2482]={2482.0,1.0,3.0,1414.0,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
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

local fixtures={
 {"ash14556-0-out",1425,51.74129353233831,-4095.5223880597014,142,1425,43.78109452736319,-4103.482587064676},
 {"ash14556-0-back",1425,43.78109452736319,-4103.482587064676,134,1425,51.74129353233831,-4095.5223880597014},
 {"ash14556-1-out",1425,43.78109452736319,-4095.5223880597014,140,1425,43.78109452736319,-4111.442786069651},
 {"ash14556-1-back",1425,43.78109452736319,-4111.442786069651,132,1425,43.78109452736319,-4095.5223880597014},
 {"ash14556-2-out",1425,51.74129353233831,-4095.5223880597014,142,1425,43.78109452736319,-4111.442786069651},
 {"ash14556-2-back",1425,43.78109452736319,-4111.442786069651,132,1425,51.74129353233831,-4095.5223880597014},
 {"ash14556-3-out",1425,59.701492537313435,-4095.5223880597014,144,1425,43.78109452736319,-4103.482587064676},
 {"ash14556-3-back",1425,43.78109452736319,-4103.482587064676,134,1425,59.701492537313435,-4095.5223880597014},
 {"ash15086-0-out",1425,417.91044776119406,-3745.273631840796,150,1425,417.91044776119406,-3721.393034825871},
 {"ash15086-0-back",1425,417.91044776119406,-3721.393034825871,134,1425,417.91044776119406,-3745.273631840796},
 {"ash15086-1-out",1425,425.87064676616916,-3745.273631840796,150,1425,417.91044776119406,-3721.393034825871},
 {"ash15086-1-back",1425,417.91044776119406,-3721.393034825871,134,1425,425.87064676616916,-3745.273631840796},
 {"ash15086-2-out",1425,417.91044776119406,-3745.273631840796,150,1425,409.9502487562189,-3721.393034825871},
 {"ash15086-2-back",1425,409.9502487562189,-3721.393034825871,134,1425,417.91044776119406,-3745.273631840796},
 {"ash15086-3-out",1425,433.8308457711443,-3745.273631840796,150,1425,417.91044776119406,-3721.393034825871},
 {"ash15086-3-back",1425,417.91044776119406,-3721.393034825871,134,1425,433.8308457711443,-3745.273631840796},
 {"ash15501-0-out",1425,616.9154228855722,-3657.7114427860697,132,1425,593.0348258706467,-3665.6716417910447},
 {"ash15501-0-back",1425,593.0348258706467,-3665.6716417910447,120,1425,616.9154228855722,-3657.7114427860697},
 {"ash15501-1-out",1425,616.9154228855722,-3657.7114427860697,132,1425,593.0348258706467,-3657.7114427860697},
 {"ash15501-1-back",1425,593.0348258706467,-3657.7114427860697,118,1425,616.9154228855722,-3657.7114427860697},
 {"ash15501-2-out",1425,616.9154228855722,-3657.7114427860697,132,1425,593.0348258706467,-3673.63184079602},
 {"ash15501-2-back",1425,593.0348258706467,-3673.63184079602,122,1425,616.9154228855722,-3657.7114427860697},
 {"ash15501-3-out",1425,616.9154228855722,-3657.7114427860697,132,1425,593.0348258706467,-3649.7512437810947},
 {"ash15501-3-back",1425,593.0348258706467,-3649.7512437810947,116,1425,616.9154228855722,-3657.7114427860697},
}
local expected={["ash14556-1"]=18.924438904793,["ash15086-0"]=30.359981841892,["ash15501-3"]=31.426839757689}
local active=0
for _,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,a,b=run(r,"outdoors",faction)
  local prefix=r[1]:match("^(ash%d+%-%d)")
  local yards=expected[prefix]
  local installed=false
  for _,c in ipairs(AT.NQTDB.MapPinDryLinks[0].rows)do
    if c[11] and c[11][1]==1425 and c[7] and (c[7][1]==14556 or c[7][1]==15086 or c[7][1]==15501) and c[7][2]==10661 then installed=true end
  end
  if yards and installed then
   assert(status=="routed" and path and not path.nearbyApproach and a>0 and b>0 and math.abs(path.yards-yards)<.001,r[1])
   local u,v=norm(r[6],r[7],r[8]); local sel=AT.snapshot.selected
   assert(sel.map==r[6] and sel.x==u and sel.y==v)
   local shift={unpack(r)};shift[8]=r[8]+1
   local _,p,ma,wo=run(shift,"outdoors",faction);assert(not p and ma==0 and wo==0,"off witness pin was routed")
   local floor={unpack(r)};floor[5]=floor[5]+12
   _,p,ma,wo=run(floor,"outdoors",faction);assert(not p and ma==0 and wo==0,"wrong floor pin was routed")
   assert(run(r,"instance",faction)=="interior")
   clientBuild="71037"; _,p,ma,wo=run(r,"outdoors",faction); assert(not p and ma==0 and wo==0,"wrong build allowed"); clientBuild="71139"
   local old=AT.NQTDB.FactionSettlementHazards; local hazards,layer={},{}
   for k,v in pairs(old)do hazards[k]=v end
   for k,v in ipairs(old[0])do layer[k]=v end
   local coords; for _,c in ipairs(AT.NQTDB.MapPinDryLinks[0].rows) do if c[11] and c[11][1]==1425 and (c[7][1]==14556 or c[7][1]==15086 or c[7][1]==15501) then local n=c[11][2][1]; if n[1]==r[3] and n[3]==r[7] and n[4]==r[8] or n[1]==r[7] and n[3]==r[3] and n[4]==r[4] then coords=c[5];break end end end; local waypoint=assert(coords)[math.floor(#coords/2)]
   local bx,by=waypoint[1],waypoint[2]
   local blocked=faction=="Alliance" and 2 or 1
   layer[#layer+1]={blocked,bx-.4,by-.4,bx+.4,by+.4};hazards[0]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"opposing settlement crossed")
   AT.NQTDB.FactionSettlementHazards=old
   active=active+1
  else
   assert(not path and a==0 and b==0,r[1].." controls must remain blank")
  end
 end
end
assert(active==(os.getenv("NQT_563_BEFORE")=="1" and 0 or 12))
print("PASS exact Hinterlands reciprocal 14556/15086/15501 pin matrix, successes="..active)

local fineRestarts={
    {'ash14556-1-out-0',1425,44.791666666667879,-4094.791666666667879,138.99894714355469,1425,43.781094527363187,-4111.442786069651447,0},
    {'ash14556-1-out-1',1425,44.791666666667879,-4096.875000000000000,138.99893188476562,1425,43.781094527363187,-4111.442786069651447,1},
    {'ash14556-1-out-2',1425,44.791666666667879,-4098.958333333332121,138.70108032226562,1425,43.781094527363187,-4111.442786069651447,2},
    {'ash14556-1-back-0',1425,44.791666666667879,-4111.458333333332121,132.84501647949219,1425,43.781094527363187,-4095.522388059701370,0},
    {'ash14556-1-back-1',1425,44.791666666667879,-4109.375000000000000,134.24536132812500,1425,43.781094527363187,-4095.522388059701370,1},
    {'ash14556-1-back-2',1425,44.791666666667879,-4107.291666666667879,135.43682861328125,1425,43.781094527363187,-4095.522388059701370,2},
    {'ash15086-0-out-0',1425,417.708333333332121,-3744.791666666667879,151.60578918457031,1425,417.910447761194064,-3721.393034825870927,0},
    {'ash15086-0-out-1',1425,415.625000000000000,-3742.708333333332121,149.20375061035156,1425,417.910447761194064,-3721.393034825870927,1},
    {'ash15086-0-out-2',1425,413.541666666667879,-3742.708333333332121,148.23338317871094,1425,417.910447761194064,-3721.393034825870927,2},
    {'ash15086-0-back-0',1425,417.708333333332121,-3721.875000000000000,133.20166015625000,1425,417.910447761194064,-3745.273631840796043,0},
    {'ash15086-0-back-1',1425,417.708333333332121,-3723.958333333332121,134.36012268066406,1425,417.910447761194064,-3745.273631840796043,1},
    {'ash15086-0-back-2',1425,417.708333333332121,-3726.041666666667879,135.71601867675781,1425,417.910447761194064,-3745.273631840796043,2},
    {'ash15501-3-out-0',1425,617.708333333332121,-3657.291666666667879,130.77319335937500,1425,593.034825870646728,-3649.751243781094672,0},
    {'ash15501-3-out-1',1425,615.625000000000000,-3657.291666666667879,130.01724243164062,1425,593.034825870646728,-3649.751243781094672,1},
    {'ash15501-3-out-2',1425,613.541666666667879,-3657.291666666667879,129.21244812011719,1425,593.034825870646728,-3649.751243781094672,2},
    {'ash15501-3-back-0',1425,592.708333333332121,-3648.958333333332121,115.13195800781250,1425,616.915422885572184,-3657.711442786069711,0},
    {'ash15501-3-back-1',1425,594.791666666667879,-3648.958333333332121,115.78447723388672,1425,616.915422885572184,-3657.711442786069711,1},
    {'ash15501-3-back-2',1425,596.875000000000000,-3648.958333333332121,116.16236114501953,1425,616.915422885572184,-3657.711442786069711,2},
}

-- Six first fine centers were surveyed independently. Other centers and
-- arbitrary nearby pin coordinates must not enter these exact paths.
local coldHashes={316651257,920277716,1628837388,2003084632,557381354,429359728}
local coldDistances={17.677358,17.913747,29.837353,29.837353,30.529667,30.569341}
local baseline=os.getenv("NQT_CAPTURE_HINTERLANDS_RESTART")
local view
WorldMapFrame.GetMapID=function()return view or hostMap end
for _,faction in ipairs({"Horde","Alliance"}) do
    for _,v in ipairs({1425,1415}) do
        view=v
        for i,r in ipairs(fineRestarts) do
            local function observe(which,flag,modified)
                local p=modified or r
                clientBuild=which=="build" and "71037" or "71139"
                local old=AT.NQTDB.FactionSettlementHazards
                if which=="hostile" then
                    local layer,copy={},{}
                    for k,v in pairs(old) do copy[k]=v end
                    for k,v in ipairs(old[0])do layer[k]=v end
                    layer[#layer+1]={faction=="Horde" and 1 or 2,p[3]-.3,p[4]-.3,p[3]+.3,p[4]+.3}
                    copy[0]=layer;AT.NQTDB.FactionSettlementHazards=copy
                end
                local status,route,a,b,c=run(p,flag or "outdoors",faction)
                AT.NQTDB.FactionSettlementHazards=old
                local h=7
                for _,w in ipairs(route and route.waypoints or {}) do
                    h=(h*31+w.map*97+math.floor(w.x*1e10)*3+math.floor(w.y*1e10)*11)%2147483647
                end
                if baseline then print("HINTERLANDS-COLD",faction,v,r[1],which,status,route and route.yards or 0,a,b,c,h) end
                if baseline~="base" then
                    local slot=math.floor((i-1)/3)+1
                    if r[9]==0 and which=="exact" then
                        assert(status=="routed" and route and math.abs(route.yards-coldDistances[slot])<.001
                            and a>0 and b>0 and c==0 and h==coldHashes[slot],"exact first fine center must restart: "..r[1])
                    else
                        assert(h~=coldHashes[slot],"unverified restart must not borrow the new signed path: "..r[1]..":"..which)
                    end
                end
            end
            observe("exact")
            if r[9]==0 then
                local function perturbed(col,delta)local p={unpack(r)};p[col]=p[col]+delta;return p end
                observe("origin",nil,perturbed(3,-1));observe("pin",nil,perturbed(8,1))
                observe("height",nil,perturbed(5,12));observe("build")
                observe("inside","indoors");observe("instance","instance");observe("hostile")
            end
        end
    end
end
print("Verified Hinterlands first fine-center restarts, both views and factions, unchanged surrounding controls")
