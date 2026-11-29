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
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1439]={1439,1,3,1414,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},
 [1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},
 [1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},
 [2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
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


local cases={
 {"winterspring-22163-questlog-source-forward",1452,6471.7,-2751.4,553.0628662109375,1452,6364.179104477612,-2710.44776119403,"Alliance",169.405},
 {"winterspring-22163-questlog-source-forward",1452,6471.7,-2751.4,553.0628662109375,1452,6364.179104477612,-2710.44776119403,"Horde",169.405},
 {"winterspring-22163-questlog-source-reverse",1452,6364.179104477612,-2710.44776119403,589.2798461914062,1452,6471.7,-2751.4,"Alliance",169.405},
 {"winterspring-22163-questlog-source-reverse",1452,6364.179104477612,-2710.44776119403,589.2798461914062,1452,6471.7,-2751.4,"Horde",169.405},
 {"winterspring-22163-terrain-control-forward",1452,6403.980099502488,-2726.36815920398,555.4905395507812,1452,6364.179104477612,-2710.44776119403,"Alliance",81.277},
 {"winterspring-22163-terrain-control-forward",1452,6403.980099502488,-2726.36815920398,555.4905395507812,1452,6364.179104477612,-2710.44776119403,"Horde",81.277},
 {"winterspring-22163-terrain-control-reverse",1452,6364.179104477612,-2710.44776119403,589.2798461914062,1452,6403.980099502488,-2726.36815920398,"Alliance",81.277},
 {"winterspring-22163-terrain-control-reverse",1452,6364.179104477612,-2710.44776119403,589.2798461914062,1452,6403.980099502488,-2726.36815920398,"Horde",81.277},
 {"winterspring-22453-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6666.666666666667,-2925.3731343283584,"Alliance",536.822},
 {"winterspring-22453-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6666.666666666667,-2925.3731343283584,"Horde",536.822},
 {"winterspring-22453-questlog-source-reverse",1452,6666.666666666667,-2925.3731343283584,591.1358032226562,1452,6771.8,-2782.2,"Alliance",536.822},
 {"winterspring-22453-questlog-source-reverse",1452,6666.666666666667,-2925.3731343283584,591.1358032226562,1452,6771.8,-2782.2,"Horde",536.822},
 {"winterspring-22453-terrain-control-forward",1452,6650.746268656717,-2941.2935323383085,578.4911499023438,1452,6666.666666666667,-2925.3731343283584,"Alliance",31.135},
 {"winterspring-22453-terrain-control-forward",1452,6650.746268656717,-2941.2935323383085,578.4911499023438,1452,6666.666666666667,-2925.3731343283584,"Horde",31.135},
 {"winterspring-22453-terrain-control-reverse",1452,6666.666666666667,-2925.3731343283584,591.1358032226562,1452,6650.746268656717,-2941.2935323383085,"Alliance",31.135},
 {"winterspring-22453-terrain-control-reverse",1452,6666.666666666667,-2925.3731343283584,591.1358032226562,1452,6650.746268656717,-2941.2935323383085,"Horde",31.135},
 {"winterspring-22651-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6849.751243781095,-2829.8507462686566,"Alliance",835.533},
 {"winterspring-22651-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6849.751243781095,-2829.8507462686566,"Horde",835.533},
 {"winterspring-22651-questlog-source-reverse",1452,6849.751243781095,-2829.8507462686566,612.8142700195312,1452,6771.8,-2782.2,"Alliance",835.533},
 {"winterspring-22651-questlog-source-reverse",1452,6849.751243781095,-2829.8507462686566,612.8142700195312,1452,6771.8,-2782.2,"Horde",835.533},
 {"winterspring-22651-terrain-control-forward",1452,6801.9900497512435,-2821.8905472636816,601.103515625,1452,6849.751243781095,-2829.8507462686566,"Alliance",58.068},
 {"winterspring-22651-terrain-control-forward",1452,6801.9900497512435,-2821.8905472636816,601.103515625,1452,6849.751243781095,-2829.8507462686566,"Horde",58.068},
 {"winterspring-22651-terrain-control-reverse",1452,6849.751243781095,-2829.8507462686566,612.8142700195312,1452,6801.9900497512435,-2821.8905472636816,"Alliance",58.068},
 {"winterspring-22651-terrain-control-reverse",1452,6849.751243781095,-2829.8507462686566,612.8142700195312,1452,6801.9900497512435,-2821.8905472636816,"Horde",58.068},
 {"winterspring-22670-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6897.512437810946,-2790.049751243781,"Alliance",943.856},
 {"winterspring-22670-questlog-source-forward",1452,6771.8,-2782.2,583.7177124023438,1452,6897.512437810946,-2790.049751243781,"Horde",943.856},
 {"winterspring-22670-questlog-source-reverse",1452,6897.512437810946,-2790.049751243781,612.1113891601562,1452,6771.8,-2782.2,"Alliance",943.856},
 {"winterspring-22670-questlog-source-reverse",1452,6897.512437810946,-2790.049751243781,612.1113891601562,1452,6771.8,-2782.2,"Horde",943.856},
 {"winterspring-22670-terrain-control-forward",1452,6801.9900497512435,-2821.8905472636816,601.103515625,1452,6897.512437810946,-2790.049751243781,"Alliance",166.39},
 {"winterspring-22670-terrain-control-forward",1452,6801.9900497512435,-2821.8905472636816,601.103515625,1452,6897.512437810946,-2790.049751243781,"Horde",166.39},
 {"winterspring-22670-terrain-control-reverse",1452,6897.512437810946,-2790.049751243781,612.1113891601562,1452,6801.9900497512435,-2821.8905472636816,"Alliance",166.39},
 {"winterspring-22670-terrain-control-reverse",1452,6897.512437810946,-2790.049751243781,612.1113891601562,1452,6801.9900497512435,-2821.8905472636816,"Horde",166.39},
 {"hyjal-19952-questlog-source-forward",2482,4651.4,-2161.5,1145.1358642578125,2482,4589.054726368159,-2248.756218905473,"Alliance",137.981},
 {"hyjal-19952-questlog-source-forward",2482,4651.4,-2161.5,1145.1358642578125,2482,4589.054726368159,-2248.756218905473,"Horde",137.981},
 {"hyjal-19952-questlog-source-reverse",2482,4589.054726368159,-2248.756218905473,1191.8232421875,2482,4651.4,-2161.5,"Alliance",137.981},
 {"hyjal-19952-questlog-source-reverse",2482,4589.054726368159,-2248.756218905473,1191.8232421875,2482,4651.4,-2161.5,"Horde",137.981},
 {"hyjal-19952-terrain-control-forward",2482,4589.054726368159,-2200.9950248756218,1165.8011474609375,2482,4589.054726368159,-2248.756218905473,"Alliance",53.15},
 {"hyjal-19952-terrain-control-forward",2482,4589.054726368159,-2200.9950248756218,1165.8011474609375,2482,4589.054726368159,-2248.756218905473,"Horde",53.15},
 {"hyjal-19952-terrain-control-reverse",2482,4589.054726368159,-2248.756218905473,1191.8232421875,2482,4589.054726368159,-2200.9950248756218,"Alliance",53.15},
 {"hyjal-19952-terrain-control-reverse",2482,4589.054726368159,-2248.756218905473,1191.8232421875,2482,4589.054726368159,-2200.9950248756218,"Horde",53.15},
 {"hyjal-20030-questlog-source-forward",2482,4677.7,-2058.3,1222.330078125,2482,4636.81592039801,-2009.950248756219,"Alliance",604.23},
 {"hyjal-20030-questlog-source-forward",2482,4677.7,-2058.3,1222.330078125,2482,4636.81592039801,-2009.950248756219,"Horde",604.23},
 {"hyjal-20030-questlog-source-reverse",2482,4636.81592039801,-2009.950248756219,1170.16162109375,2482,4677.7,-2058.3,"Alliance",604.23},
 {"hyjal-20030-questlog-source-reverse",2482,4636.81592039801,-2009.950248756219,1170.16162109375,2482,4677.7,-2058.3,"Horde",604.23},
 {"hyjal-20030-terrain-control-forward",2482,4612.935323383084,-2025.870646766169,1151.8980712890625,2482,4636.81592039801,-2009.950248756219,"Alliance",40.891},
 {"hyjal-20030-terrain-control-forward",2482,4612.935323383084,-2025.870646766169,1151.8980712890625,2482,4636.81592039801,-2009.950248756219,"Horde",40.891},
 {"hyjal-20030-terrain-control-reverse",2482,4636.81592039801,-2009.950248756219,1170.16162109375,2482,4612.935323383084,-2025.870646766169,"Alliance",40.891},
 {"hyjal-20030-terrain-control-reverse",2482,4636.81592039801,-2009.950248756219,1170.16162109375,2482,4612.935323383084,-2025.870646766169,"Horde",40.891},
 {"hyjal-20538-questlog-source-forward",2482,5036.8,-1406.1,1337.10400390625,2482,4963.184079601991,-1397.0149253731342,"Alliance",96.711},
 {"hyjal-20538-questlog-source-forward",2482,5036.8,-1406.1,1337.10400390625,2482,4963.184079601991,-1397.0149253731342,"Horde",96.711},
 {"hyjal-20538-questlog-source-reverse",2482,4963.184079601991,-1397.0149253731342,1366.77099609375,2482,5036.8,-1406.1,"Alliance",96.711},
 {"hyjal-20538-questlog-source-reverse",2482,4963.184079601991,-1397.0149253731342,1366.77099609375,2482,5036.8,-1406.1,"Horde",96.711},
 {"hyjal-20538-terrain-control-forward",2482,4987.064676616916,-1404.9751243781095,1343.67626953125,2482,4963.184079601991,-1397.0149253731342,"Alliance",48.95},
 {"hyjal-20538-terrain-control-forward",2482,4987.064676616916,-1404.9751243781095,1343.67626953125,2482,4963.184079601991,-1397.0149253731342,"Horde",48.95},
 {"hyjal-20538-terrain-control-reverse",2482,4963.184079601991,-1397.0149253731342,1366.77099609375,2482,4987.064676616916,-1404.9751243781095,"Alliance",48.95},
 {"hyjal-20538-terrain-control-reverse",2482,4963.184079601991,-1397.0149253731342,1366.77099609375,2482,4987.064676616916,-1404.9751243781095,"Horde",48.95},
 {"hyjal-20561-questlog-source-forward",2482,4870.9,-1573.4,1330.5032958984375,2482,4987.064676616916,-1643.7810945273632,"Alliance",164.767},
 {"hyjal-20561-questlog-source-forward",2482,4870.9,-1573.4,1330.5032958984375,2482,4987.064676616916,-1643.7810945273632,"Horde",164.767},
 {"hyjal-20561-questlog-source-reverse",2482,4987.064676616916,-1643.7810945273632,1351.2740478515625,2482,4870.9,-1573.4,"Alliance",164.767},
 {"hyjal-20561-questlog-source-reverse",2482,4987.064676616916,-1643.7810945273632,1351.2740478515625,2482,4870.9,-1573.4,"Horde",164.767},
 {"hyjal-20561-terrain-control-forward",2482,4971.144278606966,-1619.9004975124378,1339.1627197265625,2482,4987.064676616916,-1643.7810945273632,"Alliance",41.501},
 {"hyjal-20561-terrain-control-forward",2482,4971.144278606966,-1619.9004975124378,1339.1627197265625,2482,4987.064676616916,-1643.7810945273632,"Horde",41.501},
 {"hyjal-20561-terrain-control-reverse",2482,4987.064676616916,-1643.7810945273632,1351.2740478515625,2482,4971.144278606966,-1619.9004975124378,"Alliance",41.501},
 {"hyjal-20561-terrain-control-reverse",2482,4987.064676616916,-1643.7810945273632,1351.2740478515625,2482,4971.144278606966,-1619.9004975124378,"Horde",41.501},
 {"hyjal-20829-questlog-source-forward",2482,5099.1,-2382,1421.930908203125,2482,5170.149253731343,-2288.557213930348,"Alliance",1023.231},
 {"hyjal-20829-questlog-source-forward",2482,5099.1,-2382,1421.930908203125,2482,5170.149253731343,-2288.557213930348,"Horde",1023.231},
 {"hyjal-20829-questlog-source-reverse",2482,5170.149253731343,-2288.557213930348,1280.9261474609375,2482,5099.1,-2382,"Alliance",1023.231},
 {"hyjal-20829-questlog-source-reverse",2482,5170.149253731343,-2288.557213930348,1280.9261474609375,2482,5099.1,-2382,"Horde",1023.231},
 {"hyjal-20829-terrain-control-forward",2482,5186.0696517412935,-2264.676616915423,1269.3348388671875,2482,5170.149253731343,-2288.557213930348,"Alliance",40.966},
 {"hyjal-20829-terrain-control-forward",2482,5186.0696517412935,-2264.676616915423,1269.3348388671875,2482,5170.149253731343,-2288.557213930348,"Horde",40.966},
 {"hyjal-20829-terrain-control-reverse",2482,5170.149253731343,-2288.557213930348,1280.9261474609375,2482,5186.0696517412935,-2264.676616915423,"Alliance",40.966},
 {"hyjal-20829-terrain-control-reverse",2482,5170.149253731343,-2288.557213930348,1280.9261474609375,2482,5186.0696517412935,-2264.676616915423,"Horde",40.966},
 {"hyjal-20852-questlog-source-forward",2482,5354.6,-2772.6,1510.5970458984375,2482,5178.109452736318,-2782.089552238806,"Alliance",224.44},
 {"hyjal-20852-questlog-source-forward",2482,5354.6,-2772.6,1510.5970458984375,2482,5178.109452736318,-2782.089552238806,"Horde",224.44},
 {"hyjal-20852-questlog-source-reverse",2482,5178.109452736318,-2782.089552238806,1565.5989990234375,2482,5354.6,-2772.6,"Alliance",224.44},
 {"hyjal-20852-questlog-source-reverse",2482,5178.109452736318,-2782.089552238806,1565.5989990234375,2482,5354.6,-2772.6,"Horde",224.44},
 {"hyjal-20852-terrain-control-forward",2482,5201.9900497512435,-2758.208955223881,1542.6102294921875,2482,5178.109452736318,-2782.089552238806,"Alliance",61.939},
 {"hyjal-20852-terrain-control-forward",2482,5201.9900497512435,-2758.208955223881,1542.6102294921875,2482,5178.109452736318,-2782.089552238806,"Horde",61.939},
 {"hyjal-20852-terrain-control-reverse",2482,5178.109452736318,-2782.089552238806,1565.5989990234375,2482,5201.9900497512435,-2758.208955223881,"Alliance",61.939},
 {"hyjal-20852-terrain-control-reverse",2482,5178.109452736318,-2782.089552238806,1565.5989990234375,2482,5201.9900497512435,-2758.208955223881,"Horde",61.939},
 {"hyjal-20904-questlog-source-forward",2482,5354.6,-2772.6,1510.5970458984375,2482,5209.950248756219,-2670.6467661691545,"Alliance",270.49},
 {"hyjal-20904-questlog-source-forward",2482,5354.6,-2772.6,1510.5970458984375,2482,5209.950248756219,-2670.6467661691545,"Horde",270.49},
 {"hyjal-20904-questlog-source-reverse",2482,5209.950248756219,-2670.6467661691545,1552.149658203125,2482,5354.6,-2772.6,"Alliance",270.49},
 {"hyjal-20904-questlog-source-reverse",2482,5209.950248756219,-2670.6467661691545,1552.149658203125,2482,5354.6,-2772.6,"Horde",270.49},
 {"hyjal-20904-terrain-control-forward",2482,5194.0298507462685,-2686.5671641791046,1564.759521484375,2482,5209.950248756219,-2670.6467661691545,"Alliance",33.05},
 {"hyjal-20904-terrain-control-forward",2482,5194.0298507462685,-2686.5671641791046,1564.759521484375,2482,5209.950248756219,-2670.6467661691545,"Horde",33.05},
 {"hyjal-20904-terrain-control-reverse",2482,5209.950248756219,-2670.6467661691545,1552.149658203125,2482,5194.0298507462685,-2686.5671641791046,"Alliance",33.05},
 {"hyjal-20904-terrain-control-reverse",2482,5209.950248756219,-2670.6467661691545,1552.149658203125,2482,5194.0298507462685,-2686.5671641791046,"Horde",33.05},
 {"hyjal-21121-questlog-source-forward",2482,5276.6,-2034.5,1284.9703369140625,2482,5385.074626865672,-2073.63184079602,"Alliance",149.931},
 {"hyjal-21121-questlog-source-forward",2482,5276.6,-2034.5,1284.9703369140625,2482,5385.074626865672,-2073.63184079602,"Horde",149.931},
 {"hyjal-21121-questlog-source-reverse",2482,5385.074626865672,-2073.63184079602,1320.6624755859375,2482,5276.6,-2034.5,"Alliance",149.931},
 {"hyjal-21121-questlog-source-reverse",2482,5385.074626865672,-2073.63184079602,1320.6624755859375,2482,5276.6,-2034.5,"Horde",149.931},
 {"hyjal-21121-terrain-control-forward",2482,5353.233830845771,-2065.6716417910447,1286.6170654296875,2482,5385.074626865672,-2073.63184079602,"Alliance",57.14},
 {"hyjal-21121-terrain-control-forward",2482,5353.233830845771,-2065.6716417910447,1286.6170654296875,2482,5385.074626865672,-2073.63184079602,"Horde",57.14},
 {"hyjal-21121-terrain-control-reverse",2482,5385.074626865672,-2073.63184079602,1320.6624755859375,2482,5353.233830845771,-2065.6716417910447,"Alliance",57.14},
 {"hyjal-21121-terrain-control-reverse",2482,5385.074626865672,-2073.63184079602,1320.6624755859375,2482,5353.233830845771,-2065.6716417910447,"Horde",57.14},
 {"hyjal-21163-questlog-source-forward",2482,5276.6,-2034.5,1284.9703369140625,2482,5408.955223880597,-2089.5522388059703,"Alliance",189.837},
 {"hyjal-21163-questlog-source-forward",2482,5276.6,-2034.5,1284.9703369140625,2482,5408.955223880597,-2089.5522388059703,"Horde",189.837},
 {"hyjal-21163-questlog-source-reverse",2482,5408.955223880597,-2089.5522388059703,1343.11328125,2482,5276.6,-2034.5,"Alliance",189.837},
 {"hyjal-21163-questlog-source-reverse",2482,5408.955223880597,-2089.5522388059703,1343.11328125,2482,5276.6,-2034.5,"Horde",189.837},
 {"hyjal-21163-terrain-control-forward",2482,5353.233830845771,-2065.6716417910447,1286.6170654296875,2482,5408.955223880597,-2089.5522388059703,"Alliance",97.046},
 {"hyjal-21163-terrain-control-forward",2482,5353.233830845771,-2065.6716417910447,1286.6170654296875,2482,5408.955223880597,-2089.5522388059703,"Horde",97.046},
 {"hyjal-21163-terrain-control-reverse",2482,5408.955223880597,-2089.5522388059703,1343.11328125,2482,5353.233830845771,-2065.6716417910447,"Alliance",97.046},
 {"hyjal-21163-terrain-control-reverse",2482,5408.955223880597,-2089.5522388059703,1343.11328125,2482,5353.233830845771,-2065.6716417910447,"Horde",97.046},
 {"hyjal-21252-questlog-source-forward",2482,5556.9,-2444.7,1475.06982421875,2482,5496.517412935324,-2463.681592039801,"Alliance",99.511},
 {"hyjal-21252-questlog-source-forward",2482,5556.9,-2444.7,1475.06982421875,2482,5496.517412935324,-2463.681592039801,"Horde",99.511},
 {"hyjal-21252-questlog-source-reverse",2482,5496.517412935324,-2463.681592039801,1497.9268798828125,2482,5556.9,-2444.7,"Alliance",99.511},
 {"hyjal-21252-questlog-source-reverse",2482,5496.517412935324,-2463.681592039801,1497.9268798828125,2482,5556.9,-2444.7,"Horde",99.511},
 {"hyjal-21252-terrain-control-forward",2482,5496.517412935324,-2439.8009950248756,1477.2034912109375,2482,5496.517412935324,-2463.681592039801,"Alliance",32.532},
 {"hyjal-21252-terrain-control-forward",2482,5496.517412935324,-2439.8009950248756,1477.2034912109375,2482,5496.517412935324,-2463.681592039801,"Horde",32.532},
 {"hyjal-21252-terrain-control-reverse",2482,5496.517412935324,-2463.681592039801,1497.9268798828125,2482,5496.517412935324,-2439.8009950248756,"Alliance",32.532},
 {"hyjal-21252-terrain-control-reverse",2482,5496.517412935324,-2463.681592039801,1497.9268798828125,2482,5496.517412935324,-2439.8009950248756,"Horde",32.532},
 {"hyjal-21370-questlog-source-forward",2482,5559.5,-2446,1475.48095703125,2482,5639.800995024876,-2463.681592039801,"Alliance",133.316},
 {"hyjal-21370-questlog-source-forward",2482,5559.5,-2446,1475.48095703125,2482,5639.800995024876,-2463.681592039801,"Horde",133.316},
 {"hyjal-21370-questlog-source-reverse",2482,5639.800995024876,-2463.681592039801,1523.5352783203125,2482,5559.5,-2446,"Alliance",133.316},
 {"hyjal-21370-questlog-source-reverse",2482,5639.800995024876,-2463.681592039801,1523.5352783203125,2482,5559.5,-2446,"Horde",133.316},
 {"hyjal-21370-terrain-control-forward",2482,5631.840796019901,-2471.6417910447763,1515.434814453125,2482,5639.800995024876,-2463.681592039801,"Alliance",18.01},
 {"hyjal-21370-terrain-control-forward",2482,5631.840796019901,-2471.6417910447763,1515.434814453125,2482,5639.800995024876,-2463.681592039801,"Horde",18.01},
 {"hyjal-21370-terrain-control-reverse",2482,5639.800995024876,-2463.681592039801,1523.5352783203125,2482,5631.840796019901,-2471.6417910447763,"Alliance",18.01},
 {"hyjal-21370-terrain-control-reverse",2482,5639.800995024876,-2463.681592039801,1523.5352783203125,2482,5631.840796019901,-2471.6417910447763,"Horde",18.01},
}

local a=cases[1]
for _,q in ipairs(cases) do
 local status,path,m,w,work=run(q,"outdoors",q[9])
 assert(status=="routed" and path and math.abs(path.yards-q[10])<.001 and work<180,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(status))
 assert(m>0 and w>0, "verified path visible on the actual Minimap and WorldMap")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
end
local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason)
end
blank(a,"interior","indoors")
blank(a,"projection","outdoors","Horde","not-ready")
assert(run(a,"outdoors","Horde")=="routed")
local x={};for i,k in ipairs(a)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037"
blank(a,"unreachable")
clientBuild="71139"
local gap={
 {"coastal high plateau",1439,5001.9,92,52.802982330322266,1448,5115,-359.2},
 {"Timbermaw far side",1448,6816.7,-2081.9,624.0742797851562,1452,6898,-2287.7},
 {"Felwood climate ascent",1448,4725.1,-802.6,306.68548583984375,2482,5076,-1372.7},
}
for _,q in ipairs(gap)do for _,faction in ipairs({"Alliance","Horde"})do
 blank(q,"unreachable","outdoors",faction)
end end
local data=AT.NQTDB.MapPinDryLinks[1]
local last
for _,g in ipairs(data.rows) do
 if g[1]==804 and g[2]==-343 and g[3]==799 and g[4]==-341 and g[7][1]==19875 and g[7][2]==22163 then
  last=g;break
 end
end
assert(last,"missing witnessed Winterspring connector")
local p=last[5][math.floor(#last[5]/2)]
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[1])do r[i]=v end;temp[1]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
blank(a,"unreachable")
assert(run(a,"outdoors","Horde")=="routed")
AT.NQTDB.FactionSettlementHazards=hs
assert(run(a,"outdoors","Alliance")=="routed")
print("PASS 120 north pocket pins on actual two maps; trusted inputs, exact pin, three mountain/indoor blockers and faction test")
