local _, AT = ...
-- Prefer completed, localized native kill-XP notifications paired with a
-- visible target type; use a documented Forever level model before the first kill.
-- A named kill award can arrive after the target disappears. This
-- deliberately does not read the combat log, infer restricted target data,
-- automate input, or read protected data.
local min, max, floor, ceil = math.min, math.max, math.floor, math.ceil
local function plain(v)
    if issecretvalue and issecretvalue(v) then return false end
    return true
end
local function num(v)
    if plain(v) and type(v)=="number" and v==v and v~=math.huge and v~=-math.huge then return v end
end
local function str(v)
    if plain(v) and type(v)=="string" and v~="" and #v<=256 then return v end
end
local function read(fn,...)
    if type(fn)~="function" then return nil,false end
    local ok,v=pcall(fn,...)
    if not ok or not plain(v) then return nil,false end
    return v,true
end
local function clockNow() local t=num(read(GetTime));if t and t>=0 then return t end end
local function now() return clockNow() or 0 end
local function recent(at,seconds,t) return t~=nil and num(at)~=nil and t>=at and t-at<=seconds end
local function compact(n)
    if n>=1000000 then return ("%.1fM"):format(n/1000000) end
    if n>=10000 then return ("%.1fk"):format(n/1000) end
    return tostring(floor(n+.5))
end
local function clamp(v,low,high,default)
    v=num(v) or default
    return max(low,min(high,v))
end
local function literal(v) return (v:gsub("([%%%^%$%(%)%.%[%]%*%+%-%?])","%%%1")) end

