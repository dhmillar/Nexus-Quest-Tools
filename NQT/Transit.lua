local _, AT = ...
local watcher, volatile
local open, openGeneration = false, 0
local liveBoard, taxiCue, taxiText, taxiMark
local refreshTaxiCue
local MAX_BOARDS, MAX_LANDS = 64, 320

local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function num(v)
    return ordinary(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function positiveID(v)
    return num(v) and v>0 and v%1==0
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
end
local function field(obj,key)
    if ordinary(obj) and type(obj)=="table" then
        local v=obj[key]
        if ordinary(v) then return v end
    end
end
local function coordinates(vec)
    if not ordinary(vec) or not vec then return end
    local x,y=safe(vec.GetXY,vec)
    if num(x) and num(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0) then return x,y end
end
local function location(map, row)
    local nodeID,name=field(row,"nodeID"),field(row,"name")
    local x,y=coordinates(field(row,"position"))
    if positiveID(nodeID) and x and type(name)=="string" and #name>0 and #name<=180 and not name:find("[%c|]") then
        return {map=map,x=x,y=y,id=nodeID,name=name}
    end
end
local function buildEpoch()
    local _,build=safe(GetBuildInfo)
    if ordinary(build) and (type(build)=="string" or num(build)) then return tostring(build) end
end
local function evidence(write)
    local build=buildEpoch()
    if not build or not AT.char then
        if write and not volatile then volatile={} end
        return volatile
    end
    local saved=AT.char.flightObservations
    if type(saved)=="table" and saved.build==build and type(saved.boards)=="table" then return saved.boards end
    if not write then return end
    saved={build=build,boards={}}
    AT.char.flightObservations=saved
    return saved.boards
end
local function fromMap(map,p)
    local m=C_Map
    if not m then return end
    local vector=safe(CreateVector2D,p.x,p.y)
    local world,v=safe(m.GetWorldPosFromMapPos,map,vector)
    if not num(world) or not ordinary(v) or not v then return end
    local x,y=safe(v.GetXY,v)
    if num(x) and num(y) then return world,x,y end
end
local function checkedPoint(point)
    return positiveID(field(point,"map")) and num(field(point,"x")) and num(field(point,"y"))
        and point.x>=0 and point.x<=1 and point.y>=0 and point.y<=1
end
local function distance(a,b)
    if a.map==b.map and C_Map then
        local w,h=safe(C_Map.GetMapWorldSize,a.map)
        if num(w) and num(h) and w>0 and h>0 then
            local dx,dy=(a.x-b.x)*w,(a.y-b.y)*h
            return math.sqrt(dx*dx+dy*dy)
        end
    end
    local i,ax,ay=fromMap(a.map,a)
    local j,bx,by=fromMap(b.map,b)
    if i==nil or i~=j then return end
    return math.sqrt((ax-bx)^2+(ay-by)^2)
end
local function discovered(map)
    local faction=safe(UnitFactionGroup,"player")
    if not ordinary(faction) then return {} end
    local f=Enum and Enum.FlightPathFaction
    if not f then return {} end
    local side=(faction=="Alliance" and f.Alliance) or (faction=="Horde" and f.Horde)
    local nodes=safe(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,map)
    local byID={}
    if ordinary(nodes) and type(nodes)=="table" then
        for _,node in ipairs(nodes) do
            local who=field(node,"faction")
            if field(node,"isUndiscovered")==false and who~=nil and (who==f.Neutral or who==side) then
                local point=location(map,node)
                if point then byID[point.id]=point end
            end
        end
    end
    return byID
end
local function capture()
    liveBoard=nil
    if not AT.db or AT.db.enabled==false or AT.db.showQuestFlightAdvice==false then return false end
    local state=Enum and Enum.FlightPathState
    local m=C_Map
    if not state or not m then return false end
    local map=safe(m.GetBestMapForUnit,"player")
    if not positiveID(map) then return false end
    local x,y=coordinates(safe(m.GetPlayerMapPosition,map,"player"))
    if not x then return false end
    local origin={map=map,x=x,y=y}
    local result,visited=nil,{}
    -- The native API projects onto the map queried. Check current zone then
    -- parent maps so a map-wide flight list can expose inter-zone destinations.
    for _=1,6 do
        if not positiveID(map) or visited[map] then break end
        visited[map]=true
        local rows=safe(C_TaxiMap and C_TaxiMap.GetAllTaxiNodes,map)
        local count,current,land,contents,distinct,slots,owners,duplicates=0,nil,{},{},{},{},{},{}
        if ordinary(rows) and type(rows)=="table" then
            for _,row in ipairs(rows) do
                local info=field(row,"state")
                local p=location(map,row)
                if p then
                    local slot=field(row,"slotIndex")
                    if positiveID(slot) then
                        local prior=owners[slot]
                        if prior and prior~=p.id then
                            slots[prior]=nil; duplicates[prior]=true; duplicates[p.id]=true
                        end
                        if slots[p.id] and slots[p.id]~=slot then duplicates[p.id]=true end
                        if duplicates[p.id] then slots[p.id]=nil else slots[p.id]=slot end
                        owners[slot]=prior or p.id
                    end
                    if info==state.Current then current=p; count=count+1 end
                    if info==state.Reachable and field(row,"isMapLayerTransition")==false and not distinct[p.id] and #contents<MAX_LANDS then
                        distinct[p.id]=true; contents[#contents+1]=p.id
                    end
                end
            end
        end
        local gap=count==1 and current and distance(current,origin)
        if gap and gap<=150 and (not result or #contents>#result.land) then
            for _,id in ipairs(contents) do if id~=current.id then land[#land+1]=id end end
            result={id=current.id,map=map,land=land,slots=slots}
        end
        local mapInfo=safe(m.GetMapInfo,map)
        map=field(mapInfo,"parentMapID")
    end
    if not result then return false end
    local cache=evidence(true)
    local n=0
    for _ in pairs(cache) do n=n+1 end
    if n>=MAX_BOARDS and not cache[result.id] then return false end
    -- Replace, don't union: a fresh, explicitly opened map supersedes
    -- its prior availability. No player names or travel history are stored.
    cache[result.id]={map=result.map,land=result.land}
    liveBoard={id=result.id,generation=openGeneration,slots=result.slots}
    return true
end

function AT.InitFlightRoutes()
    if watcher or not CreateFrame then return end
    watcher=CreateFrame("Frame")
    watcher:RegisterEvent("TAXIMAP_OPENED")
    watcher:RegisterEvent("TAXIMAP_CLOSED")
    watcher:RegisterEvent("TAXI_NODE_STATUS_CHANGED")
    watcher:SetScript("OnEvent",function(_,event)
        if event=="TAXIMAP_CLOSED" then
            open=false
            liveBoard=nil
            if taxiCue then taxiCue:Hide() end
            return
        end
        if event=="TAXIMAP_OPENED" then
            open=true
            liveBoard=nil
            openGeneration=openGeneration+1
            local generation=openGeneration
            safe(capture)
            safe(refreshTaxiCue)
            -- Classic data can follow the UI event. Only retry during the same
            -- manually opened taxi screen; no UI or movement action is taken.
            if C_Timer and C_Timer.After then
                C_Timer.After(.35,function()
                    if open and generation==openGeneration then safe(capture); safe(refreshTaxiCue) end
                end)
            end
        elseif event=="TAXI_NODE_STATUS_CHANGED" and open then
            liveBoard=nil
            safe(capture)
            safe(refreshTaxiCue)
        end
    end)
end

function AT.GetFlightRouteAdvice(origin,goal,currentOnly)
    if not AT.db or AT.db.enabled==false or AT.db.showQuestFlightAdvice==false then return end
    if not checkedPoint(origin) or not checkedPoint(goal) then return end
    currentOnly=currentOnly==true
    if currentOnly and (not open or not liveBoard or liveBoard.generation~=openGeneration) then return end
    local cache=evidence(false)
    if not cache then return end
    local direct=distance(origin,goal)
    if not direct or direct<1200 then return end
    local best, lookup, approaches = nil, {}, {}
    for id,entry in pairs(cache) do
        local map,landing=field(entry,"map"),field(entry,"land")
        if positiveID(id) and positiveID(map) and type(landing)=="table" and (not currentOnly or id==liveBoard.id) then
            lookup[map]=lookup[map] or discovered(map)
            approaches[map]=approaches[map] or {}
            local board=lookup[map][id]
            local departure=board and distance(origin,board)
            if departure then
                for index,landID in ipairs(landing) do
                    if index>MAX_LANDS then break end
                    local land=positiveID(landID) and id~=landID and lookup[map][landID]
                    local arrival=land and approaches[map][landID]
                    if land and arrival==nil then
                        arrival=distance(land,goal) or false
                        approaches[map][landID]=arrival
                    end
                    if arrival then
                        local yards=departure+arrival
                        local improvement=direct-yards
                        if improvement>=math.max(450,direct*.25) and (not best or yards<best.groundYards
                            or (yards==best.groundYards and (id<best.board.id or id==best.board.id and landID<best.land.id))) then
                            best={board=board,land=land,groundYards=yards,improvement=improvement,
                                metric="straight-line ground access",
                                detail="Open the flight map at "..board.name.." and confirm "..land.name.." is available."}
                        end
                    end
                end
            end
        end
    end
    if not best then return end
    local gap=distance(origin,best.board)
    if open and liveBoard and liveBoard.generation==openGeneration
        and liveBoard.id==best.board.id and gap and gap<=150 then
        best.instruction="Optional flight: select "..best.land.name.." on the flight map."
        best.stage="choose_flight"
    elseif gap and gap<=40 then
        best.instruction="Optional flight: speak to the flight master at "..best.board.name.." and select "..best.land.name.."."
        best.stage="open_flight_map"
    else
        local area=field(safe(C_Map and C_Map.GetMapInfo,best.board.map),"name")
        local where=""
        if type(area)=="string" and #area>0 and #area<=180 and not area:find("[%c|]") then
            where=string.format(" (%s %.1f, %.1f)",area,best.board.x*100,best.board.y*100)
        end
        best.instruction="Optional flight: go to "..best.board.name..where..", then fly to "..best.land.name.."."
        best.stage="approach"
    end
    return best
end

-- Exact quest IDs and endpoints, never quest titles or a broad zone category.
-- Dock coordinates are advisory, not walkable mesh anchors.
-- https://worldofwarcraft.blizzard.com/en-gb/news/24304071/world-of-warcraft-forever-found-photos-panel-recap
-- https://guildloot.de/en/quest/forever/95296-shipping-and-handling/
-- https://db.icy-veins.com/wow-forever/quests/95472
-- https://www.wowhead.com/forever/guide/flight-points-zeppelins-and-ships
local steam={map=1446,x=.686,y=.230,name="Steamwheedle Port"}
local powder={map=2548,x=.806,y=.546,name="Powderfuse Port"}
local friz={map=2548,x=.7707,y=.5297}
local wharfmaster={map=1446,x=.6756,y=.2314}
local ferryTrips={
    [95144]={board=steam,land=powder,goal=friz,ready=true},
    [95296]={board=powder,land=steam,goal=wharfmaster},
    [95472]={board=steam,land=powder,goal=friz},
}

local function activeTrip(origin,quest)
    if not AT.db or AT.db.enabled==false or AT.db.showQuestFlightAdvice==false then return end
    if not ordinary(quest) or not checkedPoint(origin) then return end
    local trip=ferryTrips[quest]
    if not trip or origin.map~=trip.board.map or safe(C_QuestLog and C_QuestLog.IsOnQuest,quest)~=true
        or trip.ready and safe(AT.IsQuestTurnInNavigation,quest)~=true then return end
    return trip
end

-- The customs objective can lack a native point before arrival. This point
-- is for displaying transit advice only, not for changing readiness or GPS.
function AT.GetFerryRouteAdviceGoal(origin,quest)
    local trip=activeTrip(origin,quest)
    if not trip then return end
    return {map=trip.goal.map,x=trip.goal.x,y=trip.goal.y}
end

local function describeFerry(origin,board,land)
    local atDock=math.abs(origin.x-board.x)<=.008 and math.abs(origin.y-board.y)<=.008
    local suffix="take the ferry to "..land.name
    local coords=string.format(" (%.1f, %.1f)",board.x*100,board.y*100)
    return {mode="ferry",instruction=atDock and ("Take the ferry to "..land.name)
        or ("Go to "..board.name..coords..", then "..suffix),
        board={map=board.map,x=board.x,y=board.y},land={map=land.map,x=land.x,y=land.y}}
end

function AT.GetFerryRouteAdvice(origin,goal,quest)
    local trip=activeTrip(origin,quest)
    if not trip or not checkedPoint(goal) or goal.map~=trip.goal.map
        or math.abs(goal.x-trip.goal.x)>.006 or math.abs(goal.y-trip.goal.y)>.006 then return end
    return describeFerry(origin,trip.board,trip.land)
end

-- The verified neutral ferry can also advise a manual pin at the opposite
-- dock. This does not infer any route onward from the dock or draw over water.
-- Blizzard: https://news.blizzard.com/en-gb/article/24304071/world-of-warcraft-forever-found-photos-panel-recap
function AT.GetPinnedFerryRouteAdvice(origin,goal)
    if not AT.db or AT.db.enabled==false or AT.db.showQuestFlightAdvice==false
        or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true
        or not checkedPoint(origin) or not checkedPoint(goal) then return end
    local side=safe(UnitFactionGroup,"player")
    if not ordinary(side) or side~="Alliance" and side~="Horde" then return end
    local board,land
    if origin.map==steam.map and goal.map==powder.map then board,land=steam,powder
    elseif origin.map==powder.map and goal.map==steam.map then board,land=powder,steam
    else return end
    -- Allow only clicks at the audited dock marker, not the surrounding zone.
    if math.abs(goal.x-land.x)>.002 or math.abs(goal.y-land.y)>.002 then return end
    return describeFerry(origin,board,land)
end


local pinCard,pinCardText,pinCardKey,pinCardDismissed,pinCardInstruction,pinCardVisible
function AT.HidePinnedFerryCard(reset)
    if pinCardVisible then pinCard:Hide();pinCardVisible=nil end
    if reset then pinCardKey,pinCardDismissed=nil,nil end
end
local function createPinCard()
    local card=CreateFrame("Button",nil,UIParent,"BackdropTemplate")
    card:SetSize(370,76)
    card:SetPoint("TOP",UIParent,"TOP",0,-136)
    card:SetFrameStrata("MEDIUM")
    card:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    card:SetBackdropColor(.035,.065,.095,.94)
    card:SetBackdropBorderColor(.21,.49,.65,.95)
    card:RegisterForClicks("RightButtonUp")
    card:SetScript("OnClick",function(_,button)
        if button=="RightButton" then
            pinCardDismissed=pinCardKey
            AT.HidePinnedFerryCard()
        end
    end)
    local title=card:CreateFontString(nil,"ARTWORK","GameFontNormal")
    title:SetPoint("TOPLEFT",12,-9);title:SetTextColor(.59,.86,1);title:SetText("Next step: Ferry")
    local text=card:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
    text:SetPoint("TOPLEFT",12,-27);text:SetPoint("TOPRIGHT",-12,-27);text:SetJustifyH("LEFT")
    local hint=card:CreateFontString(nil,"ARTWORK","GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT",-11,8);hint:SetText("Right-click to dismiss")
    card:Hide()
    pinCard,pinCardText=card,text
end
function AT.UpdatePinnedFerryCard(status,quest)
    local nav,kind=safe(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    if not AT.db or AT.db.enabled==false or AT.db.showQuestRoute==false or AT.db.showQuestFlightAdvice==false
        or kind~="waypoint" or not num(nav) or nav~=quest then
        AT.HidePinnedFerryCard(true)
        return
    end
    if status=="interior" or status=="hostile_settlement" or status=="cave_staging" or status=="routed" or status=="not_walking" or status=="arrival"
        or safe(InCombatLockdown)==true or safe(UnitOnTaxi,"player")==true then
        AT.HidePinnedFerryCard()
        return
    end
    local origin,goal=safe(AT.GetTravelAdvicePoints,quest,kind)
    if not checkedPoint(goal) then AT.HidePinnedFerryCard();return end
    local key=("%d:%.9f:%.9f"):format(goal.map,goal.x,goal.y)
    if pinCardKey~=key then pinCardKey,pinCardDismissed=key,nil end
    if pinCardDismissed==key then return end
    local advice=AT.GetPinnedFerryRouteAdvice(origin,goal)
    if not advice then AT.HidePinnedFerryCard();return end
    if not pinCard then
        if not (CreateFrame and UIParent) then return end
        createPinCard()
    end
    if pinCardInstruction~=advice.instruction then
        pinCardInstruction=advice.instruction
        pinCardText:SetText(pinCardInstruction)
    end
    if not pinCardVisible then pinCard:Show();pinCardVisible=true end
end


local function liveFlightChain(boardID,landID)
    if not open or not liveBoard or liveBoard.generation~=openGeneration
        or boardID~=liveBoard.id or safe(InCombatLockdown)==true then return end
    local slots=liveBoard.slots
    local boardSlot,landSlot=slots[boardID],slots[landID]
    local count=safe(NumTaxiNodes)
    if not positiveID(count) or count>1024 or not positiveID(boardSlot)
        or not positiveID(landSlot) or boardSlot>count or landSlot>count or boardSlot==landSlot then return end
    local startType=safe(TaxiNodeGetType,boardSlot)
    local endType=safe(TaxiNodeGetType,landSlot)
    if not ordinary(startType) or not ordinary(endType) or startType~="CURRENT" or endType~="REACHABLE" then return end
    local hops=safe(GetNumRoutes,landSlot)
    if not positiveID(hops) or hops>math.min(count-1,64) then return end
    local ids={}
    for id,slot in pairs(slots) do
        if ids[slot] then return end
        ids[slot]=id
    end
    local chain,seen,previous={boardID},{[boardSlot]=true},boardSlot
    for hop=1,hops do
        local src=safe(TaxiGetNodeSlot,landSlot,hop,true)
        local dst=safe(TaxiGetNodeSlot,landSlot,hop,false)
        if not positiveID(src) or not positiveID(dst) or src~=previous or dst>count
            or not ids[dst] or seen[dst] or (dst==landSlot)~=(hop==hops) then return end
        local kind=safe(TaxiNodeGetType,dst)
        if not ordinary(kind) or (kind~="DISTANT" and kind~="REACHABLE") then return end
        seen[dst]=true
        chain[#chain+1]=ids[dst]
        previous=dst
    end
    return chain
end

-- This is the game's selected directed chain, not an estimate assembled
-- from separately observed destinations. Only valid on this open taxi map.
function AT.GetLiveFlightRouteChain(boardID,landID)
    if not AT.db or AT.db.enabled==false or AT.db.showQuestFlightAdvice==false
        or not positiveID(boardID) or not positiveID(landID) then return end
    return liveFlightChain(boardID,landID)
end


-- By design these are our own noninteractive regions, not hooks to stock
-- buttons. Name or raw coordinate matching is unsafe on the legacy taxi map.
local function liveLandingButton(land)
    local slot=liveBoard and liveBoard.slots[land.id]
    local count=safe(NumTaxiNodes)
    if not positiveID(slot) or not positiveID(count) or slot>count then return end
    local kind=safe(TaxiNodeGetType,slot)
    if ordinary(kind) and (kind=="UNREACHABLE" or kind=="DISTANT" or kind=="CURRENT" or kind=="NONE") then return nil,true end
    if not ordinary(kind) or kind~="REACHABLE" then return end
    local button=_G["TaxiButton"..slot]
    if button and safe(button.IsVisible,button)==true and safe(button.GetID,button)==slot then return button end
end

local function updateTaxiCue()
    taxiText:SetText("")
    taxiMark:Hide()
    if not open or not liveBoard or safe(InCombatLockdown)==true then return end
    local quest,kind=safe(AT.GetWalkingNavigationID or AT.GetQuestNavigationID)
    local origin,goal=safe(AT.GetTravelAdvicePoints,quest,kind)
    if not origin or not goal then return end
    if kind~="waypoint" and kind~="guide" and safe(AT.GetFerryRouteAdvice,origin,goal,quest) then return end
    local flight=AT.GetFlightRouteAdvice(origin,goal,true)
    if not flight or flight.stage~="choose_flight" then return end
    local button,unavailable=liveLandingButton(flight.land)
    if unavailable then return end
    local title="NQT suggested landing: "..flight.land.name
    local chain=AT.GetLiveFlightRouteChain(flight.board.id,flight.land.id)
    if chain and #chain>2 then title=title.." ("..(#chain-1).." legs; stay on)" end
    taxiText:SetText(title)
    if button then
        taxiMark:ClearAllPoints()
        taxiMark:SetPoint("BOTTOM",button,"TOP",0,1)
        taxiMark:Show()
    end
end

refreshTaxiCue=function()
    local map=TaxiFrame
    if not open or not map or safe(map.IsVisible,map)~=true then return end
    if not taxiCue then
        taxiCue=CreateFrame("Frame",nil,map)
        taxiCue:SetAllPoints(map)
        taxiCue:EnableMouse(false)
        taxiText=taxiCue:CreateFontString(nil,"OVERLAY","GameFontNormal")
        taxiText:SetPoint("BOTTOM",taxiCue,"BOTTOM",0,15)
        taxiText:SetWidth(420)
        taxiMark=taxiCue:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        taxiMark:SetText("v")
        local elapsed=0
        taxiCue:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=.5 then elapsed=0; safe(updateTaxiCue) end
        end)
        taxiCue:SetScript("OnHide",function()
            taxiText:SetText("")
            taxiMark:Hide()
        end)
    end
    taxiCue:Show()
    safe(updateTaxiCue)
end


-- On-demand diagnostic for testing station transitions. Use current player
-- data only, never the browsed map, a previous sample, or raw coordinates.
local function describeTravelProbe()
    local build=buildEpoch()
    if not build or not build:match("^%d+$") then build="unknown" end
    local world=safe(function() return select(8,GetInstanceInfo()) end)
    if not num(world) or world<0 or world%1~=0 then world="unknown" end
    local mapAPI=C_Map
    local map=safe(mapAPI and mapAPI.GetBestMapForUnit,"player")
    local x
    if positiveID(map) then
        x=coordinates(safe(mapAPI.GetPlayerMapPosition,map,"player"))
    else
        map="unknown"
    end
    return ("NQT travel | build %s | world %s | player map %s | coordinates %s"):format(
        build,tostring(world),tostring(map),x and "readable" or "unavailable")
end
if type(SlashCmdList)=="table" then
    SLASH_NQTTRAVELPROBE1="/nqttravelprobe"
    SlashCmdList.NQTTRAVELPROBE=function()
        print(describeTravelProbe())
    end
end


AT.InitFlightRoutes()
