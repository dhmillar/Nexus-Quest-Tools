local AT={char={},db={enabled=true}}
local event,retry
C_Timer={After=function(_,fn) retry=fn end}
function CreateFrame()
    return {RegisterEvent=function(_,name) assert(name=="TAXIMAP_OPENED" or name=="TAXIMAP_CLOSED" or name=="TAXI_NODE_STATUS_CHANGED") end,
        SetScript=function(_,kind,fn) assert(kind=="OnEvent"); event=fn end}
end
Enum={FlightPathState={Current=0,Reachable=1,Unreachable=2},
    FlightPathFaction={Neutral=0,Horde=1,Alliance=2}}
local version="71037"
function GetBuildInfo() return "1.60.1",version end
function UnitFactionGroup(unit) assert(unit=="player"); return "Alliance" end
local private={}
function issecretvalue(x) return x==private end
function CreateVector2D(x,y) return {GetXY=function() return x,y end} end
C_Map={
    GetBestMapForUnit=function() return 101 end,
    GetPlayerMapPosition=function() return CreateVector2D(.11,.2) end,
    GetMapInfo=function(map) return {parentMapID=map==101 and 1 or 0,name=map==1 and "Continent" or "Zone"} end,
    GetMapWorldSize=function() return 10000,10000 end,
    GetWorldPosFromMapPos=function(map,p) local x,y=p:GetXY(); return (map==900 and 1 or 0),10000*x,CreateVector2D(10000*x,10000*y) end,
}
-- Correct native signature, with equivalently scaled maps for this fixture.
C_Map.GetWorldPosFromMapPos=function(map,p) local x,y=p:GetXY(); return (map==900 and 1 or 0),CreateVector2D(10000*x,10000*y) end
local function row(id,x,name,state)
    return {nodeID=id,position=CreateVector2D(x,.2),name=name,state=state,
        isMapLayerTransition=false,faction=2,isUndiscovered=false}
end
local board,land,locked,unreachable,enemy,unseen = row(8,.11,"North Flight Master",0),row(9,.85,"South Landing",1),
    row(10,.89,"Locked Landing",1),row(11,.885,"Disconnected Landing",2),row(12,.875,"Horde Landing",1),
    row(13,.88,"Unverified Landing",private)
locked.isUndiscovered=true; enemy.faction=1
local overlay={board,land,locked,unreachable,enemy,unseen}
local screen={board,land,locked,unreachable,enemy,unseen}
C_TaxiMap={
    GetAllTaxiNodes=function(map) return map==1 and screen or (#screen>0 and {board} or {}) end,
    GetTaxiNodesForMap=function(map) return map==1 and overlay or {board} end,
    TakeTaxiNode=function() error("must never taxi") end,
}
function TakeTaxiNode() error("must never taxi") end
assert(loadfile("NQT/Transit.lua"))("NQT",AT)
local function point(x,map) return {map=map or 101,x=x,y=.2} end
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9),9000))
event(nil,"TAXIMAP_OPENED")
local a=assert(AT.GetFlightRouteAdvice(point(.1),point(.9),9000))
assert(a.board.id==8 and a.land.id==9 and a.metric=="straight-line ground access")
assert(a.instruction:find("Optional flight",1,true) and a.detail:find("confirm",1,true))
assert(a.improvement>7000 and not a.time)
assert(a.stage=="choose_flight" and a.instruction:find("select South Landing",1,true))
event(nil,"TAXIMAP_CLOSED")
local near=assert(AT.GetFlightRouteAdvice(point(.11),point(.9)))
assert(near.stage=="open_flight_map" and near.instruction:find("speak to the flight master",1,true))
local far=assert(AT.GetFlightRouteAdvice(point(.06),point(.9)))
assert(far.stage=="approach" and far.instruction:find("(Continent 11.0, 20.0)",1,true))
screen={}
event(nil,"TAXIMAP_OPENED")
assert(AT.GetFlightRouteAdvice(point(.11),point(.9)).stage=="open_flight_map",
    "stale saved data cannot masquerade as a selection on the live map")
