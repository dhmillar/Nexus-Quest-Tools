local AT={db={enabled=true}}
local map,faction,x,y=1425,"Horde",.145,.426
local now=0;function GetTime()return now end
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Aerie Peak",parentMapID=1425} end
  return {mapType=3,name=id==1425 and "The Hinterlands" or "Test chart "..id}
 end,
 GetPlayerMapPosition=function(id)if id~=99001 then return vec(x,y) end end,
 GetMapWorldSize=function(id)if id==99001 then return 320,240 end;return 3850,2566 end,
 GetWorldPosFromMapPos=function(id,p)
  local a,b=p:GetXY()
  if id==99001 then return nil end; if id~=1425 then return id,vec(10000-a*3850,20000-b*2566) end;return 1,vec(10000-a*3850,20000-b*2566)
 end,
}
local root=os.getenv("NQT_SERVICE_ROOT") or "NQT"
local data=os.getenv("NQT_SERVICE_DATA")
for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(f=="TownServices" and data or root.."/"..f..".lua"))("NQT",AT)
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
local exposeChild=false; local hideParent=false
C_Map.GetPlayerMapPosition=function(id)
 if id==99001 and exposeChild then return vec((x-.1)/.08311688,(y-.38)/.09353079) end
 if id==1425 and hideParent then return nil end;return originalPosition(id)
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
local trace={}
for _,c in ipairs({{1425,false},{99001,false},{99001,true}}) do
 map,faction,exposeChild=c[1],"Alliance",c[2]
 for _,d in ipairs({{270263,"Shaman",.144,.426},{270278,"Warrior",.144,.430},{270280,"Hunter",.146,.430}}) do
  x,y=d[3],d[4];now=now+20
  AT.ToggleTownServices()
  assert(click(function(w)return w.role=="class" and w.enabled end),"missing/disabled Nearby Class Trainer category")
  local ids={}
  for _,w in ipairs(widgets) do
   if visible(w) and w.result and w.result.role=="class" then ids[w.result.id or 0]=w.result.group end
  end
  assert(ids[270263]=="Shaman" and ids[270278]=="Warrior" and ids[270280]=="Hunter","missing or misclassified Nearby NPC")
  assert(click(function(w)return w.result and w.result.id==d[1] end))
  local pin=AT.GetTownServiceWaypoint()
  assert(pin and pin.map==1425 and pin.x==x and pin.y==y,"Wrong renderer waypoint")
  AT.UntrackTownService(false)
  assert(click(function(w)return w.title and w.title:GetText()=="Search All" end))
  assert(click(function(w)return w.role=="class" and w.enabled end))
  assert(click(function(w)return w.result and w.result.id==d[1] end),"Search All did not choose closest exact trainer")
  AT.UntrackTownService(false)
  assert(AT.FindClosestTownService("class",d[2]).id==d[1],"Search All specialty mismatch")
  AT.ToggleTownServices()
 end
end
faction="Horde";map=1425;now=now+20
for _,row in ipairs(AT.FindTownServices("class")) do assert(row.id~=270263 and row.id~=270278 and row.id~=270280)end
print("Aerie Peak: all 3 class trainers via real Nearby panel + Search All, directly and via both child map paths")


map,faction,x,y,exposeChild,hideParent=99001,"Alliance",.144,.426,true,true
local miss=AT.FindClosestTownService("class","Shaman")
assert(not miss,"Must not guess a parent trainer without native parent coordinates")
hideParent=false
local originalSize=C_Map.GetMapWorldSize
C_Map.GetMapWorldSize=function(id)if id==1425 then return nil end;return originalSize(id)end
assert(not AT.FindClosestTownService("class","Shaman"),"Must not assume native parent dimensions")
C_Map.GetMapWorldSize=originalSize
local originalWorld=C_Map.GetWorldPosFromMapPos
C_Map.GetWorldPosFromMapPos=function(id,p)if id==99001 then return 2,vec(1,1) end;return originalWorld(id,p)end
assert(not AT.FindClosestTownService("class","Shaman"),"Do not bypass a contradictory native world")
print("Search All still rejects missing parent point/dimensions and conflicting native world")