-- Match the client's native format strings, including positional localized
-- placeholders. Arg #1 is the creature name, arg #2 the awarded total.
-- Unnamed/generic quest, exploration, reward and zero-XP text are excluded.
local formatKeys={
    {"COMBATLOG_XPGAIN_EXHAUSTION1_GROUP",true,"party"},
    {"COMBATLOG_XPGAIN_EXHAUSTION1_RAID",true,"raid"},
    {"COMBATLOG_XPGAIN_EXHAUSTION1",true},
    {"COMBATLOG_XPGAIN_EXHAUSTION2_GROUP",true,"party"},
    {"COMBATLOG_XPGAIN_EXHAUSTION2_RAID",true,"raid"},
    {"COMBATLOG_XPGAIN_EXHAUSTION2",true},
    {"COMBATLOG_XPGAIN_FIRSTPERSON_GROUP",false,"party"},
    {"COMBATLOG_XPGAIN_FIRSTPERSON_RAID",false,"raid"},
    {"COMBATLOG_XPGAIN_FIRSTPERSON",false},
}
local function compileFormat(fmt)
    if type(fmt)~="string" or fmt=="" or #fmt>512 then return end
    local parts, slots, nextArg, i, seen={"^"},{},1,1,{}
    while i<=#fmt do
        local p=fmt:find("%",i,true)
        if not p then parts[#parts+1]=literal(fmt:sub(i));break end
        parts[#parts+1]=literal(fmt:sub(i,p-1))
        local tail=fmt:sub(p)
        if tail:sub(1,2)=="%%" then parts[#parts+1]="%%";i=p+2
        else
            local pos,kind,rest=tail:match("^%%(%d+)%$([sd])()")
            local idx
            if pos then idx=tonumber(pos) else
                kind,rest=tail:match("^%%([sd])()")
                if not kind then return end
                idx=nextArg;nextArg=nextArg+1
            end
            if not idx or idx<1 or idx>12 or seen[idx] then return end
            seen[idx]=kind
            slots[#slots+1]=idx
            parts[#parts+1]=kind=="d" and "(%d+)" or "(.-)"
            i=p+rest-1
        end
    end
    if seen[1]~="s" or seen[2]~="d" then return end
    parts[#parts+1]="$"
    return table.concat(parts),slots
end
local patterns
local function buildPatterns()
    patterns={}
    for _,spec in ipairs(formatKeys) do
        local fmt=_G[spec[1]]
        if plain(fmt) then
            local pat,slots=compileFormat(fmt)
            if pat then patterns[#patterns+1]={pat=pat,slots=slots,rested=spec[2],group=spec[3]} end
        end
    end
end
local function displayName(value)
    -- Use only the visible name of a readable native unit hyperlink.
    -- Ignore the hyperlink payload; never recover identities from it.
    local name=str(value)
    if not name then return end
    local stripped=name:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local shown=stripped:match("^|Hunit:[^|]+|h%[([^|]+)%]|h$")
    if shown then stripped=shown end
    if stripped:find("|",1,true) then return end
    return str(stripped)
end
local function parseXP(message)
    if not str(message) and not (plain(message) and type(message)=="string" and #message>0 and #message<=1024) then return end
    if not patterns then buildPatterns() end
    for _,p in ipairs(patterns) do
        local caps={message:match(p.pat)}
        if #caps==#p.slots then
            local a={}
            for i,idx in ipairs(p.slots) do a[idx]=caps[i] end
            local name,xp=displayName(a[1]),tonumber(a[2])
            if name and num(xp) and xp>0 and xp<=100000000 and xp==floor(xp) then return name,xp,p.rested,p.group end
        end
    end
end

local samples,order={},{}
local target,lastDead,lastLive,lastEstimate,serial,epoch=nil,nil,nil,nil,0,0
local retired,deaths,claimed,seenLines,pendingXP={},{},{},{},{}
local context
local groupLevels={}
local function clearObservations()
    samples,order={},{}
    groupLevels={}
    retired,deaths,claimed,seenLines,pendingXP={},{},{},{},{}
    target,lastDead,lastLive,lastEstimate=nil,nil,nil,nil
    serial=serial+1
    epoch=epoch+1
end
local function playerContext()
    local level=num(read(UnitLevel,"player"))
    local size,known=read(GetNumGroupMembers)
    if not known then return end
    size=num(size)
    local raid,raidKnown=read(IsInRaid)
    if size and size>0 and (not raidKnown or type(raid)~="boolean") then return end
    local amount,restKnown=read(GetXPExhaustion)
    local rest=restKnown and (amount==nil or num(amount)~=nil) and ((num(amount) or 0)>0 and "rested" or "normal") or "unknown"
    if not level or level<=0 or not size or size<0 or rest=="unknown" or amount and amount<0 then return end
    return tostring(level)..":"..tostring(size)..":"..(raid==true and "raid" or (size>0 and "party" or "solo"))..":"..rest,rest,size,raid==true
end
local function ensureContext()
    local key,rest,size,raid=playerContext()
    -- A temporarily unavailable ordinary API is not proof the context
    -- changed. Retain the previous observations, but do not consume or
    -- display them until the current context is positively readable.
    if not key then return end
    if key~=context then clearObservations();context=key end
    return key,rest,size,raid
end
-- Only an ordinary, exposed native GUID can distinguish equally named
-- creatures. Cache the NPC type, not the spawn-specific GUID.
local function creatureIdentity(guid)
    if not guid then return end
    local kind,id=guid:match("^([^-]+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-%x+$")
    if kind~="Creature" and kind~="Vehicle" then return end
    local n=num(tonumber(id))
    if n and n>0 and n<=2147483647 and n==floor(n) then return kind..":"..tostring(n) end
end
local function readTarget()
    local exists=read(UnitExists,"target")
    if exists~=true then return end
    local isPlayer,known=read(UnitIsPlayer,"target")
    if not known or isPlayer~=false then return end
    local name=str(read(UnitName,"target"))
    local level=num(read(UnitLevel,"target"))
    if not name or not level or level<=0 or level~=floor(level) then return end
    local guid=str(read(UnitGUID,"target"))
    -- Optional accessible creature identity; never require/read hidden IDs.
    local classification=str(read(UnitClassification,"target")) or "unknown"
    local dead,deathKnown=read(UnitIsDeadOrGhost,"target")
    if not deathKnown then dead,deathKnown=read(UnitIsDead,"target") end
    if not deathKnown or type(dead)~="boolean" then return end
    local attack=read(UnitCanAttack,"player","target")
    local same=target and target.serial==serial and target.name==name and target.level==level and (not target.guid or not guid or target.guid==guid)
    if classification=="unknown" and same and dead==true then classification=target.classification or classification end
    if attack~=true and not (deathKnown and dead==true and same) then return end
    local identity=creatureIdentity(guid)
    -- A previously exposed type may disappear as this very target dies.
    -- Never reuse a previous target's identity for a new selection.
    if not identity and not guid and same and deathKnown and dead==true then identity=target.creatureIdentity end
    local key=(identity and ("npc:"..identity) or ("name:"..name))..":"..tostring(level)..":"..classification
    return {name=name,level=level,guid=guid,classification=classification,creatureIdentity=identity,key=key,dead=deathKnown and dead==true,serial=serial}
end
-- A name is necessary for a named award receipt, not for the public
-- level model. This anonymous selection is display-only: it never gets
-- a cache key, GUID, death witness, or a place in target/retired history.
local function modelOnlySelection()
    local atSerial,atEpoch=serial,epoch
    if read(UnitExists,"target")~=true or read(UnitIsPlayer,"target")~=false
        or read(UnitCanAttack,"player","target")~=true then return end
    local dead,known=read(UnitIsDeadOrGhost,"target")
    if not known then dead,known=read(UnitIsDead,"target") end
    if not known or dead~=false then return end
    local level=num(read(UnitLevel,"target"))
    if not level or level<=0 or level%1~=0 then level=nil end
    local classification=str(read(UnitClassification,"target")) or "unknown"
    if serial~=atSerial or epoch~=atEpoch then return end
    return {anonymous=true,dead=false,level=level,classification=classification,serial=atSerial,epoch=atEpoch}
end
local function retireObserved()
    local r,t=lastLive,clockNow()
    if not r or r.epoch~=epoch or not recent(r.at,60,t) or r.serial~=serial or claimed[r.serial] then return end
    if retired[#retired] and retired[#retired].serial==r.serial then return end
    local copy={name=r.name,key=r.key,serial=r.serial,epoch=epoch,at=t}
    retired[#retired+1]=copy
    while #retired>8 do table.remove(retired,1) end
end
local function observe()
    if not ensureContext() then return end
    local live,t=readTarget(),clockNow()
    if live and not live.dead and t then
        lastLive={name=live.name,key=live.key,serial=live.serial,epoch=epoch,at=t}
    elseif live==nil and read(UnitExists,"target")==false then
        retireObserved()
    end
    if t and live and live.dead and target and not target.dead and target.serial==live.serial and target.name==live.name and target.level==live.level and (not target.guid or not live.guid or target.guid==live.guid) then
        if not lastDead or lastDead.serial~=live.serial or lastDead.key~=live.key or (lastDead.guid and live.guid and lastDead.guid~=live.guid) then
            lastDead={name=live.name,key=live.key,level=live.level,guid=live.guid,serial=live.serial,at=t,epoch=epoch}
            deaths[#deaths+1]=lastDead
            while #deaths>8 do table.remove(deaths,1) end
        end
    end
    target=live
    return live
end
local function remember(key,xp,t)
    local row=samples[key]
    if not row then
        if #order>=128 then samples[table.remove(order,1)]=nil end
        row={};samples[key]=row;order[#order+1]=key
    end
    if row.at and not recent(row.at,1200,t) then for i=#row,1,-1 do row[i]=nil end;row.estimated=nil end
    row[#row+1]=xp
    while #row>3 do table.remove(row,1) end
    row.at=t
end
local function accept(name,xp,rested,group,atEpoch,atSerial,lineVerified)
    local t=clockNow()
    local key,rest,size,raid=ensureContext()
    if not t or not key or atEpoch~=epoch then return false end
    -- A change in the active rested/group context invalidates the sample.
    if rest=="unknown" or (rest=="rested")~=rested then return false end
    if group=="party" and (size==0 or raid) or group=="raid" and not raid then return false end
    local receipt,directWitness,claimedDeath
    if lineVerified then
        -- Rapid kills can complete before either native XP line arrives.
        -- Consume each distinct, observed same-type death at most once.
        -- The line ID is only duplicate evidence, never a creature identity.
        -- Unclaimed same-name deaths of different types are ambiguous.
        local key
        for _,r in ipairs(deaths) do
            if r.epoch==epoch and r.serial<=atSerial and r.name==name and recent(r.at,2,t) then
                if claimed[r.serial] then
                    if not claimedDeath or r.serial>claimedDeath.serial then claimedDeath=r end
                else
                    if key and key~=r.key then return false,true end
                    key=r.key
                    if not receipt then receipt=r end
                end
            end
        end
        directWitness=receipt~=nil
    elseif lastDead and lastDead.epoch==epoch and lastDead.serial<=atSerial and lastDead.name==name and recent(lastDead.at,2,t) then
        -- Without a readable line ID, keep the original one-death guard.
        if claimed[lastDead.serial] then return false end
        for _,r in ipairs(deaths) do
            if r.epoch==epoch and r.serial<=atSerial and r.name==name and recent(r.at,2,t)
                and not claimed[r.serial] and r.key~=lastDead.key then return false,true end
        end
        receipt,directWitness=lastDead,true
    end
    if not receipt then
        -- The client's readable NAMED kill-XP message supplies kill evidence.
        -- A recently retired visible target supplies a type estimate, not
        -- proof of a particular dead GUID. Reject ambiguous known types.
        local key
        for i=#retired,1,-1 do
            local r=retired[i]
            if r.epoch==epoch and r.serial<=atSerial and recent(r.at,2,t) and r.name==name then
                if not claimedDeath or r.serial>claimedDeath.serial then
                    if key and key~=r.key then return false,true end
                    key=r.key
                    if not claimed[r.serial] and not receipt then receipt=r end
                end
            end
        end
        if receipt and target and target.name==name and target.key~=receipt.key then return false,true end
        if receipt and lastLive and lastLive.name==name and lastLive.key~=receipt.key and recent(lastLive.at,2,t) then return false,true end
    end
    if not receipt or claimed[receipt.serial] then return false end
    claimed[receipt.serial]=t
    -- Bound duplicate tracking to the lifetime of possible receipts.
    for key,at in pairs(claimed) do if not recent(at,4,t) then claimed[key]=nil end end
    remember(receipt.key,xp,t)
    samples[receipt.key].rested=rested
    if not directWitness then samples[receipt.key].estimated=true end
    lastEstimate={key=receipt.key,name=receipt.name}
    return true
end
local function xpState()
    if read(IsPlayerAtEffectiveMaxLevel)==true then return end
    local xp,xok=read(UnitXP,"player")
    local maximum,mok=read(UnitXPMax,"player")
    if xok and mok and (xp==nil or maximum==nil or maximum==0) then return nil,nil,true end
    xp,maximum=num(xp),num(maximum)
    if not xp or not maximum or maximum<=0 or xp<0 or xp>maximum then return end
    return xp,maximum
end

-- A compact level-indexed XP database, rather than duplicate XP numbers
-- for thousands of creatures whose visible level can vary between spawns.
-- Forever calculator observations: https://www.wowhead.com/forever/experience-calculator?level=20
-- Level 20: mob 14..24 = 52,65,80,95,110,127,145,152,160,167,174.
-- Cross-checked logged calculator rows at levels 10, 20, 40, 52, 56, 57:
-- https://www.wowhead.com/forever/experience-calculator?level=10
-- https://www.wowhead.com/forever/experience-calculator?level=40
-- https://www.wowhead.com/forever/experience-calculator?level=57
-- Zero-difference divisors: https://azerothtools.com/forever/leveling-calculator
-- Dungeon multiplier: Blizzard Nov 8 (40% -> 60% Classic Era):
-- https://us.forums.blizzard.com/en/wow/t/the-majority-wants-increased-dungeon-xp/2406555/254
-- Dungeon trivial-party rule (Nov 13, in Dec 18 hotfix index):
-- https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-18-2026/2403040/1
-- Blizzard corrected the lower-level penalty to each player's own level:
-- https://us.forums.blizzard.com/en/wow/t/the-wow-forever-podcast-episode-3-dive-into-dungeons-with-devs-ft-hammerdancegaming/2376010/20
-- This is a nominal estimate, not a per-NPC server award table.
local function grayLevel(level)
    if level<=5 then return 0 end
    if level<=39 then return level-5-floor(level/10) end
    return level-1-floor(level/5)
end
local function zeroDifference(level)
    if level<=7 then return 5 elseif level<=9 then return 6 elseif level<=11 then return 7
    elseif level<=15 then return 8 elseif level<=19 then return 9 elseif level<=29 then return 11
    elseif level<=39 then return 12 elseif level<=44 then return 13 elseif level<=49 then return 14
    elseif level<=54 then return 15 else return 16 end
end
local function levelXP(player,mob)
    if mob<=grayLevel(player) then return 0 end
    if mob>=player then return floor((5*player+45)*(1+.05*min(mob-player,4))+.5) end
    return max(0,floor((5*mob+45)*(1-(player-mob)/zeroDifference(player))+.5))
end
local function targetXPBlocked(live)
    if not live or live.dead then return false end
    local controlled=read(UnitPlayerControlled,"target")
    local denied=read(UnitIsTapDenied,"target")
    local g=live.guid and live.guid:match("^([^-]+)-")
    local creatureType=read(UnitCreatureType,"target")
    local critter=str(_G.CREATURE_TYPE_CRITTER)
    return controlled==true or denied==true or (g and g~="Creature" and g~="Vehicle")
        or (critter and creatureType==critter)
        or live.classification=="trivial" or read(UnitIsTrivial,"target")==true
end
local function targetXPReadable(live)
    return not live or live.dead or (read(UnitPlayerControlled,"target")==false and read(UnitIsTapDenied,"target")==false)
end
local function groupLevelGUID(unit)
    local guid=str(read(UnitGUID,unit))
    if guid and guid:match("^Player%-%d+%-%x+$") then return guid end
end
local partyBonus={[1]=1,[2]=1,[3]=1.1667,[4]=1.3,[5]=1.4}
local function modeledXP(live,remaining)
    if not live or live.dead then return end
    local p=num(read(UnitLevel,"player"))
    if not p or p%1~=0 or p<1 or p>=60 then return end
    if live.anonymous then
        -- Native positive exclusion is independent of an unavailable name
        -- or level. Never turn a missing/secret flag into ordinary false.
        local controlled=read(UnitPlayerControlled,"target")
        local denied=read(UnitIsTapDenied,"target")
        if controlled==true or denied==true or live.classification=="trivial"
            or read(UnitIsTrivial,"target")==true then return 0,0,"This target is not currently XP-eligible." end
        if controlled~=false or denied~=false or not live.level
            or (live.classification~="normal" and live.classification~="rare"
                and live.classification~="elite" and live.classification~="rareelite") then return end
    end
    if not live.level or live.level>63 then return end
    if targetXPBlocked(live) then return 0,0,"This target is not currently XP-eligible." end
    -- Forever November 6 hotfix: the Shatterspear Troll no longer awards XP.
    -- Match the accessible creature type only; actual observed kill awards take priority.
    if live.creatureIdentity=="Creature:10919" then return 0,0,"This creature does not award experience." end
    local base=levelXP(p,live.level)
    if base==0 then return 0,0,"This target is too low-level to award experience." end
    -- Never guess through unavailable or protected eligibility fields.
    if not targetXPReadable(live) then return end
    if live.classification=="elite" or live.classification=="rareelite" then base=base*2
    elseif live.classification~="normal" and live.classification~="rare" then return end
    local _,_,size,raid=playerContext()
    if size==nil or raid then return end
    local ok,inside,kind=pcall(IsInInstance)
    if not ok or not plain(inside) or not plain(kind) or type(inside)~="boolean" then return end
    if inside and kind~="party" then return end
    if inside then base=base*.60 end
    local mixed=false
    if size>0 then
        if size<2 or size>5 or size%1~=0 then return end
        for i=1,size-1 do
            local unit="party"..i
            local member=num(read(UnitLevel,unit))
            if not member or member<1 or member>60 or member%1~=0 then return end
            -- The existing model already reads this current roster slot.
            -- Keep the first ordinary level in this observation epoch.
            -- A subsequent model refresh can see a new level before its
            -- native event; do not overwrite the old death/award witness.
            if not live.anonymous and groupLevels[unit]==nil then
                groupLevels[unit]={level=member,guid=groupLevelGUID(unit)}
            end
            if live.level<=grayLevel(member) then
                if inside then return 0,0,"No dungeon kill XP when a party member finds the enemy trivial." end
                return -- outdoor extreme-level participation has no exact award proof
            end
            if member~=p then mixed=true end
        end
        -- Forever's level adjustment uses each player's own level.
        -- For mixed parties, an even-share scenario is an estimate only;
        -- actual server split/presence and participation may differ.
        base=base*partyBonus[size]/size
    end
    base=max(1,floor(base+.5))
    local pool,known=read(GetXPExhaustion)
    if not known or (pool~=nil and not num(pool)) then return end
    -- Display current rested bonus and model its depletion over subsequent
    -- kills (the client pool is total rested-award XP, twice the bonus).
    local bonus=max(0,floor((num(pool) or 0)/2))
    local nextAward=base+min(base,bonus)
    local count=max(ceil(remaining/(2*base)),ceil((remaining-bonus)/base))
    local detail="Level-based estimate. Actual kill XP takes priority; tag, participation and other bonuses may change the award."
    if size>0 then detail=detail..(mixed and " Mixed-level estimate assumes an even share among eligible members." or " Assumes all same-level party members share the kill.") end
    return nextAward,count,detail
end

local widget,grip
local render,eventHandler,registerMissing,registrationDue
local registrationPending=false
local events
local listening=false
local wantedEvents={"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","PLAYER_MAX_LEVEL_UPDATE",
    "CHAT_MSG_COMBAT_XP_GAIN","UNIT_HEALTH","UNIT_FLAGS","UNIT_FACTION","GROUP_ROSTER_UPDATE","ZONE_CHANGED_NEW_AREA","UPDATE_EXHAUSTION",
    "PLAYER_REGEN_ENABLED","UNIT_LEVEL"}
local registered,registrationRetry={},{}
local registrationReadbackSeen=false
local function enabled()return AT.db and AT.db.enabled~=false and AT.db.killToLevelEnabled==true end
local minSize,maxSize=136,340
local function widgetSize()
    if num(AT.db.killToLevelSize) then return floor(clamp(AT.db.killToLevelSize,minSize,maxSize,166)+.5) end
    -- Migrate a previously saved rectangle to its equal-area square,
    -- keeping the character's existing position and sensible visual size.
    local w=clamp(AT.db.killToLevelWidth,170,420,238)
    local h=clamp(AT.db.killToLevelHeight,92,220,116)
    return floor(clamp(math.sqrt(w*h),minSize,maxSize,166)+.5)
end
function AT.GetKillToLevelShape()
    return AT.db and AT.db.killToLevelShape=="circle" and "circle" or "square"
end
local function savePosition()
    if not widget or not AT.db then return end
    local x,y=widget:GetCenter()
    local px,py=UIParent:GetCenter()
    if num(x) and num(y) and num(px) and num(py) then
        AT.db.killToLevelX=clamp(x-px,-10000,10000,230)
        AT.db.killToLevelY=clamp(y-py,-10000,10000,-150)
    end
    local size=floor(clamp(widget:GetWidth(),minSize,maxSize,166)+.5)
    AT.db.killToLevelSize=size
end
-- The cosmetic widget is not the XP evidence. Never cache rejected
-- native text, geometry or font writes as a successful display.
local function writeUI(fn,...)
    if type(fn)~="function" then return false end
    local ok,v=pcall(fn,...)
    return ok and plain(v) and v~=false
end
local function hideWidget()
    if widget then writeUI(widget.Hide,widget) end
end
local watcherProven,watcherCreateAt=false,nil
local function watcherCurrent()
    return events~=nil and eventHandler~=nil and read(events.GetScript,events,"OnEvent")==eventHandler
end
local function ensureWatcher()
    if not events then
        local t=clockNow()
        if recent(watcherCreateAt,.5,t) then return false end
        watcherCreateAt=t
        local f=read(CreateFrame,"Frame")
        if not plain(f) or type(f)~="table" and type(f)~="userdata" then return false end
        events=f
    end
    local current,known=read(events.GetScript,events,"OnEvent")
    if known and eventHandler and current==eventHandler then watcherProven=true;return true end
    if watcherProven then
        -- A missing native callback may have dropped target/death/context
        -- boundaries. Never pair a later named award to that old history.
        watcherProven=false;context=nil;clearObservations()
    end
    if not known or not eventHandler then return false end
    -- Never replace a foreign or unreadable script. This is only the
    -- ordinary NQT watcher's own missing event callback.
    if current~=nil then return false end
    watcherProven=writeUI(events.SetScript,events,"OnEvent",eventHandler) and watcherCurrent()
    return watcherProven
end
local function fontSize(fs,size)
    local ok,font=pcall(fs.GetFont,fs)
    if not ok or not str(font) or not writeUI(fs.SetFont,fs,font,size,"OUTLINE") then return false end
    local readOK,_,observed=pcall(fs.GetFont,fs)
    return readOK and num(observed) and math.abs(observed-size)<.01
end
local function fitLabel(fs,value,width,preferred,minimum)
    local size=max(minimum,floor(preferred+.5))
    if not writeUI(fs.SetWidth,fs,width) then return false end
    local observed=num(read(fs.GetWidth,fs))
    -- FontString width is in UI units; scaled hosts can round the
    -- readback to a nearby pixel. This is a cosmetic tolerance only.
    if not observed or math.abs(observed-width)>1 or not fontSize(fs,size) then return false end
    local measure=fs.GetUnboundedStringWidth or fs.GetStringWidth
    local actual=num(read(measure,fs))
    if not actual or actual<=0 then actual=#value*size*.57 end
    if actual>width then
        -- The preferred minimum must not force a clipped label in the
        -- smallest circle. Keep a readable 11px hard floor, and verify
        -- the native measurement once more after fitting.
        size=max(11,floor(size*width/actual))
        if not fontSize(fs,size) then return false end
        local measured=num(read(measure,fs))
        if measured and measured>width and size>11 then
            size=max(11,floor(size*width/measured))
            if not fontSize(fs,size) then return false end
            measured=num(read(measure,fs))
        end
        if measured and measured>width then return false end
    end
    return true
end
local function shapeMatches(plate,circle)
    local ok,a,b,c,d,e,f,g,h=pcall(plate.GetTexCoord,plate)
    if not ok then return false end
    local left,right=circle and .5 or 0,circle and 1 or .5
    -- Native Texture:GetTexCoord returns the four corners (eight values).
    -- Some older texture hosts expose the equivalent four rectangle values.
    if plain(e) and plain(f) and plain(g) and plain(h) and e==nil and f==nil and g==nil and h==nil then
        return num(a)==left and num(b)==right and num(c)==0 and num(d)==1
    end
    return num(a)==left and num(b)==0 and num(c)==left and num(d)==1
        and num(e)==right and num(f)==0 and num(g)==right and num(h)==1
end
local function reflow()
    if not widget or not widget.constructed then return false end
    local size=num(read(widget.GetWidth,widget))
    if not size or size<minSize or size>maxSize then return widget.layoutDrawable==true end
    local circle=AT.GetKillToLevelShape()=="circle"
    local t=clockNow()
    if widget.layoutValid~=true and widget.layoutRetrySize==size and widget.layoutRetryShape==circle
        and recent(widget.layoutRetryAt,.5,t) then return widget.layoutDrawable==true end
    widget.layoutRetryAt,widget.layoutRetrySize,widget.layoutRetryShape=t,size,circle
    widget.layoutValid=false
    local width=floor(size*(circle and .77 or .86))
    local inset=circle and floor(size*.145+.5) or 6
    -- Establish readable anchors before optional atlas/font measurement.
    -- A rejected cosmetic setter is not a reason to erase both XP labels.
    local anchored=writeUI(widget.count.ClearAllPoints,widget.count)
        and writeUI(widget.count.SetPoint,widget.count,"CENTER",widget,"CENTER",0,floor(size*.14+.5))
        and writeUI(widget.subtitle.ClearAllPoints,widget.subtitle)
        and writeUI(widget.subtitle.SetPoint,widget.subtitle,"CENTER",widget,"CENTER",0,-floor(size*.15+.5))
    widget.layoutDrawable=anchored==true
    local shape=shapeMatches(widget.plate,circle)
    if not shape then
        shape=writeUI(widget.plate.SetTexCoord,widget.plate,circle and .5 or 0,circle and 1 or .5,0,1)
            and shapeMatches(widget.plate,circle)
    end
    -- Never display both halves of the atlas when its initial crop was
    -- rejected. Keep the text usable while the optional artwork recovers.
    if shape then
        widget.shape=circle
        if read(widget.plate.IsShown,widget.plate)==false then
            shape=writeUI(widget.plate.Show,widget.plate) and read(widget.plate.IsShown,widget.plate)~=false
        end
    elseif (widget.shape==nil or not shapeMatches(widget.plate,widget.shape))
        and read(widget.plate.IsShown,widget.plate)~=false then writeUI(widget.plate.Hide,widget.plate) end
    local countFit=fitLabel(widget.count,widget.countValue or "— kills",width,size*.21,17)
    local xpFit=fitLabel(widget.subtitle,widget.xpValue or "— XP/kill",width,size*.147,13)
    local gripReady=writeUI(grip.ClearAllPoints,grip)
        and writeUI(grip.SetPoint,grip,"BOTTOMRIGHT",widget,"BOTTOMRIGHT",-inset,inset)
    widget.layoutSize=size
    widget.layoutValid=anchored and shape and countFit and xpFit and gripReady and true or false
    return widget.layoutDrawable
end
function AT.SetKillToLevelShape(shape)
    if not AT.db or shape~="circle" and shape~="square" then return false end
    AT.db.killToLevelShape=shape
    if widget then reflow() end
    if enabled() and render then render() end
    return true
end
local resize
local function pointer()
    if not GetCursorPosition then return end
    local ok,x,y=pcall(GetCursorPosition)
    if ok and num(x) and num(y) then return x,y end
end
local function stopResize()
    if not resize then return end
    resize=nil
    grip:SetScript("OnUpdate",nil)
    grip:SetAlpha(0)
    savePosition()
end
local function changeSize(self)
    if not resize then return end
    if IsMouseButtonDown and read(IsMouseButtonDown,"LeftButton")==false then stopResize();return end
    local x,y=pointer()
    if not x or not y then return end
    -- The resize handle follows the dominant drag axis; a square/circle
    -- stays square at every size, never stretched into an oval.
    local dx,dy=(x-resize.x)/resize.scale,(resize.y-y)/resize.scale
    local delta=math.abs(dx)>=math.abs(dy) and dx or dy
    local size=floor(clamp(resize.size+delta,minSize,maxSize,resize.size)+.5)
    if widget:GetWidth()~=size or widget:GetHeight()~=size then widget:SetSize(size,size) end
end
local function beginResize()
    if resize then return end
    local x,y=pointer()
    local scale=num(read(widget.GetEffectiveScale,widget))
    if not x or not y or not scale or scale<=0 then return end
    local left,top=num(read(widget.GetLeft,widget)),num(read(widget.GetTop,widget))
    local parentLeft,parentBottom=num(read(UIParent.GetLeft,UIParent)),num(read(UIParent.GetBottom,UIParent))
    if not left or not top or not parentLeft or not parentBottom then return end
    resize={x=x,y=y,scale=scale,size=widget:GetWidth()}
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left-parentLeft,top-parentBottom)
    grip:SetScript("OnUpdate",changeSize)
end
local function setWidgetValues(count,xp)
    local changed=widget.countValue~=count or widget.xpValue~=xp
    local function text(label,value)
        if read(label.GetText,label)==value then return true end
        return writeUI(label.SetText,label,value) and read(label.GetText,label)==value
    end
    local countOK=text(widget.count,count)
    local xpOK=text(widget.subtitle,xp)
    -- Do not display stale XP. A refused update hides just the affected
    -- label until an ordinary current value can be written and read back.
    if read(widget.count.IsShown,widget.count)~=countOK then
        writeUI(countOK and widget.count.Show or widget.count.Hide,widget.count)
    end
    if read(widget.subtitle.IsShown,widget.subtitle)~=xpOK then
        writeUI(xpOK and widget.subtitle.Show or widget.subtitle.Hide,widget.subtitle)
    end
    local countShown=read(widget.count.IsShown,widget.count)
    local xpShown=read(widget.subtitle.IsShown,widget.subtitle)
    local countVisible=countOK and countShown==true
    local xpVisible=xpOK and xpShown==true
    -- Text readback does not certify that a recovered label is visible.
    -- A refused Show must remain eligible for bounded recovery.
    widget.textPending=not (countVisible and xpVisible)
    if not countOK and countShown~=false or not xpOK and xpShown~=false then return false end
    if not countOK then count=read(widget.count.GetText,widget.count) or "— kills" end
    if not xpOK then xp=read(widget.subtitle.GetText,widget.subtitle) or "— XP/kill" end
    widget.countValue,widget.xpValue=count,xp
    local circle=AT.GetKillToLevelShape()=="circle"
    if changed or widget.layoutValid~=true or widget.shape~=circle or not shapeMatches(widget.plate,circle)
        or widget.layoutSize~=num(read(widget.GetWidth,widget)) then reflow() end
    return widget.layoutDrawable==true and (countVisible or xpVisible)
end
local function object(v)
    return plain(v) and (type(v)=="table" or type(v)=="userdata")
end
local function makeWidget()
    if widget and widget.constructed then return true end
    -- Retain ordinary draft objects before each native setup call;
    -- an opaque constructor or transient refusal must not poison the
    -- root cache or allocate an additional frame on each event.
    if not object(widget) then
        local f=read(CreateFrame,"Frame","NQTKillToLevelWidget",UIParent)
        if not object(f) then return false end
        widget=f
    end
    local f=widget
    if not writeUI(f.Hide,f) then return false end
    if not f.rootReady then
        local size=widgetSize()
        if not (writeUI(f.SetSize,f,size,size)
            and writeUI(f.SetPoint,f,"CENTER",UIParent,"CENTER",clamp(AT.db.killToLevelX,-10000,10000,230),clamp(AT.db.killToLevelY,-10000,10000,-150))
            and writeUI(f.SetMovable,f,true) and writeUI(f.SetClampedToScreen,f,true) and writeUI(f.EnableMouse,f,true)
            and writeUI(f.SetFrameStrata,f,"MEDIUM")) then return false end
        f.rootReady=true
    end
    if not object(f.plate) then f.plate=read(f.CreateTexture,f,nil,"BACKGROUND") end
    if not object(f.plate) then f.plate=nil;return false end
    if not f.plateReady then
        if not (writeUI(f.plate.SetAllPoints,f.plate,f)
            and writeUI(f.plate.SetTexture,f.plate,[[Interface\AddOns\NQT\KillToLevelPlate]])) then return false end
        f.plateReady=true
    end
    local function label(key,template,r,g,b)
        local x=f[key]
        if not object(x) then x=read(f.CreateFontString,f,nil,"OVERLAY",template);f[key]=x end
        if not object(x) then f[key]=nil;return false end
        if f[key.."Ready"] then return true end
        if not (writeUI(x.SetJustifyH,x,"CENTER") and writeUI(x.SetJustifyV,x,"MIDDLE")
            and (not x.SetWordWrap or writeUI(x.SetWordWrap,x,false)) and writeUI(x.SetTextColor,x,r,g,b)) then return false end
        f[key.."Ready"]=true;return true
    end
    if not label("count","GameFontNormalHuge",1,.86,.48) or not label("subtitle","GameFontHighlightLarge",.93,.99,1) then return false end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)if not resize then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self)self:StopMovingOrSizing();savePosition()end)
    if not object(grip) then grip=read(CreateFrame,"Button",nil,f) end
    if not object(grip) then grip=nil;return false end
    if not writeUI(grip.SetSize,grip,19,19) then return false end
    if not object(grip.image) then grip.image=read(grip.CreateTexture,grip,nil,"ARTWORK") end
    local g=grip.image
    if not object(g) then grip.image=nil;return false end
    if not (writeUI(g.SetAllPoints,g) and writeUI(g.SetTexture,g,[[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
        and writeUI(g.SetVertexColor,g,.78,.91,.93,.78) and writeUI(grip.SetAlpha,grip,0)) then return false end
    grip:SetScript("OnEnter",function()grip:SetAlpha(1)end)
    grip:SetScript("OnLeave",function()if not resize then grip:SetAlpha(0) end end)
    grip:SetScript("OnMouseDown",function(_,button)if button=="LeftButton" then beginResize() end end)
    grip:SetScript("OnMouseUp",function()stopResize();grip:SetAlpha(0)end)
    f:SetScript("OnSizeChanged",reflow)
    f:SetScript("OnHide",function(self)
        stopResize();self:StopMovingOrSizing()
        grip:SetAlpha(0)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    f:SetScript("OnEnter",function(self)
        grip:SetAlpha(1)
        if GameTooltip and GameTooltip.SetOwner then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Kill-to-Level Counter",.36,.88,.78)
            if self.sampleTarget then GameTooltip:AddLine(self.sampleTarget,1,1,1,true) end
            if self.sampleMessage then GameTooltip:AddLine(self.sampleMessage,.75,.8,.86,true) end
            GameTooltip:AddLine("Drag to move. Drag the lower-right grip to resize. Choose Square or Circle in General.",.75,.8,.86,true)
            GameTooltip:Show()
        end
    end)
    f:SetScript("OnLeave",function()
        if not resize then grip:SetAlpha(0) end
        if GameTooltip then GameTooltip:Hide()end
    end)
    f.constructed=true
    return true
end
local expiryTimer,expiryAt,expiryToken,expiryFallback,expiryRetired
local recoveryToken,recoveryCount,recoveryAt
local function cancelRecovery()
    recoveryToken,recoveryCount,recoveryAt=nil,nil,nil
end
local function recoverDisplay()
    local t=clockNow()
    -- A lost accepted callback cannot reserve this retry slot forever.
    -- A fresh native event or explicit refresh may retire an overdue
    -- token; there is still only one bounded four-attempt budget.
    if recoveryToken and t and recoveryToken.at
        and (t<recoveryToken.at or t>recoveryToken.due+.5) then recoveryToken=nil end
    if recoveryToken or (recoveryCount or 0)>=4 or not C_Timer or type(C_Timer.After)~="function" then return end
    recoveryCount=(recoveryCount or 0)+1
    local delay=.6*recoveryCount
    local token={at=t,due=t and t+delay};recoveryToken=token
    local armed,premature
    local ok,result=pcall(C_Timer.After,delay,function()
        if not armed then premature=true;return end
        if recoveryToken~=token then return end
        recoveryToken=nil
        if enabled() then render() end
    end)
    armed=ok and plain(result) and result~=false and not premature
    if not armed then recoveryToken=nil end
end
-- The fallback is an owned ordinary OnUpdate receipt, not a guessed
-- successful setter. Never overwrite a foreign/opaque script or assume
-- a silent/refused native call installed or removed our callback.
local function retireExpiryScript()
    local receipt=expiryRetired
    if not receipt then return end
    if receipt.frame~=events then expiryRetired=nil;return end
    local t=clockNow()
    if receipt.retireChecked and (not t or recent(receipt.retireAt,.5,t)) then return end
    receipt.retireChecked,receipt.retireAt=true,t
    local current,known=read(events.GetScript,events,"OnUpdate")
    if not known or expiryRetired~=receipt or events~=receipt.frame then return end
    if current~=receipt.fn then expiryRetired=nil;return end
    writeUI(events.SetScript,events,"OnUpdate",nil)
    local after,readback=read(events.GetScript,events,"OnUpdate")
    if expiryRetired==receipt and readback and after~=receipt.fn then expiryRetired=nil end
end
local function cancelExpiry()
    local timer=expiryTimer
    expiryTimer,expiryAt,expiryToken=nil,nil,nil
    if expiryFallback then
        -- If a previous owned callback is still awaiting retirement, a
        -- different pending callback was never installed over it.
        if not expiryRetired then expiryRetired=expiryFallback end
        expiryFallback=nil
    end
    retireExpiryScript()
    if timer then pcall(function() if timer.Cancel then timer:Cancel() end end) end
end
local function reconcileExpiryScript(receipt)
    if expiryFallback~=receipt or expiryToken~=receipt.token or events~=receipt.frame then return end
    retireExpiryScript()
    if expiryFallback~=receipt or expiryToken~=receipt.token or events~=receipt.frame then return end
    local t=clockNow()
    if receipt.checked and (not t or recent(receipt.checkedAt,.5,t)) then return end
    receipt.checked,receipt.checkedAt=true,t
    local current,known=read(events.GetScript,events,"OnUpdate")
    if expiryFallback~=receipt or expiryToken~=receipt.token or events~=receipt.frame then return end
    receipt.proven=known and current==receipt.fn
    if receipt.proven or not known or current~=nil or expiryRetired then return end
    writeUI(events.SetScript,events,"OnUpdate",receipt.fn)
    local after,readback=read(events.GetScript,events,"OnUpdate")
    if expiryFallback~=receipt or expiryToken~=receipt.token or events~=receipt.frame then
        receipt.proven=false
        -- Native setters may synchronously cause a new paint. Keep an
        -- exact obsolete callback for later safe retirement, never clear
        -- the replacement from this older call.
        if readback and after==receipt.fn and events==receipt.frame then expiryRetired=receipt end
        return
    end
    receipt.proven=readback and after==receipt.fn
end
local function scheduleExpiry(row)
    local expires=row and num(row.at) and row.at+1200
    if not expires then cancelExpiry();return end
    if expiryAt==expires then
        if expiryTimer then return end
        if expiryFallback then reconcileExpiryScript(expiryFallback);return end
    end
    cancelExpiry()
    -- One owned expiry mechanism, with a bounded once-per-second frame
    -- check only while a sample is visible if the optional timer is unusable.
    local token={}
    expiryToken,expiryAt=token,expires
    local armed=false
    local premature=false
    local function fallback()
        if expiryToken~=token then return end
        expiryTimer=nil
        if not events then expiryAt,expiryToken=nil,nil;return end
        local receipt={frame=events,token=token}
        expiryFallback=receipt
        local elapsed=0
        receipt.fn=function(_,dt)
            if expiryToken~=token or expiryFallback~=receipt or not receipt.proven or events~=receipt.frame then return end
            elapsed=elapsed+(num(dt) or 0)
            if elapsed<1 then return end
            elapsed=0
            local t=now()
            if not enabled() or t<row.at or t>expires then
                -- A late or foreign-dispatched callback is not proof of
                -- current ownership. Preserve foreign layout/scripts.
                local current,known=read(events.GetScript,events,"OnUpdate")
                if not known or current~=receipt.fn then receipt.proven=false;return end
                cancelExpiry()
                if enabled() then render() end
            end
        end
        reconcileExpiryScript(receipt)
    end
    if C_Timer and type(C_Timer.NewTimer)=="function" then
        local ok,timer=pcall(C_Timer.NewTimer,max(.05,min(1200.1,expires-now()+.05)),function()
            if expiryToken~=token or expiryFallback then return end
            if not armed then premature=true;return end
            -- Early or malformed provider callback cannot recursively
            -- reschedule at the same timestamp or discard a fresh estimate.
            if now()<=expires and now()>=row.at then fallback();return end
            expiryTimer,expiryAt,expiryToken=nil,nil,nil
            if enabled() then render() end
        end)
        local handleOK,hasCancel=pcall(function()
            return ok and plain(timer) and timer and (type(timer)=="table" or type(timer)=="userdata") and type(timer.Cancel)=="function"
        end)
        if handleOK and hasCancel and not premature then
            expiryTimer=timer
            armed=true
            return
        end
        if handleOK and hasCancel then pcall(function()timer:Cancel()end) end
    end
    fallback()
end
-- The selection event can precede ordinary unit data. Retry only
-- incomplete, publicly readable inputs for a living hostile selection.
-- No timers for healthy paints, absent targets or restricted values.
local selectionRetry
local function coldSelection(coldXP)
    if read(UnitExists,"target")~=true or read(UnitIsPlayer,"target")~=false
        or read(UnitCanAttack,"player","target")~=true or read(UnitIsDeadOrGhost,"target")~=false
        or read(UnitPlayerControlled,"target")~=false or read(UnitIsTapDenied,"target")~=false
        or read(IsPlayerAtEffectiveMaxLevel)==true then return false end
    local level,lk=read(UnitLevel,"target")
    local name,nk=read(UnitName,"target")
    local kind,ck=read(UnitClassification,"target")
    -- The first XP read can recover before this same render finishes.
    -- Retain its cold signal so the blank text still gets repainted.
    if coldXP then return lk and nk and ck end
    local current,xk=read(UnitXP,"player")
    local cap,mk=read(UnitXPMax,"player")
    local player,pk=read(UnitLevel,"player")
    return lk and nk and ck and xk and mk and pk and
        (level==nil or level==0 or name==nil or name=="" or kind==nil
        or current==nil or cap==nil or cap==0 or player==nil or player==0)
end
local function retrySelection(attempt)
    if attempt>2 or not C_Timer or type(C_Timer.After)~="function" then return end
    local t=clockNow()
    if not t then return end
    if selectionRetry then
        -- A fresh, ordinary refresh can retire an accepted but never
        -- delivered selection callback after its evidence window closes.
        -- Healthy receipts still coalesce and late old callbacks are inert.
        if attempt~=1 or selectionRetry.serial==serial and selectionRetry.epoch==epoch
            and recent(selectionRetry.at,1.5,t) then return end
        selectionRetry=nil
    end
    local token={serial=serial,epoch=epoch,at=t}
    selectionRetry=token
    local armed,premature
    local ok,result=pcall(C_Timer.After,attempt==1 and .15 or .45,function()
        if not armed then premature=true;return end
        if selectionRetry~=token then return end
        selectionRetry=nil
        if enabled() and watcherCurrent() and token.serial==serial and token.epoch==epoch
            and recent(token.at,1.5,clockNow()) then render(attempt+1) end
    end)
    armed=ok and plain(result) and result~=false and not premature
    if not armed and selectionRetry==token then selectionRetry=nil end
end
render=function(attempt,xpBoundary)
    if not enabled() then cancelExpiry();cancelRecovery();hideWidget();return end
    local watching=ensureWatcher()
    if registrationDue and registrationDue() and registerMissing then registerMissing(false) end
    local t=clockNow()
    if not widget or not widget.constructed then
        if recent(recoveryAt,.5,t) then recoverDisplay();return end
        recoveryAt=t
        local ok,ready=pcall(makeWidget)
        if not ok or not ready then hideWidget();recoverDisplay();return end
    end
    local xp,maximum,coldXP=xpState()
    -- A readable right-now target can still provide the existing level
    -- estimate while the script is missing; never record a named-kill
    -- witness across that unobserved native event window.
    local live
    if watching and not registrationPending then live=observe()
    elseif ensureContext() then live=readTarget() end
    local exists=read(UnitExists,"target")
    local absent=exists==false
    local last=absent and playerContext()~=nil and lastEstimate
    local t=clockNow()
    if last and (not samples[last.key] or not recent(samples[last.key].at,1200,t)) then last=nil end
    local shown=live or last
    widget.sampleTarget=live and live.name or shown and ("Last: "..shown.name) or nil
    local killText,xpText="— kills","— XP/kill"
    local activeRow,resolved
    if not xp or not maximum then
        widget.sampleMessage="XP unavailable or max level."
    else
        local remaining=max(0,maximum-xp)
        local row=shown and samples[shown.key]
        if row and recent(row.at,1200,t) and #row>0 and targetXPReadable(live) and not targetXPBlocked(live) then
            activeRow=row
            local sum=0;for _,n in ipairs(row)do sum=sum+n end
            local average=sum/#row
            local pool,readable
            if row.rested then pool,readable=read(GetXPExhaustion) end
            local count=average>0 and ceil(remaining/average) or nil
            if count then killText=(count>99999 and "99k+" or tostring(count))..(count==1 and " kill" or " kills") end
            xpText=compact(average).." XP/kill"
            widget.sampleMessage=(row.estimated and "Estimated from the recently observed target and named kill XP. " or
                "Average of recent matched kill XP. ")..compact(remaining).." XP remaining. Bonuses can change the estimate."
            -- A rested sample is an observed total, not a permanent
            -- per-kill rate. Never infer its unreported base by halving it.
            -- Use the existing depletion model only for a current target.
            if row.rested and (not readable or not num(pool) or pool<=0) then
                killText="— kills"
                widget.sampleMessage="Recent kill average. Current rested XP unavailable."
            elseif pool and pool>0 and pool<max(remaining,average) then
                local award,estimate,detail=modeledXP(live,remaining)
                if award and award>0 and estimate then
                    killText="Est. "..(estimate>99999 and "99k+" or tostring(estimate))..(estimate==1 and " kill" or " kills")
                    xpText=compact(award).." XP/kill"
                    widget.sampleMessage="Rested XP is limited. Recent average: "..compact(average).." XP. "..detail
                else
                    killText="— kills"
                    widget.sampleMessage="Recent rested average only. Select a readable target for a depletion estimate."
                end
            end
        elseif live or exists==true then
            local atSerial,atEpoch=serial,epoch
            local anonymous=not live and modelOnlySelection()
            local model=live or anonymous
            local award,count,message=modeledXP(model,remaining)
            -- A reentrant native target/roster boundary owns its newer
            -- paint. The older display-only call must neither show stale
            -- XP nor erase the new result.
            if not live and (atSerial~=serial or atEpoch~=epoch
                or anonymous and (anonymous.serial~=serial or anonymous.epoch~=epoch)) then return end
            resolved=live~=nil and award~=nil
            if anonymous and award~=nil then widget.sampleTarget="Selected enemy" end
            if award==0 then
                killText="No XP"
                xpText="0 XP/kill"
                widget.sampleMessage=message
            elseif award and count then
                killText="Est. "..(count>99999 and "99k+" or tostring(count))..(count==1 and " kill" or " kills")
                xpText=compact(award).." XP/kill"
                widget.sampleMessage=message
            else
                widget.sampleMessage=live and "XP for this target is not available yet." or "Select an XP-awarding enemy."
            end
        else
            widget.sampleMessage="Select an XP-awarding enemy."
        end
    end
    if activeRow or resolved then
        selectionRetry=nil
    elseif (attempt or xpBoundary and coldXP) and watching and not absent and coldSelection(xpBoundary and coldXP) then
        retrySelection(attempt or 1)
    end
    local ok,displayReady=pcall(setWidgetValues,killText,xpText)
    scheduleExpiry(activeRow)
    if ok and displayReady then
        if read(widget.IsShown,widget)~=true then writeUI(widget.Show,widget) end
        if read(widget.IsShown,widget)==true and widget.layoutValid and not widget.textPending
            and watching and not registrationPending then cancelRecovery()
        else recoverDisplay() end
    else hideWidget();recoverDisplay() end
end
-- Event registrations belong to this ordinary NQT watcher. A successful
-- void setter is not evidence that the native subscription exists.
-- Recover through existing native events/refreshes only, never a new poll.
local function eventState(event)
    if not events then return nil,true end
    local getter=events.IsEventRegistered
    if not plain(getter) then return nil,true end
    if type(getter)~="function" then return nil,registrationReadbackSeen end
    local value,known=read(getter,events,event)
    if known and type(value)=="boolean" then registrationReadbackSeen=true;return value,true end
    return nil,true
end
local function eventWrite(fn,event,want)
    if not plain(fn) or type(fn)~="function" then return false end
    local ok,value=pcall(fn,events,event)
    if not ok or not plain(value) or value==false then return false end
    local current,hasReadback=eventState(event)
    return not hasReadback or current==want
end
local function retryDue(e,t,force)
    local previous=registrationRetry[e]
    return force or previous==nil or t and (type(previous)~="number" or t<previous or t-previous>=.5)
end
registerMissing=function(force)
    if not events then registrationPending=true;return end
    local t=clockNow()
    registrationPending=false
    local lost=false
    for _,e in ipairs(wantedEvents)do
        local current,hasReadback=eventState(e)
        if current==true then registered[e]=true;registrationRetry[e]=nil
        elseif hasReadback or registered[e]~=true then
            if registered[e]==true then lost=true end
            registered[e]="pending"
            if retryDue(e,t,force) then
                if eventWrite(events.RegisterEvent,e,true) then registered[e]=true;registrationRetry[e]=nil
                else registrationRetry[e]=t or true end
            end
        end
        if registered[e]~=true then registrationPending=true end
    end
    if lost then context=nil;clearObservations() end
    return lost
end
local function unregisterPending(force)
    if not events then registered,registrationRetry={},{};registrationPending=false;return end
    local t=clockNow()
    for _,e in ipairs(wantedEvents)do
        if force or registered[e] and retryDue(e,t,false) then
            local current=eventState(e)
            if current==false then registered[e],registrationRetry[e]=nil,nil
            elseif current==true or registered[e] then
                registered[e]="pending"
                if eventWrite(events.UnregisterEvent,e,false) then registered[e],registrationRetry[e]=nil,nil
                else registrationRetry[e]=t or true end
            end
        end
    end
    registrationPending=false
end
registrationDue=function()
    if not registrationPending then return false end
    local t=clockNow()
    for _,e in ipairs(wantedEvents)do
        if registered[e]~=true and retryDue(e,t,false) then return true end
    end
    return false
end
function AT.RefreshKillToLevel()
    local on=enabled()
    if on~=listening then
        listening=on
        if on then
            buildPatterns();context=nil;clearObservations();registerMissing(true)
        else
            unregisterPending(true);context=nil;clearObservations()
        end
    elseif on then registerMissing(true)
    elseif next(registered) then unregisterPending(false) end
    if on then render(1) else selectionRetry=nil;cancelExpiry();cancelRecovery();hideWidget() end
end
-- Keep only finitely many unmatched *native* named XP lines for the
-- existing one-second settle window. Fresh real target/death observations
-- may complete the same exact evidence even when the native timer fails.
-- A refused, premature or stale timer cannot manufacture an observation.
local function settlePending()
    local t=clockNow();local changed=false
    local i=1
    while i<=#pendingXP do
        local p=pendingXP[i]
        if p.epoch~=epoch or not recent(p.at,1.1,t) then p.active=false;table.remove(pendingXP,i)
        else
            local accepted,terminal=accept(p.name,p.xp,p.rested,p.group,p.epoch,p.serial,p.lineVerified)
            if p.epoch~=epoch then p.active=false;return changed end
            if accepted or terminal then
                p.active=false;table.remove(pendingXP,i);changed=changed or accepted==true
            else i=i+1 end
        end
    end
    return changed
end
local function queueXP(name,xp,rested,group,lineVerified)
    local t=clockNow()
    if not t or #pendingXP>=8 then return end
    local p={name=name,xp=xp,rested=rested,group=group,epoch=epoch,serial=serial,lineVerified=lineVerified,at=t,active=true}
    pendingXP[#pendingXP+1]=p
    if not (C_Timer and type(C_Timer.After)=="function") then return end
    for _,delay in ipairs({.20,.55,1.0}) do
        local armed,premature
        local ok,result=pcall(C_Timer.After,delay,function()
            if armed==nil then premature=true;return end
            if not armed or not p.active or not enabled() or p.epoch~=epoch or not recent(p.at,1.1,clockNow())
                or not watcherCurrent() then return end
            -- This bounded callback also needs a current subscription receipt:
            -- a missed target/death/roster boundary invalidates the old line.
            local lost=registerMissing(false)
            if lost or registrationPending or p.epoch~=epoch then render();return end
            observe()
            if settlePending() then render() end
        end)
        armed=ok and plain(result) and result~=false and not premature
    end
end
-- Only an ordinary currently occupied party/raid slot can affect the
-- grouped XP estimate. Arbitrary UNIT_LEVEL events are ignored.
local function groupLevelUnit(unit)
    if not str(unit) then return false end
    local size=num(read(GetNumGroupMembers))
    local raid=read(IsInRaid)
    if not size or size%1~=0 or size<2 then return false end
    if raid==true then
        local i=tonumber(unit:match("^raid(%d%d?)$"))
        return size<=40 and i and i>=1 and i<=size and unit=="raid"..i
    elseif raid==false then
        local i=tonumber(unit:match("^party([1-4])$"))
        return size<=5 and i and i<size
    end
    return false
end
eventHandler=function(_,event,payload,...)
    if not watcherCurrent() then return end
    if not enabled() then AT.RefreshKillToLevel();return end
    local memberLevel
    if event=="UNIT_LEVEL" then
        if not str(payload) then return end
        if payload~="player" and payload~="target" then
            if not groupLevelUnit(payload) then return end
            memberLevel=true
        end
    end
    -- Low-frequency award and recovery boundaries can disclose lost native
    -- subscriptions even when the missing event itself cannot reach us.
    -- Never certify old target/death/roster evidence across that gap.
    local awardEvent=event=="CHAT_MSG_COMBAT_XP_GAIN"
    local ownXP=event=="PLAYER_XP_UPDATE" and plain(payload) and (payload==nil or payload=="player")
    local lost
    if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEVEL_UP"
        or awardEvent or ownXP or event=="PLAYER_REGEN_ENABLED" or registrationDue() then
        lost=registerMissing(false)
    end
    if event=="PLAYER_TARGET_CHANGED" then
        retireObserved();serial=serial+1;target,lastLive=nil,nil
    elseif memberLevel then
        local level=num(read(UnitLevel,payload))
        if not level or level<1 or level>60 or level%1~=0 then level=nil end
        -- Unreadable or changed current membership level invalidates old
        -- grouped awards, never supplies a guessed new value. A duplicate
        -- ordinary level witness leaves the same matched samples intact.
        local guid=groupLevelGUID(payload)
        local prior=groupLevels[payload]
        if not (level and guid and prior and prior.level==level and prior.guid==guid) then clearObservations() end
        groupLevels[payload]={level=level,guid=guid}
    elseif event=="GROUP_ROSTER_UPDATE" then
        -- A repeated roster event while positively solo changes nothing.
        -- In a group, even same-sized rosters may have different members
        -- and XP shares; continue using the conservative reset there.
        local key,_,size,raid=playerContext()
        if not (key and key==context and size==0 and raid==false) then context=nil;clearObservations() end
    elseif event=="PLAYER_LEVEL_UP" or event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
        context=nil;clearObservations()
    elseif event=="PLAYER_XP_UPDATE" and (not plain(payload) or (payload~=nil and payload~="player")) then return
    elseif (event=="UNIT_HEALTH" or event=="UNIT_FLAGS" or event=="UNIT_FACTION") and (not plain(payload) or payload~="target") then return
    end
    if not registrationPending then observe();settlePending() end
    if awardEvent and not lost and not registrationPending then
        local name,xp,rested,group=parseXP(payload)
        if name and xp then
            -- The native chat line ID is optional; match only positive,
            -- readable IDs and expire in a bounded time window.
            local line=num(select(10,...))
            local lineVerified=line and line>0 and line==floor(line) or false
            if lineVerified and clockNow() then
                local t=clockNow()
                local count=0
                for k,at in pairs(seenLines)do
                    if t-at>4 or t<at then seenLines[k]=nil else count=count+1 end
                end
                if seenLines[line] then render();return end
                if count>=64 then seenLines={} end
                seenLines[line]=t
            end
            local accepted,terminal=accept(name,xp,rested,group,epoch,serial,lineVerified)
            if not accepted and not terminal then queueXP(name,xp,rested,group,lineVerified) end
        end
    end
    local selected=event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEVEL_UP"
    if selected then selectionRetry=nil end
    -- A native level publication or exit from combat can be the first
    -- frame with ordinary unit metadata after selection; reuse the
    -- existing bounded selection retry only when inputs are still cold.
    -- XP and zone events can precede an ordinary readable XP pair.
    -- Reuse only the existing bounded selection retry, never a cached XP value.
    local xpBoundary=ownXP or event=="PLAYER_MAX_LEVEL_UPDATE" or event=="ZONE_CHANGED_NEW_AREA"
        or event=="UPDATE_EXHAUSTION"
    render((selected or event=="PLAYER_REGEN_ENABLED" or event=="UNIT_LEVEL") and 1 or nil,xpBoundary)
end
ensureWatcher()
