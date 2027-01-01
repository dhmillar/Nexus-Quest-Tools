from pathlib import Path
import os,sys
s=Path('nqt-routing-10h/tests/real-credits114.py').read_text()
s=s.replace("candidate='nqt-routing-10h/sweep112'","candidate=os.getenv('NQT_CANDIDATE','nqt-routing-10h/sweep116')")
s=s.replace('import sys','import sys,os',1)
s=s.replace('attack=="credit114-idless-text"','attack:find("idless")',1)
a="branch=r'''elseif attack:find(\"^credit114%-\") then"
b="""# Only documented ordinary native row fields are varied.\ns=s.replace('local objectiveID=70001;','local objectiveID=70001;if attack:find(\"idless\") then objectiveID=nil end;',1)\ns=s.replace('local qid=999991','local qid=999991;secondObjectiveID=70002;if attack:find(\"idless\") then secondObjectiveID=nil end',1)\ns=s.replace('objectiveID=70002,finished=false','objectiveID=secondObjectiveID,finished=false',1)\ns=s.replace('text="Quest objective B",type="monster",objectiveID=secondObjectiveID','text=attack:find("idless%-ambiguous") and ("Collected items: "..secondProgress.."/100") or "Quest objective B",type=attack:find("idless%-ambiguous") and "item" or "monster",objectiveID=secondObjectiveID',1)\ns=s.replace('("Collected items: "..progress.."/100")','(attack:find("idless%-numeric") and (progress.."/100") or attack:find("idless%-empty") and "" or ("Collected items: "..progress.."/100"))',1)\nbranch=r'''elseif attack:find(\"^credit114%-\") then"""
assert a in s;s=s.replace(a,b,1)
s=s.replace('local secondProgress=0;','local secondProgress=0;',1)
s=s.replace('altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(10);pair();assert(AT.GetQuestNavigationID()==qid)','altActive=true;dispatch("QUEST_LOG_UPDATE");pulse(10);pair();assert(AT.GetQuestNavigationID()==qid);if mode:find("idless%-ambiguous") then local z=C_QuestLog.GetQuestObjectives(qid);assert(z[1].objectiveID==nil and z[2].objectiveID==nil and z[1].type==z[2].type and z[1].text==z[2].text,"ambiguous ordinary rows not installed")end',1)
s=s.replace('local changed=mode=="objective-complete-same"','local changed=mode:find("next115")~=nil or mode=="objective-complete-same"',1)
s=s.replace('local stable=not changed and mode~="taxi-credit"','local stable=not changed and mode~="taxi-credit"\n local negative=mode:find("negative")~=nil',1)
s=s.replace('if not transition then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end','if not transition and not (mode=="next115-selected" and i>=90) then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end',1)
s=s.replace('local startJob=AT.GetRouteDiagnosticWalkingState();local startReplan=reqReplan','if mode=="next115-selected" then AT.db.autoFocus=false;dispatch("QUEST_LOG_UPDATE");pulse(20);stockSelected=qid;dispatch("SUPER_TRACKING_CHANGED");pulse(20);pair()end\n local startJob=AT.GetRouteDiagnosticWalkingState();local startReplan=reqReplan',1)
s=s.replace('local oldM,oldW,anchors,transition=false,false,false,false','local oldM,oldW,anchors,transition=false,false,false,false\n local firstRetire=0;local positivePending=0;local currentMode=mode:find("next115")~=nil',1)
s=s.replace('if e=="hide" and (oldM[r] or oldW[r]) then\n    if seen(Minimap)==0 or (WorldMapFrame:IsVisible() and seen(activeCanvas)==0)then early=early+1 end\n   end','''if e=="hide" and (oldM[r] or oldW[r]) and firstRetire==0 then
    firstRetire=1;local m,w=0,0
    for _,z in ipairs(lines)do if z.line and not z.nqtHerbThickness and z.parent and z:IsVisible() and z:GetEffectiveAlpha()>0 then
      if z.parent.parent==Minimap and not oldM[z] then m=m+1 elseif z.parent.parent==activeCanvas and not oldW[z] then w=w+1 end
    end end
    if m==0 or not closed and w==0 then early=early+1 end
   end''',1)
a='''transition=true;captureOld();local p=initial.waypoints[10]
   if mode=="objective-complete-same" or mode=="objective-complete-next" then
    phase=2;progress=100
    if mode=="objective-complete-next" then goal.x,goal.y=p.x,p.y end
    nativeTarget=true;events(i,1)'''
