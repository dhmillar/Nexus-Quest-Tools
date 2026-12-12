local _,AT=...
-- Exact Forever 1.60.1.71139 native quest objective payloads (Efficient Games, CC BY 4.0).
-- The old prose of #96394 mentions Anvilmar, but the signed monster objective
-- for Faldrim belongs to the separate #96395. Never copy progress between them.
local I,R,A,H=96393,96394,96395,96403
local placeID,instanceID="dungeon:hall of thanes",3065
local profiles={
    [I]={title="Old Ironforge Incursion",min=9,rows={{473137,274286,1,"item","Head of Durgen Dirgehammer"}},
        holder="King Magni Bronzebeard",item=274286,
        note="Find Durgen in the lower vaults. Earthseer Farsen sends you in; King Magni receives the head in Ironforge."},
    [R]={title="The Restless Dead",min=10,side="Alliance",
        rows={{473140,263389,15,"monster","Enraged Apparition","Enraged Apparitions"},
              {473142,263390,10,"monster","Tormented Soul","Tormented Souls"}},
        holder="Afadra Dunwall",note="Track the two spirit counters here. Faldrim Anvilmar is a separate objective in An Ancient Grudge."},
    [A]={title="An Ancient Grudge",min=10,rows={{473143,261306,1,"monster","Faldrim Anvilmar"}},
        holder="Ghostly Attendant",note="This is Faldrim's quest. Its hand-in with the Ghostly Attendant stays inside the Hall of Thanes."},
    [H]={title="Important Heirlooms",min=10,rows={{473157,274289,8,"item","Dwarven Heirloom","Dwarven Heirlooms"}},
        holder="Thom Filch",item=274289,
        note="Look for Dwarven Heirloom objects inside the Hall. This is a collection, not a boss requirement."},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tableOK(v) and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n,max) return plain(n) and type(n)=="number" and n>=0 and n<=max and n%1==0 end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    if field(row,9)~=p.title or field(row,1)~=p.min or field(row,3)~=16919
        or not tableOK(req) or #req~=#p.rows or safe(AT.ForeverDungeonForQuest,id,"Hall of Thanes")~="Hall of Thanes" then return end
    if p.side and field(row,5)~="55155555b1354c4d" then return end
    for i,o in ipairs(p.rows) do
        if field(req[i],1)~=(o[4]=="monster" and 1 or 2) or field(req[i],2)~=o[2] or field(req[i],3)~=o[3] then return end
    end
    return true
end
local function identity(result,p)
    local guid,side,level=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(UnitLevel,"player")
    local locale=safe(GetLocale)
    if not tableOK(AT.char) or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or side~="Alliance" and side~="Horde" or p.side and side~=p.side or locale~="enUS" and locale~="enGB"
        or not whole(level,60) or level<p.min or level~=field(result,"level") then return end
    return guid,AT.char,side
end
local function nativeInstance()
    if not IsInInstance or not GetInstanceInfo then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or inside~=true or not plain(kind) or kind~="party" then return end
    local _,actual,_,_,_,_,_,id=GetInstanceInfo()
    return plain(actual) and actual=="party" and plain(id) and id or nil
end
local function invalid(result,id)
    local Q=C_QuestLog
    return field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n,100000) then return n end
end
local cache=setmetatable({},{__mode="k"})
local function cacheView(result,id,p,state,peek)
    local guid,owner,side=identity(result,p)
    if not guid then return end
    local byID=cache[result]
    local c=byID and byID[id]
    if c and c.guid==guid and c.owner==owner and c.side==side and c.state==state then return c end
    if peek or not supported(id,p) then return end
    if not byID then byID={};cache[result]=byID end
    c={guid=guid,owner=owner,side=side,state=state,n=carried(p.item)}
    byID[id]=c
    return c
end
function AT.CheckHallOfThanesBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or not p.item or invalid(result,id) then return false end
    local c=cacheView(result,id,p,state,true)
    if not c then return false end
    local new=carried(p.item)
    if new==c.n then return false end
    c.n=new
    return true
end
local function caption(text,name,n,total,kind)
    if not name or type(text)~="string" or not whole(n,total) then return end
    local count=n.."/"..total
    return text==name or text==name..": "..count or text==name.." ("..count..")"
        or kind=="monster" and text==name.." slain: "..count
