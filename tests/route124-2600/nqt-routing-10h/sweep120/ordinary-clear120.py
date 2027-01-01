from pathlib import Path
from lupa.lua51 import LuaRuntime
import os,sys
root='nqt-release2595-sweep106-hold/source';candidate=os.getenv('NQT_CANDIDATE','nqt-routing-10h/sweep120')
s=Path('nqt-routing-10h/tests/physical-sweep110-long-motion.lua').read_text()
a='C_Map.GetUserWaypoint=function()return placedPin end';assert a in s;s=s.replace(a,'C_Map.GetUserWaypoint=function()if opaque120Raw then return unknownGeometry end;return placedPin end',1)
branch=r'''elseif attack:find("^ordinary120%-") then
 (function()
 turnOffHerb();validateTransition=nil
 local mode=attack:sub(13);local negative=mode:find("negative",1,true)~=nil
 local standalone=mode=="standalone-pin";local closed=false
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(10);pair();assert(AT.GetQuestNavigationID()==qid)
 local oldM,oldW,oldAnchors,oldWorld=nil,nil,nil,nil
 local firstRetireAt,early,bM,bW,sem=0,0,0,0,0;local currentPulse=0
 local function capture()
  oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);oldAnchors={};oldWorld={}
  for r in pairs(oldM)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();oldAnchors[r]={u,v,x,y}end
  for r in pairs(oldW)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();oldWorld[r]={u,v,x,y}end
  validateTransition=function(e,r)
   if e=="hide" and (oldM[r] or oldW[r]) and firstRetireAt==0 then
    firstRetireAt=currentPulse;local m,w=0,0
    for _,z in ipairs(lines)do if z.line and not z.nqtHerbThickness and z.parent and z:IsVisible() and z:GetEffectiveAlpha()>0 then
      if z.parent.parent==Minimap and not oldM[z] then m=m+1 elseif z.parent.parent==activeCanvas and not oldW[z] then w=w+1 end
    end end
    if m==0 or not closed and w==0 then
     -- A native line object can already contain a valid shared prefix of
     -- the new route. Prove actual visible continuity from current body
     -- to the exact NEW target on both surfaces, not pointer identity.
     local q=AT.GetWalkingNavigationID();local T=other
     if q==-1 and placedPin then local u,v=placedPin.position:GetXY();T={x=u,y=v}end
     local function connected(parent,mini)
      local a,b,c,d
      if mini then
       local dx,dy=(T.x-x)*5287.5,(y-T.y)*3525;local angle=nativeRotate and nativeFacing or 0;local scale=math.min(parent.w,parent.h)*.5/nativeRadius
       a,b=0,0;c,d=(dx*math.cos(angle)+dy*math.sin(angle))*scale,(-dx*math.sin(angle)+dy*math.cos(angle))*scale
      else a,b=x*parent.w,-y*parent.h;c,d=T.x*parent.w,-T.y*parent.h end
      local edges={};for _,z in ipairs(lines)do if z.line and not z.nqtHerbThickness and z.parent and z.parent.parent==parent and z:IsVisible() and z:GetEffectiveAlpha()>0 then local _,_,u,v=z:GetStartPoint();local _,_,X,Y=z:GetEndPoint();edges[#edges+1]={u,v,X,Y}end end
      local reachable={{a,b}};local seenEdges={}
      for i=1,#edges+1 do local added=false;for j,e in ipairs(edges)do if not seenEdges[j] then for _,xy in ipairs(reachable)do
       local function near(X,Y)return (xy[1]-X)^2+(xy[2]-Y)^2<=.0001 end
       if near(e[1],e[2]) or near(e[3],e[4]) then reachable[#reachable+1]={e[1],e[2]};reachable[#reachable+1]={e[3],e[4]};seenEdges[j]=true;added=true;break end
      end end end;if not added then break end end
      for _,xy in ipairs(reachable)do if (xy[1]-c)^2+(xy[2]-d)^2<=.0001 then return true end end
      return false
     end
     if AT.GetQuestRouteStatus()~="routed" or not connected(Minimap,true) or not closed and not connected(activeCanvas,false) then early=early+1 end
    end
   end
  end
 end
 for i=1,180 do
  currentPulse=i
  local j=(i-1)%100;if j>=50 then j=99-j end
  if i<96 then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end
  if i%5==0 and i<90 then progress=math.floor(i/5);secondProgress=math.floor(i/5);credits();dispatch("QUEST_LOG_UPDATE")end
  if standalone and i==92 then
   AT.db.autoFocus=false;held=false;nativeTarget=false;stockSelected=0;watchActive=false
   dispatch("QUEST_REMOVED",qid,false);dispatch("QUEST_LOG_UPDATE");dispatch("SUPER_TRACKING_CHANGED")
  end
  if not standalone and i==100 then capture();refuseWorld=true end
  
  if (not standalone and i==106) or standalone and i==100 then
   if standalone then assert(seen(Minimap)==0 and seen(activeCanvas)==0,"standalone setup retained quest route")end
   local p=initial.waypoints[9];AT.db.autoFocus=false;placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
  end
  if mode=="move" and i==107 then at(1,.24)end
  if i==108 then
   assert(AT.GetWalkingNavigationID()==-1,"actual native pin not current before clear")
   if standalone then assert(seen(Minimap)>0 and seen(activeCanvas)>0 and AT.GetQuestRouteStatus()=="routed","standalone pin must actually be published");capture();refuseWorld=true
   else assert(seen(Minimap)>0 and firstRetireAt==0 and (closed or seen(activeCanvas)>0),"ordinary old quest front already replaced before clear; invalid fixture")end
   local p=initial.waypoints[8];other.x,other.y=p.x,p.y;placedPin=nil;stockSelected=alt
   if mode=="negative-no-owner" then stockSelected=0 end
   if mode=="negative-old-gap" then nativeTarget=false;nativeGlobal=false end
   if mode=="negative-old-abandon" then held=false end
   if mode=="negative-crosschart" then other.map=1412 end
   if mode=="negative-opaque-raw" then opaque120Raw=true end
   dispatch("USER_WAYPOINT_UPDATED");dispatch("SUPER_TRACKING_CHANGED")
   if mode=="closed" then closed=true;WorldMapFrame:Hide()end
   if standalone then assert(firstRetireAt==108 or seen(Minimap)==0,"standalone cleared pin retained prior native route authority")end
  end
  if mode=="repin" and i==110 then local p=initial.waypoints[10];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")end
  if mode=="negative-opaque-raw" and i==110 then opaque120Raw=false;dispatch("USER_WAYPOINT_UPDATED")end
  if i==112 then refuseWorld=false;failMode=nil end
  if mode=="closed" and i==118 then closed=false;WorldMapFrame:Show()end
  advance(.12)
  local m,w=seen(Minimap),seen(activeCanvas)
  if i>=100 and not standalone then if m==0 then bM=bM+1 end;if not closed and w==0 then bW=bW+1 end end
  if closed then assert(w==0,"closed world claimed visible") end
  if i>=100 and not negative and not standalone and firstRetireAt==0 then
   local status,_,details=AT.GetQuestRouteStatus()
   if status=="loading" or status=="planning" then
    if not details:find("distance: unavailable",1,true) then sem=sem+1 end
    for r,a in pairs(oldAnchors)do if r:IsVisible() then local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();if u~=a[1] or v~=a[2] or x~=a[3] or y~=a[4] then sem=sem+1 end end end
    for r,a in pairs(oldWorld)do if r:IsVisible() then local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();if u~=a[1] or v~=a[2] or x~=a[3] or y~=a[4] then sem=sem+1 end end end
   end
  end
 end
 print("ORDINARY120",variant,mode,bM,bW,early,sem,firstRetireAt,AT.GetQuestRouteStatus(),AT.GetWalkingNavigationID())
 if standalone then assert(firstRetireAt==108,"standalone old pin must retire immediately")
 elseif negative then
  assert(firstRetireAt>=108 and firstRetireAt<=110,"ineligible original proof did not retire on clear")
  if mode=="negative-no-owner" then assert(seen(Minimap)==0 and seen(activeCanvas)==0 and AT.GetWalkingNavigationID()==nil)end
 else
  pair();assert(bM==0 and bW==0 and early==0 and sem==0 and firstRetireAt>=108,"ordinary quest-origin positive clear successor blank or stale")
  if mode=="repin" then local u,v=placedPin.position:GetXY();local p=AT.lastSnapshot.selected;assert(AT.GetWalkingNavigationID()==-1 and p.x==u and p.y==v)
  else local q,source=AT.GetWalkingNavigationID();assert(q==alt and source=="selected" and AT.GetQuestRouteStatus()=="routed")end
 end
 end)()
elseif attack:find("^pin101%-") then'''
a='elseif attack:find("^pin101%-") then';assert s.count(a)==1;s=s.replace(a,branch,1)
modes=sys.argv[1:] or ['open','closed','move','repin','negative-no-owner','negative-old-gap','negative-old-abandon','negative-crosschart','negative-opaque-raw','standalone-pin']
for mode in modes:
 for variant in ['stock','openmap-own']:
  print('CASE120',mode,variant,flush=True)
  l=LuaRuntime(unpack_returned_tuples=True)
  try:l.execute(s,root,variant,True,candidate,'ordinary120-'+mode);print('GREEN120',mode,variant,flush=True)
  except Exception as e:print('RED120',mode,variant,str(e),flush=True)
