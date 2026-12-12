local _,AT=...
-- Native 1.60.1.71139 Forever quest goals; Efficient Games (CC BY 4.0).
-- Observed 70862/70959 loot pairs #177964 -> #16762 (stone), #4802 -> #16790
-- (Damp Note), and #12876 -> #16782 (Globe). No probabilities, spawns or routes.
local T,KA,KH,N,J,F,G=1198,1200,6561,6564,6565,6921,6922
local placeID,instanceID="dungeon:blackfathom deeps",48
local jeneu="Je'neu Sancrea"
local profiles={
    [T]={title="In Search of Thaelrid",min=18,actor="Argent Guard Thaelrid",kind="contact",
        note="Find the missing scout inside Blackfathom Deeps. This is a contact step, not a boss objective."},
    [KA]={title="Blackfathom Villainy",min=18,side="Alliance",item=5881,oid=380963,label="Head of Kelris",
        actor="Dawnwatcher Selgorm",area="Darnassus",map=1457,kind="kelris"},
    [KH]={title="Blackfathom Villainy",min=18,side="Horde",item=5881,oid=383222,label="Head of Kelris",
        actor="Bashana Runetotem",area="Thunder Bluff",map=1456,kind="kelris"},
    [N]={title="Allegiance to the Old Gods",min=17,side="Horde",item=16790,oid=382489,label="Damp Note",
        actor=jeneu,area="Zoram'gar Outpost",map=1440,starter=true,kind="note"},
    [J]={title="Allegiance to the Old Gods",min=17,side="Horde",creature=12902,oid=382180,label="Lorgus Jett",
        actor=jeneu,area="Zoram'gar Outpost",map=1440,kind="jett"},
    [F]={title="Amongst the Ruins",min=21,side="Horde",item=16762,oid=383873,label="Fathom Core",
        actor=jeneu,area="Zoram'gar Outpost",map=1440,kind="stone",
        note="Recover the core from the Fathom Stone in the water, not from a boss or the Altar of the Deeps."},
    [G]={title="Baron Aquanis",min=21,side="Horde",item=16782,oid=383897,label="Strange Water Globe",
        actor=jeneu,area="Zoram'gar Outpost",map=1440,starter=true,kind="globe",zone=331},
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
    if field(row,9)~=p.title or field(row,1)~=p.min or field(row,3)~=(p.zone or 719)
        or not tableOK(req) or safe(AT.ForeverDungeonForQuest,id,"Blackfathom Deeps")~="Blackfathom Deeps" then return end
    if not p.oid then return #req==0 end
    return #req==1 and field(req[1],1)==(p.creature and 1 or 2)
        and field(req[1],2)==(p.creature or p.item) and field(req[1],3)==1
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
        or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n,100000) then return n>0 end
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
    c={guid=guid,owner=owner,side=side,state=state,present=carried(p.item)}
    byID[id]=c
    return c
end
function AT.CheckBlackfathomQuestBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or not p.item or invalid(result,id) then return false end
    local c=cacheView(result,id,p,state,true)
    if not c then return false end
    local new=carried(p.item)
    if new==c.present then return false end
    c.present=new
    return true
end
local function credit(id,p)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(rows) or #rows==0 then return nil end
    if #rows~=1 or not tableOK(rows[1]) then return nil,true end
    local r=rows[1]
    local signed
    for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
        local v=r[key]
        if not plain(v) then return nil,true end
        if v~=nil then
            local want=key:sub(1,9)=="objective" and p.oid or (p.item or p.creature)
            if v~=want or (key:sub(1,4)=="item" and not p.item) or (key:sub(1,8)=="creature" and not p.creature) then return nil,true end
            signed=true
        end
    end
    local done,n,total,k=field(r,"finished"),field(r,"numFulfilled"),field(r,"numRequired"),field(r,"type")
    if type(done)~="boolean" or k~=(p.creature and "monster" or "item") or total~=1 or n~=(done and 1 or 0) then return nil,true end
    local suffix=done and "1/1" or "0/1"
    local text=field(r,"text")
    local alt=p.kind=="kelris" and "Head of Twilight Lord Kelris" or p.label
    if text==p.label or text==p.label..": "..suffix or text==alt or text==alt..": "..suffix
        or p.creature and text==p.label.." slain: "..suffix then signed=true end
    if signed then return done end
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
local function nativeStarter(id,item)
    -- Recheck matching cached slot only. No fresh bag census on render.
    return safe(AT.RecheckLevelGuideCarriedStarter,id,item)==true
