local A={db={enabled=true,questHUDEnabled=true},char={}}
local fixture={
[744]={faction="Horde",world=1,map=1412,objectives={
 [1]={item=4752,count=6,record=380827,sites={{0.3249,0.3522,-1178,479.5},{0.3237,0.3473,-1158,487.3},{0.3297,0.3444,-1146,450.2},{0.3401,0.3374,-1117.4,385.9},{0.319,0.3313,-1092.3,515.8},{0.3332,0.3026,-974.5,428.3}}},
 [2]={item=4753,count=6,record=380828,sites={{0.3301,0.3588,-1205.2,447.8},{0.3192,0.3462,-1153.5,514.6},{0.3185,0.3452,-1149.5,519.1},{0.3294,0.3399,-1127.6,451.8},{0.3236,0.3366,-1114.1,487.5},{0.3347,0.3143,-1022.5,419.6}}},
}},
[3128]={faction="Horde",world=1,map=1444,objectives={
 [1]={item=9590,count=2,record=382280,sites={{0.4407,0.2458,-3505.4,2378.5}}},
 [2]={item=9589,count=6,record=382281,sites={{0.4724,0.2511,-3530.3,2158.4}}},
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
  for i=#out,1,-1 do if not out[i] then out[i]={type="item",itemID=110000+i,numRequired=1,finished=true,numFulfilled=1} end end; return out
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
for _,q in ipairs(ids)do
 local c=assert(fixture[q])
 if A.GetQuestHUDManualFocus()==q then assert(A.ToggleQuestHUDManualFocus(q)) end
 for i,o in pairs(c.objectives)do
  local row=A.NQTDB.ExactDuplicateApproaches[q][i]
  local list=row[4]
  for _,p in ipairs(list)do
   row[4]={p}
   focus(q,c,i,false,c.objectives[3-i].sites[1])
   local a=goals();assert(#a==1)
   local path,t=walk("exact_candidate")
   if path and not path.nearbyApproach and t.x==p[2] and t.y==p[3] then passes=passes+1
   else print("FAIL",q,i,p[2],p[3]) end
  end
  row[4]=list
 end
end
assert(passes==14,"missing exact local field route");print("PASS all 14 witnessed field points; no claim on hand-ins")







