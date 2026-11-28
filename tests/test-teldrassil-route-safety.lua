-- Exact outdoor and cave endpoints from the upstream issue reproducers.
-- https://github.com/cjber/shortest-path-forever/issues/1237
-- https://github.com/cjber/shortest-path-forever/issues/1108
-- The source contains layered terrain; the standalone dry solver must not
-- guess a floor or draw an obstacle-crossing route from unsupported starts.
local fixtures={
 {"den out",10127.8,1202.0,1323.3,10054.8,1033.1},
 {"den in",10054.8,1033.1,1330.4,10127.8,1202.0},
 {"mountain",10080.400390625,1413.800048828125,1298,10371.9375,1034.5333251953125}
}
local AT={NQTDB={}}
local sx,sy,sz
local function vec(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=vec
local function mp(x,y)return {map=1438,x=(x-sx)/42000+.5,y=(y-sy)/42000+.5}end
C_Map={
 GetWorldPosFromMapPos=function(m,p)local u,v=p:GetXY();return 1,vec(sx+(u-.5)*42000,sy+(v-.5)*42000)end,
 GetMapPosFromWorldPos=function(w,p,id)local x,y=p:GetXY();local q=mp(x,y);return id,vec(q.x,q.y)end,
}
function GetBuildInfo() return "1.60.1","71139" end
function GetTime() return 10 end
function UnitPosition() return sx,sy,sz,1 end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local n=0 while #q>0 do n=n+1;assert(n<350);table.remove(q,1)() end return n
end
for _,s in ipairs({"NQTDBRouteWorld1","NQTDBDryComponents","NQTDBWalking"}) do
 local root="NQT"
 assert(loadfile(root.."/"..s..".lua"))("NQT",AT)
end
for _,r in ipairs(fixtures) do
 sx,sy,sz=r[2],r[3],r[4]
 local from=mp(sx,sy)
 assert(not AT.GetBundledWalkingAPI(from),
    r[1].." must not promote an unsupported origin to a verified dry land route")
end
print("PASS reported Teldrassil points do not start unverified cave or mountain routes")
