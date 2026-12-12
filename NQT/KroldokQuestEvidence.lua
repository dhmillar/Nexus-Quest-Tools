local _,AT=...
-- Exact Forever 71139 party-quest and outdoor reward evidence, Efficient Games CC BY 4.0.
-- 70938/70959/71037 native loot pairs: Tunk #259256 -> #267137;
-- Mugg #258968 -> #267086; Nar'gurk #258964 -> #267104.
-- No drop chances, key/door requirements, subgroup readiness, coordinates or routes.
local M,K,EH,EA,TH,TA=94973,94974,94968,94982,94972,94984
local placeID,instanceID="dungeon:krol'dok stronghold",3039
local kreza="Kreza Darkthorn"
local profiles={
    [M]={name="Krol'dok Moulding",min=38,side="Horde",items={267137},rows={},starter=267137,
        note="Tunk is an observed moulding source. The moulding is a quest starter, not a dungeon key."},
    [K]={name="Key Ingredients",min=38,side="Horde",items={4304,3575},recipient=kreza,area="Rog'mar",
        rows={{469488,4304,4,"Thick Leather"},{469487,3575,12,"Iron Bar","Iron Bars"}},
        note="Krol'dok Compound Key is the quest reward. This does not prove a dungeon entrance requirement."},
    [EH]={name="Eye of Mugg",min=40,side="Horde",items={267086},rows={{469477,267086,1,"Eye of Mugg"}},
        recipient="Krom'rosh",source="Overlord Mugg",area="the Riverglades"},
    [EA]={name="Eye of Mugg",min=40,side="Alliance",items={267086},rows={{469521,267086,1,"Eye of Mugg"}},
        recipient="Commander Brant",alias="Demar Brant",source="Overlord Mugg",area="the Riverglades"},
    [TH]={name="Tome of Twilight",min=39,side="Horde",items={267104},rows={{469483,267104,1,"Tome of Twilight"}},
        recipient="Tran'gul",source="Nar'gurk",area="the Riverglades"},
    [TA]={name="Tome of Twilight",min=39,side="Alliance",items={267104},rows={{469531,267104,1,"Tome of Twilight"}},
        recipient="Ashe Amberhall",source="Nar'gurk",area="the Riverglades"},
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
    local mask=p.side=="Horde" and "aa2aaaaa4e0ab3b2" or "55155555b1354c4d"
    if field(row,9)~=p.name or field(row,1)~=p.min or field(row,3)~=16842 or field(row,5)~=mask
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Krol'dok Stronghold")~="Krol'dok Stronghold" then return end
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
        or side~=p.side or (locale~="enUS" and locale~="enGB")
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
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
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
function AT.CheckKroldokQuestBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or id==M and state~="pickup" or invalid(result,id) then return false end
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
function AT.GetKroldokQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"id")~=placeID or field(place,"kind")~="dungeon" or field(q,"name")~=p.name
        or not identity(result,p) or invalid(result,id) then return end
    local Q=C_QuestLog
    local on=safe(Q and Q.IsOnQuest,id)
    if state=="held" or state=="ready" then
        if on~=true then return end
    elseif id==M and state=="pickup" then
        if on~=false or field(q,"journeyCarriedStartItem")~=p.starter then return end
    elseif id==M and state=="scout" then
        if on~=false or not supported(id,p) then return end
    elseif id==K and state=="locked" then
        if on~=false or safe(Q and Q.IsQuestFlaggedCompleted,M)~=false or not supported(M,profiles[M])
            or not supported(id,p) then return end
    else return end
    local s={questID=id,state=state,inside=safe(nativeInstance)==instanceID,access="unverified",canRoute=false,
        note=p.note or "The named boss source and quest recipient are verified for this version. No drop chance, route or spawn is inferred."}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="kroldok-quest-scene",canRoute=false}
        return s
    end
    if state=="locked" then
        return step("mould_first","prerequisite","Key Ingredients follows the moulding quest in Rog'mar. The chain does not verify an entrance gate.")
    end
    if id==M then
        if state=="pickup" or state=="scout" then
            if field(q,"journeyCarriedStartItem")==p.starter then
                local c=state=="pickup" and cacheView(result,id,p,state)
                if c and c.items[1] and c.items[1]>0 and safe(AT.RecheckLevelGuideCarriedStarter,id,p.starter)==true then
                    return step("start_mould","pick_up","Use the Krol'dok Moulding in your bags to start the quest.")
                end
                return step("starter_unconfirmed","check_remaining","Check the actual quest offer on this moulding. A same-named item is not proof.")
            end
            return step("mould_source","scout","Tunk can drop the Krol'dok Moulding. Check the actual loot and item offer.","Tunk")
        end
        if not supported(id,p) then return end
        -- The source-item is not a surviving quest requirement. The native
        -- goal is the Rog'mar contact, not another boss kill or second mould.
        if nativeReady(id)==true then
            return step("mould_contact","turn_in","Check the current moulding turn-in in Rog'mar.")
        end
        return step("show_mould","quest_preparation","Find someone who knows about the moulding in Rog'mar. Don't go back for a second mould.")
    end
    local c=cacheView(result,id,p,state)
    if not c then return end
    local progress,conflict=counters(id,p)
    local ready=nativeReady(id)
    local anyPending,allCredited,allCarried=false,true,true
    for i,o in ipairs(p.rows)do
        if progress[i] and progress[i]<o[3] then anyPending=true end
        if progress[i]~=o[3] then allCredited=false end
        if not c.items[i] or c.items[i]<o[3] then allCarried=false end
    end
    if conflict or ((ready==true or state=="ready") and (ready==false or anyPending or not allCarried)) then
        return step("check_credit","check_remaining","Verify the exact carried materials and quest credit before leaving or repeating an objective.")
    end
    if ready==true or (ready==nil and state=="ready" and allCredited) then
        s.handoffMap=2548;s.alias=p.alias
        local label=id==K and ("Bring the materials to "..kreza.." in Rog'mar for the Compound Key.")
            or ("Bring the "..p.rows[1][4].." to "..p.recipient.." in "..p.area..".")
        return step("outside_handoff","turn_in",label,p.recipient)
    end
    if allCredited or allCarried then return step("check_credit","check_remaining","The materials or item look collected. Check the game's turn-in signal.") end
    if id==K then
        local values={}
        for i,o in ipairs(p.rows)do
            local amount=c.items[i]
            if not amount then values[#values+1]=o[5] or o[4];values[#values]=values[#values].." (check "..o[3]..")"
            elseif amount<o[3] then values[#values+1]=(o[5] or o[4]).." "..amount.."/"..o[3] end
        end
        return step("collect_materials","quest_preparation","In your bags for Kreza in Rog'mar: "..table.concat(values,"; ")..".",kreza)
    end
    return step("boss_item","quest_preparation","Recover the "..p.rows[1][4].." from "..p.source.." in Krol'dok Stronghold.",p.source)
end
