from pathlib import Path
import os,sys
# This copy reuses the independently reproduced original native event
# timeline, only changing later ordinary user/native conditions.
s=Path('nqt-routing-10h/sweep116/successor-probe.py').read_text()
s=s.replace("sys.argv=['fixture','next115-successor-quest','next115-successor-pin'];exec(s)","if len(sys.argv)==1:sys.argv+=['next115-successor-idless','next115-successor-selected-same','next115-successor-pin-move','next115-successor-pin-repin','next115-successor-quest-to-pin','next115-successor-pin-closed','next115-successor-negative-marker-gap','next115-successor-negative-abandon','next115-successor-negative-whole-complete','next115-successor-negative-off']\nexec(s)",1)
a='''if mode=="next115-successor-quest" then other.x,other.y=p.x,p.y;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
   else placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED") end'''
b='''if mode=="next115-successor-selected-same" then assert(AT.FocusQuestFromWorldMap(qid))
   elseif mode:find("successor-pin",1,true) or mode=="next115-successor-quest-latest-from-pin" then placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
   else other.x,other.y=p.x,p.y;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED") end
  elseif mode=="next115-successor-pin-closed" and i==103 then closed=true;WorldMapFrame:Hide()
  elseif mode=="next115-successor-pin-closed" and i==118 then closed=false;WorldMapFrame:Show()
  elseif mode=="next115-successor-pin-move" and i>=106 and i<112 then at(1,.2+(i-106)*.02)
  elseif (mode=="next115-successor-pin-repin" or mode=="next115-successor-quest-to-pin") and i==108 then
   local p=initial.waypoints[8];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
  elseif mode=="next115-successor-quest-latest-from-pin" and i==108 then
   local p=initial.waypoints[8];other.x,other.y=p.x,p.y;placedPin=nil;stockSelected=alt;dispatch("USER_WAYPOINT_UPDATED");dispatch("SUPER_TRACKING_CHANGED")
  elseif mode=="next115-successor-pin-same-epoch" and i==108 then dispatch("USER_WAYPOINT_UPDATED")
  elseif mode=="next115-successor-quest-marker-recovery" and i==107 then altMarkerGap=true;dispatch("QUEST_POI_UPDATE")
  elseif mode=="next115-successor-quest-marker-recovery" and i==110 then altMarkerGap=false;dispatch("QUEST_POI_UPDATE")
  elseif mode=="next115-successor-negative-reset" and i==107 then secondProgress=0;dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-opaque-ID" and i==107 then objectiveID=unknownGeometry;dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-old-marker" and i==107 then goal.x,goal.y=oldGoal.x,oldGoal.y;dispatch("QUEST_POI_UPDATE")
  elseif mode=="next115-successor-negative-crosschart-pin" and i==107 then
   local p=initial.waypoints[8];placedPin={uiMapID=1412,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
  elseif mode=="next115-successor-negative-taxi" and i==107 then taxi=true;taxiWork,taxiDraw=reqWalk,drawWrites;dispatch("PLAYER_CONTROL_LOST")
  elseif mode=="next115-successor-negative-taxi" and i==130 then assert(reqWalk==taxiWork and drawWrites==taxiDraw);taxi=false;dispatch("PLAYER_CONTROL_GAINED");dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-marker-gap" and i==107 then nativeTarget=false;nativeGlobal=false;dispatch("QUEST_POI_UPDATE");dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-abandon" and i==107 then held=false;dispatch("QUEST_REMOVED",qid,false);dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-whole-complete" and i==107 then ready=true;dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-successor-negative-off" and i==107 then local _,_,u,v=boundary();x,y=u,v'''
assert a in s;s=s.replace(a,b,1)
s=s.replace('or mode=="next115-successor-quest") and alt or qid;if mode=="next115-successor-pin" then expected=nil end','or mode:find("successor") and mode~="next115-successor-selected-same") and alt or qid;if mode:find("successor-pin",1,true) or mode=="next115-successor-quest-to-pin" then expected=nil end',1)
s=s.replace('if mode=="next115-successor-pin" then assert(AT.GetWalkingNavigationID()==-1 and status=="routed")','if mode:find("successor-pin",1,true) or mode=="next115-successor-quest-to-pin" then assert(AT.GetWalkingNavigationID()==-1 and status=="routed")',1)
# The original completed route proof must revoke on the next actual
# native contradiction, even if a valid successor paints in that pulse
# and there is no observable blank. Record first old physical retirement.
key="exec(s)'''%(a,b)";assert s.count(key)==1
adds="""
s=s.replace('oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);anchors={}','oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);anchors={};fresh118World={}; for r in pairs(oldW)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();fresh118World[r]={u,v,x,y}end',1)
s=s.replace('positivePending=positivePending+1','positivePending=positivePending+1; for r,a in pairs(fresh118World)do if r:IsVisible() then local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();if u~=a[1] or v~=a[2] or x~=a[3] or y~=a[4] then semantic=semantic+1 end end end',1)
s=s.replace('local firstRetire=0;', 'local firstRetire,firstRetireAt,currentPulse=0,0,0;',1)
s=s.replace('for i=1,180 do', 'for i=1,180 do currentPulse=i;',1)
s=s.replace('firstRetire=1;local m,w=0,0','firstRetire=1;firstRetireAt=currentPulse;local m,w=0,0',1)
s=s.replace('positivePending,firstRetire)','positivePending,firstRetire,firstRetireAt)',1)
s=s.replace('if negative then assert(mode=="next115-negative-taxi" or miniBlank>0 or worldBlank>0,"invalid positive completion falsely retained old proof")','if negative then if mode:find("next115-successor-negative",1,true) then assert(firstRetire==1 and firstRetireAt>=107 and firstRetireAt<=109,"invalid original completion retained its physical front after contradiction")else assert(mode=="next115-negative-taxi" or miniBlank>0 or worldBlank>0,"invalid positive completion falsely retained old proof")end',1)
s=s.replace('assert(AT.GetWalkingNavigationID()==-1 and status=="routed")','local u,v=placedPin.position:GetXY();local target=AT.lastSnapshot and AT.lastSnapshot.selected;assert(AT.GetWalkingNavigationID()==-1 and status=="routed" and target and target.x==u and target.y==v,"latest native pin not routed")',1)
"""
s=s.replace(key,adds+key,1)
# The original probe defaults to exact116 via inherited fixture; explicit
# candidate environment replaces it only for this test invocation.
os.environ.setdefault('NQT_CANDIDATE','nqt-routing-10h/sweep117')
exec(s)
