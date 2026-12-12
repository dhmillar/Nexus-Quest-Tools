local _,AT=...
-- Exact Forever 1.60.1.71139 IDs from native quest/creature observations.
-- Efficient Games data: https://efficient.games (CC BY 4.0).
-- These are personal quest states, not a timer, a route, a wing, or door proof.
local A,B,H,Y=5251,5262,5263,8945
local placeID="dungeon:stratholme"
local duke="Duke Nicholas Zverenhoff"
local profiles={
    [A]={title="The Archivist",level=55,
        req={{1,10811},{3,0}}, bits={{380141,10811,"monster","Archivist Galford"},{380142,176245,"object","Archive Burned"}},
        note="Defeating Galford and burning the archive are separate quest credits."},
    [B]={title="The Truth Comes Crashing Down",level=55,
        req={{2,13250}}, bits={{383121,13250,"item","Head of Balnazzar"}}, item=13250,starter=true,
        note="This is Balnazzar's head. Above and Beyond is a separate quest for Baron Rivendare's head."},
    [H]={title="Above and Beyond",level=55,
        req={{2,13251}}, bits={{383277,13251,"item","Head of Baron Rivendare"}}, item=13251,
        note="This quest needs Baron Rivendare's head, not the Head of Balnazzar or Ysida's rescue credit."},
    [Y]={title="Dead Man's Plea",level=58,
        req={{3,0}}, bits={{381321,16031,"rescue","Ysida freed"}},
        note="Baron Rivendare's defeat is not rescue credit. No countdown or door status is inferred."},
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
    local req=field(row,10)
    if field(row,9)~=p.title or field(row,1)~=p.level or field(row,3)~=2017 or not tableOK(req)
        or #req~=#p.req or safe(AT.ForeverDungeonForQuest,id,"Stratholme")~="Stratholme" then return end
    for i,need in ipairs(p.req) do
        if field(req[i],1)~=need[1] or field(req[i],2)~=need[2] or field(req[i],3)~=1 then return end
    end
    return true
end
local function identity(result,p)
    local guid,side,level=safe(UnitGUID,"player"),safe(UnitFactionGroup,"player"),safe(UnitLevel,"player")
    local locale=safe(GetLocale)
    if not tableOK(AT.char) or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or side~="Alliance" and side~="Horde" or locale~="enUS" and locale~="enGB"
        or type(level)~="number" or level%1~=0 or level<p.level or level~=field(result,"level") then return end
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
    if type(n)=="number" and n>=0 and n<=100000 and n%1==0 then return n>0 end
end
local cache=setmetatable({},{__mode="k"})
local function view(result,id,p,state,peek)
    local guid,owner,side=identity(result,p)
    if not guid then return end
    local byID=cache[result]
    local c=byID and byID[id]
    if c and c.guid==guid and c.owner==owner and c.side==side and c.state==state then return c end
    if peek or not supported(id,p) then return end
    if not byID then byID={};cache[result]=byID end
    c={guid=guid,owner=owner,side=side,state=state,item=carried(p.item)}
    byID[id]=c
    return c
end
function AT.CheckStratholmeQuestBagChange(result,id,state)
    local p=plain(id) and id and profiles[id]
    if not p or not p.item or invalid(result,id) then return false end
    local c=view(result,id,p,state,true)
    if not c then return false end
    local new=carried(p.item)
    if new==c.item then return false end
    c.item=new
    return true
end
local function kindMatches(kind,wanted)
    if wanted=="object" then return kind=="object" or kind=="event" or kind=="gameObject" or kind=="gameobject" end
    if wanted=="rescue" then return kind=="monster" or kind=="event" or kind=="object" end
    return kind==wanted
end
local function captionMatches(text,bit,done)
    local cap=bit[4]
    local amount=done and "1/1" or "0/1"
    return text==cap or text==cap..": "..amount or text==cap.." ("..amount..")"
        or bit[3]=="monster" and text==cap.." slain: "..amount
end
local function counters(id,p)
    local Q=C_QuestLog
    local rows=safe(Q and Q.GetQuestObjectives,id)
    local result={}
    if not tableOK(rows) or #rows==0 then return result end
    if #rows>#p.bits then return result,true end
    for _,row in ipairs(rows) do
        if not tableOK(row) then return result,true end
        local done=field(row,"finished")
        local n,total,kind=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"type")
        local tags,hasID={},false
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","itemID","itemId","creatureID","creatureId"}) do
            local v=row[key]
            if not plain(v) then return result,true end
            if v~=nil then tags[key]=v;hasID=true end
        end
        local matching,captionIndex
        for i,bit in ipairs(p.bits) do
            local caption=type(done)=="boolean" and captionMatches(field(row,"text"),bit,done)
            if caption then captionIndex=i end
            if kindMatches(kind,bit[3]) then
                local tagsAgree=true
                for key,v in pairs(tags) do
                    local expected=key:sub(1,9)=="objective" and bit[1] or bit[2]
                    if v~=expected or (key:sub(1,4)=="item" and bit[3]~="item")
                        or (key:sub(1,8)=="creature" and bit[3]~="monster" and bit[3]~="rescue") then
                        tagsAgree=false;break
                    end
                end
                if tagsAgree and (hasID or caption) then if matching then return result,true end;matching=i end
            end
        end
        if (hasID or captionIndex) and not matching or captionIndex and captionIndex~=matching then return result,true end
        if matching then
            if result[matching]~=nil or type(done)~="boolean" then return result,true end
            -- Some event rows carry only an authenticated boolean.
            local booleanOnly=p.bits[matching][3]~="item" and p.bits[matching][3]~="monster"
                and plain(row.numFulfilled) and plain(row.numRequired) and row.numFulfilled==nil and row.numRequired==nil
            if not booleanOnly and (total~=1 or n~=(done and 1 or 0)) then return result,true end
            result[matching]=done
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
function AT.GetStratholmeQuestEvidence(result,place,q,state)
    local id=field(q,"id")
    local p=id and profiles[id]
    if not p or field(place,"kind")~="dungeon" or field(place,"id")~=placeID or field(q,"name")~=p.title
        or not identity(result,p) or invalid(result,id) then return end
    local Q=C_QuestLog
    if state=="held" or state=="ready" then
        if safe(Q and Q.IsOnQuest,id)~=true then return end
    elseif state=="pickup" and p.starter then
        if safe(Q and Q.IsOnQuest,id)~=false or field(q,"journeyCarriedStartItem")~=p.item then return end
    elseif state=="locked" and id==H then
        if safe(Q and Q.IsOnQuest,id)~=false or safe(Q and Q.IsQuestFlaggedCompleted,B)~=false
            or not supported(B,profiles[B]) or not supported(id,p) then return end
    else return end
    local s={questID=id,state=state,inside=safe(nativeInstance)==329,note=p.note,access="unverified",canRoute=false}
    local function step(stage,kind,label,actor)
        s.stage=stage
        s.next={kind=kind,label=label,questID=id,actor=actor,evidenceKind="stratholme_quest_scene",canRoute=false}
        return s
    end
    if state=="locked" then
        return step("balnazzar_predecessor","prerequisite","Above and Beyond follows The Truth Comes Crashing Down. Check that earlier quest with "..duke..".",duke)
    end
    local c=p.item and view(result,id,p,state)
    if not (c or not p.item and supported(id,p)) then return end
    local count=c and c.item
    if state=="pickup" then
        if count==true then return step("head_starter","pick_up","Use the Head of Balnazzar in your bags to start The Truth Comes Crashing Down.") end
        return step("check_credit","check_remaining","Check for the exact Head of Balnazzar before starting this quest.")
    end
    local progress,conflict=counters(id,p)
    local ready=nativeReady(id)
    local anyPending,allCredited=false,true
    for i=1,#p.bits do
        if progress[i]==false then anyPending=true end
        if progress[i]~=true then allCredited=false end
    end
    local checkLabel="Check the current quest credit before repeating a completed step or leaving."
    if conflict or ((ready==true or state=="ready") and (ready==false or anyPending or p.item and count~=true)) then
        return step("check_credit","check_remaining",checkLabel)
    end
    if ready==true or (ready==nil and state=="ready" and allCredited) then
        if id==Y then
            return step("rescue_reward","turn_in","Ysida's rescue is ready. Check the current quest hand-in before leaving Stratholme.")
        end
        s.handoffMap=1423
        local deliver=p.item and ("Bring the "..p.bits[1][4].." to ") or "Report to "
        return step("duke_handoff","turn_in",deliver..duke.." in Eastern Plaguelands.",duke)
    end
    if id==A then
        if allCredited then return step("archive_credit","check_remaining","Both Archivist objectives are credited. Check the game's turn-in signal.") end
        if progress[1]==true then
            return step("archive_burn","quest_preparation",progress[2]==false and "Galford is credited. Burn the Scarlet Archive."
                or "Galford is credited. Check whether the Scarlet Archive still needs to be burned.")
        end
        if progress[2]==true then
            return step("archivist_kill","quest_preparation",progress[1]==false and "The archive is credited. Defeat Archivist Galford."
                or "The archive is credited. Check whether Archivist Galford still needs to be defeated.","Archivist Galford")
        end
        return step("archivist_both","quest_preparation","Defeat Archivist Galford and burn the Scarlet Archive in Stratholme.","Archivist Galford")
    end
    if id==Y then
        if progress[1]==true then return step("rescue_credit","check_remaining","Ysida rescue credited. Check the game's turn-in signal; don't repeat the fight.") end
        return step("rescue_ysida","quest_preparation","Rescue Ysida Harmon from Baron Rivendare. Check the separate Ysida freed objective.","Ysida Harmon")
    end
    if progress[1]==true or count==true then
        return step("check_credit","check_remaining","The exact head appears collected or credited. Verify the turn-in signal before leaving.")
    end
    if id==B then return step("balnazzar_head","quest_preparation","Recover the Head of Balnazzar in Stratholme.") end
    return step("rivendare_head","quest_preparation","Defeat Baron Rivendare and recover his head in Stratholme.","Baron Rivendare")
end