end
local function counters(id,p)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    local result={}
    if not tableOK(rows) or #rows==0 then return result end
    if #rows>#p.rows then return result,true end -- unexpected positive live row: check the real log
    for _,row in ipairs(rows) do
        if not tableOK(row) then return result,true end
        local done=field(row,"finished")
        local n,total,k=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"type")
        local tags,hasID={},false
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
            local v=row[key]
            if not plain(v) then return result,true end
            if v~=nil then tags[key]=v;hasID=true end
        end
        local matching,captionIndex
        for i,o in ipairs(p.rows) do
            local text=field(row,"text")
            local named=caption(text,o[5],n,o[3],k) or caption(text,o[6],n,o[3],k)
            if named then captionIndex=i end
            if k==o[4] then
                local agrees=true
                for key,v in pairs(tags) do
                    local want=key:sub(1,9)=="objective" and o[1] or o[2]
                    if v~=want or (key:sub(1,4)=="item" and k~="item") or (key:sub(1,8)=="creature" and k~="monster") then
                        agrees=false;break
                    end
                end
                if agrees and (hasID or named) then if matching then return result,true end;matching=i end
            end
        end
        if (hasID or captionIndex) and not matching or captionIndex and captionIndex~=matching then return result,true end
        if matching then
            local want=p.rows[matching][3]
            if result[matching]~=nil or total~=want or not whole(n,want) or type(done)~="boolean" or done~=(n==want) then return result,true end
            result[matching]=n
        end
    end
    return result
end
local function nativeReady(id)
    local api=C_QuestLog and C_QuestLog.ReadyForTurnIn
    if type(api)~="function" then return nil end
    local ok,v=pcall(api,id)
    if not ok or not plain(v) then return false end
    if v==true or v==1 then return true end
    if v==nil then return nil end
    return false
end
function AT.GetHallOfThanesEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"kind")~="dungeon" or field(place,"id")~=placeID or field(q,"name")~=p.title
        or state~="held" and state~="ready" or not identity(result,p) or invalid(result,id) then return end
    local c=p.item and cacheView(result,id,p,state)
    if not (c or not p.item and supported(id,p)) then return end
    local s={questID=id,state=state,inside=safe(nativeInstance)==instanceID,note=p.note,access="unverified",canRoute=false}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="hall-of-thanes-quest-scene",canRoute=false}
        return s
    end
    local progress,conflict=counters(id,p)
    local ready=nativeReady(id)
    local pending,all=false,true
    for i,o in ipairs(p.rows)do
        if progress[i] and progress[i]<o[3] then pending=true end
        if progress[i]~=o[3] then all=false end
    end
    local bagComplete=not p.item or c.n and c.n>=p.rows[1][3]
    if conflict or ((ready==true or state=="ready") and (ready==false or pending or not bagComplete)) then
        return step("check_credit","check_remaining","Check the exact requirements in your quest log before leaving or repeating the encounter.")
    end
    if ready==true or (ready==nil and state=="ready" and all) then
        if id==A then
            return step("attendant_handoff","turn_in","Speak to the Ghostly Attendant inside the Hall of Thanes.",p.holder)
        end
        if id==I and safe(UnitFactionGroup,"player")~="Alliance" then
            return step("capital_access","check_remaining","The quest names King Magni in Ironforge. Verify faction access and the active turn-in before traveling.")
        end
        if id==H and safe(UnitFactionGroup,"player")~="Alliance" then
            return step("capital_access","check_remaining","The quest asks you to return to the giver. Verify the current recipient and Ironforge access before traveling.")
        end
        s.handoffMap=1455
        if id==R then
            return step("capital_handoff","turn_in","Check Afadra Dunwall in Ironforge for the ready turn-in.",p.holder)
        end
        return step("capital_handoff","turn_in","Return to "..p.holder.." in Ironforge.",p.holder)
    end
    if all or p.item and bagComplete then
        return step("check_credit","check_remaining","The objective looks complete or collected. Check the game's turn-in signal.")
    end
    if id==I then
        return step("durgen_head","quest_preparation","Recover the Head of Durgen Dirgehammer in the lower vaults of the Hall of Thanes.","Durgen Dirgehammer")
    end
    if id==R then
        local parts={}
        for i,o in ipairs(p.rows) do
            local n=progress[i]
            if n and n<o[3] then parts[#parts+1]=o[6].." "..n.."/"..o[3]
            elseif not n then parts[#parts+1]=o[6].." (need "..o[3].."; check progress)" end
        end
        return step("restless_spirits","quest_preparation","Remaining in the Hall: "..table.concat(parts,"; ")..".")
    end
    if id==A then
        return step("faldrim","quest_preparation","Put the spirit of Faldrim Anvilmar to rest in the Hall of Thanes.","Faldrim Anvilmar")
    end
    local count=progress[1] and (" ("..progress[1].."/8)") or " (need 8)"
    return step("heirlooms","quest_preparation","Collect Dwarven Heirlooms"..count.." inside the Hall of Thanes.")
end
