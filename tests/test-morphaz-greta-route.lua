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
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1448,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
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
chart[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766}
m,tm,hostMap,world,side=1448,1448,1448,1,"Horde"

selectedQuest=8257
slots={{type="item",itemID=20025,numRequired=1,objectiveID=364163,numFulfilled=1,finished=true}}
local bounds=chart[1448]
tx=bounds[7]-(bounds[7]-bounds[5])*.8248
ty=bounds[8]-(bounds[8]-bounds[6])*.5121
local candidate=os.getenv("NQT_MORPHAZ_EXPECT_ROUTE")~="0"
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()
 if pinned then return {uiMapID=1448,position=vec(norm(1448,tx,ty))} end
end
local origins={
 {4824,-387.5,351.08758544921875},
 {4819,-390.2,350.9635925292969},
 {4859.6,-374.7,351.5289306640625},
 {4892.7,-597.4,310.0123291015625},
}
print("faction	origin	mode	status	yards	mini	world	matched")
for _,s in ipairs({"Alliance","Horde"}) do
 side=s
 for i,p in ipairs(origins) do
  x,y,z=unpack(p)
  for _,mode in ipairs({"static","native","pin","active"}) do
   complete=mode~="active";native=mode=="native";pinned=mode=="pin"
   slots[1].finished=complete;slots[1].numFulfilled=complete and 1 or 0
   local st,r,a,b=run()
   local point=r and r.selected
   local proof=s=="Horde" and i==1 and (mode=="static" or mode=="native")
   local general=i>1 and mode~="active"
   if (candidate and proof) or general then
    local expected=({1587.072799,1571.416470,1617.811916,1330.113290})[i]
    assert(st=="routed" and point and point.map==1448 and math.abs(point.x-.5121)<1.e-7 and math.abs(point.y-.8248)<1.e-7)
    assert(a>0 and b>0 and math.abs(r.path.yards-expected)<.001)
   else
    assert(st~="routed" and a==0 and b==0)
   end
   print(("%s	%d	%s	%s	%.6f	%d	%d	%s"):format(s,i,mode,tostring(st),r and r.path and r.path.yards or 0,a,b,
    tostring(point and point.map==1448 and math.abs(point.x-.5121)<1e-7 and math.abs(point.y-.8248)<1e-7 or false)))
  end
 end
end

-- Prove the already-signed point is not a general walk, faction leak, or cross-floor route.
side="Horde";x,y,z=unpack(origins[1]);complete=true;native=true;pinned=false
slots[1].finished=true;slots[1].numFulfilled=1
local function rejected()
 local st,_,a,b=run();assert(st~="routed" and a==0 and b==0)
end
z=z+12;rejected();x,y,z=unpack(origins[1])
x=x+1;rejected();x,y,z=unpack(origins[1])
clientBuild="71140";rejected();clientBuild="71139"
indoors=true;rejected();indoors=false
instance=true;rejected();instance=false
side="unknown";rejected();side="Horde"
holding=false;rejected()
print("PASS exact Greta recipient, both renderers, and existing signed safety scope")
