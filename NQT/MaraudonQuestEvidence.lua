local _,AT=...
-- Exact WoW Forever 71139 native quest objectives (Efficient Games CC BY 4.0).
-- Native 71139 and 70938 loot corroborate the separate Scepter parts.
-- Native Woodwyrd item use records: carried #258296, spell #1265776;
-- #255638 is the scripted credit, not an NPC to target or navigation point.
local legend,ritual,horde,alliance,water,sun=7044,7046,7029,7041,93404,96776
local profiles={
    [legend]={name="Legends of Maraudon",level=41,inActor="Celebras the Redeemed",rows={
        {"item",383743,17703,1,"Celebrian Diamond"},{"item",383744,17702,1,"Celebrian Rod"}}},
    [ritual]={name="The Scepter of Celebras",level=41,inActor="Celebras the Redeemed",rows={}},
    [horde]={name="Vyletongue Corruption",level=41,side="Horde",actor="Vark Battlescar",place="Shadowprey Village",map=1443,rows={
        {"monster",383835,13696,8,"Vylestem Vines healed"},{"item",383836,17696,1,"Filled Cerulean Vial"}}},
    [alliance]={name="Vyletongue Corruption",level=41,side="Alliance",actor="Talendria",place="Nijel's Point",map=1443,rows={
        {"monster",383899,13696,8,"Vylestem Vines healed"},{"item",383900,17696,1,"Filled Cerulean Vial"}}},
    [water]={name="Rot and Regret",level=35,actor="Woodwyrd",place="the Forlorn Gardens",map=2652,rows={
        {"item",466492,258296,1,"Vial of Earth Song Water"},{"monster",466929,255638,1,"Woodwyrd extinguished"}}},
    [sun]={name="An'she's Radiance",level=43,side="Horde",actor="Olana Brighthoof",place="Mulgore",map=1412,rows={
        {"item",475473,277140,1,"An'she's Radiance"}}},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tableOK(v) and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    if field(row,1)~=p.level or field(row,3)~=2100 or field(row,4)~=81 or field(row,9)~=p.name
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Maraudon")~="Maraudon" then return end
    for i,s in ipairs(p.rows) do
        if field(req[i],1)~=(s[1]=="item" and 2 or 1) or field(req[i],2)~=s[3] or field(req[i],3)~=s[4] then return end
    end
    return true
end
local function captionMatches(c,s,n)
    if type(c)~="string" then return false end
    local part=n.."/"..s[4]
    local function has(label)
        return label and (c==label or c==label..": "..part or c==label.." ("..part..")")
    end
    return has(s[5]) or has(s[6]) or s[1]=="monster" and has(s[5].." slain")
end
local function signedCredit(id,p,Q)
    local live=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(live) or #live~=#p.rows then return end
    local counts={}
    for _,row in ipairs(live) do
        local kind,n,need,done=field(row,"type"),field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if type(n)~="number" or type(need)~="number" or n<0 or n>need or n%1~=0 or type(done)~="boolean" or done~=(n==need) then return end
        local ids,signed={},false
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
            local v=row[key]
            if not plain(v) then return end
            if v~=nil then ids[key]=v;signed=true end
        end
        local pick,byName
        for i,s in ipairs(p.rows) do
            local named=captionMatches(field(row,"text"),s,n)
            if named then byName=i end
            if kind==s[1] and need==s[4] and (signed or named) then
                local agrees=true
                for key,v in pairs(ids)do
                    if (key:sub(1,4)=="item" and kind~="item") or (key:sub(1,8)=="creature" and kind~="monster")
                        or v~=(key:sub(1,9)=="objective" and s[2] or s[3]) then agrees=false;break end
                end
                if agrees then
                    if pick then return end
                    pick=i
                end
            end
        end
        if not pick or counts[pick]~=nil or byName and byName~=pick then return end
        counts[pick]=n
    end
    return counts
end
local function signature(r,p)
    local lvl,guid,side,locale=safe(UnitLevel,"player"),safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(GetLocale)
    if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") and type(lvl)=="number"
        and lvl>=p.level and lvl<=60 and lvl%1==0 and lvl==field(r,"level")
        and (side=="Alliance" or side=="Horde") and (not p.side or side==p.side)
        and (locale=="enUS" or locale=="enGB") then return guid,side end
end
local function valid(Q,r,id)
    return safe(Q and Q.IsOnQuest,id)==true and safe(Q and Q.IsFailed,id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,id)~=true and safe(Q and Q.IsQuestFlaggedCompleted,id)~=true
        and field(field(r,"hiddenQuestIDs"),id)~=true and field(field(r,"retiredPending"),id)~=true
end
local watched=setmetatable({},{__mode="k"})
local function carried(it)
    local n=safe(C_Item and C_Item.GetItemCount,it,false,false,false,false)
    if type(n)=="number" and n>=0 and n<100000 and n%1==0 then return n end
end
function AT.CheckMaraudonQuestBagChange(result,id)
    local p=plain(id) and id and profiles[id]
    local cache=tableOK(result) and watched[result]
    local guid,side
    if p then guid,side=signature(result,p) end
    if not guid or not cache or cache.id~=id or cache.guid~=guid or cache.side~=side or cache.owner~=AT.char
        or not valid(C_QuestLog,result,id) then return false end
    local count=carried(cache.item)
    if count==cache.count then return false end
    cache.count=count
    return true
end
function AT.GetMaraudonQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"id")~="dungeon:maraudon" or field(place,"kind")~="dungeon"
        or (state~="held" and state~="ready") or not supported(id,p) then return end
    local guid,side=signature(result,p)
    local Q=C_QuestLog
    if not guid or not valid(Q,result,id) then return end
    watched[result]=nil -- prior visible quest's bag ref is never reused
    local native=safe(Q and Q.ReadyForTurnIn,id)
    local ready,pending=native==true or native==1,native==false or native==0
    local v={questID=id,canRoute=false,inside=field(arrival,"inside")==true and field(arrival,"instanceID")==349,
        handoffMap=p.map,cave=p.inActor~=nil}
    v.note=p.inActor and "This is an optional scepter quest, not an entrance requirement or a verified shortcut."
        or "The next step follows the exact quest credit. A named contact does not establish a route."
    local function step(stage,kind,label,actor)
        v.stage=stage
        v.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        return v
    end
    local function check()
        return step("check_credit","check_remaining","Check current quest credit for "..p.name.." before continuing.")
    end
    local function checkTool(label,item)
        v.bagItem=item
        local n=carried(item)
        watched[result]={id=id,item=item,count=n,owner=AT.char,guid=guid,side=side}
        if n and n>=1 then return true end
        v.stage,v.next="check_tool",{questID=id,kind="check_remaining",label=label,evidenceKind="quest_only",canRoute=false}
        return false
    end
    if id==ritual then
        -- The ritual has no signed per-phase counter. Never infer it from
        -- the scepter in bags or promise repeated portal access.
        if ready and v.inside then
            return step("ritual_handoff","turn_in","Speak with Celebras the Redeemed to finish the scepter quest.",p.inActor)
        end
        if not pending or state=="ready" then return check() end
        return step("ritual","objectives",v.inside
            and "Follow Celebras the Redeemed and assist with the scepter ritual as he directs."
            or "Meet Celebras the Redeemed inside Maraudon for the scepter ritual.",p.inActor)
    end
    local counts=signedCredit(id,p,Q)
    if not counts then return check() end
    local a,b=counts[1],counts[2]
    if id==legend then
        if a==1 and b==1 then
            if ready and v.inside then
                return step("parts_handoff","turn_in","Bring both scepter pieces to Celebras the Redeemed.",p.inActor)
            end
            return check()
        end
        if not pending or state=="ready" then return check() end
        local pieces=a==0 and "Celebrian Diamond from Lord Vyletongue" or nil
        if b==0 then pieces=(pieces and pieces.." and " or "").."Celebrian Rod from Noxxion" end
        return step("parts","objectives","Recover the "..pieces.." in Maraudon.")
    end
    if id==horde or id==alliance then
        if a==8 and b==1 then
            if ready then return step("vial_handoff","turn_in","Report to "..p.actor.." in "..p.place..".",p.actor) end
            return check()
        end
        if not pending or state=="ready" or a==8 then return check() end
        if b==0 then
            if not checkTool("Check that you still carry the Coated Cerulean Vial before visiting the orange crystal pool.",17693) then return v end
            return step("fill_vial","objectives","Fill the Coated Cerulean Vial at Maraudon's orange crystal pool.")
        end
        if not checkTool("Check that you still carry the Filled Cerulean Vial before continuing.",17696) then return v end
        return step("heal_vines","objectives",("%d/8 vines healed. Use the Filled Cerulean Vial on Vylestem Vines and defeat the emerging Noxxious Scions."):format(a))
    end
    if id==water then
        if b==1 then
            if ready then
                v.exterior=true
                return step("water_handoff","turn_in","Speak with Woodwyrd at the Forlorn Gardens.",p.actor)
            end
            return check()
        end
        if not pending or state=="ready" then return check() end
        if a==0 then return step("collect_water","objectives","Recover a Vial of Earth Song Water from Maraudon.") end
        v.exterior=true
        v.note="The water is credited. The remaining Woodwyrd interaction is in the Forlorn Gardens, outside this dungeon."
        if not checkTool("Check your bags for the Vial of Earth Song Water before returning to Woodwyrd.",258296) then return v end
        return step("return_with_water","objectives","Use the Vial of Earth Song Water on Woodwyrd at the Forlorn Gardens.",p.actor)
    end
    if a==1 then
        if ready then return step("radiance_handoff","turn_in","Bring An'she's Radiance to Olana Brighthoof in Mulgore.",p.actor) end
        return check()
    end
    if not pending or state=="ready" then return check() end
    return step("radiance_find","objectives","Look for An'she's Radiance high in the white-crystal chamber past Earth Song Falls.")
end