b='''transition=true;captureOld();local p=initial.waypoints[10]
   if mode=="objective-complete-same" or mode=="objective-complete-next" or currentMode then
    phase=2;progress=100
    if mode~="objective-complete-same" then goal.x,goal.y=p.x,p.y end
    if mode=="next115-reordered" then reverseObjectives=true end
    if mode=="next115-closed" then closed=true;WorldMapFrame:Hide()end
    if mode=="next115-refusal" then refuseWorld=true end
    if mode=="next115-negative-reset" then secondProgress=0 end
    if mode=="next115-negative-off" then local _,_,u,v=boundary();x,y=u,v end
    if mode=="next115-negative-taxi" then taxi=true;taxiWork,taxiDraw=reqWalk,drawWrites;dispatch("PLAYER_CONTROL_LOST")end
    if mode=="next115-negative-duplicate" then secondObjectiveID=objectiveID end
    if mode=="next115-negative-opaque" then secondObjectiveID=unknownGeometry end
    if mode=="next115-negative-complete" then ready=true end
    if mode=="next115-negative-marker" then markerMode="opaque";nativeGlobal=false end
    nativeTarget=mode~="next115-negative-marker"
    if mode=="next115-staggered" then dispatch("QUEST_POI_UPDATE")else events(i,1) end'''
assert a in s;s=s.replace(a,b,1)
s=s.replace('elseif mode=="taxi-credit" and i==95 then','''elseif mode=="next115-staggered" and i==101 then dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-staggered" and i==102 then dispatch("QUEST_WATCH_UPDATE",qid)
  elseif mode=="next115-refusal" and i==112 then refuseWorld=false
  elseif mode=="next115-negative-taxi" and i==130 then assert(reqWalk==taxiWork and drawWrites==taxiDraw);taxi=false;dispatch("PLAYER_CONTROL_GAINED");dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-closed" and i==112 then closed=false;WorldMapFrame:Show()
  elseif mode=="taxi-credit" and i==95 then''',1)
s=s.replace('if stable then\n   if AT.GetRouteDiagnosticWalkingState()','''if currentMode and transition and not negative then
   local status,owner,details=AT.GetQuestRouteStatus()
   if status=="loading" or status=="planning" then
    positivePending=positivePending+1
    if not details:find("distance: unavailable",1,true) then semantic=semantic+1 end
    for r,a in pairs(anchors)do if r:IsVisible() then local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();if u~=a[1] or v~=a[2] or x~=a[3] or y~=a[4] then semantic=semantic+1 end end end
   end
  end
  if stable then
   if AT.GetRouteDiagnosticWalkingState()''',1)
s=s.replace('nativeTarget=(mode~="abandon-next" and mode~="turnin-next");','nativeTarget=(mode~="abandon-next" and mode~="turnin-next" and mode~="next115-negative-marker");',1)
s=s.replace('print("CREDIT114",variant,mode,miniBlank,worldBlank,early,semantic,startJob,AT.GetRouteDiagnosticWalkingState(),status,owner,AT.GetQuestNavigationID())','print("CREDIT114",variant,mode,miniBlank,worldBlank,early,semantic,startJob,AT.GetRouteDiagnosticWalkingState(),status,owner,AT.GetQuestNavigationID(),positivePending,firstRetire)',1)
s=s.replace('pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")','''if not negative then pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")end
 if currentMode then
  if negative then assert(mode=="next115-negative-taxi" or miniBlank>0 or worldBlank>0,"invalid positive completion falsely retained old proof")
  else assert(miniBlank==0 and worldBlank==0 and early==0 and semantic==0 and firstRetire==1,"same held quest next-objective physical continuity or stale authority failure")end
 end''',1)
