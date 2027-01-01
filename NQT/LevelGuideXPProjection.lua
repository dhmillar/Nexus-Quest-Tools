-- Display-only zone XP projection. No quest actions or character writes.
-- Thresholds adapted from Realm First's CC BY 4.0 data, client LevelExperience
-- builds 1.60.1.70790 and 1.60.1.70888 (both identical; checked Nov 12 2026).
-- Source: https://realmfirst.net/world-of-warcraft-forever/leveling-guide/wow-forever-xp-per-level-price/
-- License: https://creativecommons.org/licenses/by/4.0/
-- Adaptation: only levels 1-59; cumulative values omitted; indexed by level.
-- The current player's native threshold is authoritative. A discrepancy
-- disables all future-curve extrapolation. This is a quest-XP budget estimate,
-- not a guarantee that the rewards stay unchanged as the player levels up.
local _,AT=...
local curve={
    400,900,1400,2100,2800,3600,4500,5400,6500,7600,
    8800,10100,11400,12900,14400,16000,17700,19400,21300,23200,
    25200,27300,29400,31700,34000,36400,38900,41400,44300,47400,
    50800,54500,58600,62800,67100,71600,76100,80800,85700,90700,
    95800,101000,106300,111800,117500,123200,129100,135100,141200,147500,
    153900,160400,167100,173900,180800,187900,195000,202300,209800,
}
local source="Forever 1.60.1 LevelExperience (70790 / 70888; Realm First)"
local sourceURL="https://realmfirst.net/world-of-warcraft-forever/leveling-guide/wow-forever-xp-per-level-price/"
local function plain(v)
    return not issecretvalue or not issecretvalue(v)
end
local function integer(v)
    return plain(v) and type(v)=="number" and v>=0 and v<=9007199254740991 and v%1==0
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok then return end
    if not plain(a) then a=nil end
    if not plain(b) then b=nil end
    if not plain(c) then c=nil end
    if not plain(d) then d=nil end
    return a,b,c,d
end

function AT.GetForeverLevelXPThreshold(level)
    if integer(level) and level>=1 and level<60 then return curve[level],source,sourceURL end
end

function AT.ProjectLevelingZoneXP(level,currentXP,currentXPMax,zoneXP,options)
    local r={status="unavailable",estimate=true,curveSource=source,curveSourceURL=sourceURL,
        currentSource="Native player level and XP",curveVerified=false,curveMatchesCurrent=false,
        scope="Quest XP budget at current reward values",unknownRewards=nil}
    if plain(options) and type(options)=="table" and integer(options.unknownRewards) then
        r.unknownRewards=options.unknownRewards
    end
    if not integer(level) or level<1 or level>60 then r.reason="Player level unavailable"; return r end
    r.startLevel=level
    if level==60 then
        r.status="capped"; r.levelsGained=0; r.endLevel=60; r.endProgress=nil; r.gainEquivalent=0; r.capReached=true
        if integer(zoneXP) then r.zoneXP=zoneXP; r.unspentXP=zoneXP; r.remainingXP=0 end
        return r
    end
    if not integer(currentXP) or not integer(currentXPMax) or currentXPMax<1 or currentXP>=currentXPMax then
        r.reason="Player XP unavailable or inconsistent"; return r
    end
    if not integer(zoneXP) then r.reason="Quest XP budget unavailable"; return r end
    r.startXP=currentXP; r.startXPMax=currentXPMax; r.startProgress=currentXP/currentXPMax
    r.zoneXP=zoneXP; r.curveMatchesCurrent=(curve[level]==currentXPMax)
    local restrict=plain(options) and type(options)=="table" and options.disableFutureCurve==true
    r.curveVerified=not restrict and r.curveMatchesCurrent -- only local threshold matched, not a live check of future thresholds
    local future=r.curveVerified
    local left=zoneXP
    local need=currentXPMax-currentXP
    local at=level
    local xp=currentXP
    local maximum=currentXPMax
    while left>=need do
        left=left-need
        at=at+1
        xp=0
        if at==60 then maximum=nil; break end
        if not future then
            r.status="partial"
            r.reason=restrict and "Future XP curve is not supported for this client version" or "Native XP requirement differs from the published curve"
            r.levelsGained=at-level
            r.endLevel=at
            r.endXP=(left==0) and 0 or nil
            r.minimumLevels=true
            r.unspentXP=left
            if left==0 then
                r.status="estimated"; r.minimumLevels=false
                r.endProgress=0; r.gainEquivalent=at-level-r.startProgress
            end
            return r
        end
        maximum=curve[at]
        need=maximum
    end
    r.status=at==60 and "capped" or "estimated"
    r.levelsGained=at-level
    r.endLevel=at
    r.capReached=at==60
    if r.capReached then
        r.endXP=0; r.unspentXP=left; r.remainingXP=0
        r.gainEquivalent=at-level-r.startProgress
    else
        r.endXP=xp+left; r.endXPMax=maximum; r.endProgress=r.endXP/maximum
        r.remainingXP=maximum-r.endXP; r.unspentXP=0
        r.gainEquivalent=at-level+r.endProgress-r.startProgress
    end
    return r
