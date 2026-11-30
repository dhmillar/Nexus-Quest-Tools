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










chart[1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531}
m,tm,hostMap,world,side=1434,1434,1434,0,"Alliance"
selectedQuest=187
slots={{type="monster",npcID=1085,numRequired=10,objectiveID=380899,finished=true}}

local pts={
 {-11623.8,-50.6,11.069666862487793,-12012.6,182.8,false,"Horde"},
 {-11621.1,-55.3,11.247625350952148,-11971.5,167.7,false,"Horde"},
 {-11618.4,-50.5,11.131250381469727,-11801.9,155.5,false,"Horde"},
 {-11622.8,-50.7,11.154555320739746,-11967.9,100.6,false,"Horde"},
 {-11622.2,-52.6,11.247607231140137,-11874.7,223,false,"Alliance"},
 {-12012.6,182.8,16.4285888671875,-11623.8,-50.6,true,"Horde"},
 {-11874.7,223,15.932536125183105,-11622.2,-52.6,true,"Alliance"}
}

local red=os.getenv("NQT_582_BEFORE")=="1"
local nativeD={500.22095545417,456.71636119822,301.45326169154,422.0877301667,414.17277850621,488.96652736318,402.77008557214}
local staticD={314.63916838949,312.86704776538,308.04771343284,317.23939583834,314.78743323258,488.96652736318,402.77008557214}
local function render(d,u,v)
 local p,r,a,b=run()
 if type(d)~="number" then
  assert((p=="provider_missing" or p=="hostile_settlement") and a==0 and b==0 and not (r and r.path),tostring(p));return
 end
 assert(p=="routed" and math.abs(r.path.yards-d)<.05 and a>0 and b>0,tostring(p))
 assert(math.abs(r.selected.x-u)<1e-6 and math.abs(r.selected.y-v)<1e-6,"original pin changed")
end
local function set(i)
 x,y,z,tx,ty,complete,side=unpack(pts[i]);slots[1].finished=complete
end
for i=1,#pts do
 set(i);local allow=i==3 or i>=6 or not red
 native=true;local u,v=norm(tm,tx,ty);render(allow and nativeD[i],u,v)
 native=false
 if i<=5 then render(allow and staticD[i],.3276,.1577) else render(staticD[i],.3563,.1066) end
end
for _,i in ipairs({1,5})do
 set(i);native=true
 local other=side=="Horde" and "Alliance" or "Horde"
 for _,s in ipairs({other,"unknown",secret})do side=s;render(false)end
 set(i)
 complete=true;slots[1].finished=true;render(false);set(i)
 z=z+12;render(false);set(i)
 x=x+2;render(false);set(i)
 clientBuild="71140";render(false);clientBuild="71139"
 local nav=AT.GetWalkingNavigationID
 AT.GetWalkingNavigationID=function()return 187,"guide" end;render(false)
 AT.GetWalkingNavigationID=function()return 187,"waypoint" end;render(false)
 AT.GetWalkingNavigationID=nav
 selectedQuest=191;render(false);selectedQuest=187
end
print(red and "BASELINE: eight missing objective cases; six established" or "CANDIDATE: eight Horde/Alliance outbound paths; six existing controls including returns")
