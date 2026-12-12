-- Leveling Compass: comparison and revalidation, with no game actions here.
-- This file never accepts quests, changes tracker, moves or starts navigation.
local _,AT=...
local max,min=math.max,math.min
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function n(v)
    return ordinary(v) and type(v)=="number" and v==v and v>=0 and v<=2147483647 and v%1==0
end
local function id(v) return n(v) and v>0 end
local function finite(v,limit)
    return ordinary(v) and type(v)=="number" and v==v and v>=0 and v<=limit
end
local function coordinate(v) return finite(v,1) and v>0 and v<1 end
local function text(v)
    return ordinary(v) and type(v)=="string" and #v>0 and #v<=2048 and not v:find("[|%z\1-\31\127]") and v or nil
end
local function get(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and ordinary(v) then return v end
end
local function guid(v) return text(v) and #v<=96 and v:match("^Player%-%d+%-%x+$") and v or nil end
local function officialSide(v) return v=="Alliance" or v=="Horde" end
local function validCharacter(c)
    return type(c)=="table" and id(c.level) and c.level<60 and id(c.mapID)
        and type(c.owner)=="table" and guid(c.guid) and officialSide(c.faction)
end
local kinds={open_item=true,pickup=true,travel=true,enter=true,objectives=true,turnin=true,scout=true}
local routes={verified=true,scene=true,unknown=true,blocked=true,none=true}
local stages={expedition=true,prep=true,run=true,bag_start=true}
local states={actionable=true,blocked=true,preview=true}
local function publishedPayout(step)
    return step=="after_outdoor_quest" or step=="after_dungeon_quest" or step=="observed_ready_turnin"
end
local function reward(c,e)
    local r={available=n(e.available) and e.available or 0,
        reportedXP=n(e.reportedXP) and e.reportedXP or 0,estimatedXP=n(e.estimatedXP) and e.estimatedXP or 0,
        unknownRewards=n(e.unknownRewards) and e.unknownRewards or 0,scouts=n(e.scouts) and e.scouts or 0,
        rewardScope=publishedPayout(e.rewardScope) and e.rewardScope or nil}
    if not r.rewardScope then r.reportedXP,r.estimatedXP,r.unknownRewards=0,0,max(1,r.unknownRewards) end
    if n(c.xp) and id(c.xpMax) and c.xp<c.xpMax then
        r.xpToLevel=c.xpMax-c.xp
        if r.reportedXP>=r.xpToLevel then r.coversNextLevel=true end
    end
    return r
end
-- Cost is for the exact first pickup only. A transport hint, range,
-- remembered waypoint, or one verified walking leg is not a door-to-door cost.
local function firstPickupCost(c,p,first)
    local t=type(c.pickupTravel)=="table" and c.pickupTravel[p.id]
    local o=type(c.origin)=="table" and c.origin
    if type(t)~="table" or not o or first.routeEvidence~="scene" or first.kind~="pickup" or not first.actionable
        or not first.x or not first.actor or not first.questID or c.inInstance~=false or c.onTaxi~=false
        or t.scope~="complete_first_pickup" or t.completed~=true or t.waitsIncluded~=true
        or not (t.mode=="walking" or t.mode=="multimodal")
        or not (t.owner==c.owner and t.guid==c.guid and t.faction==c.faction and t.level==c.level)
        or not (id(o.mapID) and o.mapID==c.rawMapID and t.fromMap==o.mapID and coordinate(o.x) and coordinate(o.y)
            and t.fromX==o.x and t.fromY==o.y)
        or not (t.mapID==first.mapID and t.x==first.x and t.y==first.y and t.actor==first.actor and t.questID==first.questID) then return end
    if not (finite(t.seconds,7200) and finite(t.at,2147483647) and finite(c.now,2147483647)
        and c.now>=t.at and c.now-t.at<=5) then return end
    return t.seconds
end
-- Measured packed-grid approaches are not door-to-door trip times. The
-- walking route may terminate at the centre of the tested NPC's cell.
local approachSources=setmetatable({},{__mode="k"})
local function firstPickupApproach(c,p,first)
    local evidence=c.pickupApproaches
    if type(evidence)~="table" or not approachSources[evidence] then return end
    local q=evidence.costs[p.id]
    if q and first.actionable and first.kind=="pickup" and first.routeEvidence=="scene"
        and first.questID==q.questID and first.actor==q.actor and first.mapID==q.map and first.x==q.x and first.y==q.y then
        return q.yards
    end
end
local function normalize(context,p)
    if type(p)~="table" or not (p.kind=="outdoor" or p.kind=="dungeon" or p.kind=="bag") or not stages[p.stage]
        or not text(p.id) or not text(p.title) or type(p.steps)~="table" or type(p.evidence)~="table"
        or not states[p.disposition] or not (p.kind=="outdoor" and p.stage=="expedition"
            or p.kind=="dungeon" and (p.stage=="prep" or p.stage=="run") or p.kind=="bag" and p.stage=="bag_start") then return end
    local steps={}
    for i=1,min(8,#p.steps) do
        local s=p.steps[i]
        if type(s)~="table" or not kinds[s.kind] or not text(s.title) then return end
        local copy={kind=s.kind,title=s.title,detail=text(s.detail),actor=text(s.actor),questID=id(s.questID) and s.questID or nil,
            mapID=id(s.mapID) and s.mapID or nil,itemID=id(s.itemID) and s.itemID or nil,routeEvidence=routes[s.routeEvidence] and s.routeEvidence or "unknown",
            actionable=s.actionable==true and not s.prerequisiteUnknown}
        if copy.mapID and (copy.routeEvidence=="scene" or copy.routeEvidence=="verified")
            and ordinary(s.x) and type(s.x)=="number" and s.x>0 and s.x<1
            and ordinary(s.y) and type(s.y)=="number" and s.y>0 and s.y<1 then copy.x,copy.y=s.x,s.y end
        steps[i]=copy
    end
    if #steps==0 then return end
    local e=reward(context,p.evidence)
    local blockers={}
    for _,b in ipairs(type(p.blockers)=="table" and p.blockers or {}) do
        if text(b) and #blockers<6 then blockers[#blockers+1]=b end
    end
    local r=type(p.readiness)=="table" and p.readiness or {}
    local ready={party=(r.party=="formed" or r.party=="not_formed" or r.party=="ready" or r.party=="raid") and r.party or "unknown",
        entry=(r.entry=="verified" or r.entry=="blocked") and r.entry or "unknown",
        travel=(r.travel=="here" or r.travel=="accessible" or r.travel=="blocked") and r.travel or "unknown"}
    local first=steps[1]
    ready.upperAccessCheck=p.stage=="prep" and get(AT.IsLevelingUpperBlackrockPrep,first.questID,
        type(p.token)=="table" and p.token.placeID or p.id:match("^(.*):%d+$"))==true or nil
    local action=p.disposition=="actionable" and first.actionable and e.available>0
    if first.kind=="pickup" or first.kind=="open_item" then
        if context.slots==0 then action=false;blockers[#blockers+1]="Free a quest-log slot before picking it up."
        elseif not id(context.slots) then action=false;blockers[#blockers+1]="Quest-log space is not readable." end
    end
    if p.stage=="bag_start" then
        local t=p.token
        local exact=type(t)=="table" and t.method=="native_bag_item" and t.owner==context.owner
            and t.guid==context.guid and t.faction==context.faction and t.mapID==context.mapID and t.rawMapID==context.rawMapID
            and t.level==context.level and context.bagFlavor==true and t.itemID==first.itemID and t.questID==first.questID and first.routeEvidence=="none"
            and first.kind=="open_item" and first.itemID and first.questID and not first.mapID and not first.x
            and context.inInstance==false and context.onTaxi==false
        if not exact then return end
    elseif p.stage=="prep" then
        -- C1 can offer a genuine current-chart pickup. A remote lead
        -- is not an instruction to set out or proof of a passable route.
        action=action and context.inInstance==false and first.kind=="pickup" and first.mapID==context.mapID and first.routeEvidence=="scene"
            and first.actor~=nil and first.questID~=nil and first.x~=nil
    elseif p.stage=="run" then
        -- The provider may document a genuinely entered instance later.
        -- A manually chosen run is required, not inferred from headcount.
        action=action and context.dungeonIntent=="run" and context.inInstance==true and context.raid==false
            and id(context.partyCount) and context.partyCount==5 and ready.party=="ready" and ready.entry=="verified"
            and first.mapID==context.mapID and id(p.mapID) and p.mapID==context.mapID
    end
    if ready.travel=="blocked" then action=false end
    first.actionable=not not action
    -- Future steps remain previews. Buying in to a plan is not a
    -- substitute for state-specific acceptance, entry or turn-in proof.
    for i=2,#steps do steps[i].actionable=false end
    local h=type(p.horizon)=="table" and p.horizon
    local horizon=action and p.kind=="outdoor" and h and {
        confirmed=id(h.confirmed) and h.confirmed or 0,
        reported=id(h.reported) and h.reported or 0,
        fullyReported=h.fullyReported==true,
        workload=finite(h.workload,1000000000) and h.workload or 0,
        onCurrentChart=first.mapID==context.mapID,
        completionWindow=id(h.completionWindow) and h.completionWindow<=14400 and h.completionWindow or nil,
        workTravel=steps[2] and steps[2].kind=="objectives" and steps[2].mapID
            and steps[2].mapID==p.mapID and steps[2].mapID~=first.mapID or nil,
        firstPickupSeconds=firstPickupCost(context,p,first),
        firstPickupYards=firstPickupApproach(context,p,first),
    } or nil
    return {kind=p.kind,stage=p.stage,id=p.id,title=p.title,mapID=id(p.mapID) and p.mapID or first.mapID,
        disposition=action and "actionable" or p.disposition=="blocked" and "blocked" or "preview",
        evidence=e,steps=steps,blockers=blockers,readiness=ready,horizon=horizon,
        provenance=type(p.provenance)=="table" and p.provenance or text(p.provenance) or {},token=p.token,
        sourceRank=type(p.sourceRank)=="number" and n(p.sourceRank) and p.sourceRank or 999}
end
local function priority(p)
    if p.disposition=="actionable" then
        if p.stage=="run" then return 5 end
        return p.kind=="outdoor" and 4 or p.kind=="dungeon" and 3 or 2.5
    end
    return p.disposition=="preview" and 2 or 1
end
-- Short-horizon advice is deliberately separate from the original
-- sustained zone rank. Require comparable native offer cohorts with no
-- unknown, estimated, or group-deferred rewards muddling the comparison.
local function comparableOutdoor(base,p)
    if not (base and p and base.horizon and p.horizon and p~=base) then return end
    local a,b=base.horizon,p.horizon
    if not (a.fullyReported and b.fullyReported and a.workload>0 and b.workload>=a.workload*.60
        and a.confirmed>=1 and b.confirmed>=math.ceil(a.confirmed*.75)
        and a.reported>=base.evidence.reportedXP and b.reported>=p.evidence.reportedXP
        and b.reported>=a.reported*.80 and base.evidence.reportedXP>0 and p.evidence.reportedXP>0
        and base.evidence.rewardScope=="after_outdoor_quest" and p.evidence.rewardScope=="after_outdoor_quest"
        and base.evidence.estimatedXP==0 and p.evidence.estimatedXP==0
        and base.evidence.unknownRewards==0 and p.evidence.unknownRewards==0) then return end
    local at,bt=a.firstPickupSeconds,b.firstPickupSeconds
    local ay,by=a.firstPickupYards,b.firstPickupYards
    local paired,walk=at~=nil and bt~=nil,ay~=nil and by~=nil
    local coverage=p.evidence.coversNextLevel and not base.evidence.coversNextLevel
    if coverage then
        if p.horizon.completionWindow then
            -- Even two measured trips to quest givers do not establish that
            -- this pickup and the later objectives can fit its quest clock.
            return "reported_payout_unchecked",false
        end
        if base.horizon.workTravel or p.horizon.workTravel then
            -- A short approach to a giver is not a short trip to the first
            -- reward when the documented objectives require another chart.
            return "reported_payout_unchecked",false
        end
        if paired and bt<=at+15 or not paired and walk and by<=ay-30 then
            return "first_reported_payout",true,paired and at,paired and bt,walk and ay,walk and by
        elseif not paired and not walk and a.onCurrentChart and b.onCurrentChart then
            return "first_reported_payout",true
        end
        -- Still a useful reward choice. Two unknown remote trips cannot
        -- stand in for paired times, nor can a longer known walking leg.
        return walk and "reported_payout_walk" or paired and "reported_payout_time" or "reported_payout_unchecked",
            false,paired and at,paired and bt,walk and ay,walk and by
    end
    if not (base.horizon.workTravel or p.horizon.workTravel or p.horizon.completionWindow)
        and p.evidence.coversNextLevel==base.evidence.coversNextLevel
        and p.evidence.reportedXP>=base.evidence.reportedXP then
        if paired and bt<=at*.75 and at-bt>=30 then return "first_pickup_travel",true,at,bt end
        if not paired and walk and by<=ay*.75 and ay-by>=60 then
            return "first_pickup_approach",true,nil,nil,ay,by
        end
    end
end

local function chooseNextOutdoor(admitted)
    local base=admitted[1]
    if not (base and base.horizon) then return end
    local optional
    for i=2,min(4,#admitted) do
        local nextPlan=admitted[i]
        local basis,promote,a,b,ay,by=comparableOutdoor(base,nextPlan)
        if basis then
            local comparison={basis=basis,referenceID=base.id,referenceTitle=base.title,
                reference=base,candidate=nextPlan,alternativeID=nextPlan.id,
                recommendedID=promote and nextPlan.id or base.id,firstPayoutXP=nextPlan.evidence.reportedXP,
                xpToLevel=nextPlan.evidence.xpToLevel,referenceFirstPickupSeconds=a or nil,
                firstPickupSeconds=b or nil,referenceFirstPickupYards=ay or nil,firstPickupYards=by or nil}
            if promote then
                table.remove(admitted,i)
                table.insert(admitted,1,nextPlan)
                return comparison
            end
            optional=optional or comparison
        end
    end
    return optional
end
local prepMethods={map_offer=true,gossip=true,greeting=true,detail=true}
local function prepIdentity(context,p)
    local t=p and p.token
    local s=p and p.steps[1]
    if type(t)~="table" or p.stage~="prep" or p.disposition~="actionable" or p.readiness.upperAccessCheck or not s
        or t.owner~=context.owner or t.guid~=context.guid or t.faction~=context.faction or t.level~=context.level
        or not id(t.entity) or not id(t.questID) or not prepMethods[t.method] or not text(t.placeID)
        or s.questID~=t.questID or s.actor~=t.actor or s.mapID~=t.mapID
        or s.x~=t.x or s.y~=t.y or not coordinate(t.x) or not coordinate(t.y) then return end
    return t
end

-- Input is observation, not a capability. Decisions are stateless: the
-- same inputs return the same reason and ordering without a saved plan.
function AT.DecideLevelingActivity(context,candidates)
    local out={alternatives={},ranked={},bags={},prepOptions={},reasonCode="waiting",reason="Waiting for current character evidence."}
    if not validCharacter(context) then
        if type(context)=="table" and context.level==60 then out.reasonCode,out.reason="capped","Level cap reached." end
        return out
    end
    local admitted,unique={},{}
    for _,p in ipairs(type(candidates)=="table" and candidates or {}) do
        local nextPlan=normalize(context,p)
        if nextPlan and (nextPlan.kind~="dungeon" or context.dungeons==true) and not unique[nextPlan.id] then
            unique[nextPlan.id]=true
            admitted[#admitted+1]=nextPlan
            if nextPlan.stage=="prep" and nextPlan.disposition=="actionable" and type(p.sameContact)=="table" then
                local t=prepIdentity(context,nextPlan)
                local seen,options={},{}
                for i=1,t and min(3,#p.sameContact) or 0 do
                    local alt=normalize(context,p.sameContact[i])
                    local u=prepIdentity(context,alt)
                    if u and t.entity==u.entity and t.actor==u.actor and t.placeID==u.placeID and t.mapID==u.mapID
                        and t.x==u.x and t.y==u.y and t.questID~=u.questID and alt.id~=nextPlan.id and not seen[u.questID] then
                        options[#options+1]=alt;seen[u.questID]=true
                    end
                end
                -- Larger stated payouts belong to their own alternatives.
                -- They do not change the world winner or imply less play time.
                table.sort(options,function(a,b)
                    if a.evidence.reportedXP~=b.evidence.reportedXP then return a.evidence.reportedXP>b.evidence.reportedXP end
                    return a.id<b.id
                end)
                if #options>0 then out.prepOptions[nextPlan.id]=options end
            end
        end
    end
    table.sort(admitted,function(a,b)
        local aa,bb=priority(a),priority(b)
        if aa~=bb then return aa>bb end
        if a.stage==b.stage and a.stage=="prep" then
            if a.evidence.coversNextLevel~=b.evidence.coversNextLevel then return a.evidence.coversNextLevel==true end
            if a.evidence.reportedXP~=b.evidence.reportedXP then return a.evidence.reportedXP>b.evidence.reportedXP end
        end
        if a.sourceRank~=b.sourceRank then return a.sourceRank<b.sourceRank end
        if a.steps[1].questID~=b.steps[1].questID then return (a.steps[1].questID or 0)<(b.steps[1].questID or 0) end
        return a.id<b.id
    end)
    out.comparison=chooseNextOutdoor(admitted)
    for _,p in ipairs(admitted) do
        if p.kind=="bag" and #out.bags<25 then out.bags[#out.bags+1]=p end
    end
    for i=1,min(8,#admitted) do out.ranked[i]=admitted[i] end
    local first=admitted[1]
    if first and first.disposition=="actionable" then out.winner=first end
    if not out.winner then
        out.reasonCode,out.reason="no_action","No next action has enough current evidence. You can inspect verified leads."
    elseif out.comparison then
        local c=out.comparison
        out.reasonCode=c.basis
        if c.basis=="first_reported_payout" then
            out.reason=c.firstPickupYards and "Shorter checked walk to the first pickup; the reward covers the level after hand-in. No trip ETA."
                or ("One quest reward covers the %d XP to level, after turn-in. %s is the longer plan."):format(c.xpToLevel,c.referenceTitle)
        elseif c.basis=="reported_payout_unchecked" then
            out.reason=c.candidate.horizon.completionWindow
                and "The timed quest could cover the next level after hand-in. Finishing within its time limit is not verified."
                or "One alternative could cover the next level after hand-in. Travel times aren't verified; the zone plan stays first."
        elseif c.basis=="reported_payout_walk" then
            out.reason="The alternative could cover the level after hand-in. Checked walking approaches exclude travel ETA and quest time."
        elseif c.basis=="reported_payout_time" then
            out.reason="The alternative could cover the level after hand-in, but its checked first trip is longer."
        elseif c.basis=="first_pickup_approach" then
            out.reason="Shorter checked walk to the first pickup. This is not a trip ETA or quest completion time."
        else
            out.reason=("Verified first pickup is closer in travel time. %s is the longer plan."):format(c.referenceTitle)
        end
    elseif first.stage=="bag_start" then
        out.reasonCode,out.reason="bag_start","Open the verified quest-starting item in your bags. No travel is needed to start."
    elseif first.stage=="prep" then
        out.reasonCode,out.reason="local_prep","A local dungeon quest is ready to pick up; entry and group readiness are separate."
    elseif first.stage=="run" then
        out.reasonCode,out.reason="verified_run","Your selected run is ready in the current instance."
    else
        out.reasonCode,out.reason="outdoor_confirmed","Start with confirmed outdoor work. Dungeon preparation is a separate choice."
    end
    -- Expose a different activity kind first, even when many variants of
    -- one expedition would otherwise crowd out a real second choice.
    if out.winner then
        for _,p in ipairs(admitted) do
            if p.kind~=out.winner.kind and p.kind~="bag" then out.alternatives[1]=p;break end
        end
    end
    for _,p in ipairs(admitted) do
        if p~=out.winner and p~=out.alternatives[1] and #out.alternatives<2 and p.kind~="bag" then
            out.alternatives[#out.alternatives+1]=p
        end
    end
    return out
end

local function foreverBagSchema()
    if type(GetBuildInfo)~="function" then return false end
    local ok,version,_,_,interface=pcall(GetBuildInfo)
    return ok and ordinary(version) and ordinary(interface) and type(version)=="string"
        and version:match("^1%.60%.%d+$")~=nil and id(interface) and interface>=16000 and interface<16100
end
function AT.ReadLevelingActivityContext(snapshot)
    if type(snapshot)~="table" then return {} end
    local live=get(UnitLevel,"player")
    if not id(live) or live~=snapshot.level then return {} end
    if live==60 then return {level=60} end
    local raw=get(C_Map and C_Map.GetBestMapForUnit,"player")
    if not id(raw) or raw~=snapshot.rawPlayerMap then return {} end
    local party=get(GetNumGroupMembers)
    return {level=live,mapID=snapshot.currentMap,rawMapID=raw,guid=guid(get(UnitGUID,"player")),owner=AT.char,
        faction=get(UnitFactionGroup,"player"),slots=get(AT.GetLevelGuideFreeSlots,C_QuestLog,snapshot),
        xp=get(UnitXP,"player"),xpMax=get(UnitXPMax,"player"),partyCount=n(party) and party or nil,
        raid=get(IsInRaid),inInstance=get(IsInInstance),onTaxi=get(UnitOnTaxi,"player"),bagFlavor=foreverBagSchema(),dungeons=true}
end

local function walkScene(c)
    local db,maps=AT.db,C_Map
    if not (validCharacter(c) and db and db.enabled~=false and db.showQuestRoute~=false
        and c.owner==AT.char and c.guid==get(UnitGUID,"player") and c.level==get(UnitLevel,"player")
        and c.faction==get(UnitFactionGroup,"player") and c.rawMapID==c.mapID
        and c.mapID==get(maps and maps.GetBestMapForUnit,"player") and get(IsInInstance)==false
        and get(IsIndoors)==false and get(UnitOnTaxi,"player")==false
        and get(IsSwimming)~=true and get(IsFlying)~=true and get(InCombatLockdown)~=true
        and not get(AT.GetWalkingTravelSuspension)) then return end
    local info=get(maps.GetMapInfo,c.mapID)
    if type(info)~="table" or not ordinary(info.mapType) or info.mapType~=3 then return end
    local p=get(maps.GetPlayerMapPosition,c.mapID,"player")
    if not p then return end
    local ok,x,y=pcall(function() return p:GetXY() end)
    if ok and coordinate(x) and coordinate(y) then
        local pos,pz,pw
        if type(UnitPosition)=="function" then
            local read,_,_,z,world=pcall(UnitPosition,"player")
            if read and ordinary(z) and type(z)=="number" and z==z and math.abs(z)<100000 and n(world) then
                pos,pz,pw=true,z,world
            end
        end
        return {map=c.mapID,x=x,y=y,knownFloor=pos,z=pz,world=pw}
    end
end
local function physical(p)
    if not (p and id(p.map) and coordinate(p.x) and coordinate(p.y) and type(CreateVector2D)=="function"
        and C_Map and type(C_Map.GetWorldPosFromMapPos)=="function") then return end
    local ok,w,x,y=pcall(function()
        local world,coords=C_Map.GetWorldPosFromMapPos(p.map,CreateVector2D(p.x,p.y))
        local a,b=coords:GetXY()
        return world,a,b
    end)
    if ok and n(w) and ordinary(x) and ordinary(y) and type(x)=="number" and x==x and math.abs(x)<100000
        and type(y)=="number" and y==y and math.abs(y)<100000 then return {world=w,x=x,y=y} end
end
local function physicalGap(a,b)
    if not a or not b or a.world~=b.world then return math.huge end
    return (a.x-b.x)^2+(a.y-b.y)^2
end
local function approachTarget(plan)
    local s=plan and plan.steps[1]
    if plan and plan.kind=="outdoor" and plan.disposition=="actionable" and s
        and s.kind=="pickup" and s.actionable and s.routeEvidence=="scene" and id(s.questID) and text(s.actor)
        and id(s.mapID) and coordinate(s.x) and coordinate(s.y) then
        return {id=plan.id,questID=s.questID,actor=s.actor,map=s.mapID,x=s.x,y=s.y}
    end
end
-- Cheap admission only. Do not acquire an atlas provider or start a route
-- unless the player explicitly asks to compare both short dry approaches.
function AT.LevelingApproachRequest(c,comparison)
    if type(AT.GetBundledWalkingAPI)~="function" or not comparison then return end
    local origin=walkScene(c)
    local a,b=approachTarget(comparison.reference),approachTarget(comparison.candidate)
    local o=physical(origin)
    if not (o and a and b and a.id~=b.id) then return end
    local x,y=physical(a),physical(b)
    local ax,bx=physicalGap(o,x),physicalGap(o,y)
    if ax<20^2 or bx<20^2 or ax>1250^2 or bx>1250^2 or physicalGap(x,y)<25^2 then return end
    return {context=c,origin=origin,worldPoint=o,targets={a,b},physical={x,y}}
end
local function freshApproach(c,request)
    local old,original=request.context,request.origin
    if not (c and old and old.owner==c.owner and old.guid==c.guid and old.faction==c.faction and old.level==c.level) then return end
    local origin=walkScene(c)
    return origin and origin.map==original.map and origin.knownFloor==original.knownFloor and origin.world==original.world
        and (not origin.knownFloor or math.abs(origin.z-original.z)<=1)
        and physicalGap(request.worldPoint,physical(origin))<=.5^2
end
function AT.LevelingApproachesFor(c,evidence)
    local stamp=evidence and approachSources[evidence]
    local now=get(GetTime)
    if stamp and finite(now,2147483647) and finite(stamp.at,2147483647) and now>=stamp.at and now-stamp.at<=12
        and freshApproach(c,stamp.request) then return evidence end
end
function AT.CheckLevelingWalkApproaches(request,visible,report)
    if not request or not visible() or not freshApproach(request.context,request) then return end
    local started=get(GetTime)
    if not finite(started,2147483647) then return end
    local active,stop,done,costs=0,nil,false,{}
    local function finish(ok,quiet)
        if done then return end
        done=true
        if stop then pcall(stop) end
        if quiet then return end
        if ok then
            local evidence={costs=costs}
            approachSources[evidence]={request=request,at=get(GetTime)}
            report(evidence)
        else report(nil) end
    end
    local function current()
        local now=get(GetTime)
        return not done and finite(now,2147483647) and now>=started and now-started<=3
            and visible() and freshApproach(request.context,request)
    end
    local function begin(i)
        if not current() then return finish(false) end
        local target=request.targets[i]
        if not target then return finish(true) end
        active=i
        local api=get(AT.GetBundledWalkingAPI,request.origin,nil,target,false)
        if type(api)~="table" or api.version~=2 or not finite(api.minor,100) or api.minor<7
            or api.progressCallbacks~=true or type(api.WalkPath)~="function" then return finish(false) end
        local work=0
        local ok,cancel=pcall(api.WalkPath,"NQTLevelGuideCheck",request.origin,target,function(path)
            if active~=i or done then return end
            if not current() then return finish(false) end
            local route=ordinary(path) and type(path)=="table" and path.waypoints
            if not ordinary(route) or type(route)~="table" or #route<2 or #route>512 or path.roadAware~=false or path.targetIndex~=1
                or not text(path.navVersion) or path.navVersion~=get(api.NavVersion)
                or not finite(path.yards,1800) or path.yards<1 or path.nearbyApproach
                or physicalGap(physical(route[1]),request.worldPoint)>6^2
                or physicalGap(physical(route[#route]),request.physical[i])>6^2 then return finish(false) end
            costs[target.id]={actor=target.actor,questID=target.questID,map=target.map,x=target.x,y=target.y,yards=path.yards}
            stop=nil
            begin(i+1)
        end,function()
            work=work+1
            if work>=26 or not current() then finish(false) end
        end)
        if done or active~=i then if ok and type(cancel)=="function" then pcall(cancel) end;return end
        if not ok or type(cancel)~="function" then return finish(false) end
        stop=cancel
    end
    begin(1)
    return function()finish(false,true)end
end

local function outdoorActivity(c,a,item,sourceRank)
    if type(a)~="table" or a.kind~="zone" or not a.prospects or #a.rows<1 then return end
    if item then
        local shown
        for _,row in ipairs(a.rows) do if row==item then shown=true;break end end
        if not shown then return end
    else item=a.rows[1] end
    local src=type(a.sources)=="table" and a.sources[item.id]
    if not src or not id(item.id) or not text(item.name) then return end
    local observed=item.actionable and src.offerMap and src.quest and src.quest.journeyOffers
        and src.quest.journeyOffers[src.offerPlaceID]
    local action=observed and item.action=="pick_up" and not item.partyDeferred and src.quest.confirmed
        and not src.quest.held and not src.quest.journeyUnavailable and src.quest.status=="Pick up"
    local chart=observed and src.offerMap or a.map
    local point=observed and src.quest.levelingOfferPoints and src.quest.levelingOfferPoints[src.offerPlaceID]
    local blockers={}
    local spot=chart==c.mapID
    if not observed then blockers[1]="This is a recorded location to check, not a current offer."
    elseif item.partyDeferred then blockers[1]="Check the suggested party size before committing to these objectives."
    elseif not spot then blockers[1]="The offer is confirmed. A travel path has not been verified." end
    local workZone=observed and item.crossChartWork~=nil and item.crossChartWork==a.name and chart~=a.map and item.crossChartWork or nil
    if workZone then blockers[#blockers+1]="After pickup, objectives are in "..workZone..". Travel for that leg is unverified." end
    local confidence=observed and item.xpConfidence
    local goal=text(get(AT.GetLevelingFieldGoal,item.id))
    local e={available=a.confirmed or 0,reportedXP=confidence=="verified" and item.xp or 0,
        estimatedXP=confidence=="estimate" and item.xp or 0,
        unknownRewards=confidence~="verified" and confidence~="estimate" and 1 or 0,scouts=a.leads or 0,
        rewardScope="after_outdoor_quest"}
    return {kind="outdoor",stage="expedition",id=a.id,title=a.name,mapID=a.map,
        disposition=action and "actionable" or "preview",evidence=e,sourceRank=sourceRank or 1,
        horizon={confirmed=a.preferredCount,reported=a.preferredVerified,workload=a.preferredWork,
            completionWindow=item.completionWindow,fullyReported=a.confirmed==a.preferredCount and a.pickupUnknown==0 and a.pickupEstimated==0},
        readiness={travel=spot and "here" or "unknown",entry="unknown",party="unknown"},
        provenance={offer=observed or "recorded",reward=confidence or "unknown",history="leveling_census"},
        steps={{kind=observed and "pickup" or "scout",actionable=action,
            title=(observed and "Pick up " or "Check for ")..item.name,
            detail=item.giver and ((observed and "Quest giver: " or "Recorded contact: ")..item.giver) or nil,
            questID=item.id,actor=item.giver,mapID=chart,routeEvidence=observed and "scene" or "unknown",
            x=type(point)=="table" and point.x or nil,y=type(point)=="table" and point.y or nil},
            {kind="objectives",title=workZone and ("Do the objectives in "..workZone) or "Complete the objectives",
                detail=goal,mapID=workZone and a.map or nil,routeEvidence="unknown"},
            {kind="turnin",title="Turn it in for the quest reward",routeEvidence="unknown"}},
        blockers=blockers,token={owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,mapID=chart,
            placeID=a.id,questID=item.id,actor=item.giver,method=observed}}
end
-- Item starts offer a real action from the player's bags, not a route or
-- evidence about where its objectives, attunement, or eventual reward are.
-- Reuse the proven native bag census; never add these payouts to a zone.
function AT.CollectLevelingBagActivities(snapshot,c)
    local out={}
    local carried=snapshot and snapshot.carriedStarts
    local stamp=snapshot and snapshot.levelingOfferIdentity
    if not (validCharacter(c) and c.bagFlavor==true and c.inInstance==false and c.onTaxi==false and type(stamp)=="table"
        and stamp.owner==c.owner and stamp.guid==c.guid and stamp.faction==c.faction
        and stamp.rawMapID==c.rawMapID and stamp.level==c.level and type(carried)=="table" and next(carried)
        and snapshot.currentPlaceID=="zone:"..c.mapID) then return out end
    local seen={}
    for _,place in ipairs(snapshot.places or {}) do
        for _,q in ipairs(place.quests or {}) do
            local item=carried[q.id]
            local record=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
            if not seen[q.id] and id(q.id) and id(item) and type(record)=="table" and id(record[1]) and c.level>=record[1]
                and q.journeyCarriedStartItem==item and not q.journeyUnlistedBag and q.held~=true
                and q.confirmed==true and q.status=="Pick up" and q.availableHere==true and q.eligible==true
                and not q.lowXP and not q.locked and not q.journeyUnavailable and not q.levelingReputationDelay
                and q.journeyOffers and q.journeyOffers[snapshot.currentPlaceID]=="carried_item"
                and text(q.name) and (place.kind=="zone" or place.kind=="dungeon") then
                seen[q.id]=true
                local itemName=text(get(C_Item and C_Item.GetItemNameByID,item)) or text(get(GetItemInfo,item))
                    or text(AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[item]) or ("item #"..item)
                local ready=id(c.slots)
                local reward=id(q.exactXP) and q.exactXP or 0
                local goal=text(get(AT.GetLevelingFieldGoal,q.id))
                local dungeon=place.kind=="dungeon"
                out[#out+1]={kind="bag",stage="bag_start",id="bag:"..q.id..":"..item,title=q.name,
                    disposition=ready and "actionable" or "blocked",sourceRank=q.id,
                    evidence={available=ready and 1 or 0,reportedXP=reward,unknownRewards=reward==0 and 1 or 0,
                        rewardScope=dungeon and "after_dungeon_quest" or "after_outdoor_quest"},
                    provenance={offer="native_bag_item",reward=reward>0 and "verified" or "unknown"},
                    steps={{kind="open_item",title=itemName,detail=ready and "Use this item in your bags to open the quest."
                        or "This item starts a quest once there is room in your quest log.",
                        questID=q.id,itemID=item,actionable=ready,routeEvidence="none"},
                        {kind="objectives",title="Review the objectives after accepting",detail=goal or "Read the quest in your quest log.",routeEvidence="unknown"},
                        {kind="turnin",title="Complete the quest before collecting XP",detail=dungeon
                            and "This is not a verification of dungeon entry or party readiness." or nil,routeEvidence="unknown"}},
                    token={owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,mapID=c.mapID,rawMapID=c.rawMapID,
                        placeID=snapshot.currentPlaceID,questID=q.id,itemID=item,method="native_bag_item"}}
            end
        end
    end
    return out
end

-- Optional one-quest hand-in, kept outside every area's prospect cohort.
-- A static quest endpoint is not proof of the live actor, route or payout.
-- Require a stock ready marker, signed NPC identity and stable player chart.
local function payoutField(row,k)
    if ordinary(row) and type(row)=="table" then
        local v=row[k]
        if ordinary(v) then return v end
    end
end
local function payoutScope(c,s)
    local stamp=type(s)=="table" and s.levelingOfferIdentity
    return validCharacter(c) and c.bagFlavor and c.inInstance==false and c.onTaxi==false
        and c.mapID==c.rawMapID and type(stamp)=="table" and stamp.owner==c.owner and stamp.guid==c.guid
        and stamp.rawMapID==c.rawMapID and stamp.level==c.level and stamp.faction==c.faction
        and s.currentPlaceID=="zone:"..c.mapID
end
local function signedRecipient(quest,map,x,y,actor,side)
    local entity
    local db=AT.NQTDB or {}
    if db.RoamingTurnInIdentities and db.RoamingTurnInIdentities[quest] then return end
    for _,rows in ipairs({AT.ObservedQuestTurnIns or {},db.VerifiedCompletionTurnIns or {},
        AT.ForeverVerifiedEndpointReferences or {},AT.ForeverSupplementalTurnInReferences or {}}) do
        for _,r in ipairs(rows[quest] or {}) do
            if (r[6]==side or r[6]==0) and r[1]==map and coordinate(r[2]) and coordinate(r[3])
                and math.abs(r[2]-x)+math.abs(r[3]-y)<=.003 then
                if r[4]~=1 or not id(r[5]) or r[7]~=actor or entity and r[5]~=entity then return end
                entity=r[5]
            end
        end
    end
    return entity
end
function AT.CollectLevelingPayoutSources(s,c)
    local out={}
    if not payoutScope(c,s) or type(s.capturedPOIs)~="function" then return out end
    local rows=get(s.capturedPOIs,c.mapID)
    if type(rows)~="table" then return out end
    local spots={}
    for _,r in ipairs(rows) do
        local q=payoutField(r,"questID")
        if id(q) and payoutField(r,"isQuestStart")==false and payoutField(r,"inProgress")==false then
            local x,y=payoutField(r,"x"),payoutField(r,"y")
            local prev=spots[q]
            if payoutField(r,"mapID")==c.mapID and payoutField(r,"isMapIndicatorQuest")==false
                and payoutField(r,"childDepth")==0 and coordinate(x) and coordinate(y) and prev~=false
                and (not prev or prev.x==x and prev.y==y) then spots[q]={x=x,y=y}
            else spots[q]=false end
        end
    end
    if not next(spots) then return out end
    local seen={}
    local side=c.faction=="Alliance" and 1 or 2
    for _,place in ipairs(s.places or {}) do
        for _,q in ipairs(place.quests or {}) do
            local point=spots[q.id]
            if point and not seen[q.id] and q.held and q.confirmed and q.status=="Turn in"
                and not q.lowXP and not q.journeyActiveRepeat and not q.journeyFailed and not q.journeyUnavailable
                and not q.waitingForWool and not q.waitingForSilk and id(q.exactXP) and text(q.name) then
                local m,actor,x,y=AT.GetLevelGuideReadyHandoff(q,c.mapID,s)
                if m==c.mapID and text(actor) and x==point.x and y==point.y then
                    local entity=signedRecipient(q.id,m,x,y,actor,side)
                    if entity then
                        seen[q.id]=true
                        out[#out+1]={questID=q.id,title=q.name,actor=actor,entity=entity,mapID=m,x=x,y=y,
                            owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,rawMapID=c.rawMapID,
                            placeID=s.currentPlaceID,method="native_ready_point"}
                        if #out==8 then return out end
                    end
                end
            end
        end
    end
    return out
end
function AT.ChooseLevelingPayout(s,c,sources)
    if not payoutScope(c,s) or not (n(c.xp) and id(c.xpMax) and c.xp<c.xpMax)
        or type(sources)~="table" or #sources==0 then return end
    local Q,M=C_QuestLog,C_Map
    local pos=get(M and M.GetPlayerMapPosition,c.mapID,"player")
    if type(pos)~="table" and type(pos)~="userdata" then return end
    local ok,px,py=pcall(function()return pos:GetXY()end)
    local world,w,h=pcall(function()return M.GetMapWorldSize(c.mapID)end)
    if not (ok and world and coordinate(px) and coordinate(py) and finite(w,1000000) and finite(h,1000000)
        and w>0 and h>0) then return end
    local gap=c.xpMax-c.xp
    local eligible={}
    for _,v in ipairs(sources) do
        local q=v.questID
        local d=((v.x-px)*w)^2+((v.y-py)*h)^2
        if d<=250^2 and v.owner==c.owner and v.guid==c.guid and v.faction==c.faction and v.level==c.level
            and v.mapID==c.mapID and v.rawMapID==c.rawMapID and v.method=="native_ready_point"
            and get(Q and Q.IsOnQuest,q)==true and get(Q and Q.ReadyForTurnIn,q)==true
            and get(Q and Q.IsQuestDisabledForSession,q)==false and get(Q and Q.IsQuestFlaggedCompleted,q)==false
            and get(Q and Q.IsQuestTrivial,q)==false and get(Q and Q.IsFailed,q)~=true
            and not (c.owner.levelGuideTurnIns and c.owner.levelGuideTurnIns[q]) then
            local payout=get(Q and Q.GetQuestRewardXP,q)
            if not id(payout) then payout=get(_G.GetQuestLogRewardXP,q) end
            if id(payout) and payout>=gap then eligible[#eligible+1]={proof=v,xp=payout,distance=math.sqrt(d)} end
        end
    end
    if #eligible==0 then return end
    table.sort(eligible,function(a,b)
        if a.distance~=b.distance then return a.distance<b.distance end
        if a.xp~=b.xp then return a.xp>b.xp end
        return a.proof.questID<b.proof.questID
    end)
    local best=eligible[1]
    for i=2,#eligible do
        local alt=eligible[i]
        if alt.distance-best.distance>5 then break end
        if alt.proof.entity~=best.proof.entity or alt.proof.x~=best.proof.x or alt.proof.y~=best.proof.y then return end
    end
    local t=best.proof
    return {id="payout:"..t.questID..":"..t.entity,kind="payout",stage="ready_turnin",title=t.title,mapID=t.mapID,
        disposition="actionable",evidence={available=1,reportedXP=best.xp,estimatedXP=0,unknownRewards=0,scouts=0,
            rewardScope="observed_ready_turnin",xpToLevel=gap,coversNextLevel=true},
        steps={{kind="turnin",title=t.title,detail=("Speak with %s · %d yd direct"):format(t.actor,math.floor(best.distance+.5)),
            questID=t.questID,mapID=t.mapID,x=t.x,y=t.y,actor=t.actor,routeEvidence="scene",actionable=true}},
        blockers={"Hand in manually. No verified route; allow bag space if the reward needs it."},token=t}
end
function AT.SameLevelingPayout(before,after)
    return AT.SameLevelingActivityChoice(before,after) and before.kind=="payout"
        and before.evidence.reportedXP==after.evidence.reportedXP and before.evidence.xpToLevel==after.evidence.xpToLevel
end

-- Narrow adapter for the Leveling view. Existing outdoor rank and dungeon
-- proof providers supply distinct, auditable cohorts; no new quest scan.
function AT.BuildLevelingActivityDecision(snapshot,outdoor,activeStep,context,dungeonCandidates,bagCandidates)
    local c=context or AT.ReadLevelingActivityContext(snapshot)
    if not validCharacter(c) then return AT.DecideLevelingActivity(c,{}) end
    local candidates={}
    local p
    if type(c.outdoorOptions)=="table" then
        for i=1,min(4,#c.outdoorOptions) do
            local entry=c.outdoorOptions[i]
            if type(entry)=="table" then
                p=outdoorActivity(c,entry.area,entry.step,i)
                if p then candidates[#candidates+1]=p end
            end
        end
    else
        p=outdoorActivity(c,outdoor,activeStep)
        if p then candidates[1]=p end
    end
    if dungeonCandidates==nil and type(AT.CollectLevelingDungeonActivities)=="function" then
        dungeonCandidates=AT.CollectLevelingDungeonActivities(snapshot,c)
    end
    for _,plan in ipairs(type(dungeonCandidates)=="table" and dungeonCandidates or {}) do candidates[#candidates+1]=plan end
    local bags=bagCandidates or AT.CollectLevelingBagActivities(snapshot,c)
    for _,plan in ipairs(bags) do candidates[#candidates+1]=plan end
    return AT.DecideLevelingActivity(c,candidates)
end
-- Check the entire exact stage identity after the user explicitly clicks
-- and the caller reads fresh evidence. Never reinterpret a stale click.
function AT.SameLevelingActivityChoice(before,after)
    if type(before)~="table" or type(after)~="table" or before.id~=after.id
        or before.stage~=after.stage or before.kind~=after.kind or before.disposition~="actionable"
        or after.disposition~="actionable" then return false end
    local a,b=before.token,after.token
    if type(a)~="table" or type(b)~="table" or type(a.owner)~="table" or not guid(a.guid)
        or not id(a.questID) or not id(a.mapID) or not text(a.placeID) then return false end
    for _,key in ipairs({"owner","guid","faction","level","mapID","rawMapID","placeID","questID","itemID","actor","entity","method","x","y"}) do
        if a[key]~=b[key] then return false end
    end
    local x,y=before.steps and before.steps[1],after.steps and after.steps[1]
    return x and y and x.actionable==true and y.actionable==true and x.kind==y.kind
        and x.questID==y.questID and x.itemID==y.itemID and x.mapID==y.mapID and x.actor==y.actor and x.x==y.x and x.y==y.y or false
end
