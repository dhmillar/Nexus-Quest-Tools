local AT={db={enabled=true,questHUDEnabled=true},char={}}
local faction,locale,held,ready,inside="Alliance","enUS",true,true,false
local pins={}
function UnitFactionGroup()return faction end
function GetLocale()return locale end
function IsInInstance()return inside,inside and "party" or "none" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
local currentMap=2548
C_Map={GetBestMapForUnit=function()return currentMap end,
  GetMapInfo=function(m) if m==2548 then return {mapType=3,name="Riverglades"} elseif m==2521 then return {mapType=3,name="Zephras Strand"} end end}
C_QuestLog={
    IsOnQuest=function()return held end,
    ReadyForTurnIn=function()return ready end,
    GetQuestsOnMap=function(map)return pins[map]end,
}
for _,f in ipairs({"Quests","ForeverTownPins","ForeverQuestFacts","ForeverVerifiedEndpoints","NQTDB"})do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local db=AT.NQTDB.VerifiedCompletionTurnIns
local n=0
local fixtures={{93443,.7708,.5285,"Friz Frazzlespark"},{94617,.5493,.7298,"Benjy Wheeler"},
  {94928,.7708,.5285,"Friz Frazzlespark"},{95943,.6333,.8069,"Bertrand Ironbrow"},
  {95984,.5945,.6394,"Watcher Cornelius"},
  {94369,.6622,.7662,"Talaanis Shadowsong",2521}}
for _,e in ipairs(fixtures) do
    local id,dx,dy,recipient,map=unpack(e)
    currentMap=map or 2548
    assert(db[id][1][6]==1 and not AT.ObservedQuestTurnIns[id] and not AT.ForeverVerifiedEndpointReferences[id])
    assert(AT.ToggleQuestHUDManualFocus(id))
    local m,x,y,verified=AT.GetQuestTurnInPoint(id)
    assert(m==currentMap and x==dx and y==dy and verified=="verified turn-in","expected newly navigable endpoint "..id)
    local dm,px,py,npc,target,approx=AT.GetReadyQuestTurnInPoint(id)
    assert(dm==m and px==x and py==y and npc==recipient and target==true and approx)
    inside=true
    assert(not AT.GetQuestTurnInPoint(id),"don't route to outdoor location in a dungeon")
    inside=false
    held=false
    assert(not AT.GetQuestTurnInPoint(id) and not AT.GetReadyQuestTurnInPoint(id))
    held=true;ready=false
    assert(not AT.GetQuestTurnInPoint(id) and not AT.GetReadyQuestTurnInPoint(id))
    ready=true;faction="Horde"
    assert(not AT.GetQuestTurnInPoint(id) and not AT.GetReadyQuestTurnInPoint(id))
    faction="Alliance";locale="frFR"
    local _,_,_,localName,localAction=AT.GetReadyQuestTurnInPoint(id)
    assert(not localName and not localAction,"non-localized names never enter NPC targeting")
    locale="enUS"
    pins[currentMap]={{questID=id,isQuestStart=false,inProgress=false,x=dx+.001,y=dy+.001}}
    m,x,y,verified=AT.GetQuestTurnInPoint(id,currentMap)
    assert(m==currentMap and x==dx+.001 and y==dy+.001 and not verified,"native coordinates must win")
    pins[currentMap]=nil
end
for _ in pairs(db) do n=n+1 end
assert(n>=#fixtures and not db[95982],"hold conflicting records or unmatched completions")
print("PASS six independently witnessed turn-ins in Riverglades and Zephras, with native, locale, ready and faction guards")

currentMap=2548
-- When a ready quest has a native pin plus a nearby exact verified
-- hand-in, the observation is a different route candidate, not a new pin.
function CreateVector2D(x,y)return {GetXY=function()return x,y end}end
C_Map.GetWorldPosFromMapPos=function(_,p)local x,y=p:GetXY();return 0,CreateVector2D(x*5000,y*5000)end
assert(AT.ToggleQuestHUDManualFocus(93443))
pins[currentMap]={{questID=93443,isQuestStart=false,inProgress=false,x=.7718,y=.5295}}
local id,primary,backup=AT.GetFocusedQuestRouteTargets(2548)
assert(id==93443 and primary[1].x==.7718 and primary[1].y==.5295)
assert(#backup==1 and backup[1].x==.7708 and backup[1].y==.5285)
faction="Horde"
local _,_,bad=AT.GetFocusedQuestRouteTargets(2548)
assert(#bad==0)
faction="Alliance"
pins[currentMap][1].x=.7818
_,_,bad=AT.GetFocusedQuestRouteTargets(2548)
assert(#bad==0,"an observation beyond 30 yards must not change route target")
print("PASS native pin remains first; exact nearby hand-in qualified separately, distance and faction checked")
