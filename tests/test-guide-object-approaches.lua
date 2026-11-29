-- Run from the addon source root. Uses only bundled modules and recorded fixture positions.
local A={db={enabled=true,questHUDEnabled=true},char={}}
local cases={
 {id=4081,map=1418,area="Badlands",side="Horde",level=52,npc=164867,
  origin={.0395,.4814,-6687.9,-2177.3},
  marker={.0384,.4747,-6676.8,-2174.7},approach={.0372,.4762,-6679.3,-2171.7},
  expectedYards=11.2574},
 {id=95120,map=2548,area="Riverglades",side="Alliance",level=42,npc=628948,
  origin={.7813,.5679,-8302.7,-5680.8},
  marker={.7847,.5397,-8211.6,-5697.3},approach={.7827,.5371,-8203.4,-5688},
  expectedYards=106.7798},
}
local current,faction,offer,now=cases[1],"Horde",nil,0
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local function norm(x,y)return .5+(x-current.origin[3])/80000,.5+(y-current.origin[4])/80000 end
C_Map={
 GetMapInfo=function(m)if m==current.map then return {mapType=3,name=current.area}end end,
 GetWorldPosFromMapPos=function(m,p)
  if m~=current.map then return end
  local x,y=p:GetXY()
  for _,g in ipairs({current.marker,current.approach})do
   if x==g[1] and y==g[2] then return 0,vec(g[3],g[4])end
  end
  return 0,vec(current.origin[3]+(x-.5)*80000,current.origin[4]+(y-.5)*80000)
 end,
 GetMapPosFromWorldPos=function(w,p,hint)if w==0 and (not hint or hint==current.map) then return current.map,vec(norm(p:GetXY()))end end,
 GetBestMapForUnit=function()return current.map end,
 GetPlayerMapPosition=function()return vec(.5,.5)end,
 GetMapWorldSize=function()return 80000,80000 end,
}
C_QuestLog={
 IsOnQuest=function()return false end,
 IsQuestFlaggedCompleted=function()return false end,
 GetQuestsOnMap=function(m)if m==current.map and offer then return {offer} end end,
}
function UnitLevel()return current.level end
function UnitRace()return faction=="Horde" and "Orc" or "Human",faction=="Horde" and "Orc" or "Human",faction=="Horde" and 2 or 1 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitPosition()return current.origin[3],current.origin[4],0,0 end
function UnitFactionGroup()return faction end
function GetLocale()return "enUS" end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local inInstance=false
function IsInInstance()return inInstance,inInstance and "party" or "none" end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
for _,s in ipairs({"Quests","Walking","LevelGuide","LevelGuideGivers","LevelGuideData","LevelGuideZoneRanges",
 "ForeverTownPins","ForeverVerifiedEndpoints","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1",
 "NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"}) do
 assert(loadfile("NQT/"..s..".lua"))("NQT",A)
end
local function findOffer()
 for _,place in ipairs(A.BuildLevelGuide().places) do
  for _,q in ipairs(place.quests) do if q.id==current.id and q.status=="Pick up" then return q end end
 end
end
local function reject(g,ifBlocked)
 local q={id=current.id,giver=g}
 assert(A.TrackLevelGuideGiver(q))
 local id,targets,back=A.GetFocusedQuestRouteTargets(current.map)
 assert(id==current.id and #back==0 and #targets==(ifBlocked and 0 or 1),"unauthorized object approach")
 assert(A.TrackLevelGuideGiver(q))
end
for _,c in ipairs(cases)do
 current,faction=c,c.side
 offer=nil
 assert(not findOffer(),"historical board is not current quest eligibility")
 offer={questID=c.id,isQuestStart=true,x=c.marker[1],y=c.marker[2]}
 local q=assert(findOffer(),"actual client offer did not resolve")
 assert(q.giver.entity==c.npc and not q.giver.npc)
 if c.id==4081 then
  faction="Alliance";assert(not findOffer(),"Horde board appeared for Alliance")
  reject(q.giver);faction="Horde"
 end
 reject({map=c.map,x=c.marker[1],y=c.marker[2],entity=c.npc+1})
 reject({map=c.map,x=c.marker[1],y=c.marker[2],entity=c.npc,npc=c.npc})
 reject({map=c.map,x=c.marker[1],y=c.marker[2]+.0001,entity=c.npc})
 inInstance=true;reject(q.giver,true);inInstance=false
 now=now+40
 assert(A.TrackLevelGuideGiver(q))
 local id,main,back=A.GetFocusedQuestRouteTargets(c.map)
 assert(id==c.id and #main==1 and #back==1)
 assert(main[1].x==c.marker[1] and main[1].y==c.marker[2],"canonical point changed")
 assert(back[1].x==c.approach[1] and back[1].y==c.approach[2],"wrong witnessed approach")
 local player={map=c.map,x=.5,y=.5}
 local function drive()return A.GetFocusedQuestWalkingPath(c.id,player,80000,80000)end
 drive()
 local n=0
 while #queue>0 do n=n+1;assert(n<5000);table.remove(queue,1)()end
 local p,d,status=drive()
 assert(status=="routed" and p.yards>0 and math.abs(p.yards-c.expectedYards)<.1)
 assert(d.x==c.approach[1] and d.y==c.approach[2],"final walk target is not the dry witness")
 assert(A.TrackLevelGuideGiver(q))
 assert(not A.GetLevelGuideRoutePoint() and not A.GetActiveLevelGuideObject(),"stopped tracking retains stale object")
 A.CancelQuestWalking()
 print(("PASS #%d: %.2f yards to a verified approach; canonical quest marker preserved"):format(c.id,p.yards))
end
