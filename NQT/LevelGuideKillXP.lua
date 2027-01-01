-- Passive current-level combat XP estimate for the existing Top 10 plan.
-- Same nominal level curves as KillToLevel.lua (Forever 71619); no rested,
-- XP buffs, unrelated roaming kills or exact server-award promise.
-- Drop evidence: Efficient Games CC BY 4.0, DATASETS.md#loot:
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/c1bf99bc2835bbe1b2dad82fb99f994c0cfffe33/DATASETS.md#loot
local _,AT=...
local function plain(v)return not issecretvalue or not issecretvalue(v) end
local function read(f,...)
    if not plain(f) or type(f)~="function" then return end
    local ok,v=pcall(f,...);if ok and plain(v) then return v end
end
-- Reuse the protected accessor, never a native value. Each call retains
-- the same current table/member read, error handling and ordinary check.
local function member(t,k)return t[k]end
local function field(t,k)
    if not plain(t) or type(t)~="table" then return end
    local ok,v=pcall(member,t,k);if ok and plain(v) then return v end
end
local function whole(n)return plain(n) and type(n)=="number" and n>=0 and n<2147483648 and n%1==0 end
local function id(n)return whole(n) and n>0 end
local function gray(p)
    if p<=5 then return 0 elseif p<=39 then return p-5-math.floor(p/10) end
    return p-1-math.floor(p/5)
end
local function zd(p)
    if p<=7 then return 5 elseif p<=9 then return 6 elseif p<=11 then return 7
    elseif p<=15 then return 8 elseif p<=19 then return 9 elseif p<=29 then return 11
    elseif p<=39 then return 12 elseif p<=44 then return 13 elseif p<=49 then return 14
    elseif p<=54 then return 15 else return 16 end
end
local function baseXP(p,m)
    if m<=gray(p) then return 0 end
    if m>=p then return math.floor((5*p+45)*(1+.05*math.min(m-p,4))+.5) end
    return math.max(0,math.floor((5*m+45)*(1-(p-m)/zd(p))+.5))
end
local partyBonus={1,1,1.1667,1.3,1.4}
function AT.NewTop10CombatXPContext(level)
    if not id(level) or level>=60 or read(UnitLevel,"player")~=level then return end
    local grouped,raid=read(IsInGroup),read(IsInRaid)
    if raid~=false or grouped~=false and grouped~=true then return end
    local size=grouped and read(GetNumGroupMembers) or 1
    if not id(size) or size>5 or grouped and size<2 then return end
    local members={}
    for i=1,size-1 do
        local m=read(UnitLevel,"party"..i)
        if not id(m) or m>60 then return end
        members[i]=m
    end
    return {level=level,size=size,members=members,share=partyBonus[size]/size}
end
function AT.Top10CombatContextKey(ctx)
    if type(ctx)~="table" then return false end
    return tostring(ctx.level)..":"..tostring(ctx.size)..":"..table.concat(ctx.members,",")
end
function AT.EstimateTop10CreatureXP(ctx,npc)
    if type(ctx)~="table" or not id(ctx.level) or ctx.level>=60 or not id(npc) then return end
    local mobs=AT.QuestMobData and AT.QuestMobData.creatures
    local mob=field(mobs,npc)
    local a,b,classification=field(mob,2),field(mob,3),field(mob,4)
    if not id(a) or not id(b) or b<a or b>63
        or classification~="normal" and classification~="rare" and classification~="elite" and classification~="rareelite" then return end
    if npc==10919 or b<=gray(ctx.level) then return 0 end -- Forever Nov 6 no-XP hotfix / player-gray
    if ctx.size>1 then
        for _,p in ipairs(ctx.members or {}) do
            -- Outdoor trivial/mixed-level participation cannot establish an award.
            if a<=gray(p) then return end
        end
    end
    local total=0
    for n=a,b do total=total+baseXP(ctx.level,n) end
    local multiplier=(classification=="elite" or classification=="rareelite") and 2 or 1
    return (total/(b-a+1))*multiplier*ctx.share
