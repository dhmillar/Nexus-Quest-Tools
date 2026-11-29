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
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1432]={1432,0,3,1415,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},
 [1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},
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
 {"wetlands-west-11679-anchor-out",1437,-3259.7014925373137,-1102.4875621890546,8.824702262878418,1437,-3227.860696517413,-1102.4875621890546,"Alliance","routed",36.823,2},
 {"wetlands-west-11679-anchor-out",1437,-3259.7014925373137,-1102.4875621890546,8.824702262878418,1437,-3227.860696517413,-1102.4875621890546,"Horde","routed",36.823,2},
 {"wetlands-west-11679-anchor-back",1437,-3227.860696517413,-1102.4875621890546,8.464661598205566,1437,-3259.7014925373137,-1102.4875621890546,"Alliance","routed",36.823,2},
 {"wetlands-west-11679-anchor-back",1437,-3227.860696517413,-1102.4875621890546,8.464661598205566,1437,-3259.7014925373137,-1102.4875621890546,"Horde","routed",36.823,2},
 {"wetlands-west-11679-observed-out",1437,-3748,-874.3,10.35811996459961,1437,-3227.860696517413,-1102.4875621890546,"Alliance","routed",1118.473,17},
 {"wetlands-west-11679-observed-out",1437,-3748,-874.3,10.35811996459961,1437,-3227.860696517413,-1102.4875621890546,"Horde","hostile_settlement",0,0},
 {"wetlands-west-11679-observed-back",1437,-3227.860696517413,-1102.4875621890546,8.464661598205566,1437,-3748,-874.3,"Alliance","routed",1118.473,15},
 {"wetlands-west-11679-observed-back",1437,-3227.860696517413,-1102.4875621890546,8.464661598205566,1437,-3748,-874.3,"Horde","hostile_settlement",0,0},
 {"wetlands-west-11679-neighbor-out",1437,-3259.7014925373137,-1102.4875621890546,8.824702262878418,1437,-3219.900497512438,-1086.5671641791046,"Alliance","routed",56.041,2},
 {"wetlands-west-11679-neighbor-out",1437,-3259.7014925373137,-1102.4875621890546,8.824702262878418,1437,-3219.900497512438,-1086.5671641791046,"Horde","routed",56.041,2},
 {"wetlands-west-11679-neighbor-back",1437,-3219.900497512438,-1086.5671641791046,9.059776306152344,1437,-3259.7014925373137,-1102.4875621890546,"Alliance","routed",56.041,2},
 {"wetlands-west-11679-neighbor-back",1437,-3219.900497512438,-1086.5671641791046,9.059776306152344,1437,-3259.7014925373137,-1102.4875621890546,"Horde","routed",56.041,2},
 {"wetlands-west-11718-anchor-out",1437,-3076.6169154228855,-1293.5323383084578,9.389627456665039,1437,-3100.497512437811,-1285.5721393034826,"Alliance","routed",33.295,2},
 {"wetlands-west-11718-anchor-out",1437,-3076.6169154228855,-1293.5323383084578,9.389627456665039,1437,-3100.497512437811,-1285.5721393034826,"Horde","routed",33.295,2},
 {"wetlands-west-11718-anchor-back",1437,-3100.497512437811,-1285.5721393034826,9.496176719665527,1437,-3076.6169154228855,-1293.5323383084578,"Alliance","routed",33.295,2},
 {"wetlands-west-11718-anchor-back",1437,-3100.497512437811,-1285.5721393034826,9.496176719665527,1437,-3076.6169154228855,-1293.5323383084578,"Horde","routed",33.295,2},
 {"wetlands-west-11718-neighbor-out",1437,-3076.6169154228855,-1293.5323383084578,9.389627456665039,1437,-3100.497512437811,-1269.6517412935323,"Alliance","routed",49.215,2},
 {"wetlands-west-11718-neighbor-out",1437,-3076.6169154228855,-1293.5323383084578,9.389627456665039,1437,-3100.497512437811,-1269.6517412935323,"Horde","routed",49.215,2},
 {"wetlands-west-11718-neighbor-back",1437,-3100.497512437811,-1269.6517412935323,8.773017883300781,1437,-3076.6169154228855,-1293.5323383084578,"Alliance","routed",49.215,2},
 {"wetlands-west-11718-neighbor-back",1437,-3100.497512437811,-1269.6517412935323,8.773017883300781,1437,-3076.6169154228855,-1293.5323383084578,"Horde","routed",49.215,2},
 {"wetlands-east-11314-anchor-out",1437,-3864.676616915423,-2646.766169154229,51.03495788574219,1437,-3856.716417910448,-2606.9651741293533,"Alliance","routed",49.533,2},
 {"wetlands-east-11314-anchor-out",1437,-3864.676616915423,-2646.766169154229,51.03495788574219,1437,-3856.716417910448,-2606.9651741293533,"Horde","routed",49.533,2},
 {"wetlands-east-11314-anchor-back",1437,-3856.716417910448,-2606.9651741293533,66.47917175292969,1437,-3864.676616915423,-2646.766169154229,"Alliance","routed",49.533,2},
 {"wetlands-east-11314-anchor-back",1437,-3856.716417910448,-2606.9651741293533,66.47917175292969,1437,-3864.676616915423,-2646.766169154229,"Horde","routed",49.533,2},
 {"wetlands-east-11481-anchor-out",1437,-3554.2288557213933,-2463.681592039801,57.51160430908203,1437,-3570.1492537313434,-2455.7213930348257,"Alliance","routed",24.531,2},
 {"wetlands-east-11481-anchor-out",1437,-3554.2288557213933,-2463.681592039801,57.51160430908203,1437,-3570.1492537313434,-2455.7213930348257,"Horde","routed",24.531,2},
 {"wetlands-east-11481-anchor-back",1437,-3570.1492537313434,-2455.7213930348257,68.28507232666016,1437,-3554.2288557213933,-2463.681592039801,"Alliance","routed",24.531,2},
 {"wetlands-east-11481-anchor-back",1437,-3570.1492537313434,-2455.7213930348257,68.28507232666016,1437,-3554.2288557213933,-2463.681592039801,"Horde","routed",24.531,2},
 {"wetlands-east-11481-neighbor-out",1437,-3554.2288557213933,-2463.681592039801,57.51160430908203,1437,-3578.1094527363184,-2471.6417910447763,"Alliance","routed",43.749,2},
 {"wetlands-east-11481-neighbor-out",1437,-3554.2288557213933,-2463.681592039801,57.51160430908203,1437,-3578.1094527363184,-2471.6417910447763,"Horde","routed",43.749,2},
 {"wetlands-east-11481-neighbor-back",1437,-3578.1094527363184,-2471.6417910447763,72.92821502685547,1437,-3554.2288557213933,-2463.681592039801,"Alliance","routed",43.749,2},
 {"wetlands-east-11481-neighbor-back",1437,-3578.1094527363184,-2471.6417910447763,72.92821502685547,1437,-3554.2288557213933,-2463.681592039801,"Horde","routed",43.749,2},
 {"wetlands-east-11499-anchor-out",1437,-3546.268656716418,-3307.4626865671644,36.57084655761719,1437,-3546.268656716418,-3339.3034825870645,"Alliance","routed",32.854,2},
 {"wetlands-east-11499-anchor-out",1437,-3546.268656716418,-3307.4626865671644,36.57084655761719,1437,-3546.268656716418,-3339.3034825870645,"Horde","routed",32.854,2},
 {"wetlands-east-11499-anchor-back",1437,-3546.268656716418,-3339.3034825870645,46.59257888793945,1437,-3546.268656716418,-3307.4626865671644,"Alliance","routed",32.854,2},
 {"wetlands-east-11499-anchor-back",1437,-3546.268656716418,-3339.3034825870645,46.59257888793945,1437,-3546.268656716418,-3307.4626865671644,"Horde","routed",32.854,2},
 {"wetlands-east-11499-neighbor-out",1437,-3546.268656716418,-3307.4626865671644,36.57084655761719,1437,-3522.3880597014927,-3371.144278606965,"Alliance","routed",79.249,2},
 {"wetlands-east-11499-neighbor-out",1437,-3546.268656716418,-3307.4626865671644,36.57084655761719,1437,-3522.3880597014927,-3371.144278606965,"Horde","routed",79.249,2},
 {"wetlands-east-11499-neighbor-back",1437,-3522.3880597014927,-3371.144278606965,45.44845962524414,1437,-3546.268656716418,-3307.4626865671644,"Alliance","routed",79.249,2},
 {"wetlands-east-11499-neighbor-back",1437,-3522.3880597014927,-3371.144278606965,45.44845962524414,1437,-3546.268656716418,-3307.4626865671644,"Horde","routed",79.249,2},
 {"wetlands-east-11541-anchor-out",1437,-3474.626865671642,-3625.870646766169,56.372745513916016,1437,-3474.626865671642,-3601.990049751244,"Alliance","routed",39.35,2},
 {"wetlands-east-11541-anchor-out",1437,-3474.626865671642,-3625.870646766169,56.372745513916016,1437,-3474.626865671642,-3601.990049751244,"Horde","routed",39.35,2},
 {"wetlands-east-11541-anchor-back",1437,-3474.626865671642,-3601.990049751244,71.023681640625,1437,-3474.626865671642,-3625.870646766169,"Alliance","routed",39.35,2},
 {"wetlands-east-11541-anchor-back",1437,-3474.626865671642,-3601.990049751244,71.023681640625,1437,-3474.626865671642,-3625.870646766169,"Horde","routed",39.35,2},
 {"wetlands-east-11571-anchor-out",1437,-3410.945273631841,-2630.845771144279,10.770528793334961,1437,-3418.905472636816,-2686.5671641791046,"Alliance","routed",70.461,2},
 {"wetlands-east-11571-anchor-out",1437,-3410.945273631841,-2630.845771144279,10.770528793334961,1437,-3418.905472636816,-2686.5671641791046,"Horde","routed",70.461,2},
 {"wetlands-east-11571-anchor-back",1437,-3418.905472636816,-2686.5671641791046,9.127202033996582,1437,-3410.945273631841,-2630.845771144279,"Alliance","routed",70.461,2},
 {"wetlands-east-11571-anchor-back",1437,-3418.905472636816,-2686.5671641791046,9.127202033996582,1437,-3410.945273631841,-2630.845771144279,"Horde","routed",70.461,2},
 {"wetlands-east-11571-observed-out",1437,-2933.2,-2934.2,33.076942443847656,1437,-3418.905472636816,-2686.5671641791046,"Alliance","routed",803.217,21},
 {"wetlands-east-11571-observed-out",1437,-2933.2,-2934.2,33.076942443847656,1437,-3418.905472636816,-2686.5671641791046,"Horde","routed",803.217,21},
 {"wetlands-east-11571-observed-back",1437,-3418.905472636816,-2686.5671641791046,9.127202033996582,1437,-2933.2,-2934.2,"Alliance","routed",803.217,8},
 {"wetlands-east-11571-observed-back",1437,-3418.905472636816,-2686.5671641791046,9.127202033996582,1437,-2933.2,-2934.2,"Horde","routed",803.217,8},
 {"loch-mountain-8952-anchor-out",1432,-5584.07960199005,-2909.452736318408,396.51055908203125,1432,-5671.641791044776,-2877.6119402985073,"Alliance","routed",265.452,4},
 {"loch-mountain-8952-anchor-out",1432,-5584.07960199005,-2909.452736318408,396.51055908203125,1432,-5671.641791044776,-2877.6119402985073,"Horde","routed",265.452,4},
 {"loch-mountain-8952-anchor-back",1432,-5671.641791044776,-2877.6119402985073,477.35736083984375,1432,-5584.07960199005,-2909.452736318408,"Alliance","routed",265.452,4},
 {"loch-mountain-8952-anchor-back",1432,-5671.641791044776,-2877.6119402985073,477.35736083984375,1432,-5584.07960199005,-2909.452736318408,"Horde","routed",265.452,4},
 {"loch-mountain-8952-observed-out",1432,-5747.6,-3396,299.2165222167969,1432,-5671.641791044776,-2877.6119402985073,"Alliance","routed",1031.426,16},
 {"loch-mountain-8952-observed-out",1432,-5747.6,-3396,299.2165222167969,1432,-5671.641791044776,-2877.6119402985073,"Horde","routed",1031.426,15},
 {"loch-mountain-8952-observed-back",1432,-5671.641791044776,-2877.6119402985073,477.35736083984375,1432,-5747.6,-3396,"Alliance","routed",1031.426,8},
 {"loch-mountain-8952-observed-back",1432,-5671.641791044776,-2877.6119402985073,477.35736083984375,1432,-5747.6,-3396,"Horde","routed",1031.426,8},
 {"loch-mountain-9006-anchor-out",1432,-5584.07960199005,-2917.412935323383,397.3340148925781,1432,-5615.92039800995,-2925.3731343283584,"Alliance","routed",40.732,2},
 {"loch-mountain-9006-anchor-out",1432,-5584.07960199005,-2917.412935323383,397.3340148925781,1432,-5615.92039800995,-2925.3731343283584,"Horde","routed",40.732,2},
 {"loch-mountain-9006-anchor-back",1432,-5615.92039800995,-2925.3731343283584,408.9229431152344,1432,-5584.07960199005,-2917.412935323383,"Alliance","routed",40.732,2},
 {"loch-mountain-9006-anchor-back",1432,-5615.92039800995,-2925.3731343283584,408.9229431152344,1432,-5584.07960199005,-2917.412935323383,"Horde","routed",40.732,2},
 {"loch-mountain-9006-observed-out",1432,-5747.6,-3396,299.2165222167969,1432,-5615.92039800995,-2925.3731343283584,"Alliance","routed",814.666,14},
 {"loch-mountain-9006-observed-out",1432,-5747.6,-3396,299.2165222167969,1432,-5615.92039800995,-2925.3731343283584,"Horde","routed",814.666,14},
 {"loch-mountain-9006-observed-back",1432,-5615.92039800995,-2925.3731343283584,408.9229431152344,1432,-5747.6,-3396,"Alliance","routed",814.666,6},
 {"loch-mountain-9006-observed-back",1432,-5615.92039800995,-2925.3731343283584,408.9229431152344,1432,-5747.6,-3396,"Horde","routed",814.666,6},
 {"loch-mountain-9006-neighbor-out",1432,-5584.07960199005,-2917.412935323383,397.3340148925781,1432,-5647.761194029851,-2933.3333333333335,"Alliance","routed",75.87,2},
 {"loch-mountain-9006-neighbor-out",1432,-5584.07960199005,-2917.412935323383,397.3340148925781,1432,-5647.761194029851,-2933.3333333333335,"Horde","routed",75.87,2},
 {"loch-mountain-9006-neighbor-back",1432,-5647.761194029851,-2933.3333333333335,403.242431640625,1432,-5584.07960199005,-2917.412935323383,"Alliance","routed",75.87,2},
 {"loch-mountain-9006-neighbor-back",1432,-5647.761194029851,-2933.3333333333335,403.242431640625,1432,-5584.07960199005,-2917.412935323383,"Horde","routed",75.87,2},
}