end
function AT.GetBlackfathomQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"kind")~="dungeon" or field(place,"id")~=placeID or field(q,"name")~=p.title
        or not identity(result,p) or invalid(result,id) then return end
    local Q=C_QuestLog
    local on=safe(Q and Q.IsOnQuest,id)
    if state=="held" or state=="ready" then
        if on~=true then return end
    elseif state=="pickup" and p.starter then
        if on~=false or field(q,"journeyCarriedStartItem")~=p.item then return end
    elseif state=="scout" and p.starter then
        if on~=false or not supported(id,p) then return end
    elseif state=="locked" and id==J then
        if on~=false or safe(Q and Q.IsQuestFlaggedCompleted,N)~=false or not supported(N,profiles[N]) or not supported(id,p) then return end
    else return end
    local s={questID=id,state=state,inside=safe(nativeInstance)==instanceID,access="unverified",canRoute=false,
        note=p.note or "Quest progress only. The addon does not infer a spawn, drop chance, dungeon gate or route."}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="blackfathom-quest-scene",canRoute=false}
        return s
    end
    if state=="locked" then
        return step("note_first","prerequisite","First bring the Damp Note to Je'neu Sancrea. Lorgus Jett is the separate follow-up.",jeneu)
    end
    local function source(claim)
        if id==N then
            return step("note_source",claim,"Blackfathom Tide Priestesses can drop the Damp Note near the approach. Check the actual item offer.","Blackfathom Tide Priestess")
        end
        return step("globe_source",claim,"Look for the Strange Water Globe from Baron Aquanis. Check the actual loot and item offer.","Baron Aquanis")
    end
    if state=="scout" then
        if field(q,"journeyCarriedStartItem")==p.item then
            return step("starter_unconfirmed","check_remaining","Check the actual quest offer on the "..p.label..". The bag item alone is not proof.")
        end
        return source("scout")
    end
    local c=p.item and cacheView(result,id,p,state)
    if not (c or not p.item and supported(id,p)) then return end
    local bag=c and c.present
    if state=="pickup" then
        if bag==true and nativeStarter(id,p.item) then
            return step("start_item","pick_up","Use the "..p.label.." in your bags to start "..p.title..".")
        end
        return step("starter_unconfirmed","check_remaining","Check the actual quest offer on the "..p.label..". The bag item alone is not proof.")
    end
    local ready=nativeReady(id)
    if id==T then
        if ready==true then return step("scout_handoff","turn_in","Speak with Argent Guard Thaelrid inside Blackfathom Deeps.",p.actor) end
        return step("find_thaelrid","quest_preparation","Find and aid Argent Guard Thaelrid inside Blackfathom Deeps.",p.actor)
    end
    local done,conflict=credit(id,p)
    if conflict or ((ready==true or state=="ready") and (ready==false or done==false or p.item and bag~=true)) then
        return step("check_credit","check_remaining","Verify the exact item and quest credit before leaving or repeating an objective.")
    end
    if ready==true or (ready==nil and state=="ready" and done==true) then
        s.handoffMap=p.map
        local lead=p.creature and "Report Lorgus Jett's defeat to " or ("Bring the "..p.label.." to ")
        return step("outside_handoff","turn_in",lead..p.actor.." in "..p.area..".",p.actor)
    end
    if done==true or bag==true then return step("check_credit","check_remaining","The objective looks collected or credited. Check the game's turn-in signal.") end
    if p.starter then return source("quest_preparation") end
    if p.kind=="kelris" then
        return step("kelris_head","quest_preparation","Defeat Twilight Lord Kelris and recover his head in Blackfathom Deeps.","Twilight Lord Kelris")
    end
    if id==J then return step("defeat_jett","quest_preparation","Defeat Lorgus Jett inside Blackfathom Deeps.","Lorgus Jett") end
    return step("fathom_stone","quest_preparation","Look underwater in the Moonshrine Ruins for the Fathom Stone. Take its Fathom Core.","Fathom Stone")
end
