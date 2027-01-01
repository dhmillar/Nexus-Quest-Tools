from pathlib import Path
import os,sys
p=Path('nqt-routing-independent-10h/tests/spf121-clipped-restore.py')
s=p.read_text().replace('if mode:find("opaque") then failMode="opaque-world-rect" end;','if mode:find("opaque") and not mode:find("caption123") then failMode="opaque-world-rect" end;',1)
a='elseif mode:find("negative") and mode:find("pan") and i==109 then'
b='''elseif mode:find("caption123") and i==108 then
 local old=next(oldW);refuseParkedLayer=old.parent;assert(not old.parent:IsShown() and seen(activeCanvas)==0);
 for _,z in ipairs(old.parent.children)do if z.font then cap123=z;break end end;assert(cap123 and cap123:GetParent()==old.parent);
 capParent123=old.parent;capSet123=cap123.SetText;capGet123=cap123.GetText;capForbidden123=cap123.IsForbidden;
 cap123.SetText=function(self,v) if capForeign123 then if v=="" then capWrites123=(capWrites123 or 0)+1 else capOtherWrites123=(capOtherWrites123 or 0)+1 end end;if capFault123=="blank" and v=="" and capGet123(self)~="" then capHits123=(capHits123 or 0)+1;return end;if capFault123=="opaque" and v=="" and capGet123(self)~="" then capOpaque123=true end;return capSet123(self,v)end;
 if mode:find("blank") or mode:find("foreign") or mode:find("protected") then capFault123="blank" end;
 if mode:find("opaque") then capFault123="opaque";cap123.GetText=function(self)if capOpaque123 then return unknownGeometry end;return capGet123(self)end end;
 elseif mode:find("negative") and mode:find("pan") and i==109 then'''
assert a in s;s=s.replace(a,b.replace('\n','\\n'),1)
a='elseif mode:find("spf120") and i==112 then fresh120Stage=false'
b='''elseif mode:find("caption123") and i==112 then
 fresh120Stage=false;
 if mode:find("foreign") then assert((capHits123 or 0)>0 and capGet123(cap123)~="","nonempty failed caption required");capFault123=nil;capForeign123=true;capWrites123=0;capOtherWrites123=0;cap123:SetParent(obj(UIParent)) end;
 if mode:find("protected") then assert((capHits123 or 0)>0 and capGet123(cap123)~="","nonempty failed caption required");capFault123=nil;capForeign123=true;capWrites123=0;capOtherWrites123=0;cap123.IsForbidden=function()return true end end;
 elseif mode:find("caption123") and i==114 then
 refuseParkedLayer=nil;
 if mode:find("blank") then assert((capHits123 or 0)>0,"caption blank refusal not exercised")end;
 if capForeign123 then print("CAPTION123WRITES",variant,mode,capWrites123,capOtherWrites123);assert(capWrites123==0 and capOtherWrites123==0,"foreign/forbidden native caption received an addon text write");capForeign123=false;cap123:SetParent(capParent123)end;
 capFault123=nil;capOpaque123=false;cap123.SetText=capSet123;cap123.GetText=capGet123;cap123.IsForbidden=capForbidden123;
 WorldMapFrame:OnMapChanged()
 elseif mode:find("spf120") and i==112 then fresh120Stage=false'''
assert a in s;s=s.replace(a,b.replace('\n','\\n'),1)
a='if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end ; if mode:find("spf120") and i>=103 and i<=113 then'
b='''if fresh120Stage then for r in pairs(fresh120Drafts)do assert(not r:IsVisible() or r:GetEffectiveAlpha()<=0,"incomplete native draft became effectively visible before acceptance")end end ; if mode:find("caption123") and i>=109 and i<114 then assert(m>0 and w==0,"failed empty world native caption/layer proof incorrectly revealed")end; if mode:find("spf120") and i>=103 and i<=113 then'''
assert a in s;s=s.replace(a,b,1)
exec(s)
