from pathlib import Path
import sys
s=Path('nqt-routing-10h/sweep116/fresh116.py').read_text()
# The source of this fixture already uses the exact reproduced 100th-pulse
# objective-completion timeline. Add only an ordinary subsequent UI event
# while current new world art is actually refused, not a native getter hook.
a='if mode=="next115-refusal" then refuseWorld=true end'
b='if mode=="next115-refusal" or mode:find("next115%-successor") then refuseWorld=true end'
assert a in s;s=s.replace(a,b,1)
a='elseif mode=="next115-refusal" and i==112 then refuseWorld=false'
b='''elseif mode:find("next115%-successor") and i==105 then
   local p=initial.waypoints[9];AT.db.autoFocus=false
   if mode=="next115-successor-quest" then other.x,other.y=p.x,p.y;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")
   else placedPin={uiMapID=1411,position=CreateVector2D(p.x,p.y)};dispatch("USER_WAYPOINT_UPDATED") end
  elseif (mode=="next115-refusal" or mode:find("next115%-successor")) and i==112 then refuseWorld=false'''
assert a in s;s=s.replace(a,b,1)
a='local expected=(mode=="abandon-next" or mode=="turnin-next") and alt or qid'
b='local expected=(mode=="abandon-next" or mode=="turnin-next" or mode=="next115-successor-quest") and alt or qid;if mode=="next115-successor-pin" then expected=nil end'
# Inject into generated script by adding replacement immediately before exec.
key='exec(s)';assert s.count(key)==1
s=s.replace(key,'''s=s.replace(%r,%r,1)
s=s.replace('if not negative then pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")end','if not negative then pair();if mode=="next115-successor-pin" then assert(AT.GetWalkingNavigationID()==-1 and status=="routed")else assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")end end',1)
exec(s)'''%(a,b),1)
sys.argv=['fixture','next115-successor-quest','next115-successor-pin'];exec(s)
