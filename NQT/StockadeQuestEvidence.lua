local _,AT=...
-- Native Forever quest observations 71139 and NPC/loot observations 70938,
-- Efficient Games (CC BY 4.0). 386–388 bind the packaged quest signatures
-- to current objective rows; the source archive does not sign their
-- objective IDs. A kill/item ID or exact native caption is still required.
local records={
    [377]={min=22,name="Crime and Punishment",actor="Councilman Millstipe",npc=270,map=1431,area="Darkshire",
        {2,3628,1,"Hand of Dextren Ward",380320,"Recover the Hand of Dextren Ward from Dextren Ward."}},
    [378]={min=22,name="The Fury Runs Deep",actor="Motley Garmason",npc=1074,map=1437,area="Dun Modr",
        {2,3640,1,"Head of Deepfury",380362,"Recover the Head of Deepfury from Kam Deepfury."}},
    [386]={min=22,name="What Comes Around...",actor="Guard Berton",npc=859,map=1433,area="Lakeshire",
        {2,3630,1,"Head of Targorr",nil,"Recover the Head of Targorr from Targorr the Dread."}},
    [387]={min=22,name="Quell the Uprising",actor="Warden Thelwater",npc=1719,map=1453,area="Stormwind",
        {1,1706,10,"Defias Prisoner",nil,"Defias Prisoners"},
        {1,1711,8,"Defias Convict",nil,"Defias Convicts"},
        {1,1715,8,"Defias Insurgent",nil,"Defias Insurgents"}},
    [388]={min=22,name="The Color of Blood",actor="Nikova Raskol",npc=1721,map=1453,area="Stormwind",
        {2,2909,10,"Red Wool Bandana",nil,"Red Wool Bandanas"}},
    [391]={min=16,name="The Stockade Riots",actor="Warden Thelwater",npc=1719,map=1453,area="Stormwind",
        {2,2926,1,"Head of Bazil Thredd",380208,"Recover the Head of Bazil Thredd from Bazil Thredd."}},
}
local visitors={
    [389]={min=16,name="Bazil Thredd",actor="Warden Thelwater",npc=1719,map=1453,area="Stormwind"},
    [392]={min=16,name="The Curious Visitor",actor="Baros Alexston",npc=1646,map=1453,area="Stormwind",
        {2,8687,1,"Sealed Description of Thredd's Visitor",foreignObjective=380192}},
    [393]={min=16,name="Shadow of the Past",actor="Master Mathias Shaw",npc=332,map=1453,area="Stormwind",
        {2,8687,1,"Sealed Description of Thredd's Visitor",380192}},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(t,k) if tbl(t) and plain(t[k]) then return t[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function integer(v,min,max)
    return plain(v) and type(v)=="number" and v>=min and v<=max and v%1==0
end
local function supported(id,r,visitor)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local o=field(row,10)
    if field(row,1)~=r.min or field(row,3)~=(visitor and 1519 or 717) or field(row,4)~=(visitor and 0 or 81)
        or field(row,5)~="ffffffffffffffff" or field(row,9)~=r.name or not tbl(o) or #o~=#r then return false end
    local member=safe(AT.ForeverDungeonForQuest,id,"Stockade")
    if visitor and member=="Stockade" or not visitor and member~="Stockade" then return false end
    for i,spec in ipairs(r) do
        local slot=o[i]
        if field(slot,1)~=spec[1] or field(slot,2)~=spec[2] or field(slot,3)~=spec[3] then return false end
    end
    return true
end
local function current(result,place,min)
    if field(place,"id")~="dungeon:stockade" or field(place,"kind")~="dungeon"
        or safe(UnitFactionGroup,"player")~="Alliance" then return end
    local level,guid,locale=safe(UnitLevel,"player"),safe(UnitGUID,"player"),safe(GetLocale)
    local capture=field(result,"levelingOfferIdentity")
    local map=field(capture,"rawMapID")
    return integer(level,min,60) and level==field(result,"level")
        and type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") and (locale=="enUS" or locale=="enGB")
        and tbl(AT.char) and rawequal(field(capture,"owner"),AT.char)
        and field(capture,"guid")==guid and field(capture,"faction")=="Alliance" and field(capture,"level")==level
        and integer(map,1,1e9) and map==field(result,"rawPlayerMap")
        and map==safe(C_Map and C_Map.GetBestMapForUnit,"player")
end
local function completed(Q,result,id)
    if field(field(result,"completed"),id)==true or field(field(AT.char,"levelGuideTurnIns"),id)==true then return true end
    return safe(Q and Q.IsQuestFlaggedCompleted,id)
end
local function hidden(Q,result,id)
    return field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
end
local function matches(row,spec,n)
    local kill=spec[1]==1
    if field(row,"type")~=(kill and "monster" or "item") then return false end
    local identified
    for _,k in ipairs({"objectiveID","objectiveId"}) do
        local v=row[k]
        if not plain(v) or v~=nil and (not integer(v,1,1e9) or spec.foreignObjective==v
            or spec[5] and spec[5]~=v) then return false end
        if v~=nil and spec[5] then identified=true end
    end
    for _,k in ipairs({"objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
        local v=row[k]
        if not plain(v) then return false end
        if v~=nil then
            if v~=spec[2] or kill and k:sub(1,4)=="item" or not kill and k:sub(1,8)=="creature" then return false end
            identified=true
        end
    end
    if identified then return true end
    local text=field(row,"text")
    if type(text)~="string" then return false end
    local function exact(label)
        if type(label)~="string" then return false end
        return text==label or text==label..": "..n.."/"..spec[3] or text==label.." ("..n.."/"..spec[3]..")"
    end
    return exact(spec[4]) or kill and (exact(spec[6]) or exact(spec[4].." slain"))
        or spec[2]==2909 and exact("Red Wool Bandanas")
end
local function counters(Q,id,r)
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tbl(rows) or #rows~=#r then return end
    local seen,missing={},{}
    for _,row in ipairs(rows) do
        if not tbl(row) then return end
        for _,key in ipairs({"questID","questId"}) do
            local reported=row[key]
            if not plain(reported) or reported~=nil and reported~=id then return end
        end
        local n,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if not integer(need,1,100) or not integer(n,0,need) or type(done)~="boolean" or done~=(n==need) then return end
        local idx
        for i,spec in ipairs(r) do if need==spec[3] and matches(row,spec,n) then idx=i;break end end
        if not idx or seen[idx]~=nil then return end
        seen[idx]=n
    end
    for i,spec in ipairs(r) do
        if seen[i]==nil then return end
        if seen[i]<spec[3] then missing[#missing+1]={spec=spec,n=seen[i]} end
    end
    return missing
end
local function observeArrival(arrival)
    local ok,inside,kind=pcall(IsInInstance)
    return ok and plain(inside) and inside==true and plain(kind) and kind=="party"
        and field(arrival,"instanceID")==34 and field(arrival,"inside")==true
        and safe(function() return select(8,GetInstanceInfo()) end)==34 or false
end
local function step(out,phase,kind,label,actor)
    out.stage=phase
    out.next={kind=kind,label=label,actor=actor,questID=out.questID,evidenceKind="quest_only",canRoute=false}
    return out
end
function AT.GetStockadeQuestEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local r=records[id]
    if not r or (state~="held" and state~="ready") or field(q,"held")~=true or field(q,"name")~=r.name
        or not current(result,place,r.min) or not supported(id,r) then return end
    local Q=C_QuestLog
    if field(q,"journeyFailed") or field(q,"journeyUnavailable") or safe(Q and Q.IsOnQuest,id)~=true
        or hidden(Q,result,id) or completed(Q,result,id)==true then return end
    local out={questID=id,insideStockade=observeArrival(arrival),canRoute=false,
        note=id==388 and "Observed Bandana sources include Defias Prisoners, Convicts and Insurgents."
            or id==391 and "This is the Stockade objective; The Curious Visitor is a separate Stormwind follow-up."
            or "The Stockade objective and the outside recipient are separate steps."}
    local missing=counters(Q,id,r)
    if not missing then return step(out,"check_objectives","check_remaining","Check the quest-log objectives for "..r.name..".") end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if #missing==0 and state=="ready" and (ready==true or ready==1) then
        local action=id==387 and "Report the uprising to " or "Bring the "..(id==388 and "Red Wool Bandanas" or r[1][4]).." to "
        out.handoffMap=r.map
        return step(out,"handoff","turn_in",action..r.actor.." in "..r.area..".",r.actor)
    end
    if #missing==0 or state=="ready" or ready==true or ready==1 then
        return step(out,"check_credit","check_remaining","Check all objectives and turn-in credit for "..r.name..".")
    end
    if id==387 then
        local list={}
        for _,m in ipairs(missing) do list[#list+1]=("%s (%d/%d)"):format(m.spec[6],m.n,m.spec[3]) end
        return step(out,"collect","objectives","Still needed: "..table.concat(list,"; ")..".")
    elseif id==388 then
        return step(out,"collect","objectives",("Collect Red Wool Bandanas (%d/10) inside the Stockade."):format(missing[1].n))
    end
    return step(out,"collect","objectives",r[1][6])
end
function AT.GetStockadeFollowUp(result,place)
    if not current(result,place,16) or not supported(391,records[391]) or not supported(392,visitors[392],true)
        or not supported(393,visitors[393],true) then return end
    local Q=C_QuestLog
    local riotComplete=completed(Q,result,391)
    if riotComplete~=true then
        -- 70862 and 70888 both observed Warden accepting #389 and
        -- offering #391. Current completion is not proof of a live offer.
        if riotComplete~=false or not supported(389,visitors[389],true)
            or hidden(Q,result,389) or hidden(Q,result,391)
            or safe(Q and Q.IsOnQuest,391)~=false or safe(Q and Q.IsQuestDisabledForSession,391)~=false then return end
        local prior=completed(Q,result,389)
        local held=safe(Q and Q.IsOnQuest,389)
        if held==true and prior==false and field(field(result,"listedQuestIDs"),389)==true
            and safe(Q and Q.IsQuestDisabledForSession,389)==false then
            local ready=safe(Q and Q.ReadyForTurnIn,389)
            if ready==true or ready==1 then
                return step({questID=389,note="This is the city report Bazil Thredd, before the dungeon quest.",
                    canRoute=false},"prelude_handoff","check_remaining","Report to Warden Thelwater in Stormwind.","Warden Thelwater")
            end
        elseif held==false and prior==true then
            return step({questID=391,note="No new pickup confirmed. Check the Warden's current offers.",
                canRoute=false},"prelude_complete","check_remaining","Check Warden Thelwater for The Stockade Riots.","Warden Thelwater")
        end
        return
    end
    local first,second=safe(Q and Q.IsOnQuest,392),safe(Q and Q.IsOnQuest,393)
    if not plain(first) or not plain(second) or type(first)~="boolean" or type(second)~="boolean"
        or first and second then return end
    for _,id in ipairs({392,393}) do
        if id==392 and first or id==393 and second then
            local r=visitors[id]
            if field(field(result,"listedQuestIDs"),id)~=true or hidden(Q,result,id) or completed(Q,result,id)~=false then return end
            local out={questID=id,note="This is a Stormwind delivery, not another Stockade run.",canRoute=false}
            local missing=counters(Q,id,r)
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            if missing and #missing==0 and (ready==true or ready==1) then
                return step(out,"city_handoff","check_remaining","Bring the sealed description to "..r.actor.." in Stormwind.",r.actor)
            end
            return step(out,"check_letter","check_remaining","Check the sealed description and turn-in credit for "..r.name..".")
        end
    end
    if hidden(Q,result,392) or completed(Q,result,392)~=false or completed(Q,result,393)~=false
        or safe(Q and Q.IsQuestDisabledForSession,392)~=false then return end
    local out={questID=392,note="No new pickup is confirmed. The follow-up does not require another Stockade run.",canRoute=false}
    return step(out,"prior_complete","check_remaining","The Stockade Riots is complete. Check Warden Thelwater for The Curious Visitor.","Warden Thelwater")
end