screen={board,land,locked,unreachable,enemy,unseen}
retry()
assert(AT.GetFlightRouteAdvice(point(.11),point(.9)).stage=="choose_flight",
    "recommend the exact landing once the live map confirms the leg")
assert(not AT.GetFlightRouteAdvice(point(.9),point(.1),9000),"edges are directed")
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9,900),9000),"cross-instance not guessed")
assert(not AT.GetFlightRouteAdvice(point(.1),point(.2),9000),"no near trips")
land.isUndiscovered=true
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9),9000),"undiscovered status supersedes old observation")
land.isUndiscovered=false
version="71038"
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9),9000),"old client build epoch not reused")
event(nil,"TAXIMAP_OPENED")
assert(AT.GetFlightRouteAdvice(point(.1),point(.9),9000))
screen={board,unreachable}
event(nil,"TAXIMAP_OPENED")
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9),9000),"fresh reachability supersedes old")
print("PASS first-hand directed taxi advice; both factions/undiscovered/unknown state fail closed; no cross-map world, stale build, near trip, automatic transport")

screen={board,land}
event(nil,"TAXIMAP_CLOSED")
event(nil,"TAXI_NODE_STATUS_CHANGED")
retry()
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9),9000),"closed map is never observed")
screen={}
event(nil,"TAXIMAP_OPENED")
screen={board,land}
retry()
assert(AT.GetFlightRouteAdvice(point(.1),point(.9),9000),"same-open delayed native data")

AT.db.showQuestFlightAdvice=false
AT.char.flightObservations=nil
event(nil,"TAXIMAP_OPENED")
assert(not AT.char.flightObservations,"opt-out stops native observation")
assert(not AT.GetFlightRouteAdvice(point(.1),point(.9)))

-- Only the exact held delivery uses the verified ferry; arrival resumes the normal route.
AT.db.showQuestFlightAdvice=true
local held=true
C_QuestLog={IsOnQuest=function(id) return held and id==95144 end}
AT.IsQuestTurnInNavigation=function(id) return id==95144 end
local start={map=1446,x=.5250,y=.2796}
local finish={map=2548,x=.7707,y=.5297}
local trip=assert(AT.GetFerryRouteAdvice(start,finish,95144))
assert(trip.mode=="ferry" and trip.board.x==.686 and trip.land.map==2548)
assert(trip.instruction:find("Go to Steamwheedle",1,true) and not trip.time)
assert(AT.GetFerryRouteAdvice(trip.board,finish,95144).instruction=="Take the ferry to Powderfuse Port")
assert(not AT.GetFerryRouteAdvice(trip.land,finish,95144),"boarding hint is cleared on arrival")
assert(not AT.GetFerryRouteAdvice(finish,start,95144),"do not infer outbound eligibility in reverse")
assert(not AT.GetFerryRouteAdvice(start,{map=2548,x=.65,y=.52},95144),"target change must not route to the wrong place")
assert(not AT.GetFerryRouteAdvice(start,finish,93443),"not a generic ferry graph")
held=false
assert(not AT.GetFerryRouteAdvice(start,finish,95144),"not offered for an abandoned quest")
held=true
AT.db.showQuestFlightAdvice=false
assert(not AT.GetFerryRouteAdvice(start,finish,95144),"travel advice opt-out")
print("PASS verified ferry instructions, port approach, arrival, no reverse or unrelated advice")
AT.db.showQuestFlightAdvice=true
local river={map=2548,x=.7707,y=.5297}
local port={map=1446,x=.6756,y=.2314}
C_QuestLog.IsOnQuest=function(id) return id==95296 or id==95383 or id==95472 end
AT.IsQuestTurnInNavigation=function() return false end
local reverse=assert(AT.GetFerryRouteAdvice(river,port,95296))
assert(reverse.instruction:find("Go to Powderfuse",1,true) and reverse.land.map==1446)
assert(AT.GetFerryRouteAdvice(reverse.board,port,95296).instruction=="Take the ferry to Steamwheedle Port")
assert(not AT.GetFerryRouteAdvice(port,port,95296),"crossing advice is retired after landing")
assert(not AT.GetFerryRouteAdvice(river,port,95383),"same title and item do not imply a crossing")
assert(not AT.GetFerryRouteAdviceGoal(river,95383))
assert(AT.GetFerryRouteAdviceGoal(river,95296).x==.6756,"customs objective need not be ready")
assert(AT.GetFerryRouteAdvice(port,river,95472))
assert(not AT.GetFerryRouteAdvice(river,port,95472))
print("PASS exact return crossing before customs, same-title local control, and Consolation Prize")

