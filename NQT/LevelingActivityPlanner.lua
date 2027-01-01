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
        dungeonOffers=n(e.dungeonOffers) and e.dungeonOffers or nil,
        reportedXP=n(e.reportedXP) and e.reportedXP or 0,estimatedXP=n(e.estimatedXP) and e.estimatedXP or 0,
        unknownRewards=n(e.unknownRewards) and e.unknownRewards or 0,scouts=n(e.scouts) and e.scouts or 0,
        reportedZeroRewards=id(e.reportedZeroRewards) and id(e.available) and min(e.reportedZeroRewards,e.available) or 0,
        rewardScope=publishedPayout(e.rewardScope) and e.rewardScope or nil}
    if not r.rewardScope then r.reportedXP,r.estimatedXP,r.reportedZeroRewards,r.unknownRewards=0,0,0,max(1,r.unknownRewards) end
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
    ready.prepAboveBand=p.kind=="dungeon" and p.stage=="prep" and r.prepAboveBand==true or nil
    ready.prepBelowBand=p.kind=="dungeon" and p.stage=="prep" and r.prepBelowBand==true or nil
    if ready.prepAboveBand and ready.prepBelowBand then return end
    local action=p.disposition=="actionable" and first.actionable and e.available>0
    -- A current quest offer is still useful preview evidence while the
    -- player is in a taxi or instance. It is not proof they can start
    -- an outdoor pickup now. Require an ordinary, current world state
    -- on both the initial decision and subsequent click revalidation.
    if action and first.kind=="pickup" and (p.stage=="expedition" or p.stage=="prep") then
        local outside=ordinary(context.inInstance) and context.inInstance==false
        local grounded=ordinary(context.onTaxi) and context.onTaxi==false
        if not outside or not grounded then
            action=false
            if ordinary(context.onTaxi) and context.onTaxi==true then
                blockers[#blockers+1]="Finish the flight before starting this pickup."
            elseif ordinary(context.inInstance) and context.inInstance==true then
                blockers[#blockers+1]="Leave the instance before starting this pickup."
            else
                blockers[#blockers+1]="Current travel status is not readable; this is a preview."
            end
        end
    end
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
        local t=p.token
        local direct=type(t)=="table" and t.inPerson==true
        local witnessed=direct and context.aboveBandDungeonPrep~=false and not (ready.prepAboveBand or ready.prepBelowBand)
            and context.onTaxi==false and context.raid==false and first.routeEvidence=="none"
            and first.x==nil and first.y==nil and t.x==nil and t.y==nil
            and (t.method=="detail" and t.menuLevel==nil
                or (t.method=="gossip" or t.method=="greeting") and id(t.menuLevel) and e.reportedXP>0
                    and t.exactPickupXP==e.reportedXP and e.estimatedXP==0 and e.unknownRewards==0)
            and t.owner==context.owner and t.guid==context.guid and t.level==context.level
            and t.faction==context.faction and t.mapID==context.mapID and t.rawMapID==context.rawMapID
            and t.rawMapID==t.mapID and t.questID==first.questID and t.actor==first.actor and id(t.entity)
            and text(t.actorGUID) and tonumber(t.actorGUID:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==t.entity
            and e.available==1 and e.rewardScope=="after_dungeon_quest"
        action=action and context.inInstance==false and first.kind=="pickup" and first.mapID==context.mapID
            and first.actor~=nil and first.questID~=nil
            and (witnessed or not direct and first.routeEvidence=="scene" and first.x~=nil)
        if ready.prepAboveBand or ready.prepBelowBand then
            local t=p.token
            -- This is one current paying quest, not a scored dungeon run.
            if not (action and context.aboveBandDungeonPrep==true and context.onTaxi==false
                and type(t)=="table" and t.prepAboveBand==ready.prepAboveBand and t.prepBelowBand==ready.prepBelowBand
                and t.rawMapID==context.rawMapID and t.owner==context.owner and t.guid==context.guid
                and t.level==context.level and t.faction==context.faction and id(t.entity)
                and t.questID==first.questID and t.actor==first.actor and t.mapID==first.mapID
                and t.x==first.x and t.y==first.y and e.available==1
                and e.rewardScope=="after_dungeon_quest" and e.reportedXP>0
                and e.reportedXP==t.exactPickupXP and e.estimatedXP==0 and e.unknownRewards==0
                and (not ready.prepBelowBand or id(t.minPickupLevel) and context.level>=t.minPickupLevel
                    and t.mapID==t.rawMapID
                    and (t.method=="detail" or t.earlyMenu==true and context.raid==false
                        and (t.method=="gossip" or t.method=="greeting") and text(t.actorGUID) and id(t.earlyMenuLevel)
                        and tonumber(t.actorGUID:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==t.entity))) then return end
            -- Early preparation may pay later. It is not a way to earn
            -- a level now without independent proof of dungeon readiness.
            if ready.prepBelowBand then e.coversNextLevel=nil end
        end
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
        preparedHere=h.preparedHere==true and first.mapID==context.mapID and p.mapID==context.mapID
            and first.x~=nil and context.onTaxi==false and context.inInstance==false or nil,
        preparedPoint=type(h.preparedPoint)=="table" and first.mapID==context.mapID and p.mapID==context.mapID
            and coordinate(h.preparedPoint.x) and coordinate(h.preparedPoint.y)
            and first.x==h.preparedPoint.x and first.y==h.preparedPoint.y
            and context.onTaxi==false and context.inInstance==false and h.preparedPoint or nil,
        completionWindow=id(h.completionWindow) and h.completionWindow<=14400 and h.completionWindow or nil,
        workTravel=steps[2] and steps[2].kind=="objectives" and steps[2].mapID
            and steps[2].mapID==p.mapID and steps[2].mapID~=first.mapID or nil,
        deliveryArea=text(h.deliveryArea) and steps[3] and steps[3].kind=="turnin"
            and steps[3].mapID and steps[3].mapID~=first.mapID and h.deliveryArea or nil,
        deliveryReport=h.deliveryReport==true or nil,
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
        -- A verified local dungeon pickup with a game-reported reward
        -- beats a confirmed rewardless outdoor first step, not a genuine
        -- leveling expedition. It remains prep; not a route or clear.
        if p.kind=="outdoor" then
            local e=p.evidence
            if p.stage=="expedition" and e.rewardScope=="after_outdoor_quest"
                and e.reportedXP==0 and e.estimatedXP==0 and e.unknownRewards==0
                and e.reportedZeroRewards>0 then return 3.25 end
            return 4
        end
        if p.kind=="dungeon" then
            if p.readiness.prepBelowBand then return 2.4 end
            if p.readiness.prepAboveBand then return 3.4 end
            if type(p.token)=="table" and p.token.menuLevel then return 3.35 end
            return p.stage=="prep" and p.evidence.rewardScope=="after_dungeon_quest"
                and p.evidence.reportedXP>0 and 3.5 or 3
        end
        return 2.5
    end
    return p.disposition=="preview" and 2 or 1
end
-- Short-horizon advice is deliberately separate from the original
-- sustained zone rank. Require comparable native offer cohorts with no
-- unknown, estimated, or group-deferred rewards muddling the comparison.
local function pairedOutdoorEvidence(base,p)
    if not (base and p and base.horizon and p.horizon and p~=base) then return end
    local a,b=base.horizon,p.horizon
    return a.fullyReported and b.fullyReported and a.workload>0 and b.workload>=a.workload*.60
        and a.confirmed>=1 and b.confirmed>=math.ceil(a.confirmed*.75)
        and a.reported>=base.evidence.reportedXP and b.reported>=p.evidence.reportedXP
        and b.reported>=a.reported*.80 and base.evidence.reportedXP>0 and p.evidence.reportedXP>0
        and base.evidence.rewardScope=="after_outdoor_quest" and p.evidence.rewardScope=="after_outdoor_quest"
        and base.evidence.estimatedXP==0 and p.evidence.estimatedXP==0
        and base.evidence.unknownRewards==0 and p.evidence.unknownRewards==0
end
local function comparablePreparedOutdoor(base,p)
    local a,b=base.horizon,p.horizon
    return a and b and not b.completionWindow and not b.workTravel and not b.deliveryArea
        and not a.onCurrentChart and a.deliveryArea and p.evidence.coversNextLevel==true
        and p.evidence.rewardScope=="after_outdoor_quest" and base.evidence.rewardScope=="after_outdoor_quest"
        and base.evidence.reportedXP>0
end
local function comparableOutdoor(base,p)
    if not (base and p and base.horizon and p.horizon and p~=base) then return end
    local a,b=base.horizon,p.horizon
    -- An exact nearby material payout may be the next-level choice.
    -- Keep the independently ranked longer courier and its full XP.
    if b.preparedHere and comparablePreparedOutdoor(base,p) then return "prepared_local_level",true end
    if not pairedOutdoorEvidence(base,p) then return end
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
        if a.workTravel or b.workTravel or a.deliveryArea or b.deliveryArea then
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
    if not (a.workTravel or b.workTravel or a.deliveryArea or b.deliveryArea or b.completionWindow)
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
-- Two similarly paying outdoor plans do not need a race to the next level
-- to make measuring the first pickups useful. Return this only for the
-- already-displayed pair, without reordering them or starting a route.
local function offerFirstPickupWalks(base,p)
    if not pairedOutdoorEvidence(base,p) then return end
    local a,b=base.horizon,p.horizon
    if a.completionWindow or b.completionWindow or a.workTravel or b.workTravel or a.deliveryArea or b.deliveryArea
        or p.evidence.coversNextLevel~=base.evidence.coversNextLevel or p.evidence.reportedXP<base.evidence.reportedXP
        or a.firstPickupSeconds~=nil and b.firstPickupSeconds~=nil then return end
    local ay,by=a.firstPickupYards,b.firstPickupYards
    local checked=ay~=nil and by~=nil
    return {basis=checked and "checked_first_pickup_walks" or "check_first_pickup_walks",
        reference=base,candidate=p,referenceID=base.id,alternativeID=p.id,recommendedID=base.id,
        referenceFirstPickupYards=checked and ay or nil,firstPickupYards=checked and by or nil}
end
local prepMethods={map_offer=true,gossip=true,greeting=true,detail=true}
local function prepIdentity(context,p)
    local t=p and p.token
    local s=p and p.steps[1]
    if type(t)~="table" or p.stage~="prep" or p.disposition~="actionable" or p.readiness.upperAccessCheck or not s
        or t.owner~=context.owner or t.guid~=context.guid or t.faction~=context.faction or t.level~=context.level
        or t.inPerson==true or not id(t.entity) or not id(t.questID) or not prepMethods[t.method] or not text(t.placeID)
        or s.questID~=t.questID or s.actor~=t.actor or s.mapID~=t.mapID
        or s.x~=t.x or s.y~=t.y or not coordinate(t.x) or not coordinate(t.y) then return end
    return t
end

local function comparePrepContacts(context,base,raw,options)
    local t=prepIdentity(context,base)
    if not (t and type(raw)=="table" and context.rawMapID==context.mapID and context.inInstance==false
        and context.onTaxi==false and context.raid==false and not (base.readiness.prepAboveBand or base.readiness.prepBelowBand)) then return base end
    local chosen,count=base,0
    local seen={}
    for i=1,min(4,#raw) do
        local alt=normalize(context,raw[i])
        local u=prepIdentity(context,alt)
        if u and u.prepContactCompare==true and u.rawMapID==context.rawMapID and t.placeID==u.placeID
            and t.mapID==u.mapID and t.questID~=u.questID and t.entity~=u.entity and t.actor~=u.actor
            and (t.x~=u.x or t.y~=u.y) and not seen[u.entity] and not (alt.readiness.prepAboveBand or alt.readiness.prepBelowBand) then
            count=count+1
            seen[u.entity]=true
            options[#options+1]=alt
            local e,current=alt.evidence,chosen.evidence
            local known=e.rewardScope=="after_dungeon_quest" and e.reportedXP>0 and u.exactPickupXP==e.reportedXP
                and e.unknownRewards==0 and e.estimatedXP==0
            local better=known and (current.reportedXP==0 or e.coversNextLevel and not current.coversNextLevel)
            local atContact=u.method~="map_offer"
            -- A currently open giver is immediate evidence. Do not send a
            -- player away from that offer on payout alone, nor claim that
            -- a different payout is faster. The other offers stay inspectable.
            if chosen.token.method=="map_offer" and (atContact or better) then chosen=alt end
        end
    end
    if count==0 then return base end
    if chosen~=base then
        for i,o in ipairs(options) do if o==chosen then table.remove(options,i);break end end
        table.insert(options,1,base)
    end
    return chosen,true,chosen~=base and chosen.token.method=="map_offer" or nil
end


local function preparedDungeonXP(c,p,witness,withHeld)
    local t=p.token
    if not (type(witness)=="table" and type(t)=="table" and t.method=="map_offer"
        and t.inPerson~=true and not (p.readiness.prepAboveBand or p.readiness.prepBelowBand
            or p.readiness.upperAccessCheck or p.readiness.entry=="blocked")
        and witness.owner==c.owner and witness.guid==c.guid and witness.faction==c.faction
        and witness.level==c.level and witness.mapID==c.mapID and witness.mapID==c.rawMapID
        and witness.placeID==t.placeID and id(witness.instanceID) and id(witness.entryMap)
        and type(witness.members)=="table" and #witness.members>=1 and #witness.members<=3
        and id(c.slots)) then return end
    local found,total,prior,heldXP,heldCount=false,0,0,0,0
    for _,m in ipairs(witness.members) do
        if not (id(m.questID) and m.questID>prior and id(m.xp) and text(m.name)) then return end
        if withHeld and m.held==true then
            if m.questID==t.questID or m.actor or m.entity or m.x or m.y then return end
            heldXP,heldCount=heldXP+m.xp,heldCount+1
        else
            if m.held or not (text(m.actor) and id(m.entity) and coordinate(m.x) and coordinate(m.y)) then return end
            if m.questID==t.questID then
                if m.actor~=t.actor or m.entity~=t.entity or m.x~=t.x or m.y~=t.y or m.xp~=p.evidence.reportedXP then return end
                found=true
            end
        end
        prior=m.questID;total=total+m.xp
    end
    local picks=#witness.members-heldCount
    if found and id(total) and picks<=c.slots then
        if not withHeld then return total end
        if heldCount>0 and picks>0 then
            return {own=witness,heldCount=heldCount,pickupCount=picks,heldXP=heldXP,pickupXP=total-heldXP,
                amount=total,gap=p.evidence.xpToLevel}
        end
    end
end

local function promoteDungeonXP(c,admitted,prepared,open)
    if not (c.aboveBandDungeonPrep~=false and id(c.slots) and c.slots>=2 and n(c.xp) and id(c.xpMax) and c.xp<c.xpMax
        and c.rawMapID==c.mapID and c.inInstance==false and c.onTaxi==false and c.raid==false) then return end
    local gap=c.xpMax-c.xp
    local first,possible
    for i,p in ipairs(admitted) do
        if p.kind=="dungeon" and p.stage=="prep" and p.disposition=="actionable" then
            -- An exact current dialogue retains its established review
            -- behavior, even when it is an alternative to a mapped stop.
            if p.token and p.token.inPerson or open[p.id] then return end
            local proof=prepared[p.id]
            local total=preparedDungeonXP(c,p,proof)
            if not first then
                if not total or total>=gap then return end
                first={index=i,plan=p,total=total,proof=proof}
            elseif total and total>=gap and #proof.members>=2 then
                if possible then return end -- no tie-break based on trip or run length
                possible={index=i,plan=p,total=total,proof=proof}
            end
        end
    end
    if possible and first then
        possible.plan.dungeonRewardCourse={amount=possible.total,gap=gap,own=possible.proof,
            compared=first.proof,comparedXP=first.total,comparedTitle=first.plan.title}
        -- Only exchange the two dungeon prep positions; never outrank
        -- an independently chosen outdoor expedition or another kind.
        possible.plan.dungeonRemaining=nil -- keep the existing new-pickup comparison independent
        admitted[first.index],admitted[possible.index]=possible.plan,first.plan
    end
end

function AT.SameLevelingDungeonRemaining(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" or a.heldCount~=b.heldCount or a.pickupCount~=b.pickupCount
        or a.amount~=b.amount or a.heldXP~=b.heldXP or a.pickupXP~=b.pickupXP then return false end
    local x,y=a.own,b.own
    if type(x)~="table" or type(y)~="table" or #x.members~=#y.members then return false end
    for _,k in ipairs({"owner","guid","faction","level","mapID","placeID","instanceID","entryMap"}) do
        if x[k]~=y[k] then return false end
    end
    for i,m in ipairs(x.members) do
        for _,k in ipairs({"questID","name","actor","entity","xp","x","y","held"}) do
            if m[k]~=y.members[i][k] then return false end
        end
    end
    return true
end

function AT.SameLevelingDungeonRewardCourse(a,b)
    if a==b then return true end
    if not (type(a)=="table" and type(b)=="table") then return false end
    for _,k in ipairs({"amount","gap","comparedXP","comparedTitle"}) do
        if a[k]~=b[k] then return false end
    end
    for _,part in ipairs({"own","compared"}) do
        local x,y=a[part],b[part]
        if type(x)~="table" or type(y)~="table" or type(x.members)~="table" or type(y.members)~="table" or #x.members~=#y.members then return false end
        for _,k in ipairs({"owner","guid","faction","level","mapID","placeID","instanceID","entryMap"}) do
            if x[k]~=y[k] then return false end
        end
        for i,m in ipairs(x.members) do
            for _,k in ipairs({"questID","name","actor","entity","xp","x","y"}) do
                if m[k]~=y.members[i][k] then return false end
            end
        end
    end
    return true
end

-- Input is observation, not a capability. Decisions are stateless: the
-- same inputs return the same reason and ordering without a saved plan.
function AT.DecideLevelingActivity(context,candidates)
    local out={alternatives={},ranked={},bags={},prepOptions={},prepDifferentContacts={},reasonCode="waiting",reason="Waiting for current character evidence."}
    if not validCharacter(context) then
        if type(context)=="table" and context.level==60 then out.reasonCode,out.reason="capped","Level cap reached." end
        return out
    end
    local admitted,unique,comparedPrep={},{},{}
    local dungeonXP,dungeonOpen={},{}
    for _,p in ipairs(type(candidates)=="table" and candidates or {}) do
        local nextPlan=normalize(context,p)
        if nextPlan and (nextPlan.kind~="dungeon" or context.dungeons==true) and not unique[nextPlan.id] then
            unique[nextPlan.id]=true
            if nextPlan.stage=="prep" and nextPlan.disposition=="actionable" then
                local t=prepIdentity(context,nextPlan)
                local seen,options={},{}
                for i=1,t and type(p.sameContact)=="table" and min(3,#p.sameContact) or 0 do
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
                local chosen,different,pay=comparePrepContacts(context,nextPlan,p.otherContacts,options)
                if pay then comparedPrep[chosen.id]=true end
                local open=t and normalize(context,p.openOffer)
                local u=open and open.token
                if open and open.kind=="dungeon" and open.stage=="prep" and open.disposition=="actionable"
                    and type(u)=="table" and u.inPerson==true and u.placeID==t.placeID and u.mapID==t.mapID
                    and u.questID~=t.questID and open.id~=chosen.id then
                    -- This exact dialogue is individually usable, never an
                    -- input to the mapped recommendation or party ranking.
                    table.insert(options,1,open)
                    different=true -- same proven chart, not necessarily the same exact stop
                    dungeonOpen[chosen.id]=true
                end
                dungeonXP[chosen.id]=p.dungeonXP
                -- Supplemental progress, not an input to ordering. Never
                -- erase the clear distinction between held and new offers.
                if type(p.dungeonRemaining)=="table" and context.aboveBandDungeonPrep~=false
                    and context.inInstance==false and context.onTaxi==false
                    and context.raid==false and get(UnitIsDeadOrGhost,"player")==false
                    and not (open and open.disposition=="actionable") then
                    chosen.dungeonRemaining=preparedDungeonXP(context,chosen,p.dungeonRemaining,true)
                    for _,alt in ipairs(options) do
                        alt.dungeonRemaining=preparedDungeonXP(context,alt,p.dungeonRemaining,true)
                    end
                end
                if #options>0 then out.prepOptions[chosen.id]=options end
                if different then out.prepDifferentContacts[chosen.id]=true end
                nextPlan=chosen
            end
            admitted[#admitted+1]=nextPlan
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
    promoteDungeonXP(context,admitted,dungeonXP,dungeonOpen)
    -- Read the normal leading courier before next-action comparisons
    -- reorder it. Bound this to already-admitted outdoor alternatives.
    local leading=admitted[1]
    if leading and leading.horizon and leading.horizon.deliveryArea then
        for i=2,min(4,#admitted) do
            local p=admitted[i]
            local h=p.horizon
            if h and h.preparedPoint and comparablePreparedOutdoor(leading,p) then
                local point=h.preparedPoint
                out.preparedApproaches=out.preparedApproaches or {}
                out.preparedApproaches[#out.preparedApproaches+1]={q=p.steps[1].questID,
                    actor=p.steps[1].actor,xp=p.evidence.reportedXP,x=point.x,y=point.y,near=h.preparedHere==true,
                    lastNear=h.preparedHere==true and get(GetTime) or nil}
            end
        end
    end
    out.comparison=chooseNextOutdoor(admitted)
    if not out.comparison then out.walkCandidate=offerFirstPickupWalks(admitted[1],admitted[2]) end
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
        if c.basis=="prepared_local_level" then
            out.reason="Your bags have the materials. Check credit after accepting; the reported XP covers this level at hand-in. This choice does not verify a route."
        elseif c.basis=="first_reported_payout" then
            out.reason=c.firstPickupYards and "Shorter checked walk to the first pickup; the reward covers the level after hand-in. No trip ETA."
                or ("One quest reward covers the %d XP to level, after turn-in. %s is the longer plan."):format(c.xpToLevel,c.referenceTitle)
        elseif c.basis=="reported_payout_unchecked" then
            out.reason=c.candidate.horizon.completionWindow
                and "The timed quest could cover the next level after hand-in. Finishing within its time limit is not verified."
                or c.candidate.horizon.deliveryArea
                    and (c.candidate.horizon.deliveryReport and "That reward pays after reporting in %s. Travel for it is unverified, so the zone plan stays first."
                        or "That reward requires a delivery in %s. Travel for it is unverified, so the zone plan stays first."):format(c.candidate.horizon.deliveryArea)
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
        if first.dungeonRewardCourse then
            out.reasonCode,out.reason="dungeon_quest_xp",
                "Confirmed dungeon quests could cover your next level after hand-ins. Check entry, party and travel."
        elseif first.readiness.prepAboveBand then
            out.reasonCode,out.reason="local_prep_above_band","This quest still pays XP. The dungeon run is outside your recommended level range."
        elseif first.readiness.prepBelowBand then
            out.reasonCode,out.reason="local_prep_below_band","Pick up the quest now if you want it for later. Dungeon entry and party readiness are not verified."
        elseif comparedPrep[first.id] then
            out.reasonCode,out.reason="local_prep_reported","This pickup has a reported quest reward after hand-in. Party, entry and travel still need checking."
        else
            out.reasonCode,out.reason="local_prep","A local dungeon quest is ready to pick up; entry and group readiness are separate."
        end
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
    local ok,version,build,_,interface=pcall(GetBuildInfo)
    return ok and ordinary(version) and ordinary(interface) and type(version)=="string"
        and version:match("^1%.60%.%d+$")~=nil and id(interface) and interface>=16000 and interface<16100,
        version,build
end
function AT.ReadLevelingActivityContext(snapshot)
    if type(snapshot)~="table" then return {} end
    local live=get(UnitLevel,"player")
    if not id(live) or live~=snapshot.level then return {} end
    if live==60 then return {level=60} end
    local raw=get(C_Map and C_Map.GetBestMapForUnit,"player")
    if not id(raw) or raw~=snapshot.rawPlayerMap then return {} end
    local party=get(GetNumGroupMembers)
    local context={level=live,mapID=snapshot.currentMap,rawMapID=raw,guid=guid(get(UnitGUID,"player")),owner=AT.char,
        faction=get(UnitFactionGroup,"player"),slots=get(AT.GetLevelGuideFreeSlots,C_QuestLog,snapshot),
        xp=get(UnitXP,"player"),xpMax=get(UnitXPMax,"player"),partyCount=n(party) and party or nil,
        raid=get(IsInRaid),inInstance=get(IsInInstance),onTaxi=get(UnitOnTaxi,"player"),dungeons=true}
    local bagFlavor,version,build=foreverBagSchema()
    context.bagFlavor=bagFlavor
    if bagFlavor and version=="1.60.1" and ordinary(build) and (type(build)=="string" or type(build)=="number") then
        local b=tonumber(build)
        context.stockQuestInfoReady=(b==71139 or b==71309 or b==71346) or nil
    end
    return context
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
    if not comparison or type(AT.GetBundledWalkingAPI)~="function"
        and not (AT.CanLoadTerrain and AT.CanLoadTerrain()) then return end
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
    if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed(true)) then return end
    local epoch=get(AT.GetTerrainWorkEpoch)
    if not request or not visible() or not freshApproach(request.context,request) then return end
    if AT.EnsureTerrainLoaded and not AT.EnsureTerrainLoaded() then report(nil);return end
    if not visible() or not freshApproach(request.context,request) then return end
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
        return not done and AT.IsLevelGuideOutdoorWorkAllowed(true) and get(AT.GetTerrainWorkEpoch)==epoch
            and finite(now,2147483647) and now>=started and now-started<=3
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

-- These exact Forever quest records pay at a named NPC on a different
-- world chart, for a supplied item or a report with no item to collect.
-- This is an itinerary constraint, not another quest source or a route.
-- The full quest fingerprint and endpoint identity are independently
-- confirmed. QuestInfo source: Efficient Games, CC BY 4.0 (NQTDB notice).
local courier={
    -- Forever 1.60.1 (71139) original objectives and observed start/end:
    -- https://efficient.games/wowf/quests/ (EG Link quest by exact ID).
    -- Compare the declared report with the bundled typed endpoints. Empty
    -- objectives did not admit orders, escorts or reputation requirements.
    [65]={14,18,40,0,"The Defias Brotherhood",1,1436,0.5629,0.476,234,"Gryan Stoutmantle",0,false,1433,266,"Wiley the Black","report"},
    [495]={34,39,1497,0,"The Crown of Will",2,1458,0.5736,0.9393,2227,"Sharlindra",0,false,1424,2278,"Melisara","report"},
    [1061]={13,17,406,0,"The Spirits of Stonetalon",2,1454,0.3883,0.3843,4047,"Zor Lonetree",0,false,1413,4049,"Seereth Stonebreak","report"},
    [1137]={28,38,400,0,"News for Fizzle",0,1418,0.4216,0.5289,4618,"Martek the Exiled",0,false,1441,4454,"Fizzle Brassbolts","report"},
    [1159]={26,30,400,0,"Test of Lore",2,1442,0.7873,0.4564,4489,"Braug Dimspirit",0,false,1458,4488,"Parqual Fintallas","report"},
    [1180]={29,37,400,0,"Goblin Sponsorship",0,1413,0.6267,0.363,3391,"Gazlowe",0,false,1434,4631,"Wharfmaster Lozgil","report"},
    [1184]={28,35,400,0,"Parts of the Swarm",2,1413,0.5108,0.2963,3428,"Korran",0,false,1454,4485,"Belgrom Rockmaul","report"},
    [1394]={26,36,400,0,"Final Passage",2,1458,0.5763,0.6573,4488,"Parqual Fintallas",0,false,1441,2986,"Dorn Plainstalker","report"},
    [1444]={38,44,47,0,"Return to Fel'Zerul",2,1425,0.3381,0.7524,5598,"Atal'ai Exile",0,false,1435,1443,"Fel'zerul","report"},
    [1483]={16,21,17,0,"Ziz Fizziks",0,1413,0.6296,0.3725,3442,"Sputtervalve",0,false,1442,4201,"Ziz Fizziks","report"},
    [2981]={38,43,1637,0,"A Threat in Feralas",2,1454,0.7494,0.3413,4485,"Belgrom Rockmaul",0,false,1444,7777,"Rok Orhan","report"},
    [5093]={50,50,28,0,"A Call to Arms: The Plaguelands!",2,1454,0.5134,0.4634,10880,"Warcaller Gorlach",0,false,1420,10837,"High Executor Derrington","report"},
    [92432]={30,33,279,0,"An Alarming Request",1,1424,0.483,0.6,247264,"Emissary Jacques",0,false,1421,269127,"Image of Archmage Modera","report"},
    [95295]={36,40,16591,0,"I Know a Guy",0,2548,0.7707,0.5297,255897,"Friz Frazzlespark",0,false,1434,3945,"Caravaneer Ruzzgot","report"},
    [514]={30,34,36,0,"Letter to Stormpike",1,1424,.5057,.5709,2277,"Loremaster Dibbs",3521,true,1455,1356,"Prospector Stormpike"},
    [697]={30,39,45,1,"Malin's Request",1,1417,.4665,.4701,2789,"Skuerto",4533,true,1453,2708,"Archmage Malin"},
    [1052]={34,40,405,0,"Down the Scarlet Path",1,1443,.6649,.0786,1182,"Brother Anton",5539,true,1424,3980,"Raleigh the Devout"},
    [1119]={35,44,400,0,"Zanzil's Mixture and a Fool's Stout",0,1434,.271,.773,2498,"Crank Fizzlebub",5806,true,1441,4452,"Kravel Koalbeard"},
    [93678]={30,40,405,0,"Abridged Notes on Draenethyst",0,1443,.389,.272,11863,"Azore Aldamort",260518,true,1435,1776,"Magtoor"},
    [94893]={36,47,16591,0,"Delivering Closure",1,2548,.6658,.81,257558,"Demar Brant",266428,true,1453,278088,"Abigail Lawson"},
    [94894]={38,45,16591,0,"The Twilight Threat",1,2548,.6658,.81,257558,"Demar Brant",265837,true,1453,1748,"Highlord Bolvar Fordragon"},
    [95219]={40,41,16591,0,"From Port to Port",1,2548,.7711,.5295,255897,"Friz Frazzlespark",276068,false,1444,7941,"Mardrack Greenwell"},
    [95315]={36,38,45,0,"The Riverglades Report",1,1417,.4585,.4754,2700,"Captain Nials",275994,false,2548,257558,"Demar Brant"},
    [95786]={30,40,33,0,"An Acquaintance in Southshore",1,1434,.378,.036,739,"Brother Nimetz",270340,false,1424,2277,"Loremaster Dibbs"},
    [98156]={24,29,400,0,"Packaged Pristine Pelts",1,1444,.8942,.4599,11826,"Kristy Grant",279481,false,1453,11827,"Kimberly Grant"},
    [98313]={24,32,1537,0,"For Further Study",1,1437,.3881,.5239,1077,"Prospector Whelgar",280403,true,1455,2916,"Historian Karnik"},
    -- Separately signed authored purpose, giver and recipient. The local
    -- and report controls preserve stock quest/reward identity and phase.
    [32]={39,48,440,0,"Rise of the Silithid",2,1446,0.5025,0.2746,7724,"Senior Surveyor Fizzledowser",8594,true,1454,7010,"Zilzibin Drumlore","item"},
    [132]={14,18,40,0,"The Defias Brotherhood",1,1433,0.2148,0.4535,266,"Wiley the Black",1327,true,1436,234,"Gryan Stoutmantle","item"},
    [269]={20,29,10,0,"Seeking Wisdom",1,1431,0.0775,0.3425,311,"Sven Yorgen",2560,true,1453,1212,"Bishop Farthing","item"},
    [270]={20,29,10,0,"The Doomed Fleet",1,1453,0.5009,0.4618,1212,"Bishop Farthing",0,false,1437,1217,"Glorin Steelbrow","report"},
    [493]={19,20,130,0,"Journey to Hillsbrad Foothills",2,1421,0.429,0.4093,1937,"Apothecary Renferrel",3468,true,1424,2216,"Apothecary Lydon","item"},
    [638]={32,37,33,0,"Trollbane",2,1434,0.3214,0.2781,2497,"Nimboya",0,false,1417,2703,"Zengu","report"},
    [659]={30,33,267,0,"Hints of a New Plague?",1,1424,0.5031,0.5882,2711,"Phin Odelic",0,false,1417,2712,"Quae","report"},
    [687]={30,40,45,0,"Theldurin the Lost",2,1417,0.7447,0.3559,2787,"Zaruk",0,false,1418,2785,"Theldurin the Lost","report"},
    [864]={38,46,1497,0,"Return to Apothecary Zinge",2,1446,0.5243,0.2848,7407,"Chief Engineer Bilgewhizzle",8527,true,1458,5204,"Apothecary Zinge","item"},
    [980]={51,55,490,0,"The New Springs",0,1449,0.3088,0.506,10302,"Krakle",0,false,1452,9298,"Donova Snowden","report"},
    [1106]={26,35,400,0,"Martek the Exiled",0,1441,0.7818,0.7711,4454,"Fizzle Brassbolts",5827,true,1418,4618,"Martek the Exiled","item"},
    [1111]={30,36,400,0,"Wharfmaster Dizzywig",0,1441,0.7774,0.7726,4452,"Kravel Koalbeard",5799,true,1413,3453,"Wharfmaster Dizzywig","item"},
    [1115]={30,36,400,0,"The Rumormonger",0,1441,0.7785,0.7734,4452,"Kravel Koalbeard",0,false,1434,773,"Krazek","report"},
    [1145]={29,33,17,0,"The Swarm Grows",2,1413,0.5109,0.2961,3428,"Korran",5846,true,1454,4485,"Belgrom Rockmaul","item"},
    [1146]={29,33,1637,0,"The Swarm Grows",2,1454,0.7502,0.3411,4485,"Belgrom Rockmaul",5850,true,1441,4483,"Moktar Krin","item"},
    [1152]={26,30,400,0,"Test of Lore",2,1441,0.5389,0.4164,2986,"Dorn Plainstalker",0,false,1442,4489,"Braug Dimspirit","report"},
    [1178]={29,37,400,0,"Goblin Sponsorship",0,1441,0.8009,0.7591,4630,"Pozzik",0,false,1413,3391,"Gazlowe","report"},
    [1188]={29,41,400,0,"Safety First",0,1441,0.8032,0.762,4706,"Razzeric",5862,true,1446,4708,"Shreev","item"},
    [1240]={30,35,15,0,"The Troll Witchdoctor",2,1445,0.3526,0.3076,4791,"Nazeer Bloodpike",5918,true,1434,2519,"Kin'weelay","item"},
    [1276]={30,37,15,0,"The Black Shield",2,1445,0.3636,0.318,4926,"Krog",5919,true,1456,4943,"Mosarn","item"},
    [1362]={30,32,405,0,"The Kolkar of Desolace",2,1413,0.4532,0.2843,3389,"Regthar Deathgate",0,false,1443,5395,"Felgur Twocuts","report"},
    [1420]={30,40,3,0,"Report to Helgrum",2,1418,0.064,0.4712,5394,"Neeka Bloodscar",6167,true,1435,1442,"Helgrum the Swift","item"},
    [1432]={30,30,1637,0,"Alliance Relations",2,1454,0.2221,0.5408,5640,"Keldran",0,false,1443,5641,"Takata Steelblade","report"},
    [1436]={30,33,1637,0,"Alliance Relations",2,1443,0.5261,0.5429,5641,"Takata Steelblade",0,false,1454,5640,"Keldran","report"},
    [2872]={40,45,440,0,"Stoley's Debt",0,1434,0.2774,0.7712,2501,"\"Sea Wolf\" MacKinley",0,false,1446,7881,"Stoley","report"},
    [2874]={40,45,440,0,"Deliver to MacKinley",0,1446,0.6704,0.2398,7881,"Stoley",9245,true,1434,2501,"\"Sea Wolf\" MacKinley","item"},
    [2976]={37,45,357,0,"A Grim Discovery",2,1444,0.7598,0.4279,4544,"Krueg Skullsplitter",9462,true,1454,4485,"Belgrom Rockmaul","item"},
    [3122]={40,45,357,0,"Return to Witch Doctor Uzer'i",2,1454,0.4974,0.505,3216,"Neeru Fireblade",9628,true,1444,8115,"Witch Doctor Uzer'i","item"},
    [3908]={47,52,490,0,"It's a Secret to Everybody",0,1449,0.4467,0.0829,8737,"Linken",11133,true,1452,9298,"Donova Snowden","item"},
    [4494]={50,53,1637,0,"March of the Silithid",2,1454,0.5648,0.4658,7010,"Zilzibin Drumlore",0,false,1446,5594,"Alchemist Pestlezugg","report"},
    [5158]={48,52,361,0,"Seeking Spiritual Aid",0,1448,0.5124,0.8229,10922,"Greta Mosshoof",12907,true,1413,5901,"Islen Waterseer","item"},
    [5601]={50,55,139,0,"Sister Pamela",0,1452,0.613,0.3891,11629,"Jessica Redpath",0,false,1423,10926,"Pamela Redpath","report"},
    [5762]={28,31,400,0,"Hemet Nesingwary",0,1441,0.7774,0.7726,4452,"Kravel Koalbeard",14542,true,1434,715,"Hemet Nesingwary","item"},
    [5763]={28,31,405,0,"Hunting in Stranglethorn",2,1443,0.2515,0.723,11877,"Roon Wildmane",14546,true,1434,715,"Hemet Nesingwary","item"},
    [6030]={50,52,618,0,"Duke Nicholas Zverenhoff",0,1452,0.6131,0.3893,10431,"Gregor Greystone",15790,true,1423,11039,"Duke Nicholas Zverenhoff","item"},
    [6382]={20,20,17,0,"The Ashenvale Hunt",2,1413,0.4483,0.5913,3387,"Jorn Skyseer",0,false,1440,12696,"Senani Thunderheart","report"},
    [7732]={39,48,357,0,"Zukk'ash Report",2,1444,0.749,0.4257,7875,"Hadoken Swiftstrider",19020,true,1454,7010,"Zilzibin Drumlore","item"},
    [91734]={44,52,16,0,"Remote Contact",2,1458,0.5455,0.7577,6522,"Andron Gant",0,false,1447,8587,"Jediga","report"},
    [91735]={44,52,16,0,"Remote Contact",2,1454,0.5557,0.3418,8659,"Jes'rimon",0,false,1447,8587,"Jediga","report"},
    [91737]={44,52,16,0,"Remote Contact",2,1456,0.7039,0.3065,4046,"Magatha Grimtotem",0,false,1447,8587,"Jediga","report"},
    [91952]={55,55,361,0,"The Source of the Corruption",0,1448,0.5124,0.8229,10922,"Greta Mosshoof",0,false,2482,256222,"Ketharas","report"},
    [92612]={54,58,493,0,"Aid from Moonglade",0,2482,0.7328,0.8202,256222,"Ketharas",272925,true,1450,11802,"Dendrite Starblaze","item"},
    [93197]={56,58,616,0,"Mending Communications",0,2482,0.7089,0.5149,243815,"Sebelia",257808,true,1452,11118,"Innkeeper Vizzie","item"},
    [93269]={56,58,616,0,"Top of the Post",0,1452,0.6133,0.3886,11118,"Innkeeper Vizzie",257809,true,2482,243815,"Sebelia","item"},
    [95141]={36,38,33,0,"Report to Rog'mar",2,1434,0.3223,0.2886,2464,"Commander Aggro'gosh",0,false,2548,256418,"Krom'rosh","report"},
    [95144]={36,38,440,0,"Overseas Delivery",0,1446,0.525,0.2796,7733,"Innkeeper Fizzgrimble",276065,false,2548,255897,"Friz Frazzlespark","item"},
    [95327]={36,40,16591,0,"All's Well That Ends Well",0,1434,0.2736,0.7414,3945,"Caravaneer Ruzzgot",268810,true,2548,255897,"Friz Frazzlespark","item"},
    [97332]={36,41,33,0,"Twice Misplaced Trust",0,1434,0.2638,0.7357,4631,"Wharfmaster Lozgil",277974,true,2548,259961,"Wharfmaster Whizzbuzz","item"},
}
-- Positive current native report/parcel witness. Source: Efficient Games
-- quest and NPC records (CC BY 4.0), Wago build-specific UiMap.
-- Only named confirmed offers and exact recipient/zone records qualify.
local currentCourierWitness={
    [493]={"ffffffffffffffff",0,"Silverpine Forest",1415,"Hillsbrad Foothills",1415, {[71542]=true}},
    [1115]={"ffffffffffffffff",0,"Thousand Needles",1414,"Stranglethorn Vale",1415, {[71542]=true}},
    [2874]={"ffffffffffffffff",0,"Tanaris",1414,"Stranglethorn Vale",1415, {[71542]=true}},
    [5762]={"ffffffffffffffff",0,"Thousand Needles",1414,"Stranglethorn Vale",1415, {[71542]=true}},
    [5763]={"ffffffffffffffff",0,"Desolace",1414,"Stranglethorn Vale",1415, {[71542]=true}},
    [6030]={"ffffffffffffffff",0,"Winterspring",1414,"Eastern Plaguelands",1415, {[71542]=true}},
    [91734]={"aa2aaaaa4e0ab3b2",0,"Undercity",1415,"Azshara",1414, {[71542]=true}},
    [91735]={"aa2aaaaa4e0ab3b2",0,"Orgrimmar",1414,"Azshara",1414, {[71542]=true}},
    [91737]={"aa2aaaaa4e0ab3b2",0,"Thunder Bluff",1414,"Azshara",1414, {[71542]=true}},
    [93197]={"ffffffffffffffff",0,"Mount Hyjal",1414,"Winterspring",1414, {[71542]=true}},
    [95141]={"aa2aaaaa4e0ab3b2",0,"Stranglethorn Vale",1415,"Riverglades",1415, {[71542]=true}},
    [95144]={"ffffffffffffffff",0,"Tanaris",1414,"Riverglades",1415, {[71542]=true,[71619]=true}},
    [95327]={"ffffffffffffffff",0,"Stranglethorn Vale",1415,"Riverglades",1415, {[71542]=true,[71619]=true}},
}
local function courierSide(s)
    local stamp=type(s)=="table" and s.levelingOfferIdentity
    if type(stamp)~="table" or type(AT.char)~="table" or stamp.owner~=AT.char
        or not guid(stamp.guid) or stamp.guid~=get(UnitGUID,"player")
        or stamp.level~=s.level or stamp.level~=get(UnitLevel,"player")
        or stamp.rawMapID~=get(C_Map and C_Map.GetBestMapForUnit,"player") or get(IsInInstance)~=false then return end
    local f=stamp.faction
    if f~=get(UnitFactionGroup,"player") then return end
    return f=="Alliance" and 1 or f=="Horde" and 2 or nil
end
-- Confirm recorded recipient identity. Secondary records can only veto,
-- except for these individually audited courier endpoints; having a map
-- in common never proves identity or the availability of a turn-in.
local function futureRecipient(q,side,allowCourier)
    local kept
    local function compare(src,admit)
        for _,r in ipairs(src and src[q] or {}) do
            if r[6]~=0 and r[6]~=1 and r[6]~=2 then return false end
            if r[6]==0 or r[6]==side then
                if r[4]~=1 or not id(r[1]) or not id(r[5]) then return false end
                if kept and (r[1]~=kept.map or r[5]~=kept.entity or text(r[7]) and r[7]~=kept.actor) then return false end
                if not kept and admit and text(r[7]) then kept={map=r[1],entity=r[5],actor=r[7]} end
            end
        end
        return true
    end
    local db=AT.NQTDB or {}
    if not (compare(AT.ObservedQuestTurnIns,true) and compare(AT.ForeverVerifiedEndpointReferences,true)
        and compare(db.VerifiedCompletionTurnIns,true) and compare(db.TurnIns,true)
        and compare(AT.ForeverSupplementalTurnInReferences,allowCourier) and kept
        and compare(AT.ObservedQuestTurnIns) and compare(AT.ForeverVerifiedEndpointReferences)
        and compare(db.VerifiedCompletionTurnIns) and compare(db.TurnIns)
        and compare(AT.ForeverQuestNPCReferences) and compare(AT.ForeverATTQuestNPCReferences)) then return end
    return kept
end
function AT.GetLevelingCrossChartDelivery(q,offer,s)
    local idq=type(q)=="table" and q.id
    local r=id(idq) and courier[idq]
    if not (r and type(offer)=="table" and offer.kind=="zone" and offer.map==r[7]
        and q.confirmed and q.status=="Pick up" and not q.held and not q.locked and not q.journeyUnavailable) then return end
    local side=courierSide(s)
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[idq]
    if not (side and (r[6]==0 or side==r[6]) and d and d[1]==r[1] and d[2]==r[2] and d[3]==r[3]
        and d[4]==r[4] and d[9]==r[5] and type(d[10])=="table" and #d[10]==(r[13] and 1 or 0)
        and (not r[13] or d[10][1][1]==2 and d[10][1][2]==r[12] and d[10][1][3]==1)
        and type(s.completed)=="table" and s.completed[idq]==false) then return end
    local locale=get(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local witness
    if r[17] then
        if type(GetBuildInfo)~="function" then return end
        local ok,v,build=pcall(GetBuildInfo)
        if not (ok and ordinary(v) and v=="1.60.1" and ordinary(build)) then return end
        build=type(build)=="string" and tonumber(build) or build
        if build==71542 or build==71619 then
            witness=currentCourierWitness[idq]
            local Q=C_QuestLog
            local rok,_,_,race=pcall(UnitRace,"player")
            local cok,_,_,class=pcall(UnitClass,"player")
            if not rok or not cok or not ordinary(race) or not ordinary(class) then return end
            local chart=get(C_Map and C_Map.GetMapInfo,r[7])
            local nativeTitle=get(Q and Q.GetTitleForQuestID,idq)
            if not (witness and witness[7][build] and q.eligible==true and q.name==r[5]
                and not q.journeyActiveRepeat and (nativeTitle==nil or nativeTitle==r[5]) and id(race) and id(class)
                and d[5]==witness[1] and d[8]==witness[2] and witness[2]==0
                and get(AT.QuestCatalogRaceAllows,d[5],race,side)==true
                and get(Q and Q.IsOnQuest,idq)==false and get(Q and Q.IsQuestFlaggedCompleted,idq)==false
                and get(Q and Q.IsQuestDisabledForSession,idq)==false and get(Q and Q.IsFailed,idq)==false
                and get(UnitOnTaxi,"player")==false
                and type(chart)=="table" and ordinary(chart.mapID) and ordinary(chart.name)
                and ordinary(chart.parentMapID) and ordinary(chart.mapType)
                and chart.mapID==r[7] and chart.name==witness[3] and chart.parentMapID==witness[4]
                and (chart.mapType==3 or chart.mapType==2 and r[7]>=1453 and r[7]<=1458)) then return end
        elseif build~=71139 and build~=71309 and build~=71346 then return end
    end
    local method=q.journeyOffers and q.journeyOffers[offer.id]
    if method=="map_offer" then
        local p=q.levelingOfferPoints and q.levelingOfferPoints[offer.id]
        local actor=get(AT.GetLevelGuideOfferActor,q,offer.id)
        if not (p and p.map==r[7] and coordinate(p.x) and coordinate(p.y)
            and math.abs(p.x-r[8])+math.abs(p.y-r[9])<=.0035 and (not actor or actor==r[11])
            and (not witness or q.journeyNativeOfferActors and q.journeyNativeOfferActors[offer.id]==r[11])) then return end
    elseif method=="gossip" or method=="greeting" or method=="detail" then
        if not (s.currentMap==r[7] and q.journeyLiveOfferEntity==r[10] and q.journeyLiveOfferActor==r[11]) then return end
    else return end
    local function startsAgree(rows)
        for _,v in ipairs(rows and rows[idq] or {}) do
            if (v[4]==0 or v[4]==side) and (v[1]~=r[7] or v[5]~=r[10] or v[6]~=r[11] or v[7]==1) then return false end
        end
        return true
    end
    if not startsAgree(AT.LevelGuideQuestGivers) or not startsAgree(AT.LevelGuideMoreOffers) then return end
    local f=futureRecipient(idq,side,true)
    if not (f and f.map==r[14] and f.entity==r[15] and f.actor==r[16] and f.map~=r[7]) then return end
    local chart=get(C_Map and C_Map.GetMapInfo,f.map)
    if not (chart and (chart.mapType==2 or chart.mapType==3) and text(chart.name)) then return end
    if witness and not (ordinary(chart.mapID) and ordinary(chart.name) and ordinary(chart.parentMapID) and ordinary(chart.mapType)
        and chart.mapID==r[14] and chart.name==witness[5] and chart.parentMapID==witness[6]
        and (chart.mapType==3 or chart.mapType==2 and r[14]>=1453 and r[14]<=1458)) then return end
    return {map=f.map,actor=f.actor,area=chart.name,item=id(r[12]) and r[12] or nil,
        report=r[17]=="report" or nil}
end
-- Generic (non-courier) confirmed outdoor offers can have a signed
-- future hand-in on another chart. This proves neither where to do
-- their objectives, a ready reward, nor the route there.
function AT.GetLevelingExternalHandIn(area,row,source,s)
    local q=source and source.quest
    local chart=source and source.offerMap
    local place=source and source.offerPlaceID
    local idq=row and row.id
    if not (id(idq) and q and q.id==idq and row.actionable and row.action=="pick_up"
        and not (row.delivery or row.completionWindow or row.crossChartWork or row.fee
            or row.partyDeferred or row.objectStarter or row.reputationGoal)
        and area.kind=="zone" and id(chart) and chart==area.map and place==area.id
        and q.eligible==true and q.confirmed==true and q.status=="Pick up"
        and not (q.held or q.locked or q.journeyUnavailable or q.journeyCarriedStartItem
            or q.levelingReputationDelay or q.levelingNoPayout)
        and q.journeyOffers and q.journeyOffers[place]=="map_offer"
        and s.completed and s.completed[idq]==false) then return end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[idq]
    local db=AT.NQTDB or {}
    local function listed(refs) return type(refs)=="table" and type(refs[idq])=="table" end
    if not (d and d[9]==q.name and id(d[1]) and id(d[2]) and d[1]<=s.level and d[2]==q.level
        and (d[4]==0 or d[4]==1) and type(d[10])=="table" and #d[10]>=1
        and not (db.RoamingTurnInIdentities and db.RoamingTurnInIdentities[idq])
        and not get(AT.ForeverDungeonsForQuest,idq)
        and (listed(AT.ObservedQuestTurnIns) or listed(AT.ForeverVerifiedEndpointReferences)
            or listed(db.VerifiedCompletionTurnIns) or listed(db.TurnIns))) then return end
    local point=q.levelingOfferPoints and q.levelingOfferPoints[place]
    if not (type(point)=="table" and point.map==chart and coordinate(point.x) and coordinate(point.y)) then return end
    local faction=courierSide(s)
    local locale=get(GetLocale)
    local Q=C_QuestLog
    local supported, version, build
    if faction then supported,version,build=foreverBagSchema() end
    if not (faction and supported and (locale=="enUS" or locale=="enGB")
        and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false
        and get(UnitIsDeadOrGhost,"player")==false
        and get(Q and Q.IsOnQuest,idq)==false and get(Q.IsQuestFlaggedCompleted,idq)==false
        and get(Q.IsQuestDisabledForSession,idq)==false and get(Q.IsQuestTrivial,idq)==false
        and get(Q.IsRepeatableQuest,idq)==false and get(Q.IsQuestReplayable,idq)==false
        and get(Q.GetQuestDifficultyLevel,idq)==q.level
        and get(Q.GetRequiredMoney,idq)==0) then return end
    local actor=get(AT.MatchLevelGuideMapOfferContact,idq,chart,point.x,point.y,faction)
    if not (text(actor) and (row.giver==nil or row.giver==actor)) then return end
    local receipt=futureRecipient(idq,faction,false)
    if not (receipt and receipt.map~=chart) then return end
    local map=get(C_Map and C_Map.GetMapInfo,receipt.map)
    if not (type(map)=="table" and text(map.name)
        and ordinary(map.mapID) and map.mapID==receipt.map
        and ordinary(map.mapType) and (map.mapType==3 or map.mapType==2
            and get(AT.GetLevelGuideCapitalChartName,receipt.map,map,version,build)==map.name)) then return end
    receipt.area,receipt.report=map.name,true
    return receipt
end
function AT.FormatLevelingCourierLeg(delivery)
    if delivery.report then return "Report to "..delivery.actor.." in "..delivery.area end
    return "Deliver the supplied item in "..delivery.area
end
local function sameChartPayout(q,chart,side,checkedInfo)
    if not (id(q) and id(chart) and side) then return false end
    local r=futureRecipient(q,side,false)
    if not (r and r.map==chart) then return end
    local info=checkedInfo or get(C_Map and C_Map.GetMapInfo,r.map)
    if info and text(info.name) and (info.mapType==2 or info.mapType==3) then
        return {actor=r.actor,entity=r.entity,map=r.map,area=info.name}
    end
end
function AT.GetLevelingSameChartPayout(q,chart,s)
    return sameChartPayout(q,chart,courierSide(s))
end

-- A deliberate manual party size is not nearby players. Only the
-- extra-chart comparison can consider a live Auto group offer. Reuse the
-- same native range, phase and roster checks as the Auto forecast.
local function currentGroupPayout(area,s,row,q,def)
    local Q=C_QuestLog
    local need=row.groupAdvice
    local old=s.levelingNearbyParty
    if not (Q and id(need) and need>=2 and need<=5 and id(row.nearbyParty)
        and row.nearbyParty>=need and type(old)=="table"
        and area.preferredCount==1 and area.preferredZero==0
        and row.xp==q.exactXP and id(row.xp)
        and q.confirmed==true and q.eligible==true and q.status=="Pick up"
        and not (row.materialsReady or row.fee or row.reputationGoal or row.objectStarter
            or q.held or q.locked or q.lowXP or q.journeyUnavailable or q.journeyCarriedStartItem)
        and s.completed and s.completed[row.id]==false and s.currentPlaceID==area.id
        and def[9]==q.name and id(def[1]) and def[1]==q.min and s.level>=def[1]
        and q.verifiedLevel==true and def[2]==q.level
        and not get(AT.ForeverDungeonsForQuest,row.id)
        and get(IsInRaid)==false and get(UnitIsDeadOrGhost,"player")==false
        and get(Q.IsOnQuest,row.id)==false and get(Q.IsQuestFlaggedCompleted,row.id)==false
        and get(Q.IsQuestDisabledForSession,row.id)==false and get(Q.IsQuestTrivial,row.id)==false
        and get(Q.IsRepeatableQuest,row.id)==false and get(Q.IsQuestReplayable,row.id)==false
        and get(Q.GetRequiredMoney,row.id)==0 and get(Q.GetQuestDifficultyLevel,row.id)==q.level
        and get(Q.GetSuggestedGroupSize,row.id)==need) then return end
    local xp=get(_G.GetQuestLogRewardXP,row.id)
    if not id(xp) then xp=get(Q.GetQuestRewardXP,row.id) end
    if xp~=row.xp then return end
    local nearby=get(AT.ReadLevelGuideNearbyParty,s)
    if type(nearby)~="table" or nearby.key~=old.key then return end
    local size=1
    for _,level in ipairs(nearby.levels or {}) do
        if id(level) and level>=def[1] then size=size+1 end
    end
    if size==row.nearbyParty and size>=need then return need end
end
-- Exact chartered work for a competitive first action. A static finish
-- or one checked walking leg alone does not make an expedition local.
local function localPayoutEvidence(area,s,slots,extraChartGroup,checkedSide,checkedInfo)
    if not (type(area)=="table" and area.kind=="zone" and type(s)=="table"
        and area.here and area.map==s.currentMap and s.rawPlayerMap==s.currentMap and id(slots)
        and (checkedSide or get(UnitOnTaxi,"player")==false) and area.preferredUnknown==0
        and area.preferredEstimated==0 and id(area.preferredVerified)) then return end
    local side=checkedSide or courierSide(s)
    local v,build,buildDate,interface
    if type(GetBuildInfo)=="function" then
        local ok
        ok,v,build,buildDate,interface=pcall(GetBuildInfo)
        if not ok then return end
    end
    if not (side and ordinary(v) and v=="1.60.1" and ordinary(build)
        and (build=="71139" or build=="71309" or build=="71346")
        and (ordinary(interface) and (interface==16000 or interface==16001))) then return end
    local source=AT.NQTDB and AT.NQTDB.ObjectiveSpots
    local sum,count,prepared,group=0,0,0,nil
    for _,row in ipairs(area.rows) do
        if row.actionable and not row.partyDeferred and row.xp>0 then
            local from=area.sources[row.id]
            local q=from and from.quest
            local point=q and q.levelingOfferPoints and q.levelingOfferPoints[from.offerPlaceID]
            if not (row.action=="pick_up" and row.xpConfidence=="verified" and not row.delivery
                and not row.crossChartWork and not row.completionWindow and q and q.journeyOffers
                and from.offerMap==area.map and from.offerPlaceID==area.id
                and q.journeyOffers[from.offerPlaceID]=="map_offer" and type(point)=="table"
                and point.map==area.map and coordinate(point.x) and coordinate(point.y)) then return end
            local actor=get(AT.GetLevelGuideOfferActor,q,from.offerPlaceID)
            -- get() returns just the first value. Independently match the
            -- observed point to the recorded starter, including faction.
            local matched=get(AT.MatchLevelGuideMapOfferContact,row.id,area.map,point.x,point.y,side)
            local payer
            if checkedSide then payer=sameChartPayout(row.id,area.map,checkedSide,checkedInfo)
            else payer=AT.GetLevelingSameChartPayout(row.id,area.map,s) end
            if not (text(actor) and payer) or matched and matched~=actor then return end
            local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
            local goals=def and def[10]
            local spots=source and source[row.id]
            if not (def and type(goals)=="table" and #goals>0 and #goals<=8 and type(spots)=="table") then return end
            local checkGroup=extraChartGroup==true and def[4]==1 and row.nearbyParty
            local localWork,elsewhere=matched==actor and (def[4]==0 or checkGroup) and #spots==#goals,false
            for i,o in ipairs(goals) do
                local record=spots[i]
                local kind=o[1]==1 and "monster" or o[1]==2 and "item"
                if not (kind and id(o[2]) and id(o[3]) and record and record[1]==kind
                    and record[2]==o[2] and record[3]==o[3] and type(record[4])=="table" and #record[4]>0) then
                    localWork=false
                else
                    for _,p in ipairs(record[4]) do
                        local good=coordinate(p[2]) and coordinate(p[3])
                        if not (p[1]==area.map and good) then localWork=false end
                        if not elsewhere and kind=="item" and good and id(p[1]) and p[1]~=area.map then
                            local other=get(C_Map and C_Map.GetMapInfo,p[1])
                            elsewhere=type(other)=="table" and ordinary(other.mapType) and other.mapType==3
                        end
                    end
                end
            end
            if localWork and checkGroup then
                group=currentGroupPayout(area,s,row,q,def)
                if not group then return end
            end
            if not localWork then
                -- A known loot source on another chart is not a trip the
                -- player must make when they already carry every item.
                -- Bounded to ONE exact substitution; do not credit the
                -- same materials to two preparations in one course.
                local Q=C_QuestLog
                if not (elsewhere and prepared==0 and row.materialsReady
                    and (def[4]==0 or def[4]==1 and id(row.groupAdvice) and row.groupAdvice>1)
                    and get(IsInRaid)==false and get(Q and Q.IsOnQuest,row.id)==false
                    and get(Q and Q.IsQuestFlaggedCompleted,row.id)==false
                    and get(Q and Q.IsQuestDisabledForSession,row.id)==false) then return end
                local material=get(AT.GetLevelingMaterialPrep,q,area,s,{})
                if not (material and material.actor==actor and material.map==area.map and id(material.entity)
                    and material.entity==payer.entity and payer.actor==actor
                    and material.x==point.x and material.y==point.y) then return end
                if not matched then
                    -- Some C34 author-signed contacts predate the general
                    -- start table. Absence can use the exact material
                    -- witness, never a nearby conflicting catalog row.
                    local function agrees(rows)
                        for _,r in ipairs(rows and rows[row.id] or {}) do
                            if r[1]==area.map and coordinate(r[2]) and coordinate(r[3])
                                and math.abs(r[2]-point.x)+math.abs(r[3]-point.y)<=.004
                                and (r[7]==1 or r[4]~=0 and r[4]~=side
                                    or r[5]~=material.entity or r[6]~=actor) then return false end
                        end
                        return true
                    end
                    if not (agrees(AT.LevelGuideQuestGivers) and agrees(AT.LevelGuideMoreOffers)) then return end
                end
                prepared=1
            end
            sum,count=sum+row.xp,count+1
        end
    end
    if count>0 and sum==area.preferredVerified and count==area.preferredCount-area.preferredZero then
        return {reported=sum,count=count,carriedPreparation=prepared>0 or nil,nearbyGroup=group}
    end
end

function AT.GetLevelingLocalPayoutEvidence(area,s,slots,extraChartGroup)
    return localPayoutEvidence(area,s,slots,extraChartGroup)
end

-- Only the strict round-trip rank calls here, synchronously after
-- checking this scene. Reuse the two endpoint joins for the exact
-- same chart without another set of character/native identity reads.
function AT.GetLevelingRoundTripPayoutEvidence(area,s,slots,stamp,splitID,splitEntity,splitActor)
    if not (type(s)=="table" and type(stamp)=="table" and stamp==s.levelingOfferIdentity
        and type(stamp.owner)=="table" and stamp.owner==AT.char and guid(stamp.guid)
        and stamp.level==s.level and id(stamp.rawMapID) and stamp.rawMapID==s.rawPlayerMap
        and stamp.rawMapID==s.currentMap and s.currentPlaceID=="zone:"..s.currentMap
        and type(area)=="table" and area.map==s.currentMap and area.id==s.currentPlaceID
        and id(splitID) and id(splitEntity) and text(splitActor)) then return end
    local side=stamp.faction=="Alliance" and 1 or stamp.faction=="Horde" and 2
    if not side then return end
    local info=get(C_Map and C_Map.GetMapInfo,s.currentMap)
    if not (type(info)=="table" and text(info.name) and ordinary(info.mapType) and (info.mapType==2 or info.mapType==3)) then return end
    local finish=sameChartPayout(splitID,s.currentMap,side,info)
    if not (finish and finish.actor==splitActor and finish.entity==splitEntity) then return end
    return localPayoutEvidence(area,s,slots,false,side,info)
end

-- Exact, independently observed ordinary-item hand-ins. Each row declares
-- quest fingerprint, current pickup and matching return, and the *whole*
-- listed requirement. A bag count cannot prove availability or readiness.
local materials={
    [127]={16,21,44,0,"Selling Fish",1,1433,.227,.4736,381,"Dockmaster Baren",{{1467,10,"Spotted Sunfish"}}},
    [555]={28,31,267,0,"Soothing Turtle Bisque",1,1424,.5176,.5874,2430,"Chef Jessen",{{3712,10,"Turtle Meat"},{3713,1,"Soothing Spices"}}},
    [7321]={28,31,0,0,"Soothing Turtle Bisque",2,1424,.6234,.1911,2393,"Christoph Jeffcoat",{{3712,10,"Turtle Meat"},{3713,1,"Soothing Spices"}}},
    [703]={33,40,3,0,"Barbecued Buzzard Wings",0,1418,.4237,.5317,2817,"Rigglefuzz",{{3404,4,"Buzzard Wings"}}},
    [705]={30,37,3,1,"Pearl Diving",0,1418,.4235,.5317,2817,"Rigglefuzz",{{4611,9,"Blue Pearls"}}},
    [862]={15,23,0,0,"Dig Rat Stew",2,1413,.5529,.3182,3443,"Grub",{{5051,8,"Dig Rats"}}},
    [95162]={38,41,16591,0,"Paletusk Harvesting",2,2548,.7072,.2822,256728,"Na'zok",{{769,10,"Chunks of Boar Meat"}}},
    [6610]={35,45,0,0,"Clamlette Surprise",0,1446,.5259,.281,8125,"Dirge Quikcleave",
        {{12207,12,"Giant Eggs"},{7974,10,"Zesty Clam Meat"},{8932,20,"Alterac Swiss"}}},
}
local function carriedCount(item)
    -- Blizzard's four optional flags are bank, uses, reagent bank, account bank.
    -- Never confuse an item from anywhere in storage with a carried stack.
    local count=get(C_Item and C_Item.GetItemCount,item,false,false,false,false)
    return n(count) and count or false
end
function AT.CheckLevelingMaterialChange(s)
    if not (type(s)=="table" and type(s.levelingMaterialCounts)=="table" and courierSide(s)) then return false end
    for item,prior in pairs(s.levelingMaterialCounts) do
        if carriedCount(item)~=prior then return true end
    end
    return false
end
function AT.GetLevelingMaterialPrep(q,offer,s,counts)
    local idq=type(q)=="table" and q.id
    local r=id(idq) and materials[idq]
    if not (r and offer and offer.kind=="zone" and offer.map==r[7] and s.currentMap==r[7]
        and q.confirmed and q.status=="Pick up" and not q.held and not q.locked and not q.lowXP
        and not q.journeyUnavailable and not q.journeyCarriedStartItem
        and type(s.completed)=="table" and s.completed[idq]==false) then return end
    local side=courierSide(s)
    local locale=get(GetLocale)
    local ok,version,build=pcall(GetBuildInfo)
    if not (ok and ordinary(version) and ordinary(build) and version=="1.60.1"
        and (build=="71139" or build=="71309" or build=="71346")) then return end
    if not side or (r[6]~=0 and side~=r[6]) or (locale~="enUS" and locale~="enGB") then return end
    local method=q.journeyOffers and q.journeyOffers[offer.id]
    local point=q.levelingOfferPoints and q.levelingOfferPoints[offer.id]
    if method=="map_offer" then
        local actor=get(AT.GetLevelGuideOfferActor,q,offer.id)
            or q.journeyNativeOfferActors and q.journeyNativeOfferActors[offer.id] or q.journeyLocalMapOfferActor
        if not (actor==r[11] and point and point.map==r[7] and coordinate(point.x) and coordinate(point.y)
            and math.abs(point.x-r[8])+math.abs(point.y-r[9])<=.0035) then return end
    elseif method=="gossip" or method=="greeting" or method=="detail" then
        if not (q.journeyLiveOfferEntity==r[10] and q.journeyLiveOfferActor==r[11]) then return end
    else return end
    local data=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[idq]
    local goals=data and data[10]
    if not (data and data[1]==r[1] and data[2]==r[2] and data[3]==r[3] and data[4]==r[4] and data[9]==r[5]
        and type(goals)=="table" and #goals==#r[12]) then return end
    for i,need in ipairs(r[12]) do
        local g=goals[i]
        if not (type(g)=="table" and g[1]==2 and g[2]==need[1] and g[3]==need[2]) then return end
    end
    local finish=futureRecipient(idq,side,false)
    if not (finish and finish.map==r[7] and finish.entity==r[10] and finish.actor==r[11]) then return end
    local witnesses=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[idq]
    local sameSpot
    for _,w in ipairs(type(witnesses)=="table" and witnesses or {}) do
        if w[6]==0 or w[6]==side then
            if w[1]~=r[7] or not coordinate(w[2]) or not coordinate(w[3])
                or math.abs(w[2]-r[8])+math.abs(w[3]-r[9])>.0035 then return end
            sameSpot=true
        end
    end
    if not sameSpot then return end
    local all=true
    for _,need in ipairs(r[12]) do
        local i=need[1]
        if counts[i]==nil then counts[i]=carriedCount(i) end
        if not n(counts[i]) or counts[i]<need[2] then all=false end
    end
    if not all then return end
    local labels={}
    for i,need in ipairs(r[12]) do labels[i]=("%d %s"):format(need[2],need[3]) end
    return {actor=r[11],entity=r[10],map=r[7],list=table.concat(labels,", "),x=point and point.x,y=point and point.y}
end

-- Same-chart proximity only. It never proves a route, elapsed time,
-- objective credit, a world transition or permission to accept a quest.
local function preparedPoint(c,a,item,proof,chart,point)
    if proof and c.inInstance==false and c.onTaxi==false and c.raid==false
        and c.mapID==chart and c.rawMapID==chart and a.map==chart and proof.map==chart
        and not (item.completionWindow or item.crossChartWork or item.delivery)
        and item.xpConfidence=="verified" and id(item.xp) and text(proof.actor) and item.giver==proof.actor
        and type(point)=="table" and point.map==chart and coordinate(point.x) and coordinate(point.y)
        and point.x==proof.x and point.y==proof.y then return point end
end
local function preparedOrigin(c)
    local map=C_Map
    if not (map and validCharacter(c) and id(c.mapID) and c.mapID==c.rawMapID
        and c.owner==AT.char and c.guid==get(UnitGUID,"player") and c.level==get(UnitLevel,"player")
        and c.faction==get(UnitFactionGroup,"player") and c.mapID==get(map.GetBestMapForUnit,"player")
        and get(IsInInstance)==false and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false) then return end
    local pos=get(map.GetPlayerMapPosition,c.mapID,"player")
    if pos then
        local ok,x,y=pcall(function() return pos:GetXY() end)
        local sized,mw,mh=pcall(map.GetMapWorldSize,c.mapID)
        if ok and coordinate(x) and coordinate(y) and sized and finite(mw,1000000) and finite(mh,1000000)
            and mw>0 and mh>0 then return x,y,mw,mh,true end
    end
    -- The exact live character still owns this chart, but no distance
    -- was observed. Different scope is deliberately not this case.
    return nil,nil,nil,nil,true
end
local function preparedInRange(point,x,y,mw,mh)
    return x~=nil and ((x-point.x)*mw)^2+((y-point.y)*mh)^2<=350^2
end
local function preparedOfferStillVerified(c,p,s,Q)
    if not (Q and id(p.q) and id(p.xp) and get(UnitIsDeadOrGhost,"player")==false
        and get(Q.IsOnQuest,p.q)==false and get(Q.IsQuestFlaggedCompleted,p.q)==false
        and get(Q.IsQuestDisabledForSession,p.q)==false and get(Q.IsQuestTrivial,p.q)==false
        and get(Q.IsRepeatableQuest,p.q)==false and get(Q.IsQuestReplayable,p.q)~=true
        and get(Q.GetRequiredMoney,p.q)==0 and type(c.outdoorOptions)=="table"
        and type(s)=="table" and s.currentMap==c.mapID and s.rawPlayerMap==c.rawMapID) then return false end
    local progress,ceiling=get(UnitXP,"player"),get(UnitXPMax,"player")
    if not (n(progress) and id(ceiling) and progress<ceiling and p.xp>=ceiling-progress) then return false end
    local xp=get(_G.GetQuestLogRewardXP,p.q)
    if not id(xp) then xp=get(Q.GetQuestRewardXP,p.q) end
    if xp~=p.xp then return false end
    for i=1,min(4,#c.outdoorOptions) do
        local option=c.outdoorOptions[i]
        local a,item=option.area,option.step
        if item and item.id==p.q and item.actionable and item.action=="pick_up" and item.giver==p.actor
            and item.xpConfidence=="verified" and item.xp==p.xp
            and not (item.partyDeferred or item.completionWindow or item.delivery or item.crossChartWork)
            and a and a.map==c.mapID then
            local source=a.sources[item.id]
            if not (source and source.offerPlaceID==a.id and source.offerMap==c.mapID) then return false end
            local proof=get(AT.GetLevelingMaterialPrep,source.quest,a,s,{})
            return proof and id(proof.entity) and proof.actor==p.actor and proof.map==c.mapID
                and proof.x==p.x and proof.y==p.y
        end
    end
    return false
end
function AT.LevelingPreparedApproachChanged(c,decision,snapshot)
    local watched=decision and decision.preparedApproaches
    if not (c and watched) then return false end
    local x,y,mw,mh,sameScope=preparedOrigin(c)
    local now=get(GetTime)
    local Q=C_QuestLog
    for i=1,min(3,#watched) do
        local p=watched[i]
        if x==nil and p.near and sameScope and not p.missing and finite(now,2147483647)
            and finite(p.lastNear,2147483647) and now>=p.lastNear and now-p.lastNear<=4 then
            -- Keep one previous observed near decision through a blind
            -- read, never create one from it. Only this grace path checks
            -- the already known carried stacks. A changed stack uses
            -- the existing light forecast invalidation, not a census.
            if get(AT.CheckLevelingMaterialChange,snapshot)==true then return true,true end
            if not preparedOfferStillVerified(c,p,snapshot,Q) then return true end
            p.missing=true
        else
            local inside=preparedInRange(p,x,y,mw,mh)
            if inside~=p.near and (not inside or Q and id(p.q)
                and get(Q.IsOnQuest,p.q)==false and get(Q.IsQuestFlaggedCompleted,p.q)==false
                and get(Q.IsQuestDisabledForSession,p.q)==false) then return true end
            if x~=nil then
                p.missing=nil
                if inside and p.near then p.lastNear=now end
            end
        end
    end
    return false
end

local function outdoorActivity(c,a,item,sourceRank,snapshot)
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
    local zero=observed and item.xpConfidence=="verified" and item.xp==0
    local action=observed and item.action=="pick_up" and not item.partyDeferred and not zero and src.quest.confirmed
        and not src.quest.held and not src.quest.journeyUnavailable and src.quest.status=="Pick up"
    local chart=observed and src.offerMap or a.map
    local point=observed and src.quest.levelingOfferPoints and src.quest.levelingOfferPoints[src.offerPlaceID]
    local blockers={}
    local spot=chart==c.mapID
    if item.fee then blockers[1]="Offer confirmed. "..AT.LevelingForecastFeeText(item.fee)
    elseif not observed then blockers[1]="This is a recorded location to check, not a current offer."
    elseif item.partyDeferred then blockers[1]="Check the suggested party size before committing to these objectives."
    elseif zero then blockers[1]="This quest is offered, but it has no XP reward."
    elseif not spot then blockers[1]="The offer is confirmed. A travel path has not been verified." end
    local workZone=observed and item.crossChartWork~=nil and item.crossChartWork==a.name and chart~=a.map and item.crossChartWork or nil
    if workZone then blockers[#blockers+1]="After pickup, objectives are in "..workZone..". Travel for that leg is unverified." end
    local material=observed and item.materialsReady
    local delivery=observed and item.delivery
    if delivery then blockers[#blockers+1]=(delivery.report and "The XP pays after reporting in "
        or "The XP pays after delivery in ")..delivery.area.."; that trip is not verified." end
    local external=action and not (delivery or material) and snapshot
        and AT.GetLevelingExternalHandIn(a,item,src,snapshot)
    if external then blockers[#blockers+1]="After objectives, the recorded hand-in is in "..external.area
        ..". No route is verified." end
    local verifiedPrepared=action and preparedPoint(c,a,item,material,chart,point) or nil
    local confidence=observed and item.xpConfidence
    -- The short comparison uses the same party-appropriate working set
    -- as the ranker's preferred counts/rewards. Keep deferred offers
    -- visible, but neither credit their XP nor let an unread deferred
    -- reward invalidate two otherwise complete first-pickup alternatives.
    local fullyReported
    if n(a.preferredUnknown) and n(a.preferredEstimated) then
        fullyReported=a.preferredUnknown==0 and a.preferredEstimated==0
    else
        -- Older adapters without scoped evidence stay conservative.
        fullyReported=a.confirmed-(a.pickupZero or 0)==(a.preferredCount or 0)-(a.preferredZero or 0)
            and a.pickupUnknown==0 and a.pickupEstimated==0
    end
    local goal=text(get(AT.GetLevelingFieldGoal,item.id))
    local startCount=a.preferredCount and math.max(0,a.preferredCount-(a.preferredZero or 0)) or nil
    local e={available=startCount or a.confirmed or 0,reportedXP=confidence=="verified" and item.xp or 0,
        estimatedXP=confidence=="estimate" and item.xp or 0,
        unknownRewards=confidence~="verified" and confidence~="estimate" and 1 or 0,scouts=a.leads or 0,
        reportedZeroRewards=confidence=="verified" and item.xp==0 and 1 or 0,
        rewardScope="after_outdoor_quest"}
    return {kind="outdoor",stage="expedition",id=a.id,title=a.name,mapID=a.map,
        disposition=action and "actionable" or "preview",evidence=e,sourceRank=sourceRank or 1,
        horizon={confirmed=a.preferredCount and a.preferredCount-(a.preferredZero or 0),
            reported=a.preferredVerified,workload=a.preferredWork,
            completionWindow=item.completionWindow,deliveryArea=delivery and delivery.area or external and external.area,
            deliveryReport=delivery and delivery.report or external and true,
            preparedPoint=verifiedPrepared,
            preparedHere=verifiedPrepared and preparedInRange(verifiedPrepared,preparedOrigin(c)) or nil,
            fullyReported=fullyReported},
        readiness={travel=spot and "here" or "unknown",entry="unknown",party="unknown"},
        provenance={offer=observed or "recorded",reward=confidence or "unknown",history="leveling_census"},
        steps={{kind=observed and "pickup" or "scout",actionable=action,
            title=(item.fee and "Review " or observed and "Pick up " or "Check for ")..item.name,
            detail=item.fee and item.recordedDetail or observed and item.objectStarter and ("Interact with "..item.objectStarter)
                or item.giver and ((observed and "Quest giver: " or "Recorded contact: ")..item.giver) or nil,
            questID=item.id,actor=item.giver,mapID=chart,routeEvidence=observed and "scene" or "unknown",
            x=type(point)=="table" and point.x or nil,y=type(point)=="table" and point.y or nil},
            {kind=delivery and "travel" or "objectives",title=delivery and AT.FormatLevelingCourierLeg(delivery)
                or material and "Materials already in your bags"
                or workZone and ("Do the objectives in "..workZone) or "Complete the objectives",
                detail=delivery and "After pickup. No route or travel time verified."
                    or material and ("You already carry "..material.list..". Check credit after accepting.") or goal,
                mapID=delivery and delivery.map or workZone and a.map or nil,routeEvidence="unknown"},
            {kind="turnin",title=delivery and ("Turn in to "..delivery.actor)
                    or material and ("Return to "..material.actor)
                    or external and (external.actor.." in "..external.area) or "Turn it in for the quest reward",
                detail=material and "Once the quest confirms the materials, hand it in. Not ready yet."
                    or external and "Recorded hand-in after objectives. No route verified." or nil,
                actor=delivery and delivery.actor or material and material.actor or external and external.actor,questID=item.id,
                mapID=delivery and delivery.map or material and material.map or external and external.map,routeEvidence="unknown"}},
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
                local withheld=text(q.levelingPayoutHint)
                local reward=not withheld and id(q.exactXP) and q.exactXP or 0
                local gated=withheld
                if withheld and (q.id==8470 and item==20741 or q.id==8471 and item==20742) then
                    local standing=q.levelingCarriedPayoutStanding
                    if standing=="met" then gated=nil
                    elseif standing=="below_neutral" then gated="Requires Neutral with Timbermaw Hold before handing this quest in." end
                end
                local goal=text(get(AT.GetLevelingFieldGoal,q.id))
                local dungeon=place.kind=="dungeon"
                out[#out+1]={kind="bag",stage="bag_start",id="bag:"..q.id..":"..item,title=q.name,
                    disposition=ready and "actionable" or "blocked",sourceRank=q.id,
                    evidence={available=ready and 1 or 0,reportedXP=reward,unknownRewards=reward==0 and 1 or 0,
                        rewardScope=dungeon and "after_dungeon_quest" or "after_outdoor_quest"},
                    provenance={offer="native_bag_item",reward=gated and "gated" or reward>0 and "verified" or "unknown"},
                    blockers=gated and {gated} or nil,
                    steps={{kind="open_item",title=itemName,detail=ready and "Use this item in your bags to open the quest."
                        or "This item starts a quest once there is room in your quest log.",
                        questID=q.id,itemID=item,actionable=ready,routeEvidence="none"},
                        {kind="objectives",title="Review the objectives after accepting",detail=goal or "Read the quest in your quest log.",routeEvidence="unknown"},
                        {kind="turnin",title=gated and "Reputation required for hand-in" or "Complete the quest before collecting XP",
                            detail=gated or dungeon and "This is not a verification of dungeon entry or party readiness." or nil,
                            routeEvidence="unknown"}},
                    token={owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,mapID=c.mapID,rawMapID=c.rawMapID,
                        placeID=snapshot.currentPlaceID,questID=q.id,itemID=item,method="native_bag_item"}}
            end
        end
    end
    return out
end

-- Optional current hand-in, kept outside every area's prospect cohort.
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
local function signedRecipient(quest,map,x,y,side)
    local entity,actor
    local db=AT.NQTDB or {}
    if db.RoamingTurnInIdentities and db.RoamingTurnInIdentities[quest] then return end
    for _,rows in ipairs({AT.ObservedQuestTurnIns or {},db.VerifiedCompletionTurnIns or {},
        AT.ForeverVerifiedEndpointReferences or {},AT.ForeverSupplementalTurnInReferences or {}}) do
        for _,r in ipairs(rows[quest] or {}) do
            if (r[6]==side or r[6]==0) and r[1]==map and coordinate(r[2]) and coordinate(r[3])
                and math.abs(r[2]-x)+math.abs(r[3]-y)<=.003 then
                if r[4]~=1 or not id(r[5]) or not text(r[7])
                    or entity and (r[5]~=entity or r[7]~=actor) then return end
                entity,actor=r[5],r[7]
            end
        end
    end
    return entity,actor
end

local function scopedPayoutPool(s,sources)
    return type(sources)=="table" and sources.snapshot==s and type(sources.byQuest)=="table"
end
local function payoutProof(s,c,sources,v)
    -- The stock point comes from this census, not a new POI request. Cache
    -- only positive structural proof, never live readiness, fees or XP.
    if v.proof then return v.proof end
    if sources.proofBudget<=0 then return end
    sources.proofBudget=sources.proofBudget-1
    local q=v.quest
    local m,actor,x,y=AT.GetLevelGuideReadyHandoff(q,c.mapID,s)
    if m~=c.mapID or actor~=v.actor or x~=v.x or y~=v.y then return end
    local proof={questID=q.id,title=q.name,actor=actor,entity=v.entity,mapID=m,x=x,y=y,
        owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,rawMapID=c.rawMapID,
        placeID=s.currentPlaceID,method="native_ready_point",outdoor=v.outdoor}
    v.proof=proof
    return proof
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
            -- The stock POI schema allows an omitted childDepth. Accept
            -- ordinary nil on the exact ready map, not a protected field,
            -- projected child, or conflicting destination alias.
            local depth,ui=r.childDepth,r.uiMapID
            if payoutField(r,"mapID")==c.mapID and payoutField(r,"isMapIndicatorQuest")==false
                and ordinary(depth) and (depth==nil or depth==0)
                and ordinary(ui) and (ui==nil or ui==c.mapID)
                and ordinary(r.isMapTransition) and (r.isMapTransition==nil or r.isMapTransition==false)
                and ordinary(r.isHidden) and (r.isHidden==nil or r.isHidden==false)
                and coordinate(x) and coordinate(y) and prev~=false
                and (not prev or prev.x==x and prev.y==y) then spots[q]={x=x,y=y}
            else spots[q]=false end
        end
    end
    if not next(spots) then return out end
    -- Place/efficiency order is not proximity. Index the same held-ready
    -- census before imposing the original eight live samples per choice.
    local byQuest={}
    local side=c.faction=="Alliance" and 1 or 2
    out.snapshot,out.byQuest,out.proofBudget=s,byQuest,8
    for _,place in ipairs(s.places or {}) do
        for _,q in ipairs(place.quests or {}) do
            local point=spots[q.id]
            if point and q.held and q.confirmed and q.status=="Turn in"
                and not q.lowXP and not q.journeyActiveRepeat and not q.journeyFailed and not q.journeyUnavailable
                and not q.levelingPayoutDelay and not q.waitingForWool and not q.waitingForSilk and id(q.exactXP) and text(q.name) then
                local prior=byQuest[q.id]
                if prior==nil then
                    -- Index only plausible signed recipients; the held phase
                    -- still needs the original exact live/snapshot handoff.
                    local entity,actor=signedRecipient(q.id,c.mapID,point.x,point.y,side)
                    if entity then
                        if #out==64 then return {} end
                        local v={questID=q.id,quest=q,place=place,x=point.x,y=point.y,actor=actor,entity=entity,outdoor=place.kind=="zone"}
                        out[#out+1],byQuest[q.id]=v,v
                    else byQuest[q.id]=false end
                elseif prior and (prior.quest~=q or prior.outdoor~=(place.kind=="zone")) then
                    byQuest[q.id]=false -- inconsistent duplicate phase/category
                end
            end
        end
    end
    return out
end
-- Combined payouts need independent ordinary objective evidence. Two
-- concurrent Ready flags can consume the same cloth, money or quest item.
-- The full, unchanged stock objective shape and carried quantity must
-- agree; we deliberately do not add same-item quests or any fee here.
local itemCounterKeys={"itemID","itemId","objectID","objectId"}
local creatureCounterKeys={"npcID","creatureID","monsterID","objectID","objectId"}
local function readyCounterIdentity(q,row,kind,entity,got,count)
    local keys=kind=="item" and itemCounterKeys or creatureCounterKeys
    local typed=false
    for index,key in ipairs(keys) do
        local n=row[key]
        if not ordinary(n) or n~=nil and n~=entity then return false end
        if n~=nil and index<=(kind=="item" and 2 or 3) then typed=true end
    end
    local caption=payoutField(row,"text")
    if kind=="monster" and get(AT.IsScriptedQuestObjective,q,row,caption)==true then return false end
    local name
    if kind=="item" then
        name=get(C_Item and C_Item.GetItemNameByID,entity) or payoutField(AT.ForeverQuestItemNames,entity)
    else
        name=payoutField(payoutField(payoutField(AT.QuestMobData,"creatures"),entity),1)
    end
    local expected=text(name) and (kind=="item" and "%s: %d/%d" or "%s slain: %d/%d"):format(name,got,count)
    if expected and caption==expected then return true end
    -- Known stock-looking text may not contradict the exact unit.
    return typed and not (expected and text(caption) and caption:match(":%s*%d+%s*/%s*%d+%s*$"))
end
local function circuitRequirements(v,dungeon,checkIdentity)
    if v.outdoor~=(not dungeon) then return end
    local Q=C_QuestLog
    local q=v.questID
    local plan=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local expected=plan and plan[10]
    if not (plan and plan[4]==(dungeon and 81 or 0) and plan[9]==v.title and type(expected)=="table"
        and #expected>=1 and #expected<=8 and get(Q and Q.IsRepeatableQuest,q)==false
        and get(Q and Q.GetRequiredMoney,q)==0
        and not (AT.ForeverLevelingCompletionWindows and AT.ForeverLevelingCompletionWindows[q])) then return end
    local timer=get(Q and Q.GetTimeAllowed,q)
    if type(timer)=="number" and timer>0 then return end
    local live=get(Q and Q.GetQuestObjectives,q)
    if not (type(live)=="table" and #live==#expected) then return end
    local items={}
    local exact=checkIdentity and true or nil
    for i,o in ipairs(expected) do
        local r=live[i]
        local kind=o[1]==1 and "monster" or o[1]==2 and "item"
        local count=o[3]
        local got=payoutField(r,"numFulfilled")
        if not (kind and id(o[2]) and id(count) and n(got) and got>=count
            and payoutField(r,"type")==kind and payoutField(r,"finished")==true
            and payoutField(r,"numRequired")==count) then return end
        if exact and (got%1~=0 or not readyCounterIdentity(q,r,kind,o[2],got,count)) then exact=false end
        if kind=="item" then items[o[2]]=(items[o[2]] or 0)+count end
    end
    for item,needed in pairs(items) do
        local amount=get(C_Item and C_Item.GetItemCount,item,false,false,false,false)
        if not (n(amount) and amount>=needed) then return end
    end
    return items,exact
end
-- Freeing a log slot is useful even when this one payment cannot level
-- the character. Reuse the available signed recipient and complete
-- item/currency proof; a ready flag by itself does not prove payout.
function AT.GetLevelingVerifiedSlotHandIn(s,c,sources,work)
    if not (payoutScope(c,s) and c.slots==0 and scopedPayoutPool(s,sources)
        and type(work)=="table" and work.phase=="turn_in" and work.raw==c.rawMapID
        and work.owner==c.owner and work.guid==c.guid and work.level==c.level and work.map==c.mapID
        and id(work.id) and coordinate(work.x) and coordinate(work.y)) then return end
    local Q,q=C_QuestLog,work.id
    local candidate=sources.byQuest[q]
    if not (candidate and candidate.outdoor and candidate.quest.name==work.name
        and candidate.x==work.x and candidate.y==work.y
        and get(Q and Q.IsOnQuest,q)==true and get(Q and Q.ReadyForTurnIn,q)==true
        and get(Q and Q.IsQuestDisabledForSession,q)==false and get(Q and Q.IsQuestFlaggedCompleted,q)==false
        and get(Q and Q.IsQuestTrivial,q)==false and get(Q and Q.IsFailed,q)~=true
        and not (c.owner.levelGuideTurnIns and c.owner.levelGuideTurnIns[q])
        and not get(AT.GetLevelGuideTimbermawPayoutDelay,q,{})
        and not get(AT.GetLevelGuideCentaurPayoutDelay,q,{})) then return end
    local v=payoutProof(s,c,sources,candidate)
    if v and v.actor==work.actor and circuitRequirements(v) then return v end
end

local function samePayoutContact(a,b)
    return a.actor==b.actor and a.entity==b.entity and a.mapID==b.mapID and a.x==b.x and a.y==b.y
end
local function circuitCompatible(a,b)
    if a.proof.questID==b.proof.questID or a.proof.title==b.proof.title then return end
    if a.stockCircuitPartner and a.stockCircuitPartner~=b.proof.questID
        or b.stockCircuitPartner and b.stockCircuitPartner~=a.proof.questID then return end
    if (a.dungeonSource or b.dungeonSource) and not (a.exactCounters and b.exactCounters) then return end
    for item in pairs(a.items) do if b.items[item] then return end end
    -- Frozen authored dependencies may also expose two simultaneously
    -- advertised versions of one payout while the client updates.
    local db=AT.NQTDB
    local function dependent(from,to)
        local left,seen={from},{}
        for i=1,24 do
            if #left==0 then return false end
            local q=table.remove(left)
            if q==to then return true end
            if not seen[q] then
                seen[q]=true
                local hard=db and db.RecordedStartPrerequisites
                local soft=db and db.GuideChainPredecessors
                for _,k in ipairs(hard and hard[q] or {}) do left[#left+1]=k end
                for _,k in ipairs(soft and soft[q] or {}) do left[#left+1]=k end
            end
        end
        return #left>0
    end
    local function signedDungeonDependency(e,other)
        local place=e.dungeonSource
        if not place then return end
        local id=e.proof.questID
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
        local rule=get(AT.GetLevelGuideDungeonPrerequisite,id,def,place)
        for _,q in ipairs(payoutField(rule,9) or {}) do
            if dependent(q,other.proof.questID) then return true end
        end
    end
    return not dependent(a.proof.questID,b.proof.questID) and not dependent(b.proof.questID,a.proof.questID)
        and not signedDungeonDependency(a,b) and not signedDungeonDependency(b,a)
end
-- A dungeon-origin reward can join a local hand-in only after the
-- native quest log has already settled its completed objectives. No
-- instance entry, new offer, future payout or chart outside this stop.
-- Exact independently held, same-recipient one-time pairs with nonoverlapping
-- counters. The catalog ancestry is incomplete: it cannot qualify a new
-- stock pair just because it does not record a dependency. Only the missing
-- alias arm consumes this evidence; existing enriched pairs are unchanged.
local stockReadyCircuitPartners={
    [4729]=4862,[4862]=4729, -- Kibler, Blackrock Spire.
    [4768]=7201,[7201]=4768, -- Shadowmage Vivian Lagrave, Spire / Depths.
    [95787]=95788,[95788]=95787, -- Loremaster Dibbs, The Drowned City.
    [4286]=3823, -- Oralius, Depths and a separate outdoor quest.
    [6163]=6042, -- Nathanos Blightcaller, Stratholme and separate outdoor work.
}
local function exactDungeonCircuitMember(s,c,source,e,group)
    local Q=C_QuestLog
    local v=e.proof
    local q=v.questID
    local row=source and source.quest
    local place=source and source.place
    local members=get(AT.ForeverDungeonsForQuest,q)
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    if not (row and row.eligible==true and place and place.kind=="dungeon" and type(members)=="table"
        and #members==1 and members[1]==place.name and row.exactXP==e.xp
        and def and id(def[2]) and row.level==def[2] and get(Q.GetQuestDifficultyLevel,q)==def[2]
        and s.listedQuestIDs and s.listedQuestIDs[q] and s.completed and s.completed[q]==false
        and not (s.retiredPending and s.retiredPending[q] or s.hiddenQuestIDs and s.hiddenQuestIDs[q]
            or row.journeyLiveIncomplete or row.journeySplitDungeonProgress
            or get(AT.IsLevelGuideMixedDungeonQuest,q)
            or get(AT.IsLevelingUpperBlackrockPrep,q,place.id))
        and v.mapID==c.mapID and source.entity==v.entity and source.actor==v.actor
        and get(Q.IsFailed,q)==false and get(Q.ReadyForTurnIn,q)==true) then return end
    local index=get(Q.GetLogIndexForQuestID,q)
    local native=id(index) and index<=512 and get(Q.GetInfo,index)
    if not (payoutField(native,"questID")==q and payoutField(native,"title")==v.title
        and payoutField(native,"isHeader")==false and payoutField(native,"isHidden")==false
        and payoutField(native,"isTask")==false and payoutField(native,"level")==def[2]) then return end
    local done=native.isComplete
    if not ordinary(done) then return end
    if done==true or done==1 then return true end
    local partner=stockReadyCircuitPartners[q]
    if done~=nil or c.stockQuestInfoReady~=true or not partner then return end
    for _,other in ipairs(group) do
        if other.proof.questID==partner then e.stockCircuitPartner=partner;return true end
    end
end
local function readyCircuit(s,c,sources,eligible,gap)
    local locale=get(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local groups={}
    for _,e in ipairs(eligible) do
        local match
        for _,g in ipairs(groups) do
            if samePayoutContact(g[1].proof,e.proof) then match=g;break end
        end
        if match then match[#match+1]=e else groups[#groups+1]={e} end
    end
    local function closed(f) return not f or get(payoutField(f,"IsVisible"),f)==false end
    local outside=c.dungeons==true and get(IsIndoors)==false and get(IsInRaid)==false
        and get(UnitIsDeadOrGhost,"player")==false and closed(_G.QuestFrame) and closed(_G.GossipFrame)
    local selected
    for _,g in ipairs(groups) do
        if #g>=2 then
            local proven={}
            local includesDungeon
            if outside then
                for _,e in ipairs(g) do if not e.proof.outdoor then includesDungeon=true;break end end
            end
            for _,e in ipairs(g) do
                local v=e.proof
                local dungeon=not v.outdoor
                local src=sources.byQuest[v.questID]
                if not dungeon or outside and exactDungeonCircuitMember(s,c,src,e,g) then
                    e.items,e.exactCounters=circuitRequirements(v,dungeon,includesDungeon)
                    e.dungeonSource=dungeon and src.place or nil
                    if e.items then proven[#proven+1]=e end
                end
            end
            local best,bestXP
            local function offer(total,a,b,c)
                local length=c and 3 or 2
                if total>=gap and (not best or length<#best or length==#best and total>bestXP) then
                    best,bestXP=c and {a,b,c} or {a,b},total
                end
            end
            for i,a in ipairs(proven) do
                for j=i+1,#proven do
                    local b=proven[j]
                    if circuitCompatible(a,b) then
                        local xp=a.xp+b.xp
                        offer(xp,a,b)
                        if not best or #best==3 then
                            for k=j+1,#proven do
                                local c=proven[k]
                                if xp+c.xp>=gap and circuitCompatible(a,c) and circuitCompatible(b,c) then offer(xp+c.xp,a,b,c) end
                            end
                        end
                    end
                end
            end
            if best then
                -- Separate NPCs/cards may each be feasible. Without
                -- comparable routes, don't choose a multi-quest stop between them.
                if selected then return end
                selected={members=best,xp=bestXP}
            end
        end
    end
    return selected
end
local function carriedPayoutCopper()
    local coins=get(GetMoney)
    if finite(coins,9007199254740991) and coins%1==0 then return coins end
end
-- Exact quest-required money objectives in the Forever client records.
-- This is not the quest's money reward, any shop price, or the price of
-- reaching a contact. Never infer it from a description or another stage.
local forecastFees={
    [5514]={150000,55,57,28,2,"Mold Rhymes With...",1420,.833,.692,"Apothecary Dithers",11057},
    [5538]={150000,55,57,28,1,"Mold Rhymes With...",1422,.427,.838,"Alchemist Arbington",11056,true},
    [94669]={10000,36,41,16591,2,"Pay to Play",2548,.6562,.2137,"Jezap Jinglesprocket",257062},
    [95296]={1000,36,40,16591,0,"Shipping and Handling",2548,.7707,.5297,"Friz Frazzlespark",255897},
}
local function forecastMoney(cost,balance)
    if balance==nil then return "unknown" end
    if balance>=cost then return "covered" end
    return "short"
end
local function foregroundFeeOffer(s,q,r,method,checks)
    local stamp,dialog=s.levelingOfferIdentity,s.pickupDialogue
    local Q=C_QuestLog
    if not (s.currentMap==r[7] and type(stamp)=="table" and type(dialog)=="table"
        and dialog.owner==stamp.owner and dialog.guid==stamp.guid and dialog.faction==stamp.faction
        and q.journeyLiveOfferEntity==r[11] and q.journeyLiveOfferActor==r[10]
        and q.verifiedLevel==true and q.eligible==true and get(UnitIsDeadOrGhost,"player")==false
        and get(Q and Q.IsQuestTrivial,q.id)==false and get(Q and Q.IsQuestReplayable,q.id)~=true
        and id(q.level) and get(Q and Q.GetQuestDifficultyLevel,q.id)==q.level) then return end
    if method=="gossip" or method=="greeting" then
        checks.feeMenus=checks.feeMenus or {}
        local menu=get(AT.ReadLevelGuideNativePickupMenu,r[7],method,checks.feeMenus)
        local entry=menu and menu.offers[q.id]
        return entry and entry.available and entry.title==q.name and menu.npc==r[11] and menu.actor==r[10]
            and (method~="gossip" or entry.level==q.level)
    end
    if method~="detail" then return end
    local pane,accept,info=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
    local function visiblePanel(p)
        return ordinary(p) and (type(p)=="table" or type(p)=="userdata") and get(p.IsVisible,p)
    end
    local function visible()
        return ordinary(info) and type(info)=="table" and ordinary(info.acceptButton)
            and info.acceptButton==accept and ordinary(info.questLog) and info.questLog~=true
            and ordinary(info.mapView) and info.mapView~=true
            and visiblePanel(pane)==true and visiblePanel(accept)==true
            and visiblePanel(_G.GossipFrame)~=true and visiblePanel(_G.QuestFrameGreetingPanel)~=true
    end
    if not visible() or get(UnitExists,"questnpc")~=true or get(UnitIsPlayer,"questnpc")~=false then return end
    local who=get(UnitGUID,"questnpc")
    return text(who) and #who<=128 and tonumber(who:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==r[11]
        and get(UnitName,"questnpc")==r[10] and get(GetQuestID)==q.id and get(GetTitleText)==q.name
        and get(UnitGUID,"questnpc")==who and get(UnitName,"questnpc")==r[10]
        and get(C_Map and C_Map.GetBestMapForUnit,"player")==r[7] and visible()
end
function AT.GetLevelingForecastFee(s,q,offer,checks)
    local r=forecastFees[q.id]
    if not (r and q.confirmed and q.status=="Pick up" and not q.held and not q.locked
        and not q.journeyUnavailable and not q.journeyFailed and not q.journeyCarriedStartItem
        and offer.kind=="zone" and offer.id=="zone:"..r[7] and offer.map==r[7]
        and s.completed and s.completed[q.id]==false and q.name==r[6]) then return end
    local side=courierSide(s)
    if not (side and (r[5]==0 or side==r[5]) and s.level>=r[2] and s.level<60
        and id(s.currentMap) and s.currentPlaceID=="zone:"..s.currentMap
        and s.rawPlayerMap==s.currentMap and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false) then return end
    local locale=get(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    if type(GetBuildInfo)~="function" then return end
    local version,raw,_,interface=GetBuildInfo()
    local b=ordinary(raw) and tonumber(raw)
    if not (ordinary(version) and version=="1.60.1" and ordinary(interface) and (interface==16000 or interface==16001)
        and (b==71139 or b==71346 or b==71309 and not r[12])) then return end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
    if not (d and d[1]==r[2] and d[2]==r[3] and d[3]==r[4] and d[4]==0 and d[9]==r[6]) then return end
    local Q=C_QuestLog
    if not (get(Q and Q.IsOnQuest,q.id)==false and get(Q and Q.IsQuestFlaggedCompleted,q.id)==false
        and get(Q and Q.IsRepeatableQuest,q.id)==false and get(Q and Q.IsQuestDisabledForSession,q.id)==false) then return end
    local method=q.journeyOffers and q.journeyOffers[offer.id]
    local chart=get(C_Map and C_Map.GetMapInfo,r[7])
    if not (type(chart)=="table" and ordinary(chart.mapType) and chart.mapType==3) then return end
    if method=="map_offer" then
        local point=q.levelingOfferPoints and q.levelingOfferPoints[offer.id]
        local actor=get(AT.GetLevelGuideOfferActor,q,offer.id)
        if not (point and point.map==r[7] and coordinate(point.x) and coordinate(point.y)
            and math.abs(point.x-r[8])+math.abs(point.y-r[9])<=.002) then return end
        if actor and actor~=r[10] or point.catalogEntity and point.catalogEntity~=r[11] then return end
        if not actor then
            -- The stock POI carries the exact quest and marker, not a giver name.
            -- For the two old mold starts only, use the independently documented
            -- faction-specific NPC and position. A newer conflicting record vetoes.
            if not (point.stockAnonymous and (q.id==5514 or q.id==5538)) then return end
            local function agrees(rows)
                for _,t in ipairs(rows and rows[q.id] or {}) do
                    if (t[4]==0 or t[4]==side) and (t[1]~=r[7] or t[5]~=r[11] or t[6]~=r[10] or t[7]==1) then
                        return false
                    end
                end
                return true
            end
            if not (agrees(AT.LevelGuideQuestGivers) and agrees(AT.LevelGuideMoreOffers)
                and agrees(AT.NQTDB and AT.NQTDB.ClassicStarts)) then return end
        end
    elseif not foregroundFeeOffer(s,q,r,method,checks) then return end
    -- A positive, exact by-ID observation is required. Unavailable, zero
    -- or contradictory required-money reads do not change ordinary admission.
    if get(Q and Q.GetRequiredMoney,q.id)~=r[1] then return end
    if not checks.affordability then
        checks.balance=carriedPayoutCopper()
        checks.affordability={}
    end
    local status=forecastMoney(r[1],checks.balance)
    checks.affordability[r[1]]=status
    -- Both exact Riverglades charges use the same native purse. Keep the
    -- authenticated offer identities only for the optional Compare note.
    if offer.map==s.currentMap and q.eligible==true and (q.id==94669 or q.id==95296) then
        if not checks.joint then checks.joint={} end
        checks.joint[q.id]=q
    end
    if status=="short" then
        return {amount=r[1],actor=r[10],reportedXP=id(q.exactXP) and q.exactXP or nil}
    end
end
local function forecastCoins(n)
    local g,si,c=math.floor(n/10000),math.floor(n/100)%100,n%100
    local t={}
    if g>0 then t[#t+1]=g.."g" end
    if si>0 then t[#t+1]=si.."s" end
    if c>0 or #t==0 then t[#t+1]=c.."c" end
    return table.concat(t," ")
end
function AT.GetLevelingJointFeeEvidence(s,checks)
    local pair=checks.joint
    if not (pair and pair[94669] and pair[95296]) then return end
    local total=forecastFees[94669][1]+forecastFees[95296][1]
    return {deposit=pair[94669],customs=pair[95296],total=total,cost=forecastCoins(total),
        status=forecastMoney(total,checks.balance)}
end
function AT.LevelingForecastFeesChanged(s)
    local prior=s.levelingForecastFees
    if not (type(prior)=="table" and next(prior) and courierSide(s)
        and s.rawPlayerMap==s.currentMap and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false) then return false end
    local balance=carriedPayoutCopper()
    for cost,was in pairs(prior) do
        if forecastMoney(cost,balance)~=was then return true end
    end
    local joint=s.levelingJointFeeEvidence
    return false,joint and forecastMoney(joint.total,balance)
end
function AT.LevelingForecastFeeText(f)
    if not f then return end
    return ("Needs %s before payout. Not enough carried coin."):format(forecastCoins(f.amount))
end
function AT.LevelingPayoutAffordabilityChanged(c)
    local previous=type(c)=="table" and c.payoutFees
    if type(previous)~="table" or not next(previous) then return false end
    local coins=carriedPayoutCopper()
    for needed,was in pairs(previous) do
        if (coins~=nil and coins>=needed)~=was then return true end
    end
    return false
end
-- A signed live reward panel needs no POI or player position. The
-- recipient records corroborate identity only; the visible panel supplies
-- readiness and XP. Inspect just the exact current held row, not the log.
local function openLevelingPayout(s,c,gap)
    local complete=_G.QuestFrameCompleteQuestButton
    local info,rewards=_G.QuestInfoFrame,_G.QuestInfoRewardsFrame
    local function rewardVisible()
        local enabled=get(payoutField(complete,"IsEnabled"),complete)
        return (enabled==true or enabled==1) and payoutField(info,"acceptButton")==complete and payoutField(info,"rewardsFrame")==rewards
            and payoutField(info,"chooseItems")==true and ordinary(info.questLog) and info.questLog~=true
            and ordinary(info.mapView) and info.mapView~=true
            and get(payoutField(_G.QuestFrame,"IsVisible"),_G.QuestFrame)==true
            and get(payoutField(_G.QuestFrameRewardPanel,"IsVisible"),_G.QuestFrameRewardPanel)==true
            and get(payoutField(complete,"IsVisible"),complete)==true
            and _G.QuestRewardScrollChildFrame~=nil
            and get(payoutField(rewards,"GetParent"),rewards)==_G.QuestRewardScrollChildFrame
            and get(payoutField(rewards,"IsVisible"),rewards)==true
    end
    if not (type(info)=="table" and ordinary(info) and ordinary(complete) and complete
        and ordinary(rewards) and rewards and c.raid==false and rewardVisible()
        and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false) then return end
    local qid=get(GetQuestID)
    local q=id(qid) and payoutField(s.readyTurnInsHere,qid)
    if not (q and q.held and q.confirmed and q.status=="Turn in" and q.journeyTurnInMap==c.mapID
        and q.fits and q.eligible and q.min<=c.level
        and not (q.lowXP or q.journeyFailed or q.journeyUnavailable or q.journeyLiveIncomplete
            or q.journeyActiveRepeat or q.levelingPayoutDelay or q.waitingForWool or q.waitingForSilk
            or payoutField(s.completed,qid)~=false or payoutField(c.owner.levelGuideTurnIns,qid)
            or payoutField(s.hiddenQuestIDs,qid) or payoutField(s.retiredPending,qid))) then return end
    if type(GetBuildInfo)~="function" then return end
    local valid,version,build,_,interface=pcall(GetBuildInfo)
    local locale=get(GetLocale)
    local chart=get(C_Map and C_Map.GetMapInfo,c.mapID)
    build=ordinary(build) and (type(build)=="string" or type(build)=="number") and tonumber(build)
    if not (valid and ordinary(version) and version=="1.60.1" and ordinary(interface) and (interface==16000 or interface==16001)
        and (build==71139 or build==71309 or build==71346) and (locale=="enUS" or locale=="enGB")
        and payoutField(chart,"mapType")==3 and text(payoutField(chart,"name"))) then return end
    local side=courierSide(s)
    if not side then return end
    local r=payoutField(payoutField(AT.ForeverNamedHandInPreviews,qid),side)
    local def=payoutField(AT.ForeverLevelGuideQuests,qid)
    local class,race=get(AT.ReadLevelGuideClassIdentity),get(AT.ReadLevelGuideRaceIdentity)
    local mask=get(AT.GetLevelingGuideClassMask,qid,def)
    if not (r and r[2]==c.mapID and build>=r[4] and q.name==r[5] and payoutField(def,9)==r[5]
        and q.journeyDialogActor==r[3] and id(r[1]) and text(r[3])
        and id(class) and class<=53 and id(race) and (r[6]==0 or class==r[6])
        and (mask==nil or id(mask) and math.floor(mask/2^(class-1))%2==1)
        and get(AT.QuestCatalogRaceAllows,def[5],race,side)==true) then return end
    local db=AT.NQTDB or {}
    if payoutField(db.RoamingTurnInIdentities,qid) or get(AT.ForeverDungeonForQuest,qid) then return end
    -- Reuse the same conflict veto as the catalog contact preview. No
    -- archived role supplies a reward or location beyond the current chart.
    for _,refs in ipairs({AT.ObservedQuestTurnIns or {},AT.ForeverVerifiedEndpointReferences or {},
        db.VerifiedCompletionTurnIns or {},db.TurnIns or {},AT.ForeverSupplementalTurnInReferences or {},
        AT.ForeverQuestNPCReferences or {},AT.ForeverATTQuestNPCReferences or {}}) do
        for _,p in ipairs(refs[qid] or {}) do
            local owner=p[6]
            if owner==0 or owner==side then
                if p[1]~=c.mapID or p[4]~=1 or p[5]~=r[1] or text(p[7]) and p[7]~=r[3] then return end
            elseif owner~=1 and owner~=2 then return end
        end
    end
    local old=payoutField(AT.ForeverTurnInAreaReferences,qid)
    if old and (old[4]==side or old[4]==0) and text(old[2]) and old[2]~=r[3] then return end
    local Q=C_QuestLog
    if not (get(UnitIsDeadOrGhost,"player")==false and get(Q and Q.IsOnQuest,qid)==true
        and get(Q and Q.IsQuestFlaggedCompleted,qid)==false and get(Q and Q.IsFailed,qid)==false
        and get(Q and Q.IsQuestDisabledForSession,qid)==false and get(Q and Q.IsQuestTrivial,qid)==false
        and get(Q and Q.IsRepeatableQuest,qid)==false and get(Q and Q.IsQuestReplayable,qid)~=true
        and get(Q and Q.ReadyForTurnIn,qid)==true and get(Q and Q.GetRequiredMoney,qid)==0
        and get(GetQuestMoneyToGet)==0) then return end
    local who=get(UnitGUID,"questnpc")
    local ok,actor,stage=pcall(AT.GetLevelGuideFollowHandInDialog,q,s)
    if not (ok and ordinary(actor) and actor==r[3] and ordinary(stage) and stage=="reward"
        and text(who) and #who<=128 and tonumber(who:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==r[1]) then return end
    local xpFrame=payoutField(rewards,"XPFrame")
    local choices,xp=get(GetNumQuestChoices),get(GetRewardXP)
    if not (n(choices) and choices<=16 and id(xp) and get(payoutField(xpFrame,"IsShown"),xpFrame)==true
        and get(GetTitleText)==q.name and get(GetQuestID)==qid and get(UnitGUID,"questnpc")==who
        and get(UnitName,"questnpc")==actor and get(UnitExists,"questnpc")==true and get(UnitIsPlayer,"questnpc")==false
        and courierSide(s)==side and get(UnitOnTaxi,"player")==false and get(IsInRaid)==false
        and payoutScope(c,s) and rewardVisible()) then return end
    if xp<gap then return end
    return {id="payout:dialog:"..qid..":"..r[1],kind="payout",stage="ready_turnin",title=q.name,
        mapID=c.mapID,disposition="actionable",
        evidence={available=1,reportedXP=xp,estimatedXP=0,unknownRewards=0,scouts=0,
            rewardScope="observed_ready_turnin",xpToLevel=gap,coversNextLevel=true},
        steps={{kind="turnin",title=q.name,actor=actor,questID=qid,mapID=c.mapID,reportedXP=xp,actionable=true,
            detail=choices>0 and "Choose a reward if needed, then finish the open hand-in in WoW."
                or "Finish the open hand-in in WoW.",routeEvidence="none"}},
        blockers={"Hand in using the open WoW reward window. Leave bag space if the reward needs it."},
        token={owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,mapID=c.mapID,rawMapID=c.rawMapID,
            placeID=s.currentPlaceID,questID=qid,actor=actor,entity=r[1],actorGUID=who,method="native_reward_dialog"}}
end

-- Exact outdoor hand-in scenes checked with ordinary Forever QuestInfo,
-- which does not contain the legacy isComplete alias.
local stockOutdoorFinish={
    [3823]={1428,9177,"Alliance"}, -- Oralius, Burning Steppes
    [6042]={1423,11878,"Horde"}, -- Nathanos Blightcaller, Eastern Plaguelands
}
-- A close, already earned, ordinary award is separate from the next-level
-- payout decision. It can interrupt leaving the zone; it does not replace
-- a current plan or supply a terrain/route claim.
local function nearbyOutdoorFinish(s,c,sources,eligible)
    if get(IsIndoors)~=false or get(UnitIsDeadOrGhost,"player")~=false or get(IsInRaid)~=false then return end
    local function closed(f) return not f or get(payoutField(f,"IsVisible"),f)==false end
    if not (closed(_G.QuestFrame) and closed(_G.GossipFrame)) then return end
    local chosen
    local Q=C_QuestLog
    for _,e in ipairs(eligible) do
        if e.distance<=75 then
            local v=e.proof
            local q=v.questID
            local candidate=sources.byQuest[q]
            local place=candidate and candidate.place
            local index=get(Q and Q.GetLogIndexForQuestID,q)
            local row=id(index) and index<=512 and get(Q.GetInfo,index)
            local legacy=payoutField(row,"isComplete")
            local scene=stockOutdoorFinish[q]
            local stock=scene and type(row)=="table" and ordinary(row.isComplete) and row.isComplete==nil
                and c.stockQuestInfoReady==true and v.method=="native_ready_point"
                and c.mapID==scene[1] and v.mapID==scene[1] and v.entity==scene[2] and c.faction==scene[3]
                and payoutField(row,"questLogIndex")==index and payoutField(row,"isTask")==false
                and payoutField(candidate and candidate.quest,"held")==true
                and payoutField(candidate.quest,"status")=="Turn in"
                and payoutField(s.listedQuestIDs,q)==true and payoutField(s.completed,q)==false
            local requirements
            if v.outdoor and place and place.id==s.currentPlaceID and place.map==c.mapID
                and payoutField(row,"questID")==q and payoutField(row,"title")==v.title
                and payoutField(row,"isHeader")==false and payoutField(row,"isHidden")==false
                and payoutField(row,"isTask")~=true and (legacy==1 or legacy==true or stock)
                and get(Q.IsFailed,q)==false then
                -- The caller already checked true native Ready, the
                -- current typed point, and a positive reported reward.
                -- Missing isComplete only permits proof of all actual
                -- objective rows; it is never evidence by itself.
                local inputs,exact=circuitRequirements(v,false,stock)
                requirements=inputs and (not stock or exact==true)
            end
            if requirements then
                if chosen and math.abs(e.distance-chosen.yards)<=5 and
                    (v.entity~=chosen.recipientEntity or v.x~=chosen.x or v.y~=chosen.y) then return end
                if not chosen or e.distance<chosen.yards or e.distance==chosen.yards and q<chosen.id then
                    chosen={id=q,phase="turn_in",name=v.title,actor=v.actor,recipientEntity=v.entity,
                        map=c.mapID,raw=c.rawMapID,level=c.level,owner=c.owner,guid=c.guid,faction=c.faction,
                        x=v.x,y=v.y,yards=e.distance,xp=e.xp,textOnly=true,nearbyFinish=true,
                        quest=candidate.quest,place=place}
                end
            end
        end
    end
    return chosen
end
-- Present one nearby, already-earned dungeon reward separately. The
-- caller may show it before a new Auto trip, not as a dungeon run,
-- outdoor rank, or replacement for a genuine level-up hand-in.
local function readyDungeonReview(s,c,sources,eligible,gap,unread)
    local Q=C_QuestLog
    if get(IsIndoors)~=false or get(IsInRaid)~=false or get(UnitIsDeadOrGhost,"player")~=false then return end
    local function closed(f) return not f or get(payoutField(f,"IsVisible"),f)==false end
    if not (closed(_G.QuestFrame) and closed(_G.GossipFrame)) then return end
    local winner
    for _,e in ipairs(eligible) do
        local v=e.proof
        if not v.outdoor and e.distance<=150 and e.xp<gap then
            local q=v.questID
            local rec=sources.byQuest[q]
            local place=rec and rec.place
            local instance=get(AT.ForeverDungeonsForQuest,q)
            local index=get(Q and Q.GetLogIndexForQuestID,q)
            local row=id(index) and index<=512 and get(Q.GetInfo,index)
            local legacyComplete=type(row)=="table" and row.isComplete
            if place and place.kind=="dungeon" and text(place.name)
                and type(instance)=="table" and #instance==1 and instance[1]==place.name
                and s.listedQuestIDs and s.listedQuestIDs[q] and s.completed and s.completed[q]==false
                and payoutField(row,"questID")==q and payoutField(row,"title")==v.title
                and payoutField(row,"isHeader")==false and payoutField(row,"isHidden")==false
                and payoutField(row,"isTask")==false
                -- The caller already confirmed this exact quest's native Ready. Stock QuestInfo does not promise a legacy alias.
                and ordinary(legacyComplete) and (legacyComplete==1 or legacyComplete==true
                    or legacyComplete==nil and c.stockQuestInfoReady==true)
                and get(Q.IsFailed,q)==false and circuitRequirements(v,true) then
                if unread and math.sqrt(unread.d)-e.distance<=5 then return end
                if winner and math.abs(e.distance-winner.distance)<=5
                    and (v.entity~=winner.proof.entity or v.x~=winner.proof.x or v.y~=winner.proof.y) then return end
                if not winner or e.distance<winner.distance or e.distance==winner.distance
                    and (e.xp>winner.xp or e.xp==winner.xp and q<winner.proof.questID) then winner=e end
            end
        end
    end
    if not winner then return end
    local v=winner.proof
    return {id="payout:"..v.questID..":"..v.entity,kind="payout",stage="ready_turnin",
        title=v.title,mapID=v.mapID,disposition="actionable",directYards=winner.distance,
        evidence={available=1,reportedXP=winner.xp,estimatedXP=0,unknownRewards=0,scouts=0,
            rewardScope="observed_ready_turnin",coversNextLevel=false},
        steps={{kind="turnin",title=v.title,
            detail=("Hand in to %s · %d yd direct"):format(v.actor,math.floor(winner.distance+.5)),
            questID=v.questID,mapID=v.mapID,x=v.x,y=v.y,actor=v.actor,routeEvidence="scene",
            actionable=true,reportedXP=winner.xp}},
        blockers={"Ready to hand in outdoors. Hand in manually; no route is verified."},token=v}
end
function AT.ChooseLevelingPayout(s,c,sources,compareReady)
    if type(c)=="table" then c.payoutFees=nil end
    if not payoutScope(c,s) or not (n(c.xp) and id(c.xpMax) and c.xp<c.xpMax) then return end
    local direct=openLevelingPayout(s,c,c.xpMax-c.xp)
    if direct then return direct end
    if not scopedPayoutPool(s,sources) or #sources==0 then return end
    sources.proofBudget=8
    local Q,M=C_QuestLog,C_Map
    local pos=get(M and M.GetPlayerMapPosition,c.mapID,"player")
    if type(pos)~="table" and type(pos)~="userdata" then return end
    local ok,px,py=pcall(function()return pos:GetXY()end)
    local world,w,h=pcall(function()return M.GetMapWorldSize(c.mapID)end)
    if not (ok and world and coordinate(px) and coordinate(py) and finite(w,1000000) and finite(h,1000000)
        and w>0 and h>0) then return end
    -- Cheap distances over a bounded held-only index; live quest/XP and
    -- exact recipient checks are still limited to the same eight candidates.
    local nearby={}
    for _,v in ipairs(sources) do
        local d=((v.x-px)*w)^2+((v.y-py)*h)^2
        if d<=250^2 and sources.byQuest[v.questID]==v then nearby[#nearby+1]={v=v,d=d} end
    end
    table.sort(nearby,function(a,b)
        return a.d<b.d or a.d==b.d and a.v.questID<b.v.questID
    end)
    local gap=c.xpMax-c.xp
    local eligible,single,reactions={},{},{}
    local readCoins,coins
    for i=1,min(8,#nearby) do
        local candidate,d=nearby[i].v,nearby[i].d
        local q=candidate.questID
        if get(Q and Q.IsOnQuest,q)==true and get(Q and Q.ReadyForTurnIn,q)==true
            and get(Q and Q.IsQuestDisabledForSession,q)==false and get(Q and Q.IsQuestFlaggedCompleted,q)==false
            and get(Q and Q.IsQuestTrivial,q)==false and get(Q and Q.IsFailed,q)~=true
            and not (c.owner.levelGuideTurnIns and c.owner.levelGuideTurnIns[q])
            and not get(AT.GetLevelGuideTimbermawPayoutDelay,q,reactions)
            and not get(AT.GetLevelGuideCentaurPayoutDelay,q,reactions) then
            local v=payoutProof(s,c,sources,candidate)
            local payout
            if v then
                payout=get(Q and Q.GetQuestRewardXP,q)
                if not id(payout) then payout=get(_G.GetQuestLogRewardXP,q) end
            end
            if id(payout) then
                local listed,affordable=payout>=gap,true
                if listed and type(Q and Q.GetRequiredMoney)=="function" then
                    -- Ask only about this eligible held quest. A native
                    -- ready flag can remain checked even when a known
                    -- hand-in fee exceeds the coin actually carried.
                    local fee=get(Q.GetRequiredMoney,q)
                    if not finite(fee,9007199254740991) or fee%1~=0 then
                        affordable=false -- unreadable is not an explicitly free hand-in
                    elseif fee>0 then
                        if not readCoins then coins=carriedPayoutCopper();readCoins=true end
                        affordable=coins~=nil and coins>=fee
                        c.payoutFees=c.payoutFees or {}
                        c.payoutFees[fee]=affordable
                    end
                end
                if affordable then
                    local exact={proof=v,xp=payout,distance=math.sqrt(d)}
                    eligible[#eligible+1]=exact
                    if listed then single[#single+1]=exact end
                end
            end
        end
    end
    if #eligible==0 then return end
    local function byDistance(a,b)
        if a.distance~=b.distance then return a.distance<b.distance end
        if a.xp~=b.xp then return a.xp>b.xp end
        return a.proof.questID<b.proof.questID
    end
    local best,bundle
    if #single>0 then
        table.sort(single,byDistance)
        best=single[1]
        -- A skipped ninth point may be a different actor just as close.
        -- No definitive local winner from a truncated tie or circuit.
        if nearby[9] and math.sqrt(nearby[9].d)-best.distance<=5 then return end
        for i=2,#single do
            local alt=single[i]
            if alt.distance-best.distance>5 then break end
            if alt.proof.entity~=best.proof.entity or alt.proof.x~=best.proof.x or alt.proof.y~=best.proof.y then return end
        end
    elseif #eligible>=2 and not nearby[9] then
        table.sort(eligible,byDistance)
        bundle=readyCircuit(s,c,sources,eligible,gap)
        best=bundle and bundle.members[1]
    end
    if not best then
        return nil,nearbyOutdoorFinish(s,c,sources,eligible),
            compareReady and readyDungeonReview(s,c,sources,eligible,gap,nearby[9]) or nil
    end
    local t=best.proof
    local exact=bundle and bundle.members or {best}
    local steps,ids={},{}
    for i,e in ipairs(exact) do
        local v=e.proof
        ids[i]=v.questID
        steps[i]={kind="turnin",title=v.title,
            detail=bundle and ("Hand in to %s for %d reported XP"):format(v.actor,e.xp)
                or ("Speak with %s · %d yd direct"):format(v.actor,math.floor(e.distance+.5)),
            questID=v.questID,mapID=v.mapID,x=v.x,y=v.y,actor=v.actor,routeEvidence="scene",
            actionable=i==1,reportedXP=e.xp}
    end
    return {id="payout:"..table.concat(ids,"+")..":"..t.entity,kind="payout",stage="ready_turnin",
        title=bundle and ("%d ready hand-ins"):format(#steps) or t.title,mapID=t.mapID,
        disposition="actionable",evidence={available=#steps,reportedXP=bundle and bundle.xp or best.xp,
            estimatedXP=0,unknownRewards=0,scouts=0,rewardScope="observed_ready_turnin",xpToLevel=gap,coversNextLevel=true},
        steps=steps,blockers={"Hand in manually. No verified route; allow bag space if the reward needs it."},token=t}
end
function AT.SameLevelingPayout(before,after,sameOffer)
    if not (AT.SameLevelingActivityChoice(before,after) and before.kind=="payout"
        and before.evidence.reportedXP==after.evidence.reportedXP
        and before.evidence.coversNextLevel==after.evidence.coversNextLevel
        and (sameOffer==true or before.evidence.xpToLevel==after.evidence.xpToLevel)
        and #before.steps==#after.steps) then return false end
    for i,a in ipairs(before.steps) do
        local b=after.steps[i]
        if a.questID~=b.questID or a.mapID~=b.mapID or a.x~=b.x or a.y~=b.y
            or a.actor~=b.actor or a.reportedXP~=b.reportedXP then return false end
    end
    return true
end

-- Narrow adapter for the Leveling view. Existing outdoor rank and dungeon
-- proof providers supply distinct, auditable cohorts; no new quest scan.
function AT.BuildLevelingActivityDecision(snapshot,outdoor,activeStep,context,dungeonCandidates,bagCandidates)
    local c=context or AT.ReadLevelingActivityContext(snapshot)
    if not validCharacter(c) then return AT.DecideLevelingActivity(c,{}) end
    -- Candidates inherit the current context's identity when their action
    -- tokens are issued. Require the census receipt before attaching that
    -- identity, even when the previous character was on the same chart.
    local stamp=type(snapshot)=="table" and snapshot.levelingOfferIdentity
    if not (type(stamp)=="table" and stamp.owner==c.owner and stamp.guid==c.guid
        and stamp.faction==c.faction and stamp.level==c.level and snapshot.level==c.level
        and id(c.rawMapID) and stamp.rawMapID==c.rawMapID and snapshot.rawPlayerMap==c.rawMapID
        and snapshot.currentMap==c.mapID) then
        return AT.DecideLevelingActivity(c,{})
    end
    local candidates={}
    local p
    if type(c.outdoorOptions)=="table" then
        for i=1,min(4,#c.outdoorOptions) do
            local entry=c.outdoorOptions[i]
            if type(entry)=="table" then
                p=outdoorActivity(c,entry.area,entry.step,i,snapshot)
                if p then candidates[#candidates+1]=p end
            end
        end
    else
        p=outdoorActivity(c,outdoor,activeStep,nil,snapshot)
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
    if not AT.SameLevelingDungeonRemaining(before.dungeonRemaining,after.dungeonRemaining) then return false end
    local a,b=before.token,after.token
    if type(a)~="table" or type(b)~="table" or type(a.owner)~="table" or not guid(a.guid)
        or not id(a.questID) or not id(a.mapID) or not text(a.placeID) then return false end
    for _,key in ipairs({"owner","guid","faction","level","mapID","rawMapID","placeID","questID","itemID","actor","entity","method","x","y","prepAboveBand","prepBelowBand","minPickupLevel","prepContactCompare","exactPickupXP","inPerson","actorGUID","menuLevel","earlyMenu","earlyMenuLevel"}) do
        if a[key]~=b[key] then return false end
    end
    local x,y=before.steps and before.steps[1],after.steps and after.steps[1]
    return x and y and x.actionable==true and y.actionable==true and x.kind==y.kind
        and x.questID==y.questID and x.itemID==y.itemID and x.mapID==y.mapID and x.actor==y.actor and x.x==y.x and x.y==y.y
        -- Same coordinates can have different route evidence after a live
        -- refresh. Never silently reuse the earlier clickable affordance.
        and ordinary(x.routeEvidence) and ordinary(y.routeEvidence)
        and x.routeEvidence==y.routeEvidence or false
end
