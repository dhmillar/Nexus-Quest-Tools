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
local secret, inaccessible, reads={},false,0
function issecretvalue(n)return n==secret end
local sight,npcGUID=false,267121
function UnitPosition(u)
 reads=reads+1;if inaccessible then error("protected access") end
 if u=="target" and sight then return tx,ty,1561.4228515625,world end
 return x,y,z,world
end
function UnitExists(u)return u=="target" and sight end
function UnitIsVisible(u)return UnitExists(u) end
function UnitIsFriend(_,u)return UnitExists(u) end
function UnitIsDeadOrGhost()return false end
function UnitPlayerControlled()return false end
function UnitGUID(u)if UnitExists(u) then return "Creature-0-1-1-1-"..npcGUID.."-0001" end end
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
local native,complete=false,false
local holding,selectedQuest=true,303
local slots
local node={type="monster",npcID=268220,objectiveID=475157,numRequired=1,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function(id)return holding and complete and id==selectedQuest end,
    GetQuestObjectives=function(id)if id==selectedQuest then return slots end end,
    GetQuestsOnMap=function(i) if native and i==tm then local U,V=norm(tm,tx,ty);return {{questID=selectedQuest,x=U,y=V,isQuestStart=false,inProgress=not complete}} end return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()return selectedQuest end}
for _,f in ipairs({"Quests","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()
local function run()
 AT.CancelQuestWalking();t=t+40
 local count=update()
 local minis,worlds=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
    if w.parent.parent==worldCanvas then worlds=worlds+1 else minis=minis+1 end
 end end
 return AT.worldStatus,AT.snapshot,minis,worlds,count
end










chart[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}
chart[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062}
m,tm,hostMap,world,side=1413,1413,1413,1,"Horde"






local Z={[-1209.5]=102.67642974853516,[-1201.7]=91.55634307861328,[-1116.4]=92.69596099853516,[-1050.2]=91.73975372314453,[-910.1]=91.66666412353516,[-140.2]=91.66666412353516,[-1208.7]=102.48992919921875,[-1155.6]=87.57048797607422,[-160.6]=91.66666412353516}
selectedQuest=855
local origins={
{-1209.5,-2740.8,Z[-1209.5],440.59981319939,0.5691,0.4115},
{-1201.7,-2182.2,Z[-1201.7],73.913643552058,0.4681,0.4192},
{-1116.4,-2803.8,Z[-1116.4],365.95223062668,0.5691,0.4115},
{-1050.2,-2317.8,Z[-1050.2],294.48445340146,0.4681,0.4192},
{-910.1,-2938.8,Z[-910.1],348.51567347318,0.5691,0.4115},
{-140.2,-2013.2,Z[-140.2],875.57661771539,0.4571,0.3797},
{-1208.7,-2744.6,Z[-1208.7],436.91977288221,0.5691,0.4115},
{-1155.6,-2253.5,Z[-1155.6],161.47252583675,0.4681,0.4192},
{-160.6,-1787.9,Z[-160.6],898.35376874636,0.4571,0.3797}
}
local function setup(p,ready)
 x,y,z=unpack(p)
 complete=ready
 slots={{type="item",itemID=5030,numRequired=15,objectiveID=381045,finished=ready}}
 if ready then tx,ty=-309.6,-1976.2
 else
  local c=chart[1413]
  tx,ty=c[7]-p[6]*(c[7]-c[5]),c[8]-p[5]*(c[8]-c[6])
 end
end
local function check(expect,u,v)
 local status,route,a,b=run()
 if type(expect)=="number" then
  assert(status=="routed" and route.path and math.abs(route.path.yards-expect)<.05 and a>0 and b>0,tostring(status))
  assert(math.abs(route.selected.x-u)<1e-6 and math.abs(route.selected.y-v)<1e-6,"original objective site changed")
 else
  assert(status==expect and a==0 and b==0 and not(route and route.path),tostring(status))
 end
end
local red=not AT.NQTDB.Q1WitnessOrigins[1710]
for _,p in ipairs(origins)do
 for _,n in ipairs({true,false})do
  native=n; setup(p,false);check(red and "provider_missing" or p[4],p[5],p[6])
  setup(p,true);check("provider_missing")
 end
end
local first=origins[1]
setup(first,false);native=true
for _,s in ipairs({"Alliance","unknown",secret}) do side=s;local st,r,a,b=run();assert(st~="routed" and a==0 and b==0 and not(r and r.path)) end
side="Horde";z=z+12;check("provider_missing");setup(first,false);x=x-1;check("provider_missing")
setup(first,false);clientBuild="71140";check("provider_missing");clientBuild="71139"
local nav=AT.GetWalkingNavigationID
AT.GetWalkingNavigationID=function()return 855,"guide" end;check("provider_missing")
AT.GetWalkingNavigationID=function()return 855,"waypoint" end;check("provider_missing")
AT.GetWalkingNavigationID=nav
selectedQuest=856;check("provider_missing");selectedQuest=855
print(red and "BASELINE 18 absent active cases" or "CANDIDATE 18 active route cases on both maps; all ready and guard controls unchanged")