end

-- One read receipt for both now and overall projections. Reject a transition
-- between reads rather than combine XP from two different player levels.
function AT.ReadCurrentLevelingXPContext(expectedLevel)
    local level=read(UnitLevel,"player")
    local xp=read(UnitXP,"player")
    local maximum=read(UnitXPMax,"player")
    local again=read(UnitLevel,"player")
    if not integer(level) or not integer(again) or level~=again or
        (expectedLevel~=nil and (not integer(expectedLevel) or expectedLevel~=level)) then return end
    return {level=level,xp=xp,maximum=maximum,version=read(GetBuildInfo)}
end

local function projectFromContext(context,zoneXP,options)
    if type(context)~="table" then return AT.ProjectLevelingZoneXP(nil,nil,nil,zoneXP) end
    local config={}
    if plain(options) and type(options)=="table" then
        if integer(options.unknownRewards) then config.unknownRewards=options.unknownRewards end
        config.disableFutureCurve=options.disableFutureCurve==true
    end
    if context.version~="1.60.1" then config.disableFutureCurve=true end
    local r=AT.ProjectLevelingZoneXP(context.level,context.xp,context.maximum,zoneXP,config)
    r.clientVersion=context.version
    return r
end

function AT.ProjectCurrentLevelingZoneXP(zoneXP,expectedLevel,options)
    return projectFromContext(AT.ReadCurrentLevelingXPContext(expectedLevel),zoneXP,options)
end

-- The group reducer distinguishes known zero from unknown coverage.
-- Never turn a withheld zone or an unknown-only subtotal into a fake +0.
function AT.ProjectLevelingBudgetGroup(g,context)
    if type(g)~="table" or g.unavailable==true or not integer(g.count)
        or not integer(g.known) or not integer(g.unknown) or g.known+g.unknown~=g.count
        or not integer(g.xp) or g.known==0 and not (integer(g.killKnown) and g.killKnown>0)
            and (g.unknown>0 or g.xp~=0) then
        return {status="unavailable",reason="Quest XP coverage unavailable"}
    end
    local r=projectFromContext(context,g.xp,{unknownRewards=g.unknown+(integer(g.killUnknown) and g.killUnknown or 0)})
    if integer(g.killKnown) then r.scope="Current quest rewards and estimated combat XP budget" end
    return r
end

-- Display exact projected endpoint instead of rounding away meaningful
-- partial-level progress. Unknown future thresholds/rewards are lower-bound
-- estimates, not a prediction of a complete zone. Cap is explicit.
function AT.FormatLevelingXPProjection(r)
    if type(r)~="table" or not integer(r.levelsGained) or not integer(r.endLevel) then
        return {gain="—",endpoint="Unknown",full="Unknown"}
    end
    local partial=r.minimumLevels==true or integer(r.unknownRewards) and r.unknownRewards>0
    local gain=(partial and "≥" or "+")..r.levelsGained
    local endpoint=(partial and "≥" or "").."L"..r.endLevel
    if r.capReached==true then endpoint="L60 cap"
    elseif type(r.endProgress)=="number" and r.endProgress>=0 and r.endProgress<1 then
        local percent=integer(r.endXP) and integer(r.endXPMax) and r.endXPMax>0
            and math.floor(r.endXP*100/r.endXPMax) or math.floor(100*r.endProgress)
        endpoint=endpoint.." "..math.min(99,percent).."%"
    end
    return {gain=gain,endpoint=endpoint,full=gain.." "..endpoint,partial=partial}
end

function AT.GetLevelingXPComparison(optimal,total,context)
    local now=AT.ProjectLevelingBudgetGroup(optimal,context)
    local overall=AT.ProjectLevelingBudgetGroup(total,context)
    local start
    if type(context)=="table" and integer(context.level) and context.level>=1 and context.level<60
        and integer(context.xp) and integer(context.maximum) and context.maximum>0 and context.xp<context.maximum then
        start="L"..context.level.." "..math.min(99,math.floor(100*context.xp/context.maximum)).."%"
    elseif type(context)=="table" and context.level==60 then start="L60 cap" end
    return {now=AT.FormatLevelingXPProjection(now),overall=AT.FormatLevelingXPProjection(overall),
        start=start or "Unknown",current=now,full=overall}
end
