from pathlib import Path
import os,sys
s=Path('nqt-routing-independent-10h/tests/spf121-clipped-restore.py').read_text()
a='elseif mode:find("negative") and mode:find("pan") and i==109 then'
b='''elseif mode=="next115-negative-spf120-pan-clipped-hidden122" and i==108 then closed=true;WorldMapFrame:Hide()
  elseif mode=="next115-negative-spf120-pan-clipped-taxi122" and i==108 then taxi=true;taxiWork,taxiDraw=reqWalk,drawWrites;dispatch("PLAYER_CONTROL_LOST")
  elseif mode=="next115-negative-spf120-pan-clipped-disabled122" and i==108 then AT.db.showQuestRoute=false;AT.RefreshQuestRoute()
  elseif mode=="next115-negative-spf120-pan-clipped-owner122" and i==108 then
   local p=initial.waypoints[9];other.x,other.y=p.x,p.y;held=false;nativeTarget=false;AT.db.autoFocus=false;stockSelected=alt;dispatch("QUEST_REMOVED",qid,false);dispatch("SUPER_TRACKING_CHANGED");dispatch("QUEST_LOG_UPDATE")
  elseif mode:find("negative") and mode:find("pan") and i==109 then'''
assert a in s;s=s.replace(a,b.replace('\n','\\n'),1)
a='if mode:find("release") then fresh120Stage=false end end;failMode=nil;WorldMapFrame:OnMapChanged()'
b='''if mode:find("release") then fresh120Stage=false end end;failMode=nil;
    if mode=="next115-negative-spf120-pan-clipped-layer-refuse122" then local old=next(oldW);refuseParkedLayer=old.parent end
    if mode=="next115-negative-spf120-pan-clipped-body-refuse122" then failMode="world-reveal" end
    if mode=="next115-negative-spf120-pan-clipped-resize122" then activeCanvas.w=1200;activeCanvas.h=800;activeCanvas.parent.w=1200;activeCanvas.parent.h=800 end
    WorldMapFrame:OnMapChanged()
  elseif mode=="next115-negative-spf120-pan-clipped-repeat122" and (i==120 or i==130) then activeCanvas.parent.l=700;activeCanvas.parent.w=280;WorldMapFrame:OnMapChanged()
  elseif mode=="next115-negative-spf120-pan-clipped-repeat122" and (i==124 or i==134) then activeCanvas.parent.l=0;activeCanvas.parent.w=1002;WorldMapFrame:OnMapChanged()
  elseif mode=="next115-negative-spf120-pan-clipped-layer-refuse122" and i==114 then refuseParkedLayer=nil;WorldMapFrame:OnMapChanged()
  elseif mode=="next115-negative-spf120-pan-clipped-body-refuse122" and i==114 then failMode=nil;WorldMapFrame:OnMapChanged()
  elseif mode=="next115-negative-spf120-pan-clipped-hidden122" and i==114 then closed=false;WorldMapFrame:Show()
  elseif mode=="next115-negative-spf120-pan-clipped-taxi122" and i==114 then assert(reqWalk==taxiWork and drawWrites==taxiDraw,"world recovery attempted route while actual taxi");taxi=false;dispatch("PLAYER_CONTROL_GAINED");dispatch("QUEST_LOG_UPDATE")
  elseif mode=="next115-negative-spf120-pan-clipped-disabled122" and i==114 then AT.db.showQuestRoute=true;AT.RefreshQuestRoute()'''
assert a in s;s=s.replace(a,b.replace('\n','\\n'),1)
# Validate actual native hiding while the tested empty layer cannot reveal,
# or route must be genuinely suspended, then exact restored physical route.
a='if m==0 then miniBlank=miniBlank+1 end'
# This appears once in source replacement target + replacement; inject
# into generated Lua output immediately after normal draft visibility guards.
key='if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end ; if mode:find("spf120") and i>=103 and i<=113 then'
assert key in s
extra='''if (mode:find("refuse122",1,true) or mode:find("hidden122",1,true)) and i>=109 and i<114 then assert(m>0 and w==0,"refused/hidden empty layer incorrectly revealed or mini blank")end; if (mode:find("taxi122",1,true) or mode:find("disabled122",1,true)) and i>=108 and i<114 then assert(m==0 and w==0,"disabled/actual taxi recovered old route")end;'''
s=s.replace(key,key.replace(' ; if mode:find',' ; '+extra+' if mode:find'),1)
# Exact selected latest target on final owner-change variant.
s=s.replace('"restored positive viewport failed to regain actual world path")','"restored positive viewport failed to regain actual world path");if mode:find("owner122",1,true) then assert(owner==alt and AT.GetQuestNavigationID()==alt)end',1)
os.environ.setdefault('NQT_CANDIDATE','nqt-routing-10h/sweep122')
if len(sys.argv)==1:sys.argv+=['next115-negative-spf120-pan-clipped-repeat122','next115-negative-spf120-pan-clipped-layer-refuse122','next115-negative-spf120-pan-clipped-body-refuse122','next115-negative-spf120-pan-clipped-resize122','next115-negative-spf120-pan-clipped-hidden122','next115-negative-spf120-pan-clipped-taxi122','next115-negative-spf120-pan-clipped-disabled122','next115-negative-spf120-pan-clipped-owner122']
exec(s)
