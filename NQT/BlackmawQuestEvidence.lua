local _,AT=...
-- Native Forever 1.60.1.71139 quests (Efficient Games, CC BY 4.0);
-- 71037 loot observations bind Withermaw #247195 -> claws #249697,
-- Bonesnout #247198 -> tusks #249696, Bloodmane #247209 -> #276893,
-- and plant object #571511 -> #250773. No chances or mechanics inferred.
local V,B,R,M,P=92065,92069,92343,97198,97327
local placeID,instanceID="dungeon:blackmaw hold",2974
local profiles={
    [V]={name="Blackmaw Reclamation",min=47,items={249692},recipient="Gatekeeper Rageroar",area="Ursolan",map=1447,
        rows={{464115,249692,1,"Varrox Bleakhoof's Head",nil,"Varrox Bleakhoof"}},
        note="Varrox's head turns in outside Blackmaw Hold at Ursolan."},
    [B]={name="Claws That Rend, Tusks that Gore",min=45,items={249697,249696},recipient="Ogtinc",area="Azshara",map=1447,
        rows={{464120,249697,1,"Claws of the Great Bear",nil,"Withermaw"},
              {464239,249696,1,"Tusks of the Unbroken",nil,"Bonesnout the Unbroken"}},
        note="Withermaw and Bonesnout supply different items. Finishing one does not finish the other."},
    [R]={name="Get to the Roots of It",min=45,side="Horde",items={250773},recipient="Nara Wildmane",area="Thunder Bluff",map=1456,
        rows={{464441,250773,10,"Nordrassil Root Cap","Nordrassil Root Caps"}},
        note="Pick fresh root caps inside Blackmaw Hold. They are a plant-object collection, not boss loot."},
    [M]={name="Blackmaw Magic",min=52,side="Horde",items={276893},recipient="Muln Earthfury",area="Mulgore",map=1412,
        rows={{475461,276893,1,"Blackmaw Ritual Totem",nil,"Elder Shaman Bloodmane"}},
        note="The Ritual Totem was observed from Elder Shaman Bloodmane. Other sources and drop chances are unverified."},
    [P]={name="Blackmaw Pouches",min=55,items={273050},recipient="Ekkal",area="the Ruins of Eldarath",map=1447,
        rows={{475808,273050,5,"Blackmaw Pouch","Blackmaw Pouches"}},
        note="Track this accepted set of five pouches. The account's future eligibility is not inferred."},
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
    local mask=p.side and "aa2aaaaa4e0ab3b2" or "ffffffffffffffff"
    if field(row,9)~=p.name or field(row,1)~=p.min or field(row,3)~=16554 or field(row,5)~=mask
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Blackmaw Hold")~="Blackmaw Hold" then return end
    -- The compact catalog's item ordering is checked independently from the
    -- live quest log. Native rows are matched by ID/label, never by position.
    for i,o in ipairs(p.rows) do
        if field(req[i],1)~=2 or field(req[i],2)~=o[2] or field(req[i],3)~=o[3] then return end
    end
    return true
end
local function identity(result,p)
    local guid,side,level=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(UnitLevel,"player")
    local locale=safe(GetLocale)
    if not tableOK(AT.char) or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or (side~="Horde" and side~="Alliance") or (p.side and side~=p.side) or (locale~="enUS" and locale~="enGB")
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
local function materials(p)
    local values={}
    for i,it in ipairs(p.items)do values[i]=carried(it) end
    return values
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
    c={guid=guid,owner=owner,side=side,state=state,items=materials(p)}
    byID[id]=c
    return c
end
function AT.CheckBlackmawQuestBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or invalid(result,id) then return false end
    local c=cacheView(result,id,p,state,true)
    if not c then return false end
    local new,changed=materials(p),false
    for i=1,#p.items do if new[i]~=c.items[i] then changed=true end end
    c.items=new
    return changed
end
local function caption(text,name,n,total)
    if not name or type(text)~="string" or not whole(n,total) then return end
    local count=n.."/"..total
    return text==name or text==name..": "..count or text==name.." ("..count..")"
end
local function counters(id,p)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    local result={}
    if not tableOK(rows) or #rows==0 then return result end
    if #rows>#p.rows then return result,true end
    for _,row in ipairs(rows) do
        if not tableOK(row) then return result,true end
        local n,total,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        local ids,hasID={},false
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId"}) do
            local v=row[key]
            if not plain(v) then return result,true end
            if v~=nil then ids[key]=v;hasID=true end
        end
        local found,byName
        for i,o in ipairs(p.rows)do
            local name=field(row,"text")
            local named=caption(name,o[4],n,o[3]) or caption(name,o[5],n,o[3])
            if named then byName=i end
            if field(row,"type")=="item" then
                local agrees=true
                for key,v in pairs(ids)do
                    if v~=(key:sub(1,9)=="objective" and o[1] or o[2]) then agrees=false;break end
                end
                if agrees and (hasID or named) then if found then return result,true end;found=i end
            end
        end
        if (hasID or byName) and not found or byName and byName~=found then return result,true end
        if found then
            local want=p.rows[found][3]
            if result[found]~=nil or total~=want or not whole(n,want) or type(done)~="boolean" or done~=(n==want) then return result,true end
            result[found]=n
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
function AT.GetBlackmawQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"id")~=placeID or field(place,"kind")~="dungeon" or field(q,"name")~=p.name
        or state~="held" and state~="ready" or not identity(result,p) or invalid(result,id) then return end
    local c=cacheView(result,id,p,state)
    if not c then return end
    local s={questID=id,state=state,inside=safe(nativeInstance)==instanceID,access="unverified",canRoute=false,note=p.note}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="blackmaw-quest-scene",canRoute=false}
        return s
    end
    local progress,conflict=counters(id,p)
    local ready=nativeReady(id)
    local anyPending,allCredited,allCarried=false,true,true
    for i,o in ipairs(p.rows)do
        if progress[i] and progress[i]<o[3] then anyPending=true end
        if progress[i]~=o[3] then allCredited=false end
        if not c.items[i] or c.items[i]<o[3] then allCarried=false end
    end
    if conflict or ((ready==true or state=="ready") and (ready==false or anyPending or not allCarried)) then
        return step("check_credit","check_remaining","Verify the exact loot and quest credit before leaving or repeating an objective.")
    end
    if ready==true or (ready==nil and state=="ready" and allCredited) then
        s.handoffMap=p.map
        local verb=id==M and "Check the ready Ritual Totem hand-in with " or "Return to "
        return step("outside_handoff","turn_in",verb..p.recipient.." in "..p.area..".",p.recipient)
    end
    if allCarried or allCredited then
        return step("check_credit","check_remaining","The required items look collected or credited. Check the game's turn-in signal.")
    end
    if id==B then
        local remaining={}
        for i,o in ipairs(p.rows)do
            local n,bag=progress[i],c.items[i]
            if n~=1 and not (bag and bag>=1) then
                if n==0 and bag==0 then
                    remaining[#remaining+1]={o[4].." from "..o[6],o[6],true}
                else
                    remaining[#remaining+1]={o[4].." from "..o[6],o[6],false}
                end
            end
        end
        if #remaining==0 then
            return step("check_credit","check_remaining","Both items appear carried or credited. Verify the game's turn-in status.")
        end
        if #remaining==1 then
            local label=remaining[1][1]
            if not remaining[1][3] then
                return step("one_beast_unknown","check_remaining","Check the remaining item: "..label..".",remaining[1][2])
            end
            return step("one_beast","quest_preparation","Still needed: "..label..".",remaining[1][2])
        end
        if not remaining[1][3] or not remaining[2][3] then
            return step("beasts_unknown","check_remaining","Check your Claws of the Great Bear (Withermaw) and Tusks of the Unbroken (Bonesnout) before repeating either fight.")
        end
        return step("both_beasts","quest_preparation","Find the Claws of the Great Bear from Withermaw and the Tusks of the Unbroken from Bonesnout.")
    end
    if id==R or id==P then
        local o=p.rows[1]
        local n=progress[1]
        local count=n and (" ("..n.."/"..o[3]..")") or (" (need "..o[3]..")")
        return step(id==R and "collect_roots" or "collect_pouches","quest_preparation","Gather "..o[5]..count.." inside Blackmaw Hold.")
    end
    local o=p.rows[1]
    return step(id==V and "varrox_head" or "ritual_totem","quest_preparation","Recover the "..o[4].." from "..o[6].." in Blackmaw Hold.",o[6])
end
