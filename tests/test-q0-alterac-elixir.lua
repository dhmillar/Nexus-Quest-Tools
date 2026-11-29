local A={db={enabled=true,questHUDEnabled=true},char={}}
local fixture={
 [496]={faction="Horde",world=0,map=1416,origin={.1757,.8872,-156,291.3},objectives={
 [2]={item=3477,count=1,record=380600,sites={{.1777,.9015,-182.8,285.8}}},
 }},
}
local id,cfg,origin,stage,done,active,now,native,bad=nil,nil,nil,nil,false,true,0,false,false
local queue={}
local function vector(a,b)return {GetXY=function()return a,b end}end
local function normalize(x,y)return .5+(x-origin[3])/80000,.5+(y-origin[4])/80000 end
CreateVector2D=vector
C_Timer={After=function(_,f)queue[#queue+1]=f end}
C_Map={GetBestMapForUnit=function()return cfg.map end,
 GetMapInfo=function(m) if m==cfg.map then return {mapType=3}end end,
 GetMapWorldSize=function()return 80000,80000 end,
 GetPlayerMapPosition=function()return vector(origin[1],origin[2])end,
 GetWorldPosFromMapPos=function(map,p)
  if map~=cfg.map then return end
  local x,y=p:GetXY()
  if x==cfg.origin[1] and y==cfg.origin[2] then return cfg.world,vector(cfg.origin[3],cfg.origin[4]) end


  for _,o in pairs(cfg.objectives) do for _,s in ipairs(o.sites)do
   if s[1]==x and s[2]==y then return cfg.world,vector(s[3],s[4])end
  end end
  return cfg.world,vector(origin[3]+(x-.5)*80000,origin[4]+(y-.5)*80000)
 end,
 GetMapPosFromWorldPos=function(world,pos,map)
  if cfg.world~=world or map and cfg.map~=map then return end
  return cfg.map,vector(normalize(pos:GetXY()))
 end}
C_QuestLog={IsOnQuest=function(q)return active and q==id end,
 ReadyForTurnIn=function(q)return active and done and q==id end,
 GetQuestObjectives=function(q)
  if not active or q~=id then return end
  local out={}
  for index,o in pairs(cfg.objectives)do
   local isDone=done or index~=stage
   out[index]={type="item",itemID=o.item,numRequired=o.count,objectiveID=bad and o.record+100000 or o.record,finished=isDone,numFulfilled=isDone and o.count or 0}
  end
  for i=stage,1,-1 do if not out[i] then out[i]={type="item",itemID=110000+i,numRequired=1,finished=true,numFulfilled=1} end end; return out
 end,
 GetNextWaypointForMap=function(q)
  if q==id and native and not done then return .52,.52 end
 end}
function UnitPosition()return origin[3],origin[4],0,cfg.world end
function UnitFactionGroup()return cfg.faction end
function GetLocale()return "enUS" end
function GetBuildInfo()return "1.60.1","71139" end
function GetTime()return now end
function IsInInstance()return false,"none" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local base="NQT/"
for _,f in ipairs({"Quests","Walking","ForeverTownPins","ForeverVerifiedEndpoints","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"}) do assert(loadfile(base..f..".lua"))("NQT",A) end
local function focus(q,c,index,ready,site)
 id,cfg,stage,done,origin=q,c,index,ready,site
 now=now+40
 A.CancelQuestWalking()
 if ready then assert(A.FocusQuestFromWorldMap(id))
 elseif A.GetQuestHUDManualFocus()~=id then assert(A.ToggleQuestHUDManualFocus(id)) end
end
local function goals()
 local q,a,b=A.GetFocusedQuestRouteTargets(cfg.map)
 assert(q==id,tostring(q))
 return a,b
end
local ids={} for q in pairs(fixture)do ids[#ids+1]=q end table.sort(ids)
local function walk(leg)
 local start={map=cfg.map,x=origin[1],y=origin[2]}
 local function run()return A.GetFocusedQuestWalkingPath(id,start,80000,80000)end
 run()
 local n=0
 while #queue>0 do n=n+1;assert(n<10000);table.remove(queue,1)() end
 local p,target,status=run()
 print(id,stage,leg,status,p and ("%.2f"):format(p.yards) or "-",p and p.nearbyApproach and "approach" or "exact",n)
 return p,target,status
end
local passes=0
local before=(...)=="before"
local refs=A.NQTDB.ExactDuplicateApproaches[496][2][4]
assert(refs[1][1]==1424 and refs[1][2]==.6533 and refs[1][3]==.0625,"existing Hillsbrad route lost")
for _,q in ipairs(ids)do
 local c=assert(fixture[q])
 if A.GetQuestHUDManualFocus()==q then assert(A.ToggleQuestHUDManualFocus(q)) end
 for i,o in pairs(c.objectives)do
  focus(q,c,i,false,c.origin)
  local a,b=goals(); if before then assert(#a==0,"baseline had route"); print("PASS no Alterac target in baseline"); return end; assert(#a==#o.sites and #b==0)
  for _,p in ipairs(a)do
   local matching=false for _,s in ipairs(o.sites)do if s[1]==p.x and s[2]==p.y then matching=true end end
   assert(matching,"other slot leaked")
  end
  bad=true;a=goals();assert(#a==0,"wrong native objective id");bad=false
  native=true;a,b=goals();assert(#a==1 and #b==#o.sites and a[1].x==.52);native=false
  local p,target=walk("outbound")
  assert(p and not p.nearbyApproach and p.yards>0,"no exact local walk")
  local matching=false
  for _,w in ipairs(o.sites)do if w[1]==target.x and w[2]==target.y then matching=true end end
  assert(matching,"wrong field site")
  passes=passes+1
 end
end
assert(passes==1,"a field objective did not route");assert(passes==1,"missing exact local field route");print("PASS exact Alterac Elixir of Suffering slot 2; older Hillsbrad row preserved")
