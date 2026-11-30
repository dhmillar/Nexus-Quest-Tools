local AT={db={enabled=true}}
local map,faction,x,y=2521,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Zephras hub",parentMapID=2521} end
  return {mapType=3,name=id==2521 and "Zephras Isle" or "Test chart "..id}
 end,
 GetPlayerMapPosition=function(id)if id~=99001 then return vec(x,y) end end,
 GetMapWorldSize=function(id)if id==99001 then return 320,240 end;return 3850,2566 end,
 GetWorldPosFromMapPos=function(id,p)
  local a,b=p:GetXY()
  if id==99001 then return 1,vec(10000-(.41+a*.08311688)*3850,20000-(.41+b*.09353079)*2566) end; if id~=2521 then return id,vec(10000-a*3850,20000-b*2566) end;return 1,vec(10000-a*3850,20000-b*2566)
 end,
}
local root=os.getenv("NQT_SERVICE_ROOT") or "NQT"
local data=os.getenv("NQT_SERVICE_DATA")
for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(f=="ForeverTownPins" and data or root.."/"..f..".lua"))("NQT",AT)
end




unpack=unpack or table.unpack
local widgets={}
local function obj(parent)
 local o={parent=parent,shown=true,scripts={}}
 local mt={__index=function(s,k)
  if k=="CreateTexture" or k=="CreateFontString" then return function(self)return obj(self) end end
  local f={
    SetWidth=function(a,v)a.width=v end,SetHeight=function(a,v)a.height=v end,
    SetSize=function(a,w,h)a.width=w;a.height=h end,
    GetWidth=function(a)return a.width or 300 end, GetHeight=function(a)return a.height or 300 end,
    GetEffectiveScale=function()return 1 end,GetScale=function()return 1 end,GetRight=function()return 300 end,GetTop=function()return 300 end,
    GetLeft=function()return 0 end,GetBottom=function()return 0 end,GetVerticalScroll=function()return 0 end,
    Show=function(a)a.shown=true end,Hide=function(a)a.shown=false end,SetShown=function(a,v)a.shown=v end,
    GetScript=function(a,e)return a.scripts[e] end,SetScript=function(a,e,v)a.scripts[e]=v end,
    SetText=function(a,v)a.text=v end,GetText=function(a)return a.text end,
    SetEnabled=function(a,v)a.enabled=v end, IsShown=function(a)return a.shown end,
  }
  local value=f[k]
  if value then return value end
  if k:match("^(Set)") or k:match("^Register") or k=="EnableMouse" or k=="ClearAllPoints" or k=="StopMovingOrSizing" or k=="EnableMouseWheel" then return function()end end
 end}
 setmetatable(o,mt);widgets[#widgets+1]=o;return o
end
UIParent=obj();UIParent:SetSize(1920,1080)
function CreateFrame(_,_,parent)return obj(parent) end
local originalPosition=C_Map.GetPlayerMapPosition
local exposeChild=false
C_Map.GetPlayerMapPosition=function(id)
 if id==99001 and exposeChild then return vec((x-.41)/.08311688,(y-.41)/.09353079) end
 return originalPosition(id)
end
local function visible(w)
 return w and w.shown and (not w.parent or visible(w.parent))
end
local function click(test)
 for _,w in ipairs(widgets) do
  if visible(w) and test(w) then
   local action=w:GetScript("OnClick")
   if action then action(w);return true end
  end
 end
end


for _,d in ipairs({{257022,"Mining",.4477,.4456}}) do
 for _,side in ipairs({"Horde"}) do
  for _,c in ipairs({{2521,false},{99001,false},{99001,true}}) do
   map,faction,exposeChild=c[1],side,c[2]
   x,y=d[3],d[4];now=now+20
   AT.ToggleTownServices()
   assert(click(function(w)return w.role=="profession" and w.enabled end))
   assert(click(function(w)return w.result and w.result.id==d[1] and w.result.group==d[2] end),"Missing expected Shendar Mining trainer")
   local p=AT.GetTownServiceWaypoint();assert(p and p.map==2521 and p.x==x and p.y==y)
   AT.UntrackTownService(false)
   assert(click(function(w)return w.title and w.title:GetText()=="Search All" end))
   assert(click(function(w)return w.role=="profession" and w.enabled end))
   assert(click(function(w)return w.result and w.result.id==d[1] and w.result.group==d[2] end))
   p=AT.GetTownServiceWaypoint();assert(p and p.map==2521 and p.x==x and p.y==y)
   AT.UntrackTownService(false)
   AT.ToggleTownServices()
  end
 end
end
map,faction,x,y=2521,"Alliance",.4498,.4515;now=now+20
assert(AT.FindClosestTownService("class","Warrior").id==254088)
print("Shendar: verified Mining trainer exact panel pins, no opposing faction assumption")



faction,x,y="Alliance",.4477,.4456;now=now+20
for _,r in ipairs(AT.FindTownServices("profession","Mining")) do assert(r.id~=257022,"Unverified Alliance access leaking in Nearby") end
local r=AT.FindClosestTownService("profession","Mining")
assert(not r or r.id~=257022,"Unverified Alliance access leaking in Search All")

faction,x,y="Horde",.654,.805;now=now+20
assert(AT.FindClosestTownService("profession","Mining").id==252388)
for _,r in ipairs(AT.FindTownServices("profession","Leatherworking"))do assert(r.id~=257022) end


