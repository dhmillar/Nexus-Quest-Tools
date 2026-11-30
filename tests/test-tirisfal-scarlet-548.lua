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
 [1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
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
function UnitPosition() reads=reads+1;if inaccessible then error("protected access") end;return x,y,z,world end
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
local holding,selectedQuest=true,371
local slots
local node={type="monster",npcID=1535,numRequired=10,finished=false}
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

m,tm,hostMap,world,side=1420,1420,1420,0,"Horde"
local cases={
 {371,1664,2274.7,294.3,35.08079147339,2167.370,-577.148,944.36},
 {371,1538,2274.7,294.3,35.08079147339,2211.6536046814,-443.39290412601,792.55},
 {427,1535,2274.7,294.3,35.08079147339,2312.572,1481.143,1217.18},
 {427,1535,2274.9,292.2,35.18219375610,2312.572,1481.143,1219.44},
 {427,1535,2276.2,293.5,35.18913269043,2312.572,1481.143,1221.26},
}
local baseline=os.getenv("NQT_EXPECT_SCARLET_BASELINE")=="1"
local function start(q)
 local qid,mob=q[1],q[2]
 selectedQuest,x,y,z,tx,ty=qid,q[3],q[4],q[5],q[6],q[7]
 if qid==371 then
  slots={
   {type="monster",npcID=1664,numRequired=1,finished=mob~=1664},
   {type="monster",npcID=1538,numRequired=5,finished=mob~=1538},
  }
 else slots={node} end
 AT.CancelQuestWalking();t=t+40
end
local function rendered()
 update()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return AT.worldStatus,AT.snapshot,a,b
end
local function no()
 local status,_,a,b=rendered()
 assert(status~="routed" and a==0 and b==0,debug.traceback("incorrect route "..selectedQuest..": "..tostring(status)))
end
local function yes(yards,limit)
 local s,r,a,b=rendered()
 assert(s=="routed" and r and r.path and a>0 and b>0,debug.traceback("no line "..selectedQuest..": "..tostring(s)))
 local p=r.selected
 local _,v=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));local wx,wy=v:GetXY()
 assert((wx-tx)^2+(wy-ty)^2<limit^2,"selected target is not the actual open objective or return")
 assert(math.abs(r.path.yards-yards)<.04,"unexpected path length")
end
for _,enabled in ipairs({false,true})do
 native=enabled;complete=false
 for _,q in ipairs(cases) do
  start(q)
  if baseline then no() else assert(AT.NQTDB.Q1WitnessOrigins[q[1]*2]);yes(q[8],.20) end
  start(q);z=z+20;no()
  start(q);clientBuild="71037";no();clientBuild="71139"
  start(q);side="Alliance";no();side="Horde"
  start(q);holding=false;no();holding=true
  start(q);complete=true;no();complete=false
 end
 start(cases[3]);complete=true
 x,y,z,tx,ty=2394.2,1457.8,0,2277,299.9
 yes(native and 1208.35 or 1211.65,5.2)
 complete=false
end
start(cases[1])
local wp={uiMapID=m,position=onMap(tm,tx,ty)}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
assert(AT.GetWalkingNavigationID()==-1)
no();assert(C_Map.GetUserWaypoint()==wp,"manual pin cleared")
AT.IsLevelGuideNativeWaypoint=function(p)return p~=nil end
AT.GetLevelGuideRoutePoint=function()local U,V=norm(tm,tx,ty);return 371,tm,U,V,"Zygand" end
local nav,source=AT.GetWalkingNavigationID();assert(nav==371 and source=="guide")
no();assert(C_Map.GetUserWaypoint()==wp,"guide pin cleared")
print("PASS: distinct Tirisfal quest IDs, each objective alone, both maps and native/standalone, faction/phase/pin isolation")