# Independent nested fixture branch avoids the Lua main-local limit.
s=s.replace("branch=r'''elseif attack:find(\"^credit114%-\") then\n", "branch=r'''elseif attack:find(\"^credit114%-\") then\n (function()\n",1)
s=s.replace('end\nelseif attack:find("^pin101%-") then\'\'\'','end\n end)()\nelseif attack:find("^pin101%-") then\'\'\'',1)
raw_code='# Independent fixture mutation of actual Lua row construction; assert all patterns installed.\ndef exact_row(old,new):\n global s\n assert s.count(old)==1,("native fixture pattern count",old,s.count(old))\n s=s.replace(old,new,1)\nexact_row(\'objectiveID=objectiveID,finished=phase==2\',\'objectiveID=not attack:find("alias") and objectiveID or nil,objectiveId=attack:find("alias") and objectiveID or nil,finished=phase==2\')\nexact_row(\'objectiveID=secondObjectiveID,finished=false\',\'objectiveID=not attack:find("alias") and secondObjectiveID or nil,objectiveId=attack:find("alias") and secondObjectiveID or nil,finished=attack:find("negative%-fresh117%-both%-done") and phase==2 or false\')\nexact_row(\'numFulfilled=secondProgress,numRequired=100\',\'numFulfilled=attack:find("negative%-fresh117%-both%-done") and phase==2 and 100 or secondProgress,numRequired=attack:find("negative%-fresh117%-required") and phase==2 and 120 or 100\')\nexact_row(\'type=objectiveKind,objectiveID=\',\'type=attack:find("negative%-fresh117%-type") and phase==2 and "event" or objectiveKind,objectiveID=\')\nexact_row(\'("Collected items: "..progress.."/100")\',\'(attack:find("fresh117%-idless%-localized") and ("Objets récoltés : "..progress.."/100") or ("Collected items: "..progress.."/100"))\')\nexact_row(\'attack:find("idless%-ambiguous") and ("Collected items: "..secondProgress.."/100")\',\'(attack:find("idless%-ambiguous") or attack:find("idless%-duplicateprogress")) and ("Collected items: "..secondProgress.."/100")\')\nexact_row(\'attack:find("idless%-ambiguous") and "item"\',\'(attack:find("idless%-ambiguous") or attack:find("idless%-duplicateprogress")) and "item"\')\n'
marker='branch=r\'\'\'elseif attack:find("^credit114%-") then'
assert s.count(marker)==1;s=s.replace(marker,raw_code+"\n"+marker,1)
assert s.count('if mode=="next115-refusal" then refuseWorld=true end')==1; s=s.replace('if mode=="next115-refusal" then refuseWorld=true end','if mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset" then refuseWorld=true end\n    if mode=="next115-negative-fresh117-new-ID" then secondObjectiveID=70003 end',1)
assert s.count('elseif mode=="next115-refusal" and i==112 then refuseWorld=false')==1; s=s.replace('elseif mode=="next115-refusal" and i==112 then refuseWorld=false','elseif mode=="next115-negative-fresh117-late-reset" and i==105 then secondProgress=0;dispatch("QUEST_LOG_UPDATE")\n  elseif (mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset") and i==112 then refuseWorld=false',1)
assert s.count('nativeTarget=mode~="next115-negative-marker"')==1; s=s.replace('nativeTarget=mode~="next115-negative-marker"','nativeTarget=mode~="next115-negative-marker"\n    if mode:find("fresh117") then\n     local z=C_QuestLog.GetQuestObjectives(qid)\n     if mode:find("localized") then assert(z[1].objectiveID==nil and z[1].text:find("Objets",1,true))\n     elseif mode:find("alias") then assert(z[1].objectiveID==nil and z[1].objectiveId==70001)\n     elseif mode:find("duplicateprogress") then assert(z[1].objectiveID==nil and z[2].objectiveID==nil and z[1].type==z[2].type and z[1].text:find("Collected items",1,true) and z[2].text:find("Collected items",1,true))\n     elseif mode:find("required") then assert(z[2].numRequired==120)\n     elseif mode:find("type") then assert(z[1].type=="event")\n     elseif mode:find("new%-ID") then assert(z[2].objectiveID==70003)\n     elseif mode:find("both%-done") then assert(z[2].finished and z[2].numFulfilled==100) end\n    end',1)
assert s.count('if not transition and not (mode=="next115-selected" and i>=90) then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end')==1
s=s.replace('if not transition and not (mode=="next115-selected" and i>=90) then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 end','if not transition and not (mode=="next115-selected" and i>=90) then at(1+math.floor(j/20),(j%20)/20);nativeFacing=(i%24)*.1 elseif mode=="next115-fresh117-motion-refusal" and i<112 then at(1,(i-100)/100);nativeFacing=.1+i*.03 end',1)
s=s.replace('if mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset" then refuseWorld=true end','if mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset" or mode=="next115-fresh117-motion-refusal" then refuseWorld=true end',1)
s=s.replace('elseif (mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset") and i==112 then refuseWorld=false','elseif (mode=="next115-refusal" or mode=="next115-negative-fresh117-late-reset" or mode=="next115-fresh117-motion-refusal") and i==112 then refuseWorld=false',1)

s=s.replace('oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);anchors={}','oldM,oldW=oldSet(Minimap),oldSet(activeCanvas);anchors={};fresh117World={}\n  for r in pairs(oldW)do local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();fresh117World[r]={u,v,x,y}end',1)
s=s.replace('positivePending=positivePending+1','positivePending=positivePending+1\n    if mode:find("fresh117") then for r,a in pairs(fresh117World)do if r:IsVisible() then local _,_,u,v=r:GetStartPoint();local _,_,x,y=r:GetEndPoint();if u~=a[1] or v~=a[2] or x~=a[3] or y~=a[4] then semantic=semantic+1 end end end end',1)

if len(sys.argv)==1:sys.argv+=['next115-staggered','next115-reordered','next115-selected','next115-closed','next115-refusal','next115-idless','next115-negative-reset','next115-negative-duplicate','next115-negative-opaque','next115-negative-complete','next115-negative-marker','next115-negative-idless-ambiguous','next115-negative-idless-numeric','next115-negative-idless-empty','next115-negative-off','next115-negative-taxi']
exec(s)
