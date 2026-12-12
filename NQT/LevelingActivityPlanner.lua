-- Leveling Compass: comparison and revalidation, with no game actions here.
-- This file never accepts quests, changes tracker, moves or starts navigation.
local _,AT=...
local max,min=math.max,math.min
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function n(v)
    return ordinary(v) and type(v)=="number" and v==v and v>=0 and v<=2147483647 and v%1==0
end
local function id(v) return n(v) and v>0 end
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
local kinds={pickup=true,travel=true,enter=true,objectives=true,turnin=true,scout=true}
local routes={verified=true,scene=true,unknown=true,blocked=true}
local stages={expedition=true,prep=true,run=true}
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
local function normalize(context,p)
    if type(p)~="table" or not (p.kind=="outdoor" or p.kind=="dungeon") or not stages[p.stage]
        or not text(p.id) or not text(p.title) or type(p.steps)~="table" or type(p.evidence)~="table"
        or not states[p.disposition] or not (p.kind=="outdoor" and p.stage=="expedition" or p.kind=="dungeon" and p.stage~="expedition") then return end
    local steps={}
    for i=1,min(8,#p.steps) do
        local s=p.steps[i]
        if type(s)~="table" or not kinds[s.kind] or not text(s.title) then return end
        local copy={kind=s.kind,title=s.title,detail=text(s.detail),actor=text(s.actor),questID=id(s.questID) and s.questID or nil,
            mapID=id(s.mapID) and s.mapID or nil,routeEvidence=routes[s.routeEvidence] and s.routeEvidence or "unknown",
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
    local ready={party=(r.party=="formed" or r.party=="not_formed" or r.party=="ready") and r.party or "unknown",
        entry=(r.entry=="verified" or r.entry=="blocked") and r.entry or "unknown",
        travel=(r.travel=="here" or r.travel=="accessible" or r.travel=="blocked") and r.travel or "unknown"}
    local first=steps[1]
    local action=p.disposition=="actionable" and first.actionable and e.available>0
    if first.kind=="pickup" then
        if context.slots==0 then action=false;blockers[#blockers+1]="Free a quest-log slot before picking it up."
        elseif not id(context.slots) then action=false;blockers[#blockers+1]="Quest-log space is not readable." end
    end
    if p.stage=="prep" then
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
    return {kind=p.kind,stage=p.stage,id=p.id,title=p.title,mapID=id(p.mapID) and p.mapID or first.mapID,
        disposition=action and "actionable" or p.disposition=="blocked" and "blocked" or "preview",
        evidence=e,steps=steps,blockers=blockers,readiness=ready,
        provenance=type(p.provenance)=="table" and p.provenance or text(p.provenance) or {},token=p.token,
        sourceRank=type(p.sourceRank)=="number" and n(p.sourceRank) and p.sourceRank or 999}
end
local function priority(p)
    if p.disposition=="actionable" then
        if p.stage=="run" then return 5 end
        return p.kind=="outdoor" and 4 or 3
    end
    return p.disposition=="preview" and 2 or 1
end
-- Input is observation, not a capability. Decisions are stateless: the
-- same inputs return the same reason and ordering without a saved plan.
function AT.DecideLevelingActivity(context,candidates)
    local out={alternatives={},ranked={},reasonCode="waiting",reason="Waiting for current character evidence."}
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
    for i=1,min(8,#admitted) do out.ranked[i]=admitted[i] end
    local first=admitted[1]
    if first and first.disposition=="actionable" then out.winner=first end
    if not out.winner then
        out.reasonCode,out.reason="no_action","No next action has enough current evidence. You can inspect verified leads."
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
            if p.kind~=out.winner.kind then out.alternatives[1]=p;break end
        end
    end
    for _,p in ipairs(admitted) do
        if p~=out.winner and p~=out.alternatives[1] and #out.alternatives<2 then
            out.alternatives[#out.alternatives+1]=p
        end
    end
    return out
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
        raid=get(IsInRaid),inInstance=get(IsInInstance),dungeons=true}
end
local function outdoorActivity(c,a,item)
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
    local confidence=observed and item.xpConfidence
    local goal=text(get(AT.GetLevelingFieldGoal,item.id))
    local e={available=a.confirmed or 0,reportedXP=confidence=="verified" and item.xp or 0,
        estimatedXP=confidence=="estimate" and item.xp or 0,
        unknownRewards=confidence~="verified" and confidence~="estimate" and 1 or 0,scouts=a.leads or 0,
        rewardScope="after_outdoor_quest"}
    return {kind="outdoor",stage="expedition",id=a.id,title=a.name,mapID=a.map,
        disposition=action and "actionable" or "preview",evidence=e,sourceRank=1,
        readiness={travel=spot and "here" or "unknown",entry="unknown",party="unknown"},
        provenance={offer=observed or "recorded",reward=confidence or "unknown",history="leveling_census"},
        steps={{kind=observed and "pickup" or "scout",actionable=action,
            title=(observed and "Pick up " or "Check for ")..item.name,
            detail=item.giver and ((observed and "Quest giver: " or "Recorded contact: ")..item.giver) or nil,
            questID=item.id,actor=item.giver,mapID=chart,routeEvidence=observed and "scene" or "unknown",
            x=type(point)=="table" and point.x or nil,y=type(point)=="table" and point.y or nil},
            {kind="objectives",title="Complete the objectives",detail=goal,routeEvidence="unknown"},
            {kind="turnin",title="Turn it in for the quest reward",routeEvidence="unknown"}},
        blockers=blockers,token={owner=c.owner,guid=c.guid,faction=c.faction,level=c.level,mapID=chart,
            placeID=a.id,questID=item.id,actor=item.giver,method=observed}}
end
-- Narrow adapter for the Leveling view. Existing outdoor rank and dungeon
-- proof providers supply distinct, auditable cohorts; no new quest scan.
function AT.BuildLevelingActivityDecision(snapshot,outdoor,activeStep,context,dungeonCandidates)
    local c=context or AT.ReadLevelingActivityContext(snapshot)
    if not validCharacter(c) then return AT.DecideLevelingActivity(c,{}) end
    local candidates={}
    local p=outdoorActivity(c,outdoor,activeStep)
    if p then candidates[1]=p end
    if dungeonCandidates==nil and type(AT.CollectLevelingDungeonActivities)=="function" then
        dungeonCandidates=AT.CollectLevelingDungeonActivities(snapshot,c)
    end
    for _,plan in ipairs(type(dungeonCandidates)=="table" and dungeonCandidates or {}) do candidates[#candidates+1]=plan end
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
    for _,key in ipairs({"owner","guid","faction","level","mapID","placeID","questID","actor","entity","method","x","y"}) do
        if a[key]~=b[key] then return false end
    end
    local x,y=before.steps and before.steps[1],after.steps and after.steps[1]
    return x and y and x.actionable==true and y.actionable==true and x.kind==y.kind
        and x.questID==y.questID and x.mapID==y.mapID and x.actor==y.actor and x.x==y.x and x.y==y.y or false
end
