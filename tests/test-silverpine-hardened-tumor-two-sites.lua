-- Hardened Tumor: keep the original valid site and add its independently witnessed second dry locus.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(addon.."/"..f..".lua"))("NQT",AT)end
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
local mapShown=1449
local chart={[1421]={1421,0,3,1415,-1133.3332519531,-750,1666.6666259766,3449.9997558594}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
chart[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}
chart[1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000}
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
 HasUserWaypoint=function()return false end,
 GetUserWaypoint=function()return nil end,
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
local id,objectives,native,ready,held=0,nil,false,false,true
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
local nx,ny
C_QuestLog={
 IsOnQuest=function(q)return held and q==id end, ReadyForTurnIn=function(q)return ready and q==id end,
 GetQuestObjectives=function(q)return q==id and objectives or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return nx,ny end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,nx,ny end end,
 GetQuestsOnMap=function(map)if native and map==tm then local u,v=nx,ny; return {{questID=id,x=u,y=v,isQuestStart=false,inProgress=true}} end return {}end,
}
function GetLocale()return "enUS"end
for _,f in ipairs({"Quests","QuestMobData","QuestMobs","QuestHUD","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()

local function layers()
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end


local cases={
{u=.7809,v=.2988,origins={{887.5621890547263,171.14427860696517,38},{831.8407960199005,67.66169154228857,36},{863.681592039801,202.98507462686567,38},{800,139.30348258706468,36}}},
{u=.7649,v=.3412,old=true,origins={{760.1990049751244,234.82587064676616,42},{712.4378109452737,282.58706467661693,36},{744.2786069651742,266.6666666666667,40},{760.1990049751244,187.06467661691542,38}}}}

local before=os.getenv("NQT_HARDENED_TUMOR_BEFORE")=="1"
local function setup(c)
 id,m,tm,world,side=451,1421,1421,0,"Horde";nx,ny=c.u,c.v
 objectives={
  {type="item",itemID=3258,objectiveID=380357,numRequired=1,numFulfilled=0,finished=false,text="Hardened Tumor: 0/1"},
  {type="item",itemID=3257,objectiveID=380356,numRequired=6,numFulfilled=6,finished=true,text="Lake Skulker Moss: 6/6"},
  {type="item",itemID=3256,objectiveID=380355,numRequired=6,numFulfilled=6,finished=true,text="Lake Creeper Moss: 6/6"},
 }
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
local n,old=0,0
for _,c in ipairs(cases)do
 setup(c)
 for _,o in ipairs(c.origins)do
  x,y,z=unpack(o)
  for _,host in ipairs({1421,1415})do
   mapShown=host;native=true
   local s,p,a,b,mark,work=scene()
   assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1421 and mark.x==nx and mark.y==ny)
   local baseline=p
   native=false
   s,p,a,b,mark,work=scene()
   if before and not c.old then
    assert(s=="unreachable" and not p and a==0 and b==0)
   else
    assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1421 and mark.x==nx and mark.y==ny and work<=3)
    assert(p.yards==baseline.yards and #p.waypoints==#baseline.waypoints)
    for i,v in ipairs(p.waypoints)do
     local same=baseline.waypoints[i]
     assert(v.map==same.map and v.x==same.x and v.y==same.y and p.cumulativeYards[i]==baseline.cumulativeYards[i])
     if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],v))end
    end
   end
   if c.old then old=old+1 else n=n+1 end
  end
 end
end

-- Distinct compact group at the nearest surveyed inland position. Neither
-- local dry site gives walking access from this witness.
x,y,z=513.4328358208955,234.82587064676616,40;mapShown=1421
for _,c in ipairs(cases)do
 setup(c)
 for _,v in ipairs({false,true})do
  native=v
  local s,p,a,b=scene()
  assert(s=="unreachable" and not p and a==0 and b==0,"separate group got an unsupported route: "..tostring(s))
 end
end
if before then print(("PASS stock Hardened Tumor: %d missing and %d working legacy rows"):format(n,old));return end
for _,c in ipairs(cases)do
 setup(c);native=false;x,y,z=unpack(c.origins[1])
 local function route()
  local s,p,a,b,marker=scene()
  assert(s=="routed" and p and a>0 and b>0 and marker.map==1421 and marker.x==nx and marker.y==ny)
 end
 local function blank(expected)
  local s,p,a,b=scene()
  assert(not p and a==0 and b==0 and (not expected or s==expected),"invalid old/new held objective state: "..tostring(s))
 end
 local row=objectives[1]
 row.itemID=nil;route()
 row.objectiveID=nil;route() -- actual QuestHUD English fallback
 row.text="Another item: 0/1";blank("objective_missing")
 row.text=nil;row.itemID=3258;route()
 row.objectiveID=380356;blank("objective_missing")
 row.itemID=3257;row.objectiveID=380357;blank("objective_missing")
 setup(c);side="Alliance";blank("objective_missing");side=nil;blank("objective_missing");side="Horde"
 held=false;blank();held=true
 instance=true;blank();instance=false
 objectives[1].finished=true;blank("objective_missing")
 ready=true
 local _,_,_,_,marker=scene()
 assert(not marker or marker.map~=m or marker.x~=nx or marker.y~=ny)
 ready=false

 -- The older, different lake-moss row retains its own exact six-count points.
 objectives[2].finished=false;objectives[2].numFulfilled=0
 local sibling=AT.GetObservedQuestObjectiveSpots(id,m)
 assert(sibling and #sibling>0)
 for _,p in ipairs(sibling)do
  assert(not (p[2]==cases[1].u and p[3]==cases[1].v or p[2]==cases[2].u and p[3]==cases[2].v))
 end

 setup(c)
 local u,v=norm(m,c.origins[#c.origins][1],c.origins[#c.origins][2])
 C_Map.HasUserWaypoint=function()return true end
 C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
 local s,p,a,b,marker=scene()
 assert(s=="routed" and p and a>0 and b>0 and marker.map==m and marker.x==u and marker.y==v)
 C_Map.HasUserWaypoint=function()return false end
 C_Map.GetUserWaypoint=function()return nil end
end
print(("PASS Hardened Tumor: %d current replays, %d older routes preserved"):format(n,old))

