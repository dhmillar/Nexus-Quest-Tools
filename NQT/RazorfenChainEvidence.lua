local _,AT=...
-- Exact Forever 71139 quest records (Efficient Games observations, CC BY 4.0).
-- #6522 -> #6521 is a documented sequence, not guaranteed availability.
-- NPC 2425 offered/took the separate quests on the Undercity chart in
-- 70862/70888/70938. Small Scroll 17008 observed on Charlga 4421 in those
-- builds; Head 17009 observed on Malcin 12865 in 70888/70959. Loot positions
-- are not NPC spawn points; the primary quest explicitly says outside RFD.
local scroll,head,oath,escort=6522,6521,3523,3525
local profiles={
    [scroll]={name="An Unholy Alliance",area="Razorfen Kraul",instance=47,min=28,side="Horde",
        item=17008,oid=383759,label="Small Scroll",starter=true,recipient="Varimathras",recipientMap=1458,
        note="The Small Scroll leads to Varimathras. Ambassador Malcin is a separate follow-up, not this quest's objective."},
    [head]={name="An Unholy Alliance",area="Razorfen Downs",instance=129,min=28,side="Horde",
        item=17009,oid=383467,label="Ambassador Malcin's Head",recipient="Varimathras",recipientMap=1458,
        exterior=true,note="This leg takes place outside the dungeon. The quest does not establish solo difficulty or an exact route."},
    [oath]={name="Scourge of the Downs",area="Razorfen Downs",instance=129,min=32,
        item=10682,oid=382583,label="Belnistrasz's Oathstone",starter=true,
        note="The Oathstone is returned to Belnistrasz before Extinguishing the Idol. It is not a dungeon key."},
    [escort]={name="Extinguishing the Idol",area="Razorfen Downs",instance=129,min=32,
        note="The escort and protection are one scripted objective, not an entrance requirement or a timed route."},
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
    local r=field(row,10)
    local expected=p.item and 1 or 0
    if field(row,1)~=p.min or field(row,3)~=722 or field(row,4)~=81 or field(row,9)~=p.name
        or not tableOK(r) or #r~=expected or safe(AT.ForeverDungeonForQuest,id,p.area)~=p.area then return end
    if p.item then return field(r[1],1)==2 and field(r[1],2)==p.item and field(r[1],3)==1 end
    return true
end
local function signedCredit(Q,id,p)
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(rows) or #rows~=1 then return end
    local row=rows[1]
    local n,total,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
    if field(row,"type")~="item" or (n~=0 and n~=1) or total~=1
        or type(done)~="boolean" or done~=(n==1) then return end
    local seen
    for _,k in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
        local v=row[k]
        if not plain(v) then return end
        if v~=nil then
            if k:sub(1,8)=="creature" or v~=(k:sub(1,9)=="objective" and p.oid or p.item) then return end
            seen=true
        end
    end
    local text=field(row,"text")
    if seen or text==p.label or text==p.label..": "..n.."/1" or text==p.label.." ("..n.."/1)" then return n end
end
local function instance(arrival,p)
    return field(arrival,"inside")==true and field(arrival,"instanceID")==p.instance
end
function AT.IsLevelingRazorfenExteriorQuest(id,placeID)
    return id==head and placeID=="dungeon:razorfen downs" and supported(id,profiles[id])==true
end
function AT.GetRazorfenChainEvidence(result,place,q,state,arrival)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(q,"name")~=p.name or field(place,"name")~=p.area or field(place,"kind")~="dungeon"
        or field(place,"id")~="dungeon:"..p.area:lower() or not supported(id,p) then return end
    local level,side,guid,locale=safe(UnitLevel,"player"),safe(UnitFactionGroup,"player"),safe(UnitGUID,"player"),safe(GetLocale)
    if (side~="Alliance" and side~="Horde") or p.side and side~=p.side
        or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$") or type(level)~="number"
        or level<p.min or level>60 or level%1~=0 or level~=field(result,"level")
        or (locale~="enUS" and locale~="enGB") then return end
    local Q=C_QuestLog
    if field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true then return end
    local out={questID=id,canRoute=false,inDungeon=instance(arrival,p),exterior=p.exterior==true,note=p.note}
    local function step(stage,kind,label,actor)
        out.stage=stage
        out.next={questID=id,kind=kind,label=label,actor=actor,evidenceKind="quest_only",canRoute=false}
        out.handoffMap=p.recipientMap -- used solely to preserve an independent same-actor point
        return out
    end
    if p.starter and (state=="pickup" or state=="scout") and field(q,"journeyCarriedStartItem")==p.item then
        if state=="pickup" and safe(AT.RecheckLevelGuideCarriedStarter,id,p.item)==true then
            local t=id==scroll and "Your bags currently offer the Small Scroll quest. Open the offer on the item."
                or "Your bags currently offer Scourge of the Downs. Open the offer on Belnistrasz's Oathstone."
            return step(id==scroll and "scroll_offer" or "oath_offer","pick_up",t)
        end
        return step("starter_unconfirmed","scout","Check the current quest offer on the item in your bags.")
    end
    if (state~="held" and state~="ready") or safe(Q and Q.IsOnQuest,id)~=true then return end
    local native=safe(Q and Q.ReadyForTurnIn,id)
    local ready=native==true or native==1
    if id==escort then
        if ready and out.inDungeon then
            local endRef=field(AT.ForeverTurnInAreaReferences,id)
            local name=field(endRef,2)
            if field(endRef,1)==p.area and name=="Belnistrasz's Brazier" and field(endRef,3)==false
                and field(endRef,4)==0 then
                return step("escort_handoff","turn_in","Use Belnistrasz's Brazier in Razorfen Downs to turn in Extinguishing the Idol.",name)
            end
        end
        if state=="ready" or ready or native==nil then
            return step("check_credit","check_remaining","Check the current escort turn-in and recipient in the quest log.")
        end
        return step("escort","objectives","Escort Belnistrasz to the Quilboar idol and protect him until he finishes the ritual.","Belnistrasz")
    end
    local credit=signedCredit(Q,id,p)
    if credit==nil or ready and credit==0 then
        return step("check_credit","check_remaining","Check live quest credit for the "..p.label..".")
    end
    if credit==1 then
        if ready and id==head then
            return step("head_handoff","turn_in","Bring Ambassador Malcin's head to Varimathras in Undercity.","Varimathras")
        elseif ready and id==scroll then
            return step("scroll_handoff","turn_in","Bring the Small Scroll to Varimathras in Undercity.","Varimathras")
        elseif ready and id==oath and out.inDungeon then
            return step("oath_handoff","turn_in","Give Belnistrasz his Oathstone in Razorfen Downs.","Belnistrasz")
        end
        return step("check_credit","check_remaining",id==oath and "Check the Oathstone turn-in credit and Belnistrasz's location."
            or ("Check turn-in credit for the "..p.label.." before visiting Varimathras."))
    end
    if state=="ready" or native==nil then
        return step("check_credit","check_remaining","Check live quest credit for the "..p.label..".")
    end
    if id==head then
        return step("malcin_exterior","objectives","Find Ambassador Malcin outside Razorfen Downs. Recover his head for Varimathras.","Ambassador Malcin")
    elseif id==scroll then
        return step("scroll_missing","check_remaining","Check your bags for the Small Scroll. If it is missing, it has been observed from Charlga Razorflank in Razorfen Kraul.")
    end
    return step("oath_missing","check_remaining","Check your bags for Belnistrasz's Oathstone before returning to him.")
end
