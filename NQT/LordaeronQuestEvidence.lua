local _,AT=...
-- Native Forever 71139 quest IDs, objective IDs and faction-specific item starts.
-- Efficient Games native observations: https://efficient.games (CC BY 4.0).
-- Blizzard hotfix 24315281 verifies #97288 eligibility at 15 and The Baron source.
-- No corpse window, loot chance, hidden prerequisite, route, portal or NPC pin is inferred.
local placeID,instanceID="dungeon:ruins of lordaeron",2999
local recipientChart={["Stormwind City"]=1453,["the Undercity"]=1458,Brill=1420}
local paths={
    [95189]={"Crest of Lordaeron","Alliance",268579,474175,1,"Crest of Lordaeron",
        "Lady Dena Kennedy","Stormwind City",true},
    [95204]={"Crest of Lordaeron","Horde",275521,474232,1,"Crest of Lordaeron",
        "Oran Snakewrithe","the Undercity",true},
    [95195]={"Bloodied Insignia","Alliance",268540,473551,10,"Bloodied Insignias",
        "General Marcus Jonathan","Stormwind City",true},
    [97288]={"Unending Torment","Horde",280438,475742,1,"Abominable Head",
        "Master Apothecary Faranell","the Undercity",true,"The Baron"},
    [92421]={"Light's Justice","Horde",268580,473553,25,"Intact Limbs",
        "Morbin Lightbane","the Undercity"},
    [95216]={"The New Plague","Horde",275443,474185,1,"Highly Toxic Strain",
        "Theodore Griffs","the Undercity",false,"Witherfang"},
    [92422]={"The Wrath of Rath'mael","Horde",250657,464644,1,"Rath'mael",
        "Deathguard Kristof","Brill",false,"Rath'mael",true},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tableOK(v) and plain(v[k]) then return v[k] end end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(v,max) return plain(v) and type(v)=="number" and v>=0 and v<=max and v%1==0 end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    return field(row,9)==p[1] and field(row,1)==15 and field(row,3)==16611
        and tableOK(req) and #req==1 and field(req[1],1)==(p[11] and 1 or 2)
        and field(req[1],2)==p[3] and field(req[1],3)==p[5]
        and call(AT.ForeverDungeonForQuest,id,"Ruins of Lordaeron")=="Ruins of Lordaeron"
end
local function identity(result,p)
    local guid,side,level=call(UnitGUID,"player"),call(UnitFactionGroup,"player"),call(UnitLevel,"player")
    local locale=call(GetLocale)
    if type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$") or not tableOK(AT.char)
        or side~=p[2] or locale~="enUS" and locale~="enGB"
        or not whole(level,100) or level<15 or level~=field(result,"level") then return end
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
        or call(Q and Q.IsQuestDisabledForSession,id)==true or call(Q and Q.IsFailed,id)==true
        or call(Q and Q.IsQuestFlaggedCompleted,id)==true
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=call(api,id,false,false,false,false)
    else n=call(GetItemCount,id,false,false,false) end
    if whole(n,100000) then return n end
end
local cache=setmetatable({},{__mode="k"})
local function view(result,id,p,peek,state)
    local guid,owner,side=identity(result,p)
    if not guid then return end
    local byID=cache[result]
    local c=byID and byID[id]
    if c and c.guid==guid and c.owner==owner and c.side==side and c.state==state then return c end
    if peek or not supported(id,p) then return end
    if not byID then byID={};cache[result]=byID end
    c={guid=guid,owner=owner,side=side,state=state,amount=carried(p[3])}
    byID[id]=c
    return c
end
function AT.CheckLordaeronQuestBagChange(result,id,state)
    local p=plain(id) and id and paths[id]
    if not p or p[11] or invalid(result,id) then return false end
    local c=view(result,id,p,true,state)
    if not c then return false end
    local new=carried(p[3])
    if new==c.amount then return false end
    c.amount=new
    return true
end
local function objective(id,p)
    local Q=C_QuestLog
    local rows=call(Q and Q.GetQuestObjectives,id)
    if not tableOK(rows) or #rows==0 then return nil,"unknown" end
    local a=rows[1]
    if #rows~=1 or not tableOK(a) then return nil,"conflict" end
    local signed
    for _,k in ipairs({"objectiveID","objectiveId","itemID","itemId","creatureID","creatureId","objectID","objectId"}) do
        local v=a[k]
        if not plain(v) then return nil,"conflict" end
        if v~=nil then
            local expected=k:sub(1,9)=="objective" and p[4] or p[3]
            if v~=expected or (p[11] and k:sub(1,4)=="item") or (not p[11] and k:sub(1,8)=="creature") then
                return nil,"conflict"
            end
            signed=true
        end
    end
    local done,n,total=field(a,"finished"),field(a,"numFulfilled"),field(a,"numRequired")
    if field(a,"type")~=(p[11] and "monster" or "item") or type(done)~="boolean" or total~=p[5]
        or not whole(n,total) or done~=(n==total) then return nil,"conflict" end
    local name,text=p[6],field(a,"text")
    if text==name or text==name..": "..n.."/"..total or text==name.." slain: "..n.."/"..total then signed=true end
    if signed then return n,"verified" end
    return nil,"unknown"
end
local function liveReady(id)
    local Q=C_QuestLog
    if type(Q and Q.ReadyForTurnIn)~="function" then return nil end
    local ok,v=pcall(Q.ReadyForTurnIn,id)
    if not ok or not plain(v) then return false end
    if v==true or v==1 then return true end
    if v==nil then return nil end
    return false
end
function AT.GetLordaeronQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and paths[id]
    if not p or not identity(result,p) or field(place,"kind")~="dungeon" or field(place,"id")~=placeID
        or field(q,"name")~=p[1] or invalid(result,id) then return end
    local Q=C_QuestLog
    local on=call(Q and Q.IsOnQuest,id)
    if state=="held" or state=="ready" then
        if on~=true then return end
    elseif state=="pickup" and p[9] then
        if on~=false or field(q,"journeyCarriedStartItem")~=p[3] then return end
    elseif state=="scout" and id==97288 then
        if on~=false or not supported(id,p) then return end
    else return end
    local s={questID=id,itemID=not p[11] and p[3] or nil,inside=call(nativeInstance)==instanceID,
        state=state,access="unverified",canRoute=false,
        note="Quest progress only. No entrance requirement, drop chance or route is inferred."}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="lordaeron_quest_scene",canRoute=false}
        return s
    end
    if state=="scout" then
        return step("head_source","scout","The Baron can drop an Abominable Head for Horde players level 15 or higher. Check the actual loot and item offer.","The Baron")
    end
    local c=not p[11] and view(result,id,p,false,state)
    if not (c or p[11] and supported(id,p)) then return end
    local count=c and c.amount
    if state=="pickup" then
        if not count or count<1 then
            return step("check_item","check_remaining","Check your bags for this faction's exact starter item before accepting.")
        end
        return step("item_pickup","pick_up","Use the "..p[6].." in your bags to start "..p[1]..".")
    end
    local n,proof=objective(id,p)
    local ready=liveReady(id)
    local consistent=(not n or n==p[5]) and (p[11] or count and count>=p[5])
    -- Only the documented exact zero packet can contradict the visible
    -- Ready affordance. Unknown/partial evidence keeps the former behavior.
    s.verifiedReadyConflict=state=="ready" and ready==true and proof=="verified" and n==0
        and (p[11]==true or count==0) or nil
    if proof=="conflict" or ((ready==true or state=="ready") and (ready==false or not consistent)) then
        return step("check_credit","check_remaining","Check the exact objective and current quest credit before heading to the recipient.")
    end
    if consistent and (ready==true or (ready==nil and state=="ready" and n==p[5])) then
        local deliver=p[11] and ("Report Rath'mael's defeat to "..p[7]) or ("Bring the "..p[6].." to "..p[7])
        s.handoffMap=recipientChart[p[8]] -- contract for preserving independent recipient proof only
        return step("handoff","turn_in",deliver.." in "..p[8]..".",p[7])
    end
    if (n and n==p[5]) or (count and count>=p[5]) then
        return step("check_credit","check_remaining","Objective appears collected or credited. Check for the game's turn-in signal before leaving.")
    end
    -- A verified stock objective is the progress counter. Bag-only amounts
    -- are used for readiness checks, never promoted to quest credit.
    local progress=n and (" ("..n.."/"..p[5]..")") or (" (need "..p[5]..")")
    if p[11] then
        return step("boss_objective","quest_preparation","Defeat Rath'mael"..progress.." at Lordamere Overlook inside the Ruins of Lordaeron.","Rath'mael")
    end
    if p[10] then
        return step("loot_objective","quest_preparation","Recover the "..p[6]..progress.." from "..p[10].." inside the Ruins of Lordaeron.",p[10])
    end
    return step("collect_objective","quest_preparation","Collect "..p[6]..progress.." inside the Ruins of Lordaeron.")
end
