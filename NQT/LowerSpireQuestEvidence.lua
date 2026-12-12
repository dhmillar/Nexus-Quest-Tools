local _,AT=...
-- Native WoW Forever 71139 quests (Efficient Games native observations; CC BY 4.0).
-- Blizzard Forever raids 24320506 explicitly places Warlord's Command in Lower Spire.
-- Instance #229 alone cannot identify the wing, floor, corpse, chest, route or current boss availability.
local W,B0,BH,RH,BA,RA=4903,4981,4982,4983,5001,5002
local placeID="dungeon:blackrock spire"
local profiles={
    [W]={name="Warlord's Command",side="Horde",items={12562},recipient="Warlord Goretooth",area="Kargath",map=1418,
        rows={{383256,9568,1,"Overlord Wyrmthalak",nil,"monster"},{383257,9196,1,"Highlord Omokk",nil,"monster"},
              {383258,9237,1,"War Master Voone",nil,"monster"},{383259,12562,1,"Important Blackrock Documents",nil,"item",1}},
        note="Lower Spire quest. Important Blackrock Documents are a separate objective, not guaranteed boss loot."},
    [B0]={name="Operative Bijou",side="Horde",rows={},note="Finding Bijou is a contact, not an escort or boss objective."},
    [BH]={name="Bijou's Belongings",side="Horde",items={12345},rows={{382588,12345,1,"Bijou's Belongings",nil,"item",1}},
        note="Bijou describes a stash on the bottom floor. That does not identify your current floor or the stash position."},
    [BA]={name="Bijou's Belongings",side="Alliance",allianceMask=true,items={12345},
        rows={{382556,12345,1,"Bijou's Belongings",nil,"item",1}},note="Return the belongings to Bijou before the separate Alliance courier step."},
    [RH]={name="Bijou's Reconnaissance Report",side="Horde",items={12652},starter=12652,
        rows={{382420,12652,1,"Bijou's Reconnaissance Report",nil,"item",1}},
        recipient="Grandmaster Lexlort",area="Kargath",map=1418,
        note="This Horde report goes to Lexlort in Kargath. It isn't the Alliance information for Marshal Maxwell."},
    [RA]={name="Message to Maxwell",side="Alliance",items={12770},starter=12770,
        rows={{382735,12770,1,"Bijou's Information",nil,"item",1}},
        recipient="Marshal Maxwell",area="the Burning Steppes",map=1428,
        note="This Alliance information goes to Maxwell in the Burning Steppes, not back into the dungeon or to Lexlort."},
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
    local mask=p.allianceMask and "55155555b1354c4d" or "ffffffffffffffff"
    if field(row,9)~=p.name or field(row,1)~=55 or field(row,3)~=1583 or field(row,5)~=mask
        or not tableOK(req) or #req~=#p.rows
        or safe(AT.ForeverDungeonForQuest,id,"Blackrock Spire")~="Blackrock Spire" then return end
    -- The compact catalog's item ordering is checked independently from the
    -- live quest log. Native rows are matched by ID/label, never by position.
    for i,o in ipairs(p.rows) do
        if field(req[i],1)~=(o[6]=="monster" and 1 or 2) or field(req[i],2)~=o[2] or field(req[i],3)~=o[3] then return end
    end
    return true
end
local function identity(result,p)
    local guid,side,level=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(UnitLevel,"player")
    local locale=safe(GetLocale)
    if not tableOK(AT.char) or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or side~=p.side or (locale~="enUS" and locale~="enGB")
        or not whole(level,60) or level<55 or level~=field(result,"level") then return end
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
function AT.CheckLowerSpireQuestBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or not p.items or invalid(result,id) then return false end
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
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
            local v=row[key]
            if not plain(v) then return result,true end
            if v~=nil then ids[key]=v;hasID=true end
        end
        local found,byName
        for i,o in ipairs(p.rows)do
            local name=field(row,"text")
            local named=caption(name,o[4],n,o[3]) or caption(name,o[5],n,o[3])
                or (o[6]=="monster" and whole(n,1) and name==o[4].." slain: "..n.."/1")
            if named then byName=i end
            if field(row,"type")==o[6] then
                local agrees=true
                for key,v in pairs(ids)do
                    if v~=(key:sub(1,9)=="objective" and o[1] or o[2])
                        or (key:sub(1,4)=="item" and o[6]~="item")
                        or (key:sub(1,8)=="creature" and o[6]~="monster") then agrees=false;break end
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
function AT.GetLowerSpireQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"id")~=placeID or field(place,"kind")~="dungeon" or field(q,"name")~=p.name
        or not identity(result,p) or invalid(result,id) then return end
    local Q=C_QuestLog
    local on=safe(Q and Q.IsOnQuest,id)
    if state=="held" or state=="ready" then
        if on~=true then return end
    elseif p.starter and (state=="pickup" or state=="scout") then
        if on~=false or field(q,"journeyCarriedStartItem")~=p.starter then return end
    else return end
    local s={questID=id,state=state,inSpire=safe(nativeInstance)==229,wing="unverified",access="unverified",canRoute=false,note=p.note}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,actor=actor,questID=id,evidenceKind="lower-spire-quest-scene",canRoute=false}
        return s
    end
    if id==B0 then
        if not supported(id,p) then return end
        if nativeReady(id)==true then return step("bijou_ready","turn_in","Speak with Bijou inside Blackrock Spire about her assignment.","Bijou") end
        if state=="ready" then return step("check_credit","check_remaining","Check the current Bijou contact completion before leaving.") end
        return step("find_bijou","quest_preparation","Find Bijou inside Blackrock Spire and ask what happened to her.","Bijou")
    end
    local c=cacheView(result,id,p,state)
    if not c then return end
    if state=="pickup" or state=="scout" then
        if state=="pickup" and c.items[1] and c.items[1]>=1 and safe(AT.RecheckLevelGuideCarriedStarter,id,p.starter)==true then
            return step("report_start","pick_up","Use "..p.rows[1][4].." in your bags. The next hand-in is outside Blackrock Spire.")
        end
        return step("starter_unconfirmed","check_remaining","Check the actual quest offer on this report. A different faction's document is not proof.")
    end
    local progress,conflict=counters(id,p)
    local ready=nativeReady(id)
    local pending,allCredited,allCarried=false,true,true
    for i,o in ipairs(p.rows)do
        if progress[i]==0 then pending=true end
        if progress[i]~=1 then allCredited=false end
        if o[7] and (not c.items[o[7]] or c.items[o[7]]<1) then allCarried=false end
    end
    if conflict or ((ready==true or state=="ready") and (ready==false or pending or not allCarried)) then
        return step("check_credit","check_remaining","Verify the exact quest credit before leaving or repeating an objective.")
    end
    if ready==true or (ready==nil and state=="ready" and allCredited) then
        if id==BH or id==BA then return step("belongings_handoff","turn_in","Return the belongings to Bijou inside Blackrock Spire.","Bijou") end
        s.handoffMap=p.map
        local verb=id==W and "Report to " or ("Bring "..p.rows[1][4].." to ")
        return step("outside_handoff","turn_in",verb..p.recipient.." in "..p.area..".",p.recipient)
    end
    if allCredited or (id~=W and allCarried) then
        return step("check_credit","check_remaining","The objective looks collected or credited. Check the game's turn-in signal.")
    end
    if id==W then
        local mobs,unknown={},false
        for i=1,3 do
            if progress[i]==0 then mobs[#mobs+1]=p.rows[i][4]
            elseif progress[i]~=1 then unknown=true end
        end
        local doc=c.items[1]
        local needed=progress[4]==0 and doc==0
        local docUnknown=progress[4]~=1 and not needed
        if #mobs==0 and not unknown and needed then
            return step("find_documents","quest_preparation","All three bosses are credited. Recover the Important Blackrock Documents in Lower Blackrock Spire.")
        end
        if #mobs==0 and not needed then
            local label=unknown and "Check the three named Lower Spire boss objectives; their exact credit is unavailable."
                or "The bosses are credited. Verify the Documents item and the game's turn-in status."
            return step("check_credit","check_remaining",label)
        end
        local text=#mobs>0 and ("Lower Spire bosses remaining: "..table.concat(mobs,", ")..".") or "Check remaining boss credit in Lower Spire."
        if needed then text=text.." Documents still needed."
        elseif docUnknown then text=text.." Check the Documents." end
        return step("command_remaining","quest_preparation",text,#mobs==1 and mobs[1] or nil)
    end
    if id==BH then
        return step("belongings_horde","quest_preparation","Look for Bijou's Belongings on the bottom floor she describes in Blackrock Spire.")
    end
    if id==BA then
        return step("belongings_alliance","quest_preparation","Find Bijou's Belongings inside Blackrock Spire and bring them back to her.")
    end
    return step("report_item_missing","check_remaining","Check for the exact courier document from Bijou before traveling to the outdoor recipient.")
end
