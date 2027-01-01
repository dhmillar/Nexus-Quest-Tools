from pathlib import Path
import os,sys
s=Path('nqt-routing-10h/tests/real-credits114.py').read_text()
s=s.replace("candidate='nqt-routing-10h/sweep112'","candidate=os.getenv('NQT_CANDIDATE','nqt-routing-10h/sweep124')").replace('import sys','import sys,os',1)
s=s.replace('local closed=false;local miniBlank','local clip=false;local oldPort=activeCanvas.parent;local pl,pb,pw,ph=oldPort:GetRect();local closed=false;local miniBlank',1)
s=s.replace('if seen(Minimap)==0 or (WorldMapFrame:IsVisible() and seen(activeCanvas)==0)then early=early+1 end','if seen(Minimap)==0 or (not clip and WorldMapFrame:IsVisible() and seen(activeCanvas)==0)then early=early+1 end',1)
s=s.replace('if changed and i==100 then','''if i==95 then clip=true;oldPort.l=700;oldPort.b=0;oldPort.w=280;oldPort.h=ph;WorldMapFrame:OnMapChanged()
  elseif i==112 then clip=false;oldPort.l=pl;oldPort.b=pb;oldPort.w=pw;oldPort.h=ph;WorldMapFrame:OnMapChanged()end
  if changed and i==100 then''',1)
s=s.replace('if not closed and w==0 then worldBlank=worldBlank+1 end','if not clip and not closed and w==0 then worldBlank=worldBlank+1 end',1)
s=s.replace('local m,w=seen(Minimap),seen(activeCanvas)','local m,w=seen(Minimap),seen(activeCanvas);if i>=94 and i<=117 then print("CLIP126",variant,mode,i,m,w,AT.GetQuestRouteStatus(),AT.GetRouteDiagnosticWalkingState())end',1)
s=s.replace('pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")','''pair();assert(owner==expected and AT.GetQuestNavigationID()==expected and status=="routed","new/current native owner did not settle")
 local exact=false;for _,r in ipairs(lines)do if r.line and not r.nqtHerbThickness and r.parent and r.parent.parent==activeCanvas and r:IsVisible() and r:GetEffectiveAlpha()>0 and r.start and r.finish then local _,_,a,b=r:GetStartPoint();local _,_,c,d=r:GetEndPoint();if (a/activeCanvas.w-goal.x)^2+(-b/activeCanvas.h-goal.y)^2<1e-10 or (c/activeCanvas.w-goal.x)^2+(-d/activeCanvas.h-goal.y)^2<1e-10 then exact=true end end end
 assert(exact,"actual restored native world route does not reach current signed target")''',1)
s=s.replace('local changed=mode=="objective-complete-same"','local changed=mode=="objective-complete-same"',1)
if len(sys.argv)==1:sys.argv+=['objective-complete-next','objective-complete-same']
s=s.replace("branch=r'''elseif attack:find(\"^credit114%-\") then\n","branch=r'''elseif attack:find(\"^credit114%-\") then\n (function()\n",1)
s=s.replace("end\nelseif attack:find(\"^pin101%-\") then'''","end\n end)()\nelseif attack:find(\"^pin101%-\") then'''",1)
exec(s)
