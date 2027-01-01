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
  if mode:find("clipped") then print("CLIPFINAL",variant,seen(Minimap),seen(activeCanvas),status,owner,activeCanvas:GetRect(),activeCanvas.parent:GetRect());assert(seen(Minimap)>0 and seen(activeCanvas)>0 and status=="routed","restored positive viewport failed to regain actual world path") elseif negative then assert(mode=="next115-negative-taxi" or miniBlank>0 or worldBlank>0,"invalid positive completion falsely retained old proof")
  else assert(miniBlank==0 and worldBlank==0 and early==0 and semantic==0 and firstRetire==1,"same held quest next-objective physical continuity or stale authority failure")end
 end''',1)
# Independent nested fixture branch avoids the Lua main-local limit.
s=s.replace("branch=r'''elseif attack:find(\"^credit114%-\") then\n", "branch=r'''elseif attack:find(\"^credit114%-\") then\n (function()\n",1)
s=s.replace('end\nelseif attack:find("^pin101%-") then\'\'\'','end\n end)()\nelseif attack:find("^pin101%-") then\'\'\'',1)
raw_code='# Independent observable native endpoint transaction, no donor code.\na=\'if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then\'\nb=\'if fresh120Stage and self.line and not self.nqtHerbThickness and self.parent and self.parent.parent==activeCanvas and not fresh120OldW[self] and (not self:IsVisible() or self:GetEffectiveAlpha()<=0) then fresh120Writes=fresh120Writes+1;fresh120Drafts[self]=true;if fresh120Writes>1 then error("native second draft endpoint temporarily refused")end end; if refuseWorld and self.line and self.parent and self.parent.parent==activeCanvas and not self.shown then\'\nassert s.count(a)==1;s=s.replace(a,b,1)\n'
marker='branch=r\'\'\'elseif attack:find("^credit114%-") then'
assert s.count(marker)==1;s=s.replace(marker,raw_code+"\n"+marker,1)
assert s.count('if mode=="next115-refusal" then refuseWorld=true end')==1;s=s.replace('if mode=="next115-refusal" then refuseWorld=true end','if mode=="next115-refusal" then refuseWorld=true end\n    if mode:find("spf120") then fresh120Stage=true;fresh120Writes=0;fresh120Drafts={};fresh120OldW=oldW end',1)
assert s.count('elseif mode=="next115-refusal" and i==112 then refuseWorld=false')==1;s=s.replace('elseif mode=="next115-refusal" and i==112 then refuseWorld=false','elseif mode:find("spf120") and i==104 then\n   assert(fresh120Writes>=2,"actual hidden second draft setter refusal not exercised")\n   if mode:find("zoom") then activeCanvas.w=1260;activeCanvas.h=840;activeCanvas.parent.w=1260;activeCanvas.parent.h=840;if variant=="openmap-own" then viewZ=1.05 end;WorldMapFrame:OnMapChanged()\n   elseif mode:find("pan") then if variant=="openmap-own" then viewU=.505;viewV=.504 else activeCanvas.l=4;activeCanvas.b=3 end;\n   if mode:find("reverse") then if variant=="openmap-own" then viewU=.492;viewV=.496 else activeCanvas.l=-6;activeCanvas.b=-5 end end;\n   if mode:find("inset") then activeCanvas.parent.l=20;activeCanvas.parent.b=10;activeCanvas.parent.w=950;activeCanvas.parent.h=640 end;\n   if mode:find("clipped") then clipOldL,clipOldB,clipOldW,clipOldH=activeCanvas.parent:GetRect();print("CLIPOLD",variant,clipOldL,clipOldB,clipOldW,clipOldH);activeCanvas.parent.l=700;activeCanvas.parent.w=280 end;\n   if mode:find("opaque") then failMode="opaque-world-rect" end;\n   WorldMapFrame:OnMapChanged()\n   elseif mode:find("camera") then nativeFacing=.6;nativeRadius=180;at(1,.12)\n   elseif mode:find("cold") then closed=true;WorldMapFrame:Hide()\n   elseif mode:find("wrong%-chart") then mapID=1412;WorldMapFrame:OnMapChanged()end\n  elseif mode:find("repeated") and i==106 then if variant=="openmap-own" then viewU=.490;viewV=.508 else activeCanvas.l=-8;activeCanvas.b=5 end;WorldMapFrame:OnMapChanged()\n  elseif mode:find("motion") and i==106 then at(1,.06);nativeFacing=.23\n  elseif mode:find("negative") and mode:find("pan") and i==109 then\n    if mode:find("clipped") then activeCanvas.parent.l=clipOldL;activeCanvas.parent.b=clipOldB;activeCanvas.parent.w=clipOldW;activeCanvas.parent.h=clipOldH;print("CLIPRESTORE",variant,activeCanvas.parent:GetRect());if mode:find("unpan") then activeCanvas.l=0;activeCanvas.b=0;viewU=.5;viewV=.5 end;if mode:find("release") then fresh120Stage=false end end;failMode=nil;WorldMapFrame:OnMapChanged()\n  elseif (mode=="next115-spf120-successor-zoom" or mode=="next115-spf120-successor-pan") and i==106 then\n   local p=initial.waypoints[9];other.x,other.y=p.x,p.y;AT.db.autoFocus=false;stockSelected=alt;dispatch("SUPER_TRACKING_CHANGED")\n  elseif mode=="next115-spf120-cold" and i==108 then closed=false;WorldMapFrame:Show()\n  elseif mode=="next115-negative-spf120-wrong-chart" and i==110 then assert(seen(activeCanvas)==0,"actual incompatible native chart showed route");mapID=1411;WorldMapFrame:OnMapChanged()\n  elseif mode:find("spf120") and i==112 then fresh120Stage=false\n  elseif mode=="next115-refusal" and i==112 then refuseWorld=false',1)
assert s.count('if m==0 then miniBlank=miniBlank+1 end')==1;s=s.replace('if m==0 then miniBlank=miniBlank+1 end','if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end\n  if m==0 then miniBlank=miniBlank+1 end',1)
assert s.count('local expected=(mode=="abandon-next" or mode=="turnin-next") and alt or qid')==1;s=s.replace('local expected=(mode=="abandon-next" or mode=="turnin-next") and alt or qid','local expected=(mode=="abandon-next" or mode=="turnin-next" or mode=="next115-spf120-successor-zoom" or mode=="next115-spf120-successor-pan") and alt or qid',1)
s=s.replace('if negative then assert(mode=="next115-negative-taxi"','if mode=="next115-spf120-cold" then assert(miniBlank==0 and seen(Minimap)>0 and seen(activeCanvas)>0 and status=="routed") elseif negative then assert(mode=="next115-negative-taxi"',1)
assert s.count('if m==0 or not closed and w==0 then early=early+1 end')==1;s=s.replace('if m==0 or not closed and w==0 then early=early+1 end','if m==0 or not closed and w==0 then early=early+1; if mode:find("spf120") then print("FIRST120",mode,variant,oldM[r]==true,oldW[r]==true,m,w,seen(Minimap),seen(activeCanvas),activeCanvas.w,activeCanvas.h,oldGoal.x,oldGoal.y,goal.x,goal.y);for _,z in ipairs(lines)do if z.line and not z.nqtHerbThickness and z.parent and z.parent.parent==activeCanvas and z:IsVisible() and z:GetEffectiveAlpha()>0 then local _,_,x,y=z:GetStartPoint();local _,_,u,v=z:GetEndPoint();print("WORLD120",oldW[z]==true,x/activeCanvas.w,-y/activeCanvas.h,u/activeCanvas.w,-v/activeCanvas.h)end end end end',1)
assert s.count('if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end')==1;s=s.replace('if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end','if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end ; if mode:find("spf120") and i>=103 and i<=113 then\n local state=AT.GetRouteDiagnosticWalkingState();local status=AT.GetQuestRouteStatus();print("PULSE120",mode,variant,i,actualChart,mapID,x,y,AT.GetWalkingNavigationID(),state,status,seen(Minimap),seen(activeCanvas))\n for _,z in ipairs(lines)do if z.line and not z.nqtHerbThickness and z.parent and z.parent.parent==activeCanvas and z:IsVisible() and z:GetEffectiveAlpha()>0 then local _,_,a,b=z:GetStartPoint();local _,_,c,d=z:GetEndPoint();print("PULSEWORLD120",i,oldW[z]==true,a/activeCanvas.w,-b/activeCanvas.h,c/activeCanvas.w,-d/activeCanvas.h)end end\n end',1)
if len(sys.argv)==1:sys.argv+=['next115-staggered','next115-reordered','next115-selected','next115-closed','next115-refusal','next115-idless','next115-negative-reset','next115-negative-duplicate','next115-negative-opaque','next115-negative-complete','next115-negative-marker','next115-negative-idless-ambiguous','next115-negative-idless-numeric','next115-negative-idless-empty','next115-negative-off','next115-negative-taxi']
exec(s)
