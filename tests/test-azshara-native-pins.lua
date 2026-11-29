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
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1447]={1447,1,3,1414,1960.4166259766,-8347.916015625,5341.6665039062,-3277.0832519531},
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
 {"azshara-mid-17659-anchor-out",1447,3060.6965174129355,-5783.084577114428,26.084060668945312,1447,3020.89552238806,-5743.2835820895525,"Alliance","routed",81.402,2},
 {"azshara-mid-17659-anchor-out",1447,3060.6965174129355,-5783.084577114428,26.084060668945312,1447,3020.89552238806,-5743.2835820895525,"Horde","routed",81.402,2},
 {"azshara-mid-17659-anchor-back",1447,3020.89552238806,-5743.2835820895525,38.54004669189453,1447,3060.6965174129355,-5783.084577114428,"Alliance","routed",81.402,2},
 {"azshara-mid-17659-anchor-back",1447,3020.89552238806,-5743.2835820895525,38.54004669189453,1447,3060.6965174129355,-5783.084577114428,"Horde","routed",81.402,2},
 {"azshara-mid-17659-neighbor-out",1447,3060.6965174129355,-5783.084577114428,26.084060668945312,1447,3012.935323383085,-5719.402985074627,"Alliance","routed",108.58,2},
 {"azshara-mid-17659-neighbor-out",1447,3060.6965174129355,-5783.084577114428,26.084060668945312,1447,3012.935323383085,-5719.402985074627,"Horde","routed",108.58,2},
 {"azshara-mid-17659-neighbor-back",1447,3012.935323383085,-5719.402985074627,35.27003860473633,1447,3060.6965174129355,-5783.084577114428,"Alliance","routed",108.58,2},
 {"azshara-mid-17659-neighbor-back",1447,3012.935323383085,-5719.402985074627,35.27003860473633,1447,3060.6965174129355,-5783.084577114428,"Horde","routed",108.58,2},
 {"azshara-mid-17728-anchor-out",1447,2957.2139303482586,-5257.71144278607,138.48336791992188,1447,2981.094527363184,-5265.671641791045,"Alliance","routed",40.898,2},
 {"azshara-mid-17728-anchor-out",1447,2957.2139303482586,-5257.71144278607,138.48336791992188,1447,2981.094527363184,-5265.671641791045,"Horde","routed",40.898,2},
 {"azshara-mid-17728-anchor-back",1447,2981.094527363184,-5265.671641791045,155.73910522460938,1447,2957.2139303482586,-5257.71144278607,"Alliance","routed",40.898,2},
 {"azshara-mid-17728-anchor-back",1447,2981.094527363184,-5265.671641791045,155.73910522460938,1447,2957.2139303482586,-5257.71144278607,"Horde","routed",40.898,2},
 {"azshara-mid-17824-anchor-out",1447,3028.855721393035,-5010.945273631841,174.29347229003906,1447,3028.855721393035,-4995.024875621891,"Alliance","routed",30.827,2},
 {"azshara-mid-17824-anchor-out",1447,3028.855721393035,-5010.945273631841,174.29347229003906,1447,3028.855721393035,-4995.024875621891,"Horde","routed",30.827,2},
 {"azshara-mid-17824-anchor-back",1447,3028.855721393035,-4995.024875621891,184.28944396972656,1447,3028.855721393035,-5010.945273631841,"Alliance","routed",30.827,2},
 {"azshara-mid-17824-anchor-back",1447,3028.855721393035,-4995.024875621891,184.28944396972656,1447,3028.855721393035,-5010.945273631841,"Horde","routed",30.827,2},
 {"azshara-mid-17824-neighbor-out",1447,3028.855721393035,-5010.945273631841,174.29347229003906,1447,3052.7363184079604,-4995.024875621891,"Alliance","routed",54.707,2},
 {"azshara-mid-17824-neighbor-out",1447,3028.855721393035,-5010.945273631841,174.29347229003906,1447,3052.7363184079604,-4995.024875621891,"Horde","routed",54.707,2},
 {"azshara-mid-17824-neighbor-back",1447,3052.7363184079604,-4995.024875621891,180.55201721191406,1447,3028.855721393035,-5010.945273631841,"Alliance","routed",54.707,2},
 {"azshara-mid-17824-neighbor-back",1447,3052.7363184079604,-4995.024875621891,180.55201721191406,1447,3028.855721393035,-5010.945273631841,"Horde","routed",54.707,2},
 {"azshara-mid-18753-anchor-out",1447,3530.3482587064677,-5496.517412935324,41.08940124511719,1447,3538.3084577114428,-5488.557213930349,"Alliance","routed",17.284,2},
 {"azshara-mid-18753-anchor-out",1447,3530.3482587064677,-5496.517412935324,41.08940124511719,1447,3538.3084577114428,-5488.557213930349,"Horde","routed",17.284,2},
 {"azshara-mid-18753-anchor-back",1447,3538.3084577114428,-5488.557213930349,49.13975143432617,1447,3530.3482587064677,-5496.517412935324,"Alliance","routed",17.284,2},
 {"azshara-mid-18753-anchor-back",1447,3538.3084577114428,-5488.557213930349,49.13975143432617,1447,3530.3482587064677,-5496.517412935324,"Horde","routed",17.284,2},
 {"azshara-mid-18753-observed-out",1447,3745,-5287.4,86.86325073242188,1447,3538.3084577114428,-5488.557213930349,"Alliance","routed",416.192,4},
 {"azshara-mid-18753-observed-out",1447,3745,-5287.4,86.86325073242188,1447,3538.3084577114428,-5488.557213930349,"Horde","routed",416.192,4},
 {"azshara-mid-18753-observed-back",1447,3538.3084577114428,-5488.557213930349,49.13975143432617,1447,3745,-5287.4,"Alliance","routed",416.192,2},
 {"azshara-mid-18753-observed-back",1447,3538.3084577114428,-5488.557213930349,49.13975143432617,1447,3745,-5287.4,"Horde","routed",416.192,2},
 {"azshara-mid-19585-anchor-out",1447,4278.606965174129,-5329.353233830846,124.75304412841797,1447,4286.567164179105,-5313.432835820896,"Alliance","routed",30.302,2},
 {"azshara-mid-19585-anchor-out",1447,4278.606965174129,-5329.353233830846,124.75304412841797,1447,4286.567164179105,-5313.432835820896,"Horde","routed",30.302,2},
 {"azshara-mid-19585-anchor-back",1447,4286.567164179105,-5313.432835820896,137.18521118164062,1447,4278.606965174129,-5329.353233830846,"Alliance","routed",30.302,2},
 {"azshara-mid-19585-anchor-back",1447,4286.567164179105,-5313.432835820896,137.18521118164062,1447,4278.606965174129,-5329.353233830846,"Horde","routed",30.302,2},
 {"azshara-mid-19585-observed-out",1447,4029.4,-5411.4,116.98358917236328,1447,4286.567164179105,-5313.432835820896,"Alliance","routed",314.704,2},
 {"azshara-mid-19585-observed-out",1447,4029.4,-5411.4,116.98358917236328,1447,4286.567164179105,-5313.432835820896,"Horde","routed",314.704,2},
 {"azshara-mid-19585-observed-back",1447,4286.567164179105,-5313.432835820896,137.18521118164062,1447,4029.4,-5411.4,"Alliance","routed",314.704,3},
 {"azshara-mid-19585-observed-back",1447,4286.567164179105,-5313.432835820896,137.18521118164062,1447,4029.4,-5411.4,"Horde","routed",314.704,3},
 {"azshara-high-18564-anchor-out",1447,3482.587064676617,-4071.6417910447763,96.5218734741211,1447,3450.7462686567164,-4087.5621890547263,"Alliance","routed",49.316,2},
 {"azshara-high-18564-anchor-out",1447,3482.587064676617,-4071.6417910447763,96.5218734741211,1447,3450.7462686567164,-4087.5621890547263,"Horde","routed",49.316,2},
 {"azshara-high-18564-anchor-back",1447,3450.7462686567164,-4087.5621890547263,111.18255615234375,1447,3482.587064676617,-4071.6417910447763,"Alliance","routed",49.316,2},
 {"azshara-high-18564-anchor-back",1447,3450.7462686567164,-4087.5621890547263,111.18255615234375,1447,3482.587064676617,-4071.6417910447763,"Horde","routed",49.316,2},
 {"azshara-high-18564-observed-out",1447,3591,-4415.7,112.63848876953125,1447,3450.7462686567164,-4087.5621890547263,"Alliance","hostile_settlement",0,0},
 {"azshara-high-18564-observed-out",1447,3591,-4415.7,112.63848876953125,1447,3450.7462686567164,-4087.5621890547263,"Horde","routed",437.766,2},
 {"azshara-high-18564-observed-back",1447,3450.7462686567164,-4087.5621890547263,111.18255615234375,1447,3591,-4415.7,"Alliance","hostile_settlement",0,0},
 {"azshara-high-18564-observed-back",1447,3450.7462686567164,-4087.5621890547263,111.18255615234375,1447,3591,-4415.7,"Horde","routed",437.766,2},
 {"azshara-high-18564-neighbor-out",1447,3482.587064676617,-4071.6417910447763,96.5218734741211,1447,3442.7860696517414,-4103.482587064676,"Alliance","routed",68.534,2},
 {"azshara-high-18564-neighbor-out",1447,3482.587064676617,-4071.6417910447763,96.5218734741211,1447,3442.7860696517414,-4103.482587064676,"Horde","routed",68.534,2},
 {"azshara-high-18564-neighbor-back",1447,3442.7860696517414,-4103.482587064676,108.75331115722656,1447,3482.587064676617,-4071.6417910447763,"Alliance","routed",68.534,2},
 {"azshara-high-18564-neighbor-back",1447,3442.7860696517414,-4103.482587064676,108.75331115722656,1447,3482.587064676617,-4071.6417910447763,"Horde","routed",68.534,2},
 {"azshara-high-18716-anchor-out",1447,3498.507462686567,-4573.134328358209,113.01862335205078,1447,3514.4278606965177,-4549.253731343284,"Alliance","routed",53.957,2},
 {"azshara-high-18716-anchor-out",1447,3498.507462686567,-4573.134328358209,113.01862335205078,1447,3514.4278606965177,-4549.253731343284,"Horde","routed",53.957,2},
 {"azshara-high-18716-anchor-back",1447,3514.4278606965177,-4549.253731343284,130.62457275390625,1447,3498.507462686567,-4573.134328358209,"Alliance","routed",53.957,2},
 {"azshara-high-18716-anchor-back",1447,3514.4278606965177,-4549.253731343284,130.62457275390625,1447,3498.507462686567,-4573.134328358209,"Horde","routed",53.957,2},
 {"azshara-high-18716-observed-out",1447,3591,-4415.7,112.63848876953125,1447,3514.4278606965177,-4549.253731343284,"Alliance","hostile_settlement",0,0},
 {"azshara-high-18716-observed-out",1447,3591,-4415.7,112.63848876953125,1447,3514.4278606965177,-4549.253731343284,"Horde","routed",307.883,3},
 {"azshara-high-18716-observed-back",1447,3514.4278606965177,-4549.253731343284,130.62457275390625,1447,3591,-4415.7,"Alliance","hostile_settlement",0,0},
 {"azshara-high-18716-observed-back",1447,3514.4278606965177,-4549.253731343284,130.62457275390625,1447,3591,-4415.7,"Horde","routed",307.883,2},
 {"azshara-high-18716-neighbor-out",1447,3498.507462686567,-4573.134328358209,113.01862335205078,1447,3538.3084577114428,-4549.253731343284,"Alliance","routed",77.837,2},
 {"azshara-high-18716-neighbor-out",1447,3498.507462686567,-4573.134328358209,113.01862335205078,1447,3538.3084577114428,-4549.253731343284,"Horde","routed",77.837,2},
 {"azshara-high-18716-neighbor-back",1447,3538.3084577114428,-4549.253731343284,129.15086364746094,1447,3498.507462686567,-4573.134328358209,"Alliance","routed",77.837,2},
 {"azshara-high-18716-neighbor-back",1447,3538.3084577114428,-4549.253731343284,129.15086364746094,1447,3498.507462686567,-4573.134328358209,"Horde","routed",77.837,2},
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
  if q[1]=="azshara-mid-17659-anchor-out" and q[9]=="Horde" then target=q end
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
local wet={"witnessed swim-only coastal floor",1447,target[3],target[4],target[5],1447,2880,-6730}
blank(wet,"offmesh")
local cliff={"Arathi-Hinterlands cliff",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1}
for _,side in ipairs({"Alliance","Horde"})do blank(cliff,"unreachable","outdoors",side) end
local data=AT.NQTDB.MapPinDryLinks[1]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==5422 and row[7][2]==17659 then chosen=row;break end
end
assert(chosen)
local original=chosen[8][2];chosen[8][2]={1,1,1,1};target.control="scope";blank(target,"unreachable");chosen[8][2]=original
local gate=chosen[5]
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[1])do r[i]=v end;temp[1]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
yes(target,"Horde")
AT.NQTDB.FactionSettlementHazards=hs
yes(target,"Alliance")
print("PASS 56 recovered Azshara native pin routes on both actual maps, preserved four Valormok faction negatives, and retained the exact pins and terrain guards")
