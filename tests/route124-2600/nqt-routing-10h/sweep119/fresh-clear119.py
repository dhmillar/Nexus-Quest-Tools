from pathlib import Path
import os,sys
s=Path('nqt-routing-independent-10h/tests/fresh-successor118.py').read_text()
s=s.replace('or mode=="next115-successor-quest-latest-from-pin" then placedPin','or mode=="next115-successor-quest-latest-from-pin" or mode:find("clear119",1,true) then placedPin',1)
a='''elseif mode=="next115-successor-quest-latest-from-pin" and i==108 then
   local p=initial.waypoints[8];other.x,other.y=p.x,p.y;placedPin=nil;stockSelected=alt;dispatch("USER_WAYPOINT_UPDATED");dispatch("SUPER_TRACKING_CHANGED")'''
b='''elseif mode=="next115-successor-clear119-closed" and i==103 then closed=true;WorldMapFrame:Hide()
  elseif mode=="next115-successor-clear119-closed" and i==118 then closed=false;WorldMapFrame:Show()
  elseif mode=="next115-successor-clear119-move" and i>=106 and i<108 then at(1,.2+(i-106)*.04)
  elseif (mode=="next115-successor-quest-latest-from-pin" or mode:find("clear119",1,true)) and i==108 then
   local p=initial.waypoints[8];other.x,other.y=p.x,p.y;placedPin=nil;stockSelected=alt
   if mode=="next115-successor-negative-clear119-no-owner" then stockSelected=0 end
   if mode=="next115-successor-negative-clear119-no-marker" then altMarkerGap=true end
   if mode=="next115-successor-negative-clear119-opaque-raw" then oldGet119=C_Map.GetUserWaypoint;C_Map.GetUserWaypoint=function()return unknownGeometry end end
   if mode=="next115-successor-negative-clear119-opaque-stock" then oldStock119=C_SuperTrack.GetSuperTrackedQuestID;C_SuperTrack.GetSuperTrackedQuestID=function()return unknownGeometry end end
   if mode=="next115-successor-negative-clear119-old-complete" then ready=true end
   if mode=="next115-successor-negative-clear119-reset" then secondProgress=0 end
   dispatch("USER_WAYPOINT_UPDATED");dispatch("SUPER_TRACKING_CHANGED")
  elseif mode=="next115-successor-clear119-repin" and i==110 then
   local p=initial.waypoints[9];placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED")
  elseif mode=="next115-successor-negative-clear119-no-marker" and i==110 then altMarkerGap=false;dispatch("QUEST_POI_UPDATE")
  elseif mode=="next115-successor-negative-clear119-opaque-raw" and i==110 then C_Map.GetUserWaypoint=oldGet119;dispatch("USER_WAYPOINT_UPDATED")
  elseif mode=="next115-successor-negative-clear119-opaque-stock" and i==110 then C_SuperTrack.GetSuperTrackedQuestID=oldStock119;dispatch("SUPER_TRACKING_CHANGED")'''
assert a in s;s=s.replace(a,b,1)
s=s.replace('or mode=="next115-successor-quest-to-pin" then expected=nil end','or mode=="next115-successor-quest-to-pin" or mode=="next115-successor-clear119-repin" then expected=nil end',1)
s=s.replace('or mode=="next115-successor-quest-to-pin" then assert(AT.GetWalkingNavigationID()==-1','or mode=="next115-successor-quest-to-pin" or mode=="next115-successor-clear119-repin" then assert(AT.GetWalkingNavigationID()==-1',1)
s=s.replace('firstRetireAt>=107 and firstRetireAt<=109','firstRetireAt>=107 and firstRetireAt<=110',1)
# Native clear without any positive current owner must result in no route,
# not merely retire the old pool. Actual invalid marker/opaque controls
# may regain a valid successor after their native evidence recovers.
a='s=s.replace(\'positivePending,firstRetire)\',\'positivePending,firstRetire,firstRetireAt)\',1)'
b=a+"\ns=s.replace('if not negative then pair();if','if mode==\"next115-successor-negative-clear119-no-owner\" then assert(seen(Minimap)==0 and seen(activeCanvas)==0 and AT.GetWalkingNavigationID()==nil)end;if not negative then pair();if',1)"
# This additional validation is inserted into the final generated Python
# after the original fixture adds the native selected/pin assertions.
assert a in s;s=s.replace(a,b,1)
os.environ.setdefault('NQT_CANDIDATE','nqt-routing-10h/sweep119')
if len(sys.argv)==1:sys.argv+=['next115-successor-clear119-idless','next115-successor-clear119-closed','next115-successor-clear119-move','next115-successor-clear119-repin','next115-successor-negative-clear119-no-owner','next115-successor-negative-clear119-no-marker','next115-successor-negative-clear119-opaque-raw','next115-successor-negative-clear119-opaque-stock','next115-successor-negative-clear119-old-complete','next115-successor-negative-clear119-reset']
exec(s)
