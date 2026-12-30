local _,AT=...
-- Pure classification for opportunity forecasts. Never authorizes pickups,
-- coordinates, navigation or combat, and never queries the game client.
-- Inputs are the current-character eligible catalog receipt and its matching
-- snapshot witness. "now" means reasonable planning fit, not a guarantee.
local function integer(n,lo,hi)
    return type(n)=="number" and n==n and n%1==0 and n>=lo and n<=hi
end
function AT.GetLevelingOptimalQuestBand(level)
    if not integer(level,1,100) then return nil end
    local lo=math.floor((level-1)/5)*5+1
    return lo,lo+4,tostring(lo).."–"..tostring(lo+4)
end
local function result(bucket,reason,confirmed)
    return bucket,reason,confirmed==true
end
local function classify(r,q,d,s,dungeon,forecastChainUnlocked,forecastPrerequisite)
    local level=type(s)=="table" and s.level
    local futureOnly=type(r)=="table" and r.futureOnly==true and r.top10Eligible==false
    if type(r)~="table" or (r.top10Eligible~=true and not futureOnly) or not integer(r.id,1,2147483647)
        or type(r.name)~="string" or #r.name==0 or not integer(level,1,60)
        or not integer(r.min,1,60) or not integer(r.level,1,100)
        or not (s.completed and s.completed[r.id]==false) then
        return result("unknown","Quest requirements unavailable")
    end
    if q and (type(q)~="table" or q.id~=r.id or q.name~=r.name or q.level~=r.level
        or q.top10Eligible~=true) then return result("unknown","Matching current quest evidence is unavailable") end
    if d and (type(d)~="table" or d[9]~=r.name or d[2]~=r.level) then
        return result("unknown","Catalog identity conflicts with the quest")
    end
    -- This separate census marker represents root-validated future identity,
    -- not current eligibility. It requires exact static quest identity and
    -- a genuinely unmet minimum; it cannot create any current opportunity.
    if futureOnly then
        if d and d[1]==r.min and r.min>level and not (r.held or r.offered) then
            return result("future","Minimum level "..r.min,false)
        end
        return result("unknown","Invalid future eligibility receipt")
    end
    local held=q and q.held==true and q.confirmed==true and r.held==true
    local live=held or q and r.offered==true and q.status=="Pick up" and q.confirmed==true
    if (s.hiddenQuestIDs and s.hiddenQuestIDs[r.id]) or (s.pendingAccepted and s.pendingAccepted[r.id])
        or (s.retiredPending and s.retiredPending[r.id])
        or q and (q.journeyFailed or q.journeyUnavailable or q.journeyActiveRepeat) then
        return result("blocked","Unavailable or pending quest state",live)
    end
    if r.min>level then return result("future","Minimum level "..r.min,live) end
    if not forecastPrerequisite and (q and (q.levelingNoPayout or q.lowXP) or d and d[7]==0) then
        return result("trivial","Low or no leveling XP",live)
    end
    -- Same gray cutoff already used by BuildLevelGuide if its native
    -- GetQuestGreenRange is unavailable. A matching current score carries
    -- its own lowXP result, and a completed objective needs no combat.
    if not forecastPrerequisite and (not q or q.lowXP==nil) and r.level<level-(5+math.floor(level/10)) then
        return result("trivial","Below estimated gray quest cutoff",false)
    end
    if q and (q.levelingPayoutDelay or q.levelingReputationDelay or q.waitingForWool
        or q.waitingForSilk or q.waitingForCloth or q.dungeonNeedsPrior) then
        return result("conditional","Unmet payout, material or prerequisite requirement",live)
    end
    if held and q.status=="Turn in" and not q.journeyLiveIncomplete then
        return result("now","Held: ready to turn in",true)
    end
    if (r.locked or q and q.locked) and forecastChainUnlocked~=true then
        return result("conditional","Prerequisite chain not yet satisfied",live)
    end
    if r.level-level>5 then
        return result("future","Quest more than five levels above player",live)
    end
    local size=integer(s.size,1,5) and s.size or nil
    if dungeon then
        if type(dungeon)~="table" or not integer(dungeon.lo,1,60)
            or not integer(dungeon.hi,dungeon.lo,100) then
            return result("conditional","Dungeon level range unavailable",live)
        end
        if level<dungeon.lo then return result("future","Below dungeon level range",live) end
        if level>dungeon.hi then return result("conditional","Outside recommended dungeon range",live) end
        -- The selected planning size is not a role/roster verification.
        -- Do not claim a run is ready or count its XP in the solo ranking.
        if size~=5 then return result("conditional","Dungeon requires a suitable group",live) end
        if r.level-level>3 then return result("stretch","Dungeon quest above normal difficulty window",live) end
        return result("conditional","Five-player dungeon; requires a suitable party",live)
    end
    local advice=q and q.levelingGroupAdvice
    local tag=d and d[4]
    if advice==true or q and (q.levelingGroupAdviceUnresolved or q.levelingRecordedGroup)
        or tag==1 then
        if not integer(advice,2,40) or not size or size<advice then
            return result("conditional","Group requirement not satisfied by selected plan",live)
        end
        return result("conditional","Group quest; requires a suitable party",live)
    elseif integer(advice,2,40) then
        return result("conditional","Group-dependent completion",live)
    elseif tag~=0 then
        return result("unknown","Quest group requirements unavailable",live)
    end
    if not live and (r.held or r.offered) then
        return result("unknown","Held or offered state not corroborated",false)
    end
    if r.level-level>3 then return result("stretch","Quest four or five levels above player",live) end
    return result("now",held and "Held: remaining objectives"
        or live and "Available solo quest"
        or "Catalog fit; actual offer not confirmed",live)
end

local function fullFit(r,q,d,s,dungeon,unlocked,prerequisite)
    local bucket,reason,confirmed=classify(r,q,d,s,dungeon,unlocked,prerequisite)
    local level=type(s)=="table" and s.level
    local lo,hi,label=AT.GetLevelingOptimalQuestBand(type(r)=="table" and r.level)
    return {bucket=bucket,reason=reason,confirmed=confirmed,estimated=not confirmed,
        bandMin=lo,bandMax=hi,bandLabel=label,
        delta=integer(level,1,60) and type(r)=="table" and integer(r.level,1,100) and r.level-level or nil}
end
AT.ClassifyLevelingOptimalQuest=fullFit

-- The zone solver needs three independent working fits for the current quest.
-- Keep them local to this run, including any yields or nested guide builds.
function AT.NewLevelingForecastClassifier()
    local slots={{},{},{}}
    return function(slot,r,q,d,s,dungeon,unlocked,prerequisite)
        if AT.ClassifyLevelingOptimalQuest~=fullFit then
            return AT.ClassifyLevelingOptimalQuest(r,q,d,s,dungeon,unlocked,prerequisite)
        end
        local fit=slots[slot]
        fit.bucket,fit.reason,fit.confirmed=classify(r,q,d,s,dungeon,unlocked,prerequisite)
        if slot==1 then
            fit.bandMin,fit.bandMax,fit.bandLabel=AT.GetLevelingOptimalQuestBand(type(r)=="table" and r.level)
        end
        return fit
    end
end
