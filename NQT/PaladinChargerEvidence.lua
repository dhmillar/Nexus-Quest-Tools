local _,AT=...
-- Native Forever class quests. Same named item families are not aliases:
-- raw vs blessed barding, Alliance vs Forsaken scryer and redeemed soul.
local B,F,BLESSED=18753,18775,18792
local dirs={
    [7643]={branch="alliance",title="Ancient Equine Spirit",instanceID=429,side="Alliance",
        donor="Merideth Carlson",area="Southshore",items={B,F}},
    [97182]={branch="forsaken",title="An Offering of Vengeance",instanceID=429,side="Horde",
        donor="Nathanos Blightcaller",area="Eastern Plaguelands",items={B,F}},
    [7647]={branch="alliance",title="Judgment and Redemption",instanceID=289,side="Alliance",
        soulName="Charger's Redeemed Soul",scryer="Alliance Divination Scryer",items={18799,BLESSED,18804},
        objectives={{383857,18799,"Charger's Redeemed Soul"},{383858,BLESSED,"Blessed Arcanite Barding"}}},
    [97185]={branch="forsaken",title="Justice and Retribution",instanceID=289,side="Horde",
        soulName="Spirit of Retribution",scryer="Horde Divination Scryer",items={276783,BLESSED,276785},
        objectives={{475324,276783,"Spirit of Retribution"},{475325,BLESSED,"Blessed Arcanite Barding"}}},
}
local instances={
    [429]={id="dungeon:dire maul",name="Dire Maul"},
    [289]={id="dungeon:scholomance",name="Scholomance"},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(v) return plain(v) and type(v)=="table" end
local function field(v,k) if tbl(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n) return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0 end
local function supported(id,p)
    local row=field(AT.ForeverLevelGuideQuests,id)
    local req=field(row,10)
    if field(row,9)~=p.title or field(row,1)~=60 or not tbl(req) or #req~=2
        or safe(AT.ForeverDungeonForQuest,id,instances[p.instanceID].name)~=instances[p.instanceID].name then return end
    for i=1,2 do
        if field(req[i],1)~=2 or field(req[i],2)~=p.items[i] or field(req[i],3)~=1 then return end
    end
    return p.items[3]==nil or field(field(AT.ForeverQuestItemOrigins,p.items[3]),id)==2
end
local function nativeRace() if UnitRace then return select(3,UnitRace("player")) end end
local function nativeClass() if UnitClass then return select(3,UnitClass("player")) end end
local function identity(result,p)
    local guid,owner=safe(UnitGUID,"player"),AT.char
    local locale,side=safe(GetLocale),safe(UnitFactionGroup,"player")
    local level,race,class=safe(UnitLevel,"player"),safe(nativeRace),safe(nativeClass)
    if not tbl(result) or type(guid)~="string" or guid=="" or not tbl(owner)
        or locale~="enUS" and locale~="enGB" or side~=p.side or class~=2
        or level~=60 or field(result,"level")~=level then return end
    if side=="Alliance" and race~=1 and race~=3 or side=="Horde" and race~=5 then return end
    return guid,owner,race
end
local function nativeInside()
    if not GetInstanceInfo or not IsInInstance then return end
    local inside,kind=IsInInstance()
    if not plain(inside) or not plain(kind) or inside~=true or kind~="party" then return end
    local _,actual,_,_,_,_,_,id=GetInstanceInfo()
    if plain(actual) and actual=="party" and plain(id) then return id end
end
local function carried(id)
    local api=C_Item and C_Item.GetItemCount
    local n
    if type(api)=="function" then n=safe(api,id,false,false,false,false)
    else n=safe(GetItemCount,id,false,false,false) end
    if whole(n) then return n>0 end
end
local function inventory(p)
    local a={}
    for i,id in ipairs(p.items) do a[i]=carried(id) end
    return a
end
local cache=setmetatable({},{__mode="k"})
local function current(result,id,p,guid,owner,race,onlyCached)
    local views=cache[result]
    local c=views and views[id]
    if guid and c and c.guid==guid and c.owner==owner and c.race==race then return c end
    if not guid or onlyCached then return end
    if not views then views={};cache[result]=views end
    c={guid=guid,owner=owner,race=race,bag=inventory(p)};views[id]=c
    return c
end
local function invalid(result,id)
    local Q=C_QuestLog
    return field(field(result,"hiddenQuestIDs"),id)==true or field(field(result,"retiredPending"),id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestFlaggedCompleted,id)==true
end
function AT.CheckPaladinChargerBagChange(result,id)
    local p=plain(id) and dirs[id]
    if not p or invalid(result,id) then return false end
    local guid,owner,race=identity(result,p)
    local c=current(result,id,p,guid,owner,race,true)
    if not c then return false end
    local new,changed=inventory(p),false
    for i=1,#p.items do if new[i]~=c.bag[i] then changed=true end end
    c.bag=new
    return changed
end
local function finalProof(id,p)
    local rows=safe(C_QuestLog and C_QuestLog.GetQuestObjectives,id)
    if not tbl(rows) or #rows==0 then return "unknown" end
    if #rows~=2 then return "conflict" end
    local complete,seen,unbound={},{},false
    for _,o in ipairs(rows) do
        if not tbl(o) then return "conflict" end
        local match
        for _,k in ipairs({{"objectiveID",1},{"objectiveId",1},{"itemID",2},{"itemId",2},{"objectID",2},{"objectId",2}}) do
            local v=o[k[1]]
            if not plain(v) then return "conflict" end
            if v~=nil then
                local index
                for i,s in ipairs(p.objectives) do if v==s[k[2]] then index=i;break end end
                if not index or match and match~=index then return "conflict" end
                match=index
            end
        end
        local done,n,total=field(o,"finished"),field(o,"numFulfilled"),field(o,"numRequired")
        if field(o,"type")~="item" or type(done)~="boolean" or total~=1 or n~=(done and 1 or 0) then return "conflict" end
        local caption=field(o,"text")
        if type(caption)=="string" then
            for i,row in ipairs(p.objectives) do
                if caption==row[3] or caption==row[3]..": "..(done and "1/1" or "0/1") then
                    if match and match~=i then return "conflict" end
                    match=i
                end
            end
        end
        if match then
            if seen[match] then return "conflict" end
            seen[match],complete[match]=true,done
        else unbound=true end
    end
    return unbound and "unknown" or "exact",complete
end
function AT.GetPaladinChargerEvidence(result,place,quest,status,arrival)
    local id=field(quest,"id")
    local p=id and dirs[id]
    if not p or field(place,"kind")~="dungeon" or field(place,"id")~=instances[p.instanceID].id
        or field(quest,"name")~=p.title or status~="held" and status~="ready" or invalid(result,id) then return end
    local guid,owner,race=identity(result,p)
    if not guid or not supported(id,p) then return end
    local c=current(result,id,p,guid,owner,race)
    local state={branch=p.branch,questID=id,canRoute=false,access="unverified",partyAccess="unverified",
        inside=field(arrival,"inside")==true and field(arrival,"instanceID")==p.instanceID and safe(nativeInside)==p.instanceID or false}
    local function step(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="paladin_charger_quest_scene",canRoute=false}
        return state
    end
    local bag=c.bag
    if p.instanceID==429 then
        state.note="Charger materials are for this quest, not dungeon access."
        if bag[1]==nil or bag[2]==nil then
            return step("verify","check_remaining","Check your carried Arcanite Barding and Manna-Enriched Horse Feed.")
        elseif bag[1]==false then
            if bag[2]==false then state.note="Ask "..p.donor.." in "..p.area.." about Manna-Enriched Horse Feed." end
            return step("barding","quest_preparation","Bring Arcanite Barding before seeking the Ancient Equine Spirit.")
        elseif bag[2]==false then
            return step("feed","quest_preparation","Ask "..p.donor.." in "..p.area.." about Manna-Enriched Horse Feed.",p.donor)
        elseif state.inside then
            return step("bless","quest_preparation",
                "Defeat Tendris Warpwood if needed. Feed the Ancient Equine Spirit, then give it the Arcanite Barding.",
                "Ancient Equine Spirit")
        else
            return step("bring","quest_preparation","Bring both items to Dire Maul for Tendris Warpwood and the Ancient Equine Spirit.")
        end
    end
    state.note="Check your "..p.scryer.." and Blessed Arcanite Barding before the Great Ossuary."
    local mode,done=finalProof(id,p)
    local ready=safe(C_QuestLog and C_QuestLog.ReadyForTurnIn,id)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    local credited=mode=="exact" and done[1] and done[2]
    local hasPending=done and (done[1]==false or done[2]==false)
    if mode=="conflict" then
        return step("sync","check_remaining","Check the two exact charger objectives before repeating or handing in the ritual.")
    end
    if bag[2]==false then
        return step("barding","quest_preparation","Check your missing Blessed Arcanite Barding. Raw Arcanite Barding does not count.")
    elseif bag[2]==nil or bag[1]==nil then
        return step("verify","check_remaining","Verify the "..p.soulName.." and Blessed Arcanite Barding before continuing.")
    elseif bag[1]==true then
        if canTurnIn and (credited or mode=="unknown" and not hasPending) then
            return step("handoff","turn_in","Give the "..p.soulName.." and Blessed Arcanite Barding to Darkreaver's Fallen Charger.",
                "Darkreaver's Fallen Charger")
        end
        return step("sync","check_remaining","Soul on hand. Don't summon again; check the quest and the Fallen Charger.")
    elseif canTurnIn or mode=="exact" and done[1] then
        return step("sync","check_remaining","Soul credit and carried items disagree. Don't summon again until you check the quest.")
    elseif bag[3]==false then
        return step("scryer","quest_preparation","Bring your "..p.scryer.." before attempting the Great Ossuary ritual.")
    elseif bag[3]==nil or mode~="exact" then
        return step("verify","check_remaining","Check your "..p.scryer.." and current soul objective before repeating a ritual.")
    elseif not state.inside then
        return step("bring_final","quest_preparation","Bring your "..p.scryer.." and Blessed Arcanite Barding to the Great Ossuary.")
    else
        return step("ritual","quest_preparation",
            "In the Great Ossuary basement, use your Scryer to summon the spirits, then defeat Darkreaver.",
            "Death Knight Darkreaver")
    end
end
