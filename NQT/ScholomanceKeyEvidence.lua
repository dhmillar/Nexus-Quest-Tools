local _,AT=...
-- The native 71139 opening quest and Skeletal Fragments explicitly
-- describe the door and key. Neither an item nor quest history proves
-- a door is now open, another player has a key, or a route is safe.
local pid,instanceID,keyID,forgeItem,forgeSpell="dungeon:scholomance",289,13704,14644,18711
local arb={1422,11056,"Alchemist Arbington","Chillwind Point"}
local dith={1420,11057,"Apothecary Dithers","the Bulwark"}
local der={1420,10837,"High Executor Derrington","the Bulwark"}
local krin={1446,5411,"Krinkle Goodsteel","Gadgetzan"}
local catalog={
    Alliance={side=1,open=arb,steps={
        {5533,"Scholomance",arb},{5537,"Skeletal Fragments",arb,14619,382734,15},
        {5538,"Mold Rhymes With...",krin,14628,383073,1},
        {5801,"Fire Plume Forged",arb,14645,383766,1},
        {5803,"Araj's Scarab",arb,14610,383701,1},
        {5505,"The Key to Scholomance",arb},
    }},
    Horde={side=2,open=dith,steps={
        {838,"Scholomance",dith},{964,"Skeletal Fragments",dith,14619,381054,15},
        {5514,"Mold Rhymes With...",krin,14628,382835,1},
        {5802,"Fire Plume Forged",dith,14645,383718,1},
        {5804,"Araj's Scarab",dith,14610,383483,1},
        {5511,"The Key to Scholomance",der},
    }},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function t(v) return plain(v) and type(v)=="table" end
local function f(v,k) if t(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end;if not plain(b) then b=nil end
        return a,b
    end
end
local function int(v) return plain(v) and type(v)=="number" and v>=0 and v<1e9 and v%1==0 end
local function signedRecipient(spec,side)
    local expected=spec[3]
    local found
    for _,source in ipairs({AT.ForeverVerifiedEndpointReferences or {},AT.ForeverSupplementalTurnInReferences or {},
        AT.ObservedQuestTurnIns or {}}) do
        for _,r in ipairs(f(source,spec[1]) or {}) do
            local s=f(r,6)
            if s==0 or s==side then
                if f(r,1)~=expected[1] or f(r,4)~=1 or f(r,5)~=expected[2] or f(r,7)~=expected[3] then return end
                found=true
            elseif s~=1 and s~=2 then return end
        end
    end
    return found and expected or nil
end
local function supports(c)
    local last=c.steps[6][1]
    if f(f(AT.ForeverQuestItemOrigins,keyID),last)~=1 then return end
    local forge=c.steps[4][1]
    local use=f(f(AT.ForeverProvidedQuestUses,forge),1)
    if f(f(AT.LevelGuideItemStarts,forge),1)~=forgeItem or f(use,1)~=forgeItem or f(use,2)~=forgeSpell then return end
    for _,s in ipairs(c.steps) do
        local d=f(AT.ForeverLevelGuideQuests,s[1])
        if f(d,1)~=55 or f(d,9)~=s[2] then return end
        if s[4] then
            local row=f(f(d,10),1)
            if f(row,1)~=2 or f(row,2)~=s[4] or f(row,3)~=s[6] then return end
        end
    end
    return true
end
local function state(result,id)
    local Q=C_QuestLog
    if f(f(result,"hiddenQuestIDs"),id)==true or f(f(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true then return "blocked" end
    local held=safe(Q and Q.IsOnQuest,id)
    if held==true then return safe(Q and Q.IsFailed,id)==true and "retry" or "held" end
    local done=safe(Q and Q.IsQuestFlaggedCompleted,id)
    if done==true or f(f(AT.char,"levelGuideTurnIns"),id)==true then return "done" end
    if done==false and held==false then return "open" end
    return "unknown"
end
local function material(spec)
    if not spec[4] then return end
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,spec[1])
    local count
    for _,o in ipairs(t(rows) and rows or {}) do
        if not t(o) then return nil,true end
        local id,id2,item,item2=o.objectiveID,o.objectiveId,o.itemID,o.itemId
        if not plain(id) or not plain(id2) or not plain(item) or not plain(item2) then return nil,true end
        if id==spec[5] or id2==spec[5] or item==spec[4] or item2==spec[4] then
            if count~=nil or id and id~=spec[5] or id2 and id2~=spec[5] or item and item~=spec[4] or item2 and item2~=spec[4] then return nil,true end
            local done,n,goal=f(o,"finished"),f(o,"numFulfilled"),f(o,"numRequired")
            if goal~=spec[6] or not int(n) or n>goal or done~=(n==goal) then return nil,true end
            count=n
        elseif f(o,"finished")==false then
            -- Includes the separate payment objective of Mold Rhymes With.
            return count,true
        end
    end
    return count,false
end
local function keyState()
    local api=C_Item and C_Item.GetItemCount
    if type(api)=="function" then
        local c=safe(api,keyID,false,false,false,false)
        return int(c) and c>0
    end
    local c=safe(GetItemCount,keyID,false,false,false)
    return int(c) and c>0
end
local function zone(id)
    local a=safe(C_Map and C_Map.GetMapInfo,id)
    if f(a,"mapType")==3 and type(f(a,"name"))=="string" then return id end
end
local function liveOffer(id,contact)
    if not contact or safe(IsInInstance)~=false or safe(C_Map and C_Map.GetBestMapForUnit,"player")~=contact[1] then return end
    local guid=safe(UnitGUID,"npc")
    if type(guid)~="string" or tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))~=contact[2] then return end
    local items=safe(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
    for _,item in ipairs(t(items) and items or {}) do if f(item,"questID")==id then return true end end
end
local activeLabels={
    [2]="Collect 15 Skeletal Fragments from skeletons around Andorhal.",
    [3]="Bring the Imbued Skeletal Fragments and 15 gold to Krinkle Goodsteel in Gadgetzan.",
    [4]="Take the Skeleton Key Mold and 2 Thorium Bars to Fire Plume Ridge in Un'Goro Crater.",
    [5]="Defeat Araj the Summoner in Andorhal and recover Araj's Scarab.",
    [6]="Check your quest log to finish The Key to Scholomance.",
}
local function scene(result,c,carried,arrival)
    local e={scope="scholomance_door",keyItemID=keyID,personalKey=carried and "carried" or "not_verified",
        canRoute=false,groupAccess="unverified",entryAccess="unverified",priority=false,
        note=carried and "Skeleton Key carried. Door and party access are not verified."
            or "Scholomance door: Check access with your group."}
    local function step(kind,label,q,loc,map)
        e.next={kind=kind,label=label,questID=q,mapID=zone(map or loc and loc[1]),
            actor=loc and loc[3] or nil,canRoute=false}
        return e
    end
    local inside,kind=safe(IsInInstance)
    local function game() if GetInstanceInfo then return select(8,GetInstanceInfo()) end end
    if inside==true and kind=="party" and f(arrival,"inside")==true and f(arrival,"instanceID")==instanceID
        and safe(game)==instanceID then
        e.entryAccess="inside_this_visit"
        e.note="Inside Scholomance this visit. Future door access is not verified."
        return e
    end
    if carried then
        return step("check_door","Skeleton Key is in your bags. Check the door and your group before entering.")
    end
    local level=f(result,"level")
    if not int(level) then return e end
    if level<55 then
        e.note="Skeleton Key quest chain opens at level 55. Check your group's door access."
        return step("level","At level 55, ask about the Skeleton Key quest chain.")
    end
    local Q=C_QuestLog
    local phases={}
    for i,s in ipairs(c.steps) do phases[i]=state(result,s[1]) end
    for i=#c.steps,1,-1 do
        local s,phase=c.steps[i],phases[i]
        if phase=="held" or phase=="retry" then
            local contact=signedRecipient(s,c.side)
            e.priority=true
            local progress,conflict=material(s)
            local ready=safe(Q and Q.ReadyForTurnIn,s[1])==true or safe(Q and Q.IsComplete,s[1])==true
            if phase=="retry" then return step("retry","Check how to retry "..s[2]..".",s[1]) end
            if ready and not conflict and (progress==nil or progress==s[6]) and contact then
                return step("turn_in","Turn in "..s[2].." to "..contact[3].." at "..contact[4]..".",s[1],contact)
            end
            if progress~=nil and progress==s[6] and not conflict and i~=3 then
                return step("check_ready","The required item is credited. Check whether "..s[2].." is ready to turn in.",s[1])
            end
            if i==1 and contact then return step("talk","Speak with "..contact[3].." at "..contact[4]..".",s[1],contact) end
            if i==2 and progress~=nil and not conflict then
                return step("objectives",("%d/15 fragments. Collect the rest from skeletons around Andorhal."):format(progress),s[1],nil,1422)
            end
            if i==4 and safe(IsInInstance)==false and safe(C_Map and C_Map.GetBestMapForUnit,"player")==1449 then
                return step("objectives","At Fire Plume Ridge's lava lake, use the Skeleton Key Mold with 2 Thorium Bars.",s[1],nil,1449)
            end
            if activeLabels[i] then
                return step("objectives",activeLabels[i],s[1],nil,i==4 and 1449 or i==3 and 1446 or (i==2 or i==5) and 1422)
            end
            return e
        end
    end
    if phases[6]=="done" then
        return step("check_key","The key quest is complete, but the Skeleton Key is not verified in your bags. Check your inventory or door access.")
    end
    for i=2,5 do
        -- Only the first four edges are explicit native next-quest links.
        -- Araj's quest completion alone cannot prove the terminal offer.
        local q=c.steps[i]
        if phases[i]=="open" and phases[i-1]=="done" then
            local contact=signedRecipient(c.steps[i-1],c.side)
            if liveOffer(q[1],contact) then
                if f(result,"pickupCapacity")=="full" or f(result,"pickupCapacity")=="unknown" then
                    return step("capacity","Check your quest-log space before accepting "..q[2]..".",q[1],contact)
                end
                e.priority=true
                return step("pick_up","Pick up "..q[2].." from "..contact[3]..".",q[1],contact)
            end
        end
    end
    return step("check_contact","Ask "..c.open[3].." at "..c.open[4].." about the Skeleton Key.",nil,c.open)
end
local cache=setmetatable({},{__mode="k"})
local function view(result)
    local fct=safe(UnitFactionGroup,"player")
    local spec=catalog[fct]
    local locale,guid=safe(GetLocale),safe(UnitGUID,"player")
    if not t(result) or not spec or type(guid)~="string" or guid=="" or not AT.char
        or (locale~="enUS" and locale~="enGB") then return end
    local v=cache[result]
    if not v or v.owner~=AT.char or v.guid~=guid or v.fct~=fct then
        if not supports(spec) then return end
        v={owner=AT.char,guid=guid,fct=fct,spec=spec,carried=keyState()}
        cache[result]=v
    end
    return v
end
function AT.CheckScholomanceDoorBagChange(result)
    local v=cache[result]
    if not v or v~=view(result) then return false end
    local now=keyState()
    if now==v.carried then return false end
    v.carried,v.scene=now,nil
    return true
end
function AT.GetScholomanceDoorEvidence(result,place,arrival)
    if f(place,"kind")~="dungeon" or f(place,"id")~=pid then return end
    local v=view(result)
    if not v then return end
    if not v.scene or v.arrived~=f(arrival,"inside") then
        v.arrived=f(arrival,"inside");v.scene=scene(result,v.spec,v.carried,arrival)
    end
    return v.scene
end
