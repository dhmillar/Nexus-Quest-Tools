local _,AT=...
-- WoW Forever 1.60.1.71139: deliberate separation of Marvon's
-- token, the altar light puzzle, the Druid vine, and Hakkar's rite.
-- Native objectives do not expose floor geometry, ritual state, or order.
local placeID,instanceID="dungeon:sunken temple",109
local T,P,V,H=3446,3447,9053,3528
local circle,vine,empty,filled=10466,22444,10465,10662
local paths={
    [T]={name="Into the Depths",minimum=46,obj=382578,item=circle,items={circle}},
    [P]={name="Secret of the Circle",minimum=46},
    [V]={name="A Better Ingredient",minimum=50,obj=384888,item=vine,items={vine},
        label="Putrid Vine",recipient="Torwa Pathfinder",area="Un'Goro Crater"},
    [H]={name="The God Hakkar",minimum=40,obj=382655,item=filled,items={filled,empty},
        label="Filled Egg of Hakkar",recipient="Yeh'kinya",area="Tanaris"},
}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tableOK(v) return plain(v) and type(v)=="table" end
local function f(v,k) if tableOK(v) and k~=nil and plain(v[k]) then return v[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
local function whole(n)
    return plain(n) and type(n)=="number" and n>=0 and n<=100000 and n%1==0
end
local function supported(id,p)
    local row=f(AT.ForeverLevelGuideQuests,id)
    local req=f(row,10)
    if f(row,9)~=p.name or f(row,1)~=p.minimum or not tableOK(req)
        or safe(AT.ForeverDungeonForQuest,id,"Sunken Temple")~="Sunken Temple" then return end
    if id==P then
        return #req==0 and f(f(AT.ForeverQuestItemOrigins,10773),id)==1
    end
    if #req~=1 or f(req[1],1)~=2 or f(req[1],2)~=p.item or f(req[1],3)~=1 then return end
    if id==T then return f(f(AT.ForeverQuestItemOrigins,circle),id)==2 end
    if id==H then return f(f(AT.ForeverQuestItemOrigins,empty),id)==2 end
    return f(f(f(AT.QuestMobData,"creatures"),8580),1)=="Atal'alarion"
end
local function nativeClass() if UnitClass then return select(3,UnitClass("player")) end end
local function identity(result,id,p)
    local guid,owner,level=safe(UnitGUID,"player"),AT.char,safe(UnitLevel,"player")
    local faction,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if not tableOK(result) or type(guid)~="string" or guid=="" or not tableOK(owner)
        or faction~="Alliance" and faction~="Horde" or locale~="enUS" and locale~="enGB"
        or not whole(level) or level<p.minimum or level~=f(result,"level")
        or id==V and safe(nativeClass)~=11 then return end
    return guid,owner,faction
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
    if whole(n) then return n>0 end
end
local function inventory(p)
    local bag={}
    for i,id in ipairs(p.items or {}) do bag[i]=carried(id) end
    return bag
end
local cache=setmetatable({},{__mode="k"})
local function view(result,id,p,onlyCached)
    local guid,owner,faction=identity(result,id,p)
    if not guid then return end
    local byID=cache[result]
    local c=byID and byID[id]
    if c and c.guid==guid and c.owner==owner and c.faction==faction then return c end
    if onlyCached or not supported(id,p) then return end
    if not byID then byID={};cache[result]=byID end
    c={guid=guid,owner=owner,faction=faction,bag=inventory(p)}
    byID[id]=c
    return c
end
function AT.CheckSunkenAltarBagChange(result,id)
    local p=plain(id) and paths[id]
    if not p or not p.items or invalid(result,id) then return false end
    local c=view(result,id,p,true)
    if not c then return false end
    local current,changed=inventory(p),false
    for i=1,#p.items do if current[i]~=c.bag[i] then changed=true end end
    c.bag=current
    return changed
end
local function objective(id,p)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not tableOK(rows) or #rows==0 then return "unknown" end
    local r=rows[1]
    if #rows~=1 or not tableOK(r) then return "conflict" end
    local proof
    for _,k in ipairs({{"objectiveID",p.obj},{"objectiveId",p.obj},{"itemID",p.item},{"itemId",p.item},
        {"objectID",p.item},{"objectId",p.item}}) do
        local v=r[k[1]]
        if not plain(v) then return "conflict" end
        if v~=nil then
            if v~=k[2] then return "conflict" end
            proof=true
        end
    end
    local done,n,total=f(r,"finished"),f(r,"numFulfilled"),f(r,"numRequired")
    if f(r,"type")~="item" or type(done)~="boolean" or total~=1 or n~=(done and 1 or 0) then return "conflict" end
    local caption=f(r,"text")
    if caption==p.label or caption==p.label..": "..(done and "1/1" or "0/1") then proof=true end
    if not proof then return done and "unknown" or "unbound_pending" end
    return done and "credited" or "pending"
end
function AT.GetSunkenAltarEvidence(result,place,q,status)
    local id=f(q,"id")
    local p=id and paths[id]
    if not p or f(place,"kind")~="dungeon" or f(place,"id")~=placeID or f(q,"name")~=p.name
        or status~="held" and status~="ready" or invalid(result,id) then return end
    local c=view(result,id,p)
    if not c then return end
    local inside=safe(nativeInstance)==instanceID
    local state={questID=id,inside=inside,access="unverified",puzzle="unverified",ritual="unverified",canRoute=false,
        note="Optional quest scene, not a dungeon entrance requirement."}
    local function step(stage,kind,label,actor)
        state.stage=stage
        state.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="sunken_temple_quest_scene",canRoute=false}
        return state
    end
    local Q=C_QuestLog
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local canTurnIn=ready==true or ready==1 or ready==nil and status=="ready"
    local item=c.bag[1]
    if id==T then
        state.note="Carrying the token doesn't verify the separate statue puzzle or its availability."
        if item==true then
            return inside and step("altar","quest_preparation","Take the Atal'ai Stone Circle to the altar beneath the six serpent-statue balconies.","Altar of Hakkar")
                or step("bring_token","quest_preparation","Bring the Atal'ai Stone Circle to the Altar of Hakkar in Sunken Temple.","Altar of Hakkar")
        end
        return step(item==false and "token_missing" or "token_unknown","check_remaining","Check your Atal'ai Stone Circle before attempting the altar delivery.")
    end
    if id==P then
        state.note="Follow what the altar shows. Statue order and activation state are not verified."
        if canTurnIn then state.stage="puzzle_ready";return state end -- preserve any independent native reward point
        return step("puzzle","quest_preparation","Read the altar lights and follow their clues across the six serpent statues.","Altar of Hakkar")
    end
    local credit=objective(id,p)
    if credit=="conflict" then
        return step("sync","check_remaining","Check the "..p.label.." and the exact quest objective before attempting the turn-in.")
    elseif item==true then
        if canTurnIn and (credit=="credited" or credit=="unknown") then
            return step("handoff","turn_in","Bring the "..p.label.." to "..p.recipient.." in "..p.area..".",p.recipient)
        end
        return step("sync","check_remaining",p.label.." on hand. Check the quest log; don't repeat the altar scene.")
    elseif canTurnIn or credit=="credited" then
        return step("sync","check_remaining","Check the "..p.label.." in your bags. Do not restart based on a stale quest marker.")
    elseif item==nil then
        return step("item_unknown","check_remaining","Check whether you already have the "..p.label.." before restarting.")
    end
    if id==V then
        state.note="Does not verify the statue order or whether the altar guardian is already active."
        return step("guardian","quest_preparation","Resolve the altar at the bottom of Sunken Temple, then recover the Putrid Vine from Atal'alarion.","Atal'alarion")
    end
    if c.bag[2]==true then
        if inside then state.note="Collect Hakkari blood from the bloodrinkers. The current flame and ritual states are not verified." end
        return inside and step("ritual","quest_preparation",
            "Use the Egg if needed. Douse the flames with Hakkari blood, then defeat the Avatar and capture its essence.")
            or step("bring_egg","quest_preparation","Bring the empty Egg of Hakkar to the Sanctum of the Fallen God.")
    elseif inside then
        return step("check_ritual","check_remaining","Check whether the Sanctum ritual is already underway; the empty Egg of Hakkar isn't verified in your bags.")
    end
    return step(c.bag[2]==false and "egg_missing" or "egg_unknown","check_remaining","Check for the empty Egg of Hakkar before heading in. The earlier Ancient Egg is a separate item.")
end