end
-- Bounded fingerprint of exactly the ordinary held objective rows used
-- by a visible rank census. No polling on subzone/location events.
local progressFields={"type","objectiveID","objectiveId","npcID","creatureID","monsterID","itemID","text","numRequired","numFulfilled","finished"}
local function progressKey(rows)
    if type(rows)~="table" then return "?" end
    local keys={}
    for i,r in ipairs(rows) do
        if i>36 then return "?" end
        local vals={}
        for _,k in ipairs(progressFields) do
            local v=field(r,k)
            local t=type(v)
            vals[#vals+1]=(t=="number" or t=="string" or t=="boolean") and tostring(v) or "-"
        end
        keys[#keys+1]=table.concat(vals,"\31")
    end
    return table.concat(keys,"\30")
end
function AT.Top10CombatInputsChanged(snapshot,progress)
    if not snapshot or snapshot.levelingCombatContextKey==nil then return false end
    if AT.Top10CombatContextKey(AT.NewTop10CombatXPContext(snapshot.level))~=snapshot.levelingCombatContextKey then return true end
    if progress then
        for q,k in pairs(snapshot.levelingCombatHeld or {}) do
            if progressKey(read(C_QuestLog and C_QuestLog.GetQuestObjectives,q))~=k then return true end
        end
    end
    return false
end
local function title(n)
    return n.record and n.record.name
end
local function exactData(n)
    local d=n.data
    if type(d)~="table" or type(n.record)~="table" or n.record.id~=n.id
        or d[9]~=n.record.name or d[2]~=n.record.level or type(d[10])~="table" or #d[10]>36 then return end
    return d
end
local function objectiveProof(n,kind,entity,count)
    local found
    if kind==1 then
        local known=AT.VerifiedNativeWorldKills and AT.VerifiedNativeWorldKills[n.id]
        if known and known[1]==title(n) then
            for _,r in ipairs(known[4] or {}) do
                if r[2]=="monster" and r[3]==entity and r[4]==count then found={record=r[1],map=r[5],label=r[8]} end
            end
        end
        if not found then
            for _,r in ipairs(AT.ExactOutdoorQuestMobs and AT.ExactOutdoorQuestMobs[n.id] or {}) do
                if r[2]=="monster" and r[3]==entity and r[4]==count then found={record=r[1],map=r[5],label=r[8]} end
            end
        end
    else
        local q=AT.VerifiedNativeWorldLoot and AT.VerifiedNativeWorldLoot[n.id]
        if q and q[1]==title(n) and id(q[2]) then
            for _,r in ipairs(q[4] or {}) do
                if r[2]==entity and r[3]==count then found={record=r[1],map=q[2],label=r[4],sources=r[6]} end
            end
        end
        if not found then
            -- Alternate exact indexed evidence: the same quest/item/count,
            -- one unique chart from every recorded objective point, an
            -- identified objective record, and corroborated actor+mode.
            -- Never substitute generic item drop tables or scan the DB.
            local history=AT.ForeverHistoryLootEvidence and AT.ForeverHistoryLootEvidence[n.id]
            history=history and history[entity]
            local corpses=AT.ObservedQuestCorpseSources and AT.ObservedQuestCorpseSources[n.id]
            corpses=corpses and corpses[entity]
            local spots=AT.NQTDB and AT.NQTDB.ObjectiveSpots and AT.NQTDB.ObjectiveSpots[n.id]
            if history and id(history.record) and history.count==count and type(corpses)=="table" and type(spots)=="table" then
                local map,matched
                for _,r in pairs(spots) do
                    if r[1]=="item" and r[2]==entity and r[3]==count then
                        if matched then map=nil;break end
                        matched=true
                        local points=r[4]
                        if type(points)=="table" and #points>0 and #points<=256 then
                            for _,p in ipairs(points) do
                                if not id(p[1]) or map and map~=p[1] then map=nil;break end
                                map=p[1]
                            end
                        end
                    end
                end
                if map then
                    local actors={}
                    for _,npc in ipairs(corpses) do if id(npc) then actors[npc]=true end end
                    local modes={[0]={},[1]={}}
                    for mode=0,1 do
                        for _,r in ipairs(history[mode] or {}) do
                            if actors[r[1]] and id(r[2]) and id(r[3]) and r[2]<=r[3] and id(r[5]) then
                                modes[mode][r[1]]=r[5]
                            end
                        end
                    end
                    if next(modes[0]) or next(modes[1]) then
                        found={record=history.record,map=map,label=field(AT.ForeverQuestItemNames,entity),sources={modes}}
                    end
                end
            end
        end
    end
    return found
end
local function label(s)
    if type(s)~="string" then return end
    s=s:lower():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    s=s:gsub("^%s*%d+%s*/%s*%d+%s*",""):gsub("%s*:%s*%d+%s*/%s*%d+%s*$","")
        :gsub("%s*%d+%s*/%s*%d+%s*$",""):gsub("%s*:%s*$","")
    return s:gsub("%s+slain%s*$",""):gsub("%s+killed%s*$",""):gsub("%s+defeated%s*$",""):gsub("^%s+",""):gsub("%s+$","")
end
local function remaining(n,kind,entity,count,proof,live,used,material)
    if not n.record.held then
        if kind==1 then return count end
        -- Existing ordinary bag/item possession reduces future collection
        -- work; no action, and no assumed empty bag on unreadable native API.
        local have=material[entity]
        if have==nil then
            have=read(C_Item and C_Item.GetItemCount or GetItemCount,entity,false,false,false,false)
            have=whole(have) and have or false;material[entity]=have
        end
        if have==false then return end
        return math.max(0,count-have)
    end
    if live==false then return end
    local name=proof and proof.label
    if kind==1 and not name then name=field(AT.QuestMobData and field(AT.QuestMobData.creatures,entity),1) end
    if kind==2 and not name then name=field(AT.ForeverQuestItemNames,entity) end
    local expected=label(name)
    local match,found
    for i,row in ipairs(live or {}) do
        if not used[i] and field(row,"type")== (kind==1 and "monster" or "item")
            and field(row,"numRequired")==count then
            local objective=field(row,"objectiveID") or field(row,"objectiveId")
            local exact=kind==1 and (field(row,"npcID") or field(row,"creatureID") or field(row,"monsterID")) or field(row,"itemID")
            local actual=label(field(row,"text"))
            local identity=(exact~=nil and exact==entity) or (proof and id(objective) and objective==proof.record) or expected and actual==expected
            if exact~=nil and exact~=entity or proof and id(objective) and objective~=proof.record then identity=false end
            local done,finished=field(row,"numFulfilled"),field(row,"finished")
            if identity and whole(done) and done<=count and type(finished)=="boolean" and finished==(done==count) then
                if match then return end
                match,found=count-done,i
            end
        end
    end
    if found then used[found]=true;return match end
end
local function hasSource(proof,npc,mode)
    if not proof or type(proof.sources)~="table" then return false end
    for _,modes in pairs(proof.sources) do
        local sources=type(modes)=="table" and modes[mode]
        if type(sources)=="table" and id(sources[npc]) then return true end
    end
    return false
end
-- Prefer exact expected-per-kill rates. Opened-loot observations are
-- NOT per-kill probability; when sufficient exact same-zone solo opened
-- samples exist, use a separately marked conditional estimate (assumes
-- each eligible kill yields one opened loot window).
local function itemSources(n,item,proof,ctx)
    local result={}
    local mode=ctx.size>1 and 1 or 0
    local function accept(npc,rate,quality,exactMode)
        -- Exact mode-specific per-kill receipt itself proves the drop
        -- mode. An independent same-zone NPC witness may be either
        -- mode; never reuse a solo chance for group kills.
        if not id(npc) or type(rate)~="number" or rate<=0 or rate>1
            or not (hasSource(proof,npc,mode) or exactMode and hasSource(proof,npc,1-mode)) then return end
        local xp=AT.EstimateTop10CreatureXP(ctx,npc)
        if xp==nil then return end
        local old=result[npc]
        if not old or quality<old.quality then result[npc]={npc=npc,rate=rate,quality=quality,xp=xp} end
    end
    local rows=AT.NQTDB and AT.NQTDB.ExactQuestCorpseRates
    rows=rows and rows[n.id] and rows[n.id][item]
    for _,r in ipairs(rows and rows[mode] or {}) do
        if id(r[2]) and id(r[3]) and r[3]>=12 and id(r[4]) and id(r[5]) and r[5]>=10 and r[4]<=r[5]
            and r[2]<=r[3] then accept(r[1],r[2]*r[4]/(r[3]*r[5]),1,true) end
    end
    if mode==0 then
        rows=AT.ForeverQuestDropSamples and AT.ForeverQuestDropSamples[n.id]
        for _,r in ipairs(rows and rows[item] or {}) do
            if id(r[2]) and r[2]<=10000 and id(r[4]) and r[4]>=12 and id(r[5]) and r[5]>=10 and id(r[6]) and r[6]>=2 then
                accept(r[1],r[2]/10000,1)
            end
        end
        local receipts=AT.VerifiedNativeWorldLootReceipts and AT.VerifiedNativeWorldLootReceipts[n.id]
        local receipt=receipts and receipts[proof and proof.record]
        local latest={}
        if receipt and receipt[1]==item then
            for build,modes in pairs(receipt[3] or {}) do
                for npc,counts in pairs(modes[0] or {}) do
                    local drops,windows=counts[1],counts[2]
                    if id(build) and id(drops) and id(windows) and windows>=12 and drops<=windows
                        and (not latest[npc] or build>latest[npc][1]) then latest[npc]={build,drops/windows} end
                end
            end
        end
        for npc,r in pairs(latest) do accept(npc,r[2],2) end
    end
    local best
    for _,r in pairs(result) do
        if not best or r.quality<best.quality or r.quality==best.quality and
            (r.rate>best.rate or r.rate==best.rate and r.npc<best.npc) then best=r end
    end
    return best
end
-- Each current feasible outdoor quest contributes only its *remaining*
-- objective work. max per creature, not sum, deliberately treats same
-- creature work as overlapping (including kill+collect); chained repeats
-- may therefore under-estimate rather than double-count.
function AT.EstimateTop10ZoneCombatXP(nodes,map,ctx,cache)
    local work,unknown,conditional,known= {},0,0,0
    cache=cache or {}
    local function credit(npc,number,xp,quality)
        if number>0 then
            local prior=work[npc]
            if not prior or prior.kills<number then work[npc]={kills=number,xp=xp,quality=quality} end
        end
        known=known+1
        if quality==2 then conditional=conditional+1 end
    end
    for _,n in ipairs(nodes or {}) do
        if n.dungeon then
            -- No dungeon mob credit in this outdoor-leveling estimate.
        elseif n.record and n.record.held and n.witness and n.witness.status=="Turn in"
            and n.witness.confirmed==true and n.witness.journeyLiveIncomplete~=true then
            -- Existing signed ready receipt: only the payout remains.
            if cache.held then cache.held[n.id]=progressKey(read(C_QuestLog and C_QuestLog.GetQuestObjectives,n.id)) end
        else
            local d=exactData(n)
            if not d then unknown=unknown+1
            else
                local lcache=cache[n.id]
                if not lcache then
                    local live=n.record.held and read(C_QuestLog and C_QuestLog.GetQuestObjectives,n.id) or false
                    lcache={live=type(live)=="table" and live or false,material=cache.material or {}}
                    cache[n.id]=lcache
                    if cache.held and n.record.held then cache.held[n.id]=progressKey(lcache.live) end
                end
                local used={}
                for _,obj in ipairs(d[10]) do
                    local kind,entity,count=obj[1],obj[2],obj[3]
                    if (kind==1 or kind==2) and id(entity) and id(count) then
                        local proof=objectiveProof(n,kind,entity,count)
                        local remain=remaining(n,kind,entity,count,proof,lcache.live,used,lcache.material)
                        local interactions=kind==1 and AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
                        local noncombat=false
                        for _,r in ipairs(interactions and interactions[n.id] or {}) do
                            if r[2]==entity or r[4]==entity then noncombat=true;break end
                        end
                        if noncombat or remain==0 then known=known+1
                        elseif not remain or not ctx then unknown=unknown+1
                        elseif kind==1 then
                            -- Exact chart when available; otherwise the existing
                            -- eligible plan's primary assigned zone, never a clone.
                            local localWork=proof and proof.map==map or not proof and n.place and n.place.map==map
                            local xp=localWork and AT.EstimateTop10CreatureXP(ctx,entity)
                            if xp~=nil and xp~=false then credit(entity,remain,xp,1) else unknown=unknown+1 end
                        elseif proof and proof.map==map then
                            local source=itemSources(n,entity,proof,ctx)
                            if source then credit(source.npc,math.ceil(remain/source.rate),source.xp,source.quality)
                            else unknown=unknown+1 end
                        else unknown=unknown+1 end
                    elseif not whole(count) or count>0 then
                        -- Event/scripted work has no typed combat credit.
                        -- Do not quietly turn it into a known zero estimate.
                        unknown=unknown+1
                    end
                end
            end
        end
    end
    local xp,kills=0,0
    for _,r in pairs(work) do xp=xp+r.kills*r.xp;kills=kills+r.kills end
    return {xp=math.floor(xp+.5),kills=kills,known=known,unknown=unknown,conditional=conditional,
        partySize=ctx and ctx.size,models=work}
end