local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason..", "..tostring(kind or "outdoors")..", "..clientBuild..", "..tostring(q.control))
end
local function yes(q,faction)
 local s,path,m,w,work=run(q,"outdoors",faction or q[9])
 assert(s=="routed" and path and math.abs(path.yards-q[11])<.001 and work<=q[12]+1,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(s).." / "..tostring(path and path.yards).." / "..work)
 assert(m>0 and w>0, "must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
end
local target
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  yes(q)
  if q[1]=="wetlands-west-11679-anchor-out" and q[9]=="Horde" then target=q end
 else blank(q,q[10],"outdoors",q[9]) end
end
assert(target,"local positive control must be present")
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"not_walking","swimming")
blank(target,"projection","outdoors","Horde","not-ready")
yes(target,"Horde")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037";blank(target,"unreachable");clientBuild="71139"
local wet={"witnessed swim-only harbor floor",1437,target[3],target[4],target[5],1437,-3750,-1277}
blank(wet,"offmesh")
local cliff={"Arathi-Hinterlands cliff",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1}
for _,side in ipairs({"Alliance","Horde"})do blank(cliff,"unreachable","outdoors",side) end
local data=AT.NQTDB.MapPinDryLinks[0]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==10661 and row[7][2]==11679 then chosen=row;break end
end
assert(chosen)
local original=chosen[8][2];chosen[8][2]={1,1,1,1};target.control="scope";blank(target,"unreachable");chosen[8][2]=original
local gate=chosen[5]
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
yes(target,"Horde")
AT.NQTDB.FactionSettlementHazards=hs
yes(target,"Alliance")
print("PASS 70 recovered Wetlands and Loch Modan native pin routes on both actual maps, preserved two Menethil faction negatives, and retained the exact pins and terrain guards")
