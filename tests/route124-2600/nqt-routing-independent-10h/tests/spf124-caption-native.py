from pathlib import Path
import sys
s=Path('nqt-routing-independent-10h/tests/spf123-caption-final.py').read_text().replace('if mode:find("opaque") then capFault123="opaque"','if mode:find("opaque") and not mode:find("parent124") then capFault123="opaque"',1)
a='capParent123=old.parent;capSet123=cap123.SetText;capGet123=cap123.GetText;capForbidden123=cap123.IsForbidden;'
b=a+'capReadParent124=cap123.GetParent;capProtected124=cap123.IsProtected;'
assert a in s;s=s.replace(a,b,1)
a='if mode:find("blank") or mode:find("foreign") or mode:find("protected") then capFault123="blank" end;'
b='if mode:find("blank") or mode:find("foreign") or mode:find("protected") or mode:find("parent124") then capFault123="blank" end;'
assert a in s;s=s.replace(a,b,1)
a='if mode:find("protected") then assert((capHits123 or 0)>0 and capGet123(cap123)~="","nonempty failed caption required");capFault123=nil;capForeign123=true;capWrites123=0;capOtherWrites123=0;cap123.IsForbidden=function()return true end end;'
b=a+''' if mode:find("parent124") then
 assert((capHits123 or 0)>0 and capGet123(cap123)~="","actual nonempty failed caption required");capFault123=nil;capForeign123=true;capWrites123=0;capOtherWrites123=0;
 if mode:find("nil") then cap123.GetParent=function()return nil end elseif mode:find("opaque") then cap123.GetParent=function()return unknownGeometry end elseif mode:find("protected") then cap123.IsForbidden=capForbidden123;cap123.IsProtected=function()return true end elseif mode:find("optional") then capForeign123=false;cap123.IsProtected=nil elseif mode:find("foreign") then cap123:SetParent(obj(UIParent));refuseParkedLayer=nil end end;'''
# This is nested branch code, inject escaped line delimiters once.
assert a in s;s=s.replace(a,b.replace('\n','\\n'),1)
a='cap123.IsForbidden=capForbidden123;'
b=a+'cap123.IsProtected=capProtected124;cap123.GetParent=capReadParent124;'
# The explicit final restoring expression is after capOpaque123 false.
assert 'cap123.GetText=capGet123;'+a in s
s=s.replace('cap123.GetText=capGet123;'+a,'cap123.GetText=capGet123;'+b,1)
exec(s)
