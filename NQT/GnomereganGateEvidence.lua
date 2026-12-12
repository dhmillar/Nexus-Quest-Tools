local _,AT=...
-- Native Forever #2930 explicitly uses Matrix Punchograph A/B/C/D.
-- Native client tooltip access: White #9279 -> A, Yellow #9280 -> B,
-- Blue #9282 -> C, Red #9281 -> D. #9316 is the final data card.
-- No terminal location, usage state or dungeon admission is inferred.
local placeID,instanceID="dungeon:gnomeregan",90
local D,M,E=2930,2951,2904
local cardIDs={9279,9280,9282,9281,9316}
local labels={{"White","A"},{"Yellow","B"},{"Blue","C"},{"Red","D"}}
local paths={
    [D]={name="Data Rescue",minimum=25,items=cardIDs},
    [M]={name="The Sparklematic 5200!",minimum=25,items={9308},fee=300},
    [E]={name="A Fine Mess",minimum=20},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function f(v,k) if tableOK(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n,max) return plain(n) and type(n)=="number" and n>=0 and n<=max and n%1==0 end
local function supported(id,p)
    local row=f(AT.ForeverLevelGuideQuests,id)
    local req=f(row,10)
    if f(row,9)~=p.name or f(row,1)~=p.minimum or f(row,3)~=133 or not tableOK(req)
        or safe(AT.ForeverDungeonForQuest,id,"Gnomeregan")~="Gnomeregan" then return end
    if id==E then return #req==0 end
    if #req~=(id==D and 1 or 2) or f(req[1],1)~=2 or f(req[1],2)~=(id==D and 9316 or 9308) or f(req[1],3)~=1 then return end
    return id~=M or f(req[2],1)==3 and f(req[2],2)==0 and f(req[2],3)==p.fee
end
local function identity(result,p)
    local guid,owner,level=safe(UnitGUID,"player"),AT.char,safe(UnitLevel,"player")
    local side,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not tableOK(result) or type(guid)~="string" or guid=="" or not tableOK(owner)
        or side~="Alliance" and side~="Horde" or locale~="enUS" and locale~="enGB"
        or not whole(level,100) or level<p.minimum or level~=f(result,"level") then return end
    return guid,owner,side
end
local function nativeInstance()
    if not IsInInstance or not GetInstanceInfo then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or inside~=true or not plain(kind) or kind~="party" then return end
    local _,actual,_,_,_,_,_,id=GetInstanceInfo()
    if plain(actual) and actual=="party" and plain(id) then return id end
end
local function invalid(result,id)
    local Q=C_QuestLog
    return f(f(result,"hiddenQuestIDs"),id)==true or f(f(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n,100000) then return n>0 end
end
local function inventory(p)
    local bag={}
    for i,id in ipairs(p.items or {}) do bag[i]=carried(id) end
    return bag
end
local function funds(fee)
    local n=safe(GetMoney)
    if whole(n,9007199254740991) then return n>=fee end
end
local cache=setmetatable({},{__mode="k"})
local function view(result,id,p,onlyCached)
    local guid,owner,side=identity(result,p)
    if not guid then return end
    local byID=cache[result]
    local c=byID and byID[id]
    if c and c.guid==guid and c.owner==owner and c.side==side then return c end
    if onlyCached or not supported(id,p) then return end
    if not byID then byID={};cache[result]=byID end
    c={guid=guid,owner=owner,side=side,bag=inventory(p)}
    if p.fee then c.affordable=funds(p.fee) end
    byID[id]=c
    return c
end
function AT.CheckGnomereganGateBagChange(result,id)
    local p=plain(id) and paths[id]
    if not p or not p.items or invalid(result,id) then return false end
    local c=view(result,id,p,true)
    if not c then return false end
    local new,changed=inventory(p),false
    for i=1,#p.items do if new[i]~=c.bag[i] then changed=true end end
    c.bag=new
    return changed
end
function AT.CheckGnomereganGateMoneyChange(result)
    if invalid(result,M) then return false end
    local c=view(result,M,paths[M],true)
    if not c then return false end
    local new=funds(paths[M].fee)
    local changed=new~=c.affordable
    c.affordable=new
    return changed
end
local function cardObjective()
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,D)
    if not tableOK(rows) or #rows==0 then return "unknown" end
    local a=rows[1]
    if #rows~=1 or not tableOK(a) then return "conflict" end
    local signed
    for _,k in ipairs({{"objectiveID",382069},{"objectiveId",382069},{"itemID",9316},{"itemId",9316},{"objectID",9316},{"objectId",9316}}) do
        local v=a[k[1]]
        if not plain(v) then return "conflict" end
        if v~=nil then
            if v~=k[2] then return "conflict" end
            signed=true
        end
    end
    local done,n,total=f(a,"finished"),f(a,"numFulfilled"),f(a,"numRequired")
    if f(a,"type")~="item" or type(done)~="boolean" or total~=1 or n~=(done and 1 or 0) then return "conflict" end
    local text=f(a,"text")
    if text=="Prismatic Punch Card" or text=="Prismatic Punch Card: "..(done and "1/1" or "0/1") then signed=true end
    if not signed then return done and "unknown" or "unbound_pending" end
    return done and "credited" or "pending"
end
function AT.GetGnomereganGateEvidence(result,place,q,status)
    local id=f(q,"id")
    local p=id and paths[id]
    if not p or f(place,"kind")~="dungeon" or f(place,"id")~=placeID or f(q,"name")~=p.name
        or status~="held" and status~="ready" or invalid(result,id) then return end
    local c=view(result,id,p)
    if not c then return end
    local s={questID=id,inside=safe(nativeInstance)==instanceID,access="unverified",
        terminalState="unverified",canRoute=false,note="Quest preparation only; the dungeon route and other players' progress are unverified."}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="gnomeregan_quest_scene",canRoute=false}
        return s
    end
    local Q=C_QuestLog
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    if id==E then
        s.note="The escort must be credited by the game. The exit and Kernobee's position are not verified here."
        if canTurnIn then return step("escort_handoff","turn_in","Report the completed escort to Scooty in Booty Bay.","Scooty") end
        return step("escort","quest_preparation",s.inside and "Escort Kernobee to the Clockwerk Run exit."
            or "Find Kernobee inside Gnomeregan for the escort to the Clockwerk Run exit.","Kernobee")
    end
    if id==M then
        s.fee=p.fee
        s.affordable=c.affordable
        s.note="Optional cleansing. The machine takes one Grime-Encrusted Object and 3 silver. Nothing is spent automatically."
        if c.bag[1]==nil then return step("object_unknown","check_remaining","Check for a Grime-Encrusted Object before attempting the machine.") end
        if c.bag[1]==false then return step("object_missing","quest_preparation","Bring a Grime-Encrusted Object to use the Sparklematic 5200.") end
        if c.affordable==nil then return step("fee_unknown","check_remaining","Check that you have 3 silver before operating the Sparklematic 5200.") end
        if c.affordable==false then return step("fee_short","check_remaining","Sparklematic needs 3 silver. Your current coin is below the fee.") end
        return s.inside and step("machine_use","quest_preparation","Use the Sparklematic 5200 if you choose to clean the object for 3 silver.","Sparklematic 5200")
            or step("machine_travel","quest_preparation","Bring the object and 3 silver to the Sparklematic 5200 inside Gnomeregan.","Sparklematic 5200")
    end
    s.note="Check your own card after each terminal. A DELTA access card is not a Prismatic Punch Card."
    local credit=cardObjective()
    if credit=="conflict" then return step("card_sync","check_remaining","Check the exact Prismatic Punch Card objective before continuing.") end
    if c.bag[5]==true then
        if canTurnIn and (credit=="credited" or credit=="unknown") then
            if c.side~="Alliance" then
                return step("check_recipient","check_remaining","Prismatic card ready. Check the current recipient and faction access before traveling.")
            end
            return step("data_handoff","turn_in","Bring the Prismatic Punch Card to Master Mechanic Castpipe in Ironforge.","Master Mechanic Castpipe")
        end
        return step("card_sync","check_remaining","Prismatic Punch Card on hand. Don't repeat the terminals while the quest log updates.")
    elseif canTurnIn or credit=="credited" then
        return step("card_sync","check_remaining","Check the Prismatic Punch Card in your bags before starting the sequence again.")
    end
    for i=#cardIDs,1,-1 do
        if c.bag[i]==nil then return step("card_unknown","check_remaining","Verify your highest carried Punch Card before choosing a terminal.") end
        if c.bag[i] then
            local l=labels[i]
            s.card=l[1]
            return step("terminal_"..string.lower(l[2]),"quest_preparation",
                "Take the "..l[1].." Punch Card to Matrix Punchograph 3005-"..l[2]..".")
        end
    end
    return step("white_missing","quest_preparation","Obtain a White Punch Card before using Matrix Punchograph 3005-A.")
end
