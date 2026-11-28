-- Real single-window / two-faction hand-ins. No nearby wrong-side or renamed substitute.
local AT={db={enabled=true},char={}}
local q,map,ready,side,inInstance=6441,1440,true,"Horde",false
local navX,navY,shifted=nil,nil,false
function GetLocale()return "enUS"end
function UnitFactionGroup()return side end
function IsInInstance()return inInstance,inInstance and "party" or "none" end
function CreateVector2D(x,y)return {GetXY=function()return x,y end}end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function(id)return q==id end,ReadyForTurnIn=function()return ready end,GetQuestsOnMap=function()return {}end,GetQuestObjectives=function()return {}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end,
 GetMapWorldSize=function()return 5766,3844 end,
 GetPlayerMapPosition=function()return CreateVector2D(.7,.62)end,
 GetWorldPosFromMapPos=function(m,p)local x,y=p:GetXY();if m==map then return 1,CreateVector2D(y*3844,x*5766)end end}
for _,f in ipairs({"Quests","ForeverTownPins","NQTDB"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
assert(AT.NQTDB.FactionHandInApproaches)
local old=AT.GetQuestTurnInPoint
AT.GetQuestTurnInPoint=function(...)if shifted then return map,navX,navY end return old(...)end
for _,id in ipairs({6581,91899,91900})do
 q=id;local a=AT.NQTDB.FactionHandInApproaches[q][2];map=a[1]
 assert(a and #a[6]>0)
 local _,primary,backup=AT.GetFocusedQuestRouteTargets(map)
 assert(#primary==1 and primary[1].x==a[2] and primary[1].y==a[3] and #backup>=1)
 local function has(x,y)for _,p in ipairs(backup)do if p.x==x and p.y==y then return true end end end
 for _,v in ipairs(a[6])do assert(has(v[1],v[2]))end
 local function denied()local _,_,b=AT.GetFocusedQuestRouteTargets(map);for _,p in ipairs(b or {})do for _,v in ipairs(a[6])do assert(p.x~=v[1] or p.y~=v[2],"unverified hand-in backup")end end end
 shifted=true;navX,navY=a[2]+.025,a[3];denied()
 shifted=false;side="Alliance";denied();side="Horde"
 inInstance=true;denied();inInstance=false
 local entries=AT.ObservedQuestTurnIns[q];local base=entries[1];assert(base[6]==2)
 base[5]=base[5]+1;denied();base[5]=a[4]
 local name=base[7];base[7]="not the same NPC";denied();base[7]=name
 entries[#entries+1]=base;denied();entries[#entries]=nil
 ready=false;denied();ready=true
end
print("PASS single-window and multi-side hand-ins: wrong faction, duplicate branch, wrong name or ID, distant goal, instance and quest-stage excluded")