-- Legacy taxi map: exact node IDs, not names or coordinates, bind the
-- advice to the current slot. Reused slots must not keep the previous cue.
local mapVisible=true
TaxiFrame={IsVisible=function() return mapVisible end}
local nativeFrame=CreateFrame
local cue,regions,scripts=nil,{},{}
function CreateFrame(kind,name,parent)
    if parent~=TaxiFrame then return nativeFrame(kind,name,parent) end
    cue={
        SetAllPoints=function(_,p) assert(p==TaxiFrame) end,
        EnableMouse=function(_,enabled) assert(enabled==false) end,
        SetScript=function(_,script,fn) scripts[script]=fn end,
        Show=function(self) self.shown=true end,
        Hide=function(self) self.shown=false; scripts.OnHide() end,
        CreateFontString=function()
            local r={
                SetText=function(self,t) self.text=t end,
                SetPoint=function(self,_,anchor) self.anchor=anchor end,
                SetWidth=function() end,
                ClearAllPoints=function(self) self.anchor=nil end,
                Show=function(self) self.shown=true end,
                Hide=function(self) self.shown=false end,
            }
            regions[#regions+1]=r
            return r
        end,
    }
    return cue
end
local nativeTypes={}
local function mockTaxiButton(id)
    return {GetID=function() return id end,IsVisible=function() return true end}
end
function NumTaxiNodes() return 4 end
function TaxiNodeGetType(i) return nativeTypes[i] end
TaxiButton2=mockTaxiButton(2); TaxiButton3=mockTaxiButton(3)
local selectQuest=true
AT.GetWalkingNavigationID=function() if selectQuest then return 42 end end
AT.GetTravelAdvicePoints=function(q) if q==42 then return point(.11),point(.9) end end
board.slotIndex=1
land.slotIndex=3
enemy.name=land.name
enemy.slotIndex=2
nativeTypes[2]="REACHABLE"; nativeTypes[3]="REACHABLE"
overlay={board,land,enemy}; screen={board,enemy,land}
event(nil,"TAXIMAP_OPENED")
assert(cue.shown and regions[1].text=="NQT suggested landing: South Landing")
assert(regions[2].shown and regions[2].anchor==TaxiButton3, "same-named hostile node never highlighted")
selectQuest=false
scripts.OnUpdate(nil,.5)
assert(regions[1].text=="" and not regions[2].shown, "clear advice if navigation is cleared")
selectQuest=true
land.slotIndex=2; enemy.slotIndex=3
event(nil,"TAXIMAP_CLOSED")
assert(not cue.shown and regions[1].text=="" and not regions[2].shown)
event(nil,"TAXIMAP_OPENED")
assert(regions[2].anchor==TaxiButton2, "resolve slot anew after the next opening")
nativeTypes[2]="UNREACHABLE"
scripts.OnUpdate(nil,.5)
assert(not regions[2].shown and regions[1].text=="", "native unreachable status suppresses the entire cue")
nativeTypes[2]="REACHABLE"
enemy.slotIndex=2
event(nil,"TAXI_NODE_STATUS_CHANGED")
assert(not regions[2].shown and regions[1].text~="", "ambiguous stock slot gets only text")
screen={board,enemy}
event(nil,"TAXI_NODE_STATUS_CHANGED")
assert(not regions[2].shown and regions[1].text=="", "removed landing clears before reuse")
print("PASS native taxi cue is read-only, anchored to exact current stock slot, and cleared when stale or off")

enemy.slotIndex=2
land.slotIndex=3
local via=row(14,.5,"Intermediate",2)
via.slotIndex=4
via.isUndiscovered=true -- intermediate only, not a selectable endpoint
screen={board,enemy,land,via}
nativeTypes[1]="CURRENT"; nativeTypes[2]="REACHABLE"; nativeTypes[3]="REACHABLE"; nativeTypes[4]="DISTANT"
local actual={{1,4},{4,3}}
function GetNumRoutes(slot) assert(slot==3); return #actual end
function TaxiGetNodeSlot(slot,hop,source)
    assert(slot==3 and type(source)=="boolean")
    return actual[hop][source and 1 or 2]
end
event(nil,"TAXIMAP_OPENED")
local function chain() return AT.GetLiveFlightRouteChain(8,9) end
assert(table.concat(assert(chain()),">")=="8>14>9")
assert(regions[1].text=="NQT suggested landing: South Landing (2 legs; stay on)")
assert(not AT.GetLiveFlightRouteChain(9,8), "direction must agree with current flight master")
actual={{1,3}}
assert(table.concat(assert(chain()),">")=="8>9")
for _,broken in ipairs({{{1,4},{2,3}},{{1,3},{3,4}},{{1,4},{4,1},{1,3}},{{1,2},{2,4}},{{1,4},{4,99}},{{1,private}}}) do
    actual=broken
    assert(not chain(),"invalid native chain must fail closed")
end
actual={{1,4},{4,3}}
via.slotIndex=2
event(nil,"TAXI_NODE_STATUS_CHANGED")
assert(not chain(),"ambiguous intermediate cannot identify a chain")
assert(regions[1].text=="NQT suggested landing: South Landing","base cue still works")
via.slotIndex=4
event(nil,"TAXI_NODE_STATUS_CHANGED")
assert(chain(),"valid slots restored by fresh data")
event(nil,"TAXIMAP_CLOSED")
assert(not chain(),"cannot read stale closed map")
print("PASS live native flight chain: ordered, directed, fail-closed, read-only multi-leg cue")


-- The diagnostic reports only fresh native values and coordinate availability.
-- Browsing another map or being inside the station never implies city arrival.
SlashCmdList={}
local captured
local console=print
print=function(value) captured=value end
local instance,map,position
function GetInstanceInfo() return "test","none",0,"",0,false,0,instance end
C_Map.GetBestMapForUnit=function(unit) assert(unit=="player"); return map end
C_Map.GetPlayerMapPosition=function(which,unit) assert(which==map and unit=="player"); return position end
local probeAT={db={enabled=false}}
assert(loadfile("NQT/Transit.lua"))("NQT",probeAT)
assert(SLASH_NQTTRAVELPROBE1=="/nqttravelprobe")
local function probe(world,chart,pos,expected)
    instance,map,position=world,chart,pos
    SlashCmdList.NQTTRAVELPROBE()
    assert(captured:find(expected,1,true),captured)
end
probe(0,1453,CreateVector2D(.67,.30),"world 0 | player map 1453 | coordinates readable")
probe(369,1453,nil,"world 369 | player map 1453 | coordinates unavailable")
probe(369,nil,private,"world 369 | player map unknown | coordinates unavailable")
probe(0,1453,CreateVector2D(.67,.30),"world 0 | player map 1453 | coordinates readable")
probe(369,nil,nil,"world 369 | player map unknown | coordinates unavailable")
probe(0,1455,CreateVector2D(.78,.51),"world 0 | player map 1455 | coordinates readable")
probe(private,private,private,"world unknown | player map unknown | coordinates unavailable")
probe(nil,1455,CreateVector2D(0,0),"world unknown | player map 1455 | coordinates unavailable")
print=console
print("PASS opt-in travel probe, no emitted coordinates or inferred arrival")

