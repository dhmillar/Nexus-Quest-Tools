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










chart[2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625}
m,tm,hostMap,world,side=2548,2548,2548,0,"Horde"
selectedQuest=95123
slots={{type="item",itemID=268346,numRequired=5,objectiveID=469869,finished=false}}







local pts={
 {-7493.2,-5660.6,57.50864791870117,-7672.3,-5689.2,false},
 {-7467,-5747.6,59.58884811401367,-7674.3,-5746,false},
 {-7491.2,-5663.2,57.940120697021484,-7672.3,-5689.2,false},
 {-7499.9,-5738.2,59.00426483154297,-7674.3,-5746,false},
 {-7467,-5747.4,59.58884811401367,-7674.3,-5746,false},
 {-7674.3,-5746,58.812957763671875,-7672.3,-5689.2,false},
 {-7493.2,-5660.6,57.50864791870117,-8172.9,-5743.8,true},
 {-7467,-5747.6,59.58884811401367,-8172.9,-5743.8,true},
 {-7491.2,-5663.2,57.940120697021484,-8172.9,-5743.8,true},
 {-7499.9,-5738.2,59.00426483154297,-8172.9,-5743.8,true},
 {-7467,-5747.4,59.58884811401367,-8172.9,-5743.8,true},
 {-7674.3,-5746,58.812957763671875,-8172.9,-5743.8,true},
}

local red=not AT.NQTDB.Q1WitnessOrigins[190246]
local nativeD={215.66493517044,225.01620292187,211.17794154492,191.91252349172,224.88429553063,59.018618905473,1341.5445451207,1303.9346347627,1337.0575514952,1325.1866011037,1303.8027273714,1496.7117373134}
local staticD={233.51681178736,225.01620292187,229.02981816184,191.91252349172,224.88429553063,"arrival",1341.5445451207,1303.9346347627,1337.0575514952,1325.1866011037,1303.8027273714,1496.7117373134}
local function render(d,u,v)
 local p,r,a,b=run()
 if type(d)~="number" then
  assert((d and p==d or not d and (p=="provider_missing" or p=="hostile_settlement")) and a==0 and b==0 and not (r and r.path),tostring(p));return
 end
 assert(p=="routed" and math.abs(r.path.yards-d)<.05 and a>0 and b>0,tostring(p))
 assert(math.abs(r.selected.x-u)<1e-6 and math.abs(r.selected.y-v)<1e-6,"original pin changed")
end
local function set(i)
 x,y,z,tx,ty,complete=unpack(pts[i]);slots[1].finished=complete
end
for i=1,#pts do
 set(i);local allow=i==6 or i==12 or not red
 native=true;local u,v=norm(tm,tx,ty);render(allow and nativeD[i],u,v)
 native=false
 if i<=6 then render(allow and staticD[i],.7947,.3735) else render(allow and staticD[i],.7943,.5276) end
end
for _,i in ipairs({1,7})do
 set(i);native=true
 for _,s in ipairs({"Alliance","unknown",secret})do side=s;render(false)end
 side="Horde";z=z+12;render(false);set(i)
 x=x+1;render(false);set(i)
 clientBuild="71140";render(false);clientBuild="71139"
 local nav=AT.GetWalkingNavigationID
 AT.GetWalkingNavigationID=function()return 95123,"guide" end;render(false)
 AT.GetWalkingNavigationID=function()return 95123,"waypoint" end;render(false)
 AT.GetWalkingNavigationID=nav
 selectedQuest=95119;render(false);selectedQuest=95123
end
print(red and "BASELINE: twenty objective/ready cases with no walking route; four controls unchanged" or "CANDIDATE: twenty objective and ready cases now draw both maps; four controls unchanged")
