from pathlib import Path
from lupa.lua51 import LuaRuntime
import re
old=Path('nqt-routing-10h/sweep106/NQT')
new=Path('nqt-routing-10h/sweep112/NQT')
def extracted(root):
 r=(root/'Route.lua').read_text()
 w=(root/'WorldRoute.lua').read_text()
 a=r[r.index('local function ordinary(value)'):r.index('local function call(fn,...')]+ '\nlocal routeFinite=finite\n'
 b=w[w.index('local function clean(v)'):w.index('-- A pcall cannot prevent')]
 c=w[w.index('function stockChartInk.receipt(fn,object,value)'):w.index('local function permitsMeasurement')]
 d=re.search(r'    local function member\(obj,key\)\n.*?\n    end',w,re.S).group()
 return 'local stockChartInk={}\n'+a+b+c+'\nlocal function frameMember(o,k)return o[k] end\n'+d+'\n'
harness=r'''
local secret={}
local object={}
local vals={false,true,0,1,-1,math.huge,-math.huge,0/0,"", "12",{},secret,function()end}
local out={}
local function repr(v)
 if v==secret then return "opaque" end
 if type(v)=="number" and v~=v then return "nan" end
 return type(v)..":"..tostring(v)
end
local function enc(v)
 if v==secret then return "opaque" end
 if type(v)=="table" then return "table" elseif type(v)=="function" then return "function" end
 return repr(v)
end
local function one(label,mode,fn,...)
 local trace={}
 if mode==0 then issecretvalue=nil
 else issecretvalue=function(v)
   trace[#trace+1]=enc(v)
   if mode==2 then issecretvalue=nil elseif mode==3 then issecretvalue=function(v)trace[#trace+1]="new:"..enc(v);return v==secret end end
   return v==secret
 end end
 local a,b,c,d,e=pcall(fn,...)
 out[#out+1]=label..":"..mode.."|"..enc(a)..","..enc(b)..","..enc(c)..","..enc(d)..","..enc(e).."|"..table.concat(trace,",")
end
for mode=0,3 do
 for i=1,#vals+1 do
   local v=vals[i]
   one("route",mode,routeFinite,v);one("world",mode,finite,v)
   one("call1",mode,call,function()return v,secret,1,nil end)
   one("call2",mode,call,function()return nil,v,secret,true end)
   one("call3",mode,call,function()return 3,nil,v,secret end)
   one("call4",mode,call,function()return secret,false,nil,v end)
   one("receipt",mode,stockChartInk.receipt,function()return v end,object,v)
   one("member",mode,member,{x=v},"x")
 end
 one("call-refused",mode,call,function()error("refused")end)
 one("call-nonfunction",mode,call,secret)
 one("receipt-refused",mode,stockChartInk.receipt,function()error("refused")end,object,0)
 one("member-refused",mode,member,setmetatable({},{__index=function()error("refused")end}),"x")
end
return table.concat(out,"\n"),#out
'''
def run(root):
 l=LuaRuntime(unpack_returned_tuples=True)
 return l.execute(extracted(root)+harness)
a,na=run(old);b,nb=run(new)
assert na==nb and a==b, 'direct exact predicate/value/secret global trace mismatch'
print('PASS exact extracted finite/call/receipt/member',na,'cases; same results and issecretvalue calls including provider nil/replacement within prior call')
