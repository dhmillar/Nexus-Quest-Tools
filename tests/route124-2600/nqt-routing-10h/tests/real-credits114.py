from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root='nqt-release2595-sweep106-hold/source';candidate='nqt-routing-10h/sweep112'
s=Path('nqt-routing-10h/tests/physical-sweep110-long-motion.lua').read_text()
s=s.replace('attack=="credit-collection-text-changes" and "item"','(attack=="credit-collection-text-changes" or attack=="credit114-idless-text") and "item"',1)
branch=r'''elseif attack:find("^credit114%-") then
 turnOffHerb();validateTransition=nil
 local mode=attack:sub(11);local changed=mode=="objective-complete-same" or mode=="objective-complete-next" or mode=="abandon-next" or mode=="turnin-next"
 local stable=not changed and mode~="taxi-credit"
 local closed=false;local miniBlank,worldBlank,semantic,early=0,0,0,0
 if mode=="idless-text" then objectiveID=nil end
 altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(10);pair();assert(AT.GetQuestNavigationID()==qid)
 local startJob=AT.GetRouteDiagnosticWalkingState();local startReplan=reqReplan
 local oldM,oldW,anchors,transition=false,false,false,false
 local taxiWork,taxiDraw
 local oldGoal={x=goal.x,y=goal.y}
 local function events(i,stage)
  local choice=math.floor(i/5)%4
  if stage==1 then
   if choice==0 then dispatch("QUEST_WATCH_UPDATE",qid);dispatch("QUEST_POI_UPDATE");dispatch("QUEST_LOG_UPDATE")
   elseif choice==1 then dispatch("QUEST_POI_UPDATE");dispatch("QUEST_LOG_UPDATE");dispatch("QUEST_WATCH_UPDATE",qid)
   elseif choice==2 then dispatch("QUEST_LOG_UPDATE");dispatch("QUEST_WATCH_UPDATE",qid);dispatch("QUEST_POI_UPDATE")
   else dispatch("QUEST_POI_UPDATE") end
  elseif choice==3 then dispatch("QUEST_LOG_UPDATE");dispatch("QUEST_WATCH_UPDATE",qid)end
 end
 local function captureOld()
  oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);anchors={}
  for r in pairs(oldM)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();anchors[r]={u,v,x,y}end
  validateTransition=function(e,r)
   if e=="hide" and (oldM[r] or oldW[r]) then
    if seen(Minimap)==0 or (WorldMapFrame:IsVisible() and seen(activeCanvas)==0)then early=early+1 end
   end
  end
 end
 for i=1,180 do
  local j=(i-1)%100;if j>=50 then j=99-j end
  if not transition then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end
  if mode=="hidden-progress" and i%13==0 then closed=not closed;if closed then WorldMapFrame:Hide()else WorldMapFrame:Show()end end
  if i%5==0 and i<100 and not transition and not taxi then
   progress=math.floor(i/5);secondProgress=math.floor(i/5)*2
   if mode=="reordered-positive" or mode=="gap-events" then reverseObjectives=not reverseObjectives end
   if mode=="gap-events" then nativeTarget=false end
   events(i,1)
  elseif i%5==1 and i<100 and i>1 and not transition and not taxi then events(i-1,2)
  elseif i%5==3 and i<100 and mode=="gap-events" and not transition then nativeTarget=true;dispatch("QUEST_POI_UPDATE");dispatch("QUEST_LOG_UPDATE")end
  if changed and i==100 then
   transition=true;captureOld();local p=initial.waypoints[10]
   if mode=="objective-complete-same" or mode=="objective-complete-next" then
    phase=2;progress=100
    if mode=="objective-complete-next" then goal.x,goal.y=p.x,p.y end
    nativeTarget=true;events(i,1)
   elseif mode=="abandon-next" or mode=="turnin-next" then
    -- Positive native old removal/turn-in, another held actual quest remains.
    other.x,other.y=p.x,p.y;nativeTarget=false;held=false;watchActive=false;stockSelected=0
    local oldGetInfo=C_QuestLog.GetInfo;C_QuestLog.GetNumQuestLogEntries=function()return 1,1 end;C_QuestLog.GetInfo=function(i)if i==1 then return oldGetInfo(2)end end
    if mode=="abandon-next" then dispatch("QUEST_REMOVED",qid,false)else dispatch("QUEST_TURNED_IN",qid,0,0)end
    dispatch("QUEST_LOG_UPDATE");dispatch("QUEST_POI_UPDATE");dispatch("SUPER_TRACKING_CHANGED")
   end
  elseif mode=="taxi-credit" and i==95 then
   taxiWork,taxiDraw=reqWalk,drawWrites;taxi=true;dispatch("PLAYER_CONTROL_LOST")
  elseif mode=="taxi-credit" and i==145 then
   assert(reqWalk==taxiWork and drawWrites==taxiDraw,"route calculation/geometry during actual native taxi")
   taxi=false;dispatch("PLAYER_CONTROL_GAINED");dispatch("QUEST_LOG_UPDATE")
  end
  if taxi and i%4==0 then progress=progress+1;secondProgress=secondProgress+1;dispatch("QUEST_WATCH_UPDATE",qid);dispatch("QUEST_POI_UPDATE");dispatch("QUEST_LOG_UPDATE")end
  advance(.12)
  local m,w=seen(Minimap),seen(activeCanvas)
  if taxi then assert(m==0 and w==0,"taxi retains outdoor walking ink")
  elseif not (mode=="taxi-credit" and i>=145 and i<155) then
   if m==0 then miniBlank=miniBlank+1 end;if not closed and w==0 then worldBlank=worldBlank+1 end
  end
  if closed then assert(w==0,"native hidden world claimed visible")end
  if stable then
   if AT.GetRouteDiagnosticWalkingState()~=startJob or reqReplan~=startReplan then semantic=semantic+1 end
   if mode~="gap-events" then if AT.GetQuestNavigationID()~=qid then semantic=semantic+1 end
   elseif AT.GetQuestNavigationID()~=nil and AT.GetQuestNavigationID()~=qid then semantic=semantic+1 end
  end
 end
 if closed then WorldMapFrame:Show();pulse(8)end
 nativeTarget=(mode~="abandon-next" and mode~="turnin-next");dispatch("QUEST_LOG_UPDATE");pulse(12)
 local status,owner=AT.GetQuestRouteStatus();local expected=(mode=="abandon-next" or mode=="turnin-next") and alt or qid
 print("CREDIT114",variant,mode,miniBlank,worldBlank,early,semantic,startJob,AT.GetRouteDiagnosticWalkingState(),status,owner,AT.GetQuestNavigationID())
 pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")
 if stable then assert(miniBlank==0 and worldBlank==0 and semantic==0,"ordinary positive partial credit route lost or replanned") end
 if mode=="objective-complete-same" or mode=="objective-complete-next" then assert(miniBlank==0 and worldBlank==0 and early==0,"same held incomplete quest positive native next objective flash")end
 if mode=="taxi-credit" then assert(miniBlank==0 and worldBlank==0,"ordinary non-taxi walking line disappeared")end
elseif attack:find("^pin101%-") then'''
a='elseif attack:find("^pin101%-") then';assert s.count(a)==1;s=s.replace(a,branch,1)
# Compare actual exact source only; no modified addon source or live client.
modes=sys.argv[1:] or ['positive-orders','idless-text','reordered-positive','gap-events','hidden-progress','objective-complete-same','objective-complete-next','abandon-next','turnin-next','taxi-credit']
for mode in modes:
 for variant in ['stock','openmap-own']:
  print('CASE114',mode,variant,flush=True)
  l=LuaRuntime(unpack_returned_tuples=True)
  try:l.execute(s,root,variant,True,candidate,'credit114-'+mode);print('GREEN114',mode,variant,flush=True)
  except Exception as e:print('RED114',mode,variant,str(e),flush=True)
