local _,AT=...
local cache,pending={},{}
local LAST_KNOWN_SECONDS=45
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function is(v,t) return ordinary(v) and type(v)==t end
local function field(t,k)
    if is(t,"table") then local v=t[k];if ordinary(v) then return v end end
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function number(v)
    return is(v,"number") and v>=0 and v<math.huge
end
-- A native After request that throws, refuses, returns an opaque value or
-- calls before acceptance cannot own a later party callback.
local function armAfter(delay,callback)
    if not C_Timer or type(C_Timer.After)~="function" then return false end
    local accepted,premature,consumed
    local ok,result=pcall(C_Timer.After,delay,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed then return end
        consumed=true;callback()
    end)
    accepted=ok and ordinary(result) and result~=false and not premature
    return accepted
end
local function eq(a,v)
    return ordinary(a) and a==v
end
-- Reuse the accessors, never the native values. Every read still runs
-- under its own pcall with the original ordinary-value checks.
local function chatMember(name)
    return C_ChatInfo and C_ChatInfo[name]
end
local function checkedMember(row,key)
    return row[key]
end
-- The current Forever native APIs expose two ordinary, non-nil chat
-- security states. A restricted or unreadable state must not initiate an
-- outgoing request. Older clients without these APIs keep only their
-- existing native send path; the native client still owns enforcement.
local function chatGateOpen(name)
    if not ordinary(C_ChatInfo) or (C_ChatInfo~=nil and type(C_ChatInfo)~="table") then return false end
    local ok,gate=pcall(chatMember,name)
    if not ok or not ordinary(gate) then return false end
    if type(gate)=="function" then return eq(call(gate),false) end
    if gate~=nil then return false end
    local version,build=call(GetBuildInfo)
    return not (eq(version,"1.60.1") and (eq(build,"71619") or eq(build,71619)))
end
local function outgoingOpen()
    return chatGateOpen("AreOutgoingAddonChatMessagesRestricted") and chatGateOpen("InChatMessagingLockdown")
end
local function progressEnabled()
    return not AT.db or (AT.db.enabled~=false and AT.db.questPartyProgress~=false)
end
function AT.IsQuestPartyProgressActive()
    return progressEnabled() and eq(call(IsInGroup),true) and eq(call(IsInRaid),false)
end

local function partyRoster(storage)
    if not AT.IsQuestPartyProgressActive() then return {} end
    local count=call(GetNumSubgroupMembers)
    if not number(count) then return {} end
    local roster,used=storage or {},0
    for i=1,math.min(count,4) do
        local unit="party"..i
        local guid=call(UnitGUID,unit)
        local name=call(GetUnitName,unit,true)
        if not is(name,"string") then name=call(UnitName,unit) end
        if is(guid,"string") and is(name,"string") and guid~="" and name~="" then
            local connected=call(UnitIsConnected,unit)
            used=used+1
            local member=roster[used]
            if member then
                member.unit,member.guid,member.name=unit,guid,name
                member.offline,member.connected=eq(connected,false),eq(connected,true)
            else
                roster[used]={unit=unit,guid=guid,name=name,offline=eq(connected,false),connected=eq(connected,true)}
            end
        end
    end
    for i=used+1,#roster do roster[i]=nil end
    return roster
end

local function plain(v)
    if not is(v,"string") then return end
    return v:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$")
end

-- Some native tooltip rows report their progress in the displayed columns.
-- Only accept an unambiguous integer current/total on a typed quest objective.
local function objective(line,countsOnly)
    local current,total=field(line,"numFulfilled"),field(line,"numRequired")
    -- Numeric sync packets never consume a description. Only skip text
    -- after validating the counts, preserving the ambiguous-row fallback.
    local counted=number(current) and number(total) and total>0 and current<=total
    if countsOnly and counted then return current,total end
    local desc=plain(field(line,"leftText")) or plain(field(line,"text"))
    if counted then
        return current,total,desc
    end
    local right=plain(field(line,"rightText"))
    local label,a,b
    if right then a,b=right:match("^(%d+)%s*/%s*(%d+)$") end
    local la,lb
    if desc then
        label,la,lb=desc:match("^(.-)%s*%((%d+)%s*/%s*(%d+)%)$")
        if not la then label,la,lb=desc:match("^(.-)[%s:](%d+)%s*/%s*(%d+)$") end
        if not la then la,lb=desc:match("^(%d+)%s*/%s*(%d+)$");if la then label="" end end
        if label and (label:find("%d%s*/%s*%d") or label:find("/%s*$")) then return end
    end
    if a and la and (tonumber(a)~=tonumber(la) or tonumber(b)~=tonumber(lb)) then return end
    current,total=tonumber(a or la),tonumber(b or lb)
    if number(current) and number(total) and total>0 and current<=total then
        if la then desc=label:gsub("[%s:(]+$","") end
        return current,total,desc
    end
end

local function readyLine(line)
    -- Blizzard emits Ready for turn-in as a QuestObjective without numeric
    -- fields. Honor the exact status, not its color or arbitrary green text.
    if number(field(line,"numRequired")) or number(field(line,"numFulfilled"))
        or number(field(line,"progressBarPercent")) then return false end
    local function status(value)
        local text=plain(value)
        if not text then return end
        text=text:gsub("|[TA].-|[ta]",""):gsub("^%s*✓%s*",""):gsub("^%s*✔%s*",""):gsub("^%s+",""):gsub("%s+$","")
        return text:lower()
    end
    local text=status(field(line,"leftText")) or status(field(line,"text"))
    if not text or text=="" then return false end
    return text=="ready for turn-in"
        or text==status(_G.QUEST_READY_FOR_TURN_IN)
        or text==status(_G.QUEST_OBJECTIVES_COMPLETE)
end

local function parse(qid,index,checkOmission)
    local types=Enum and Enum.TooltipDataLineType
    if not types or not C_TooltipInfo then return {} end
    local byGUID,byName=index.byGUID,index.byName
    -- Use the same mode as the stock hover and ignore the local row by GUID.
    local myGUID=call(UnitGUID,"player")
    local tooltip=C_TooltipInfo
    local reader=field(tooltip,"GetQuestPartyProgress")
    local data=call(reader,qid,false,false)
    local stableProvider=ordinary(C_TooltipInfo) and rawequal(tooltip,C_TooltipInfo)
        and type(reader)=="function" and rawequal(reader,field(tooltip,"GetQuestPartyProgress"))
    local lines=field(data,"lines")
    local parsed,active={},nil
    if not is(lines,"table") then return parsed end
    local sameQuest=true -- response already scoped to this quest ID
    local exactQuest=true
    local omission=checkOmission and #lines>0 and #lines<=160 and is(myGUID,"string") and myGUID~=""
    local exactActor,liveCount
    for i=1,math.min(#lines,160) do
        local line=lines[i]
        local kind=field(line,"type")
        -- A missing row means nothing if another row's identity or quest
        -- could be hidden. Prove the scope during the existing pass.
        if omission then
            if not number(kind) then omission=false
            elseif kind==types.QuestTitle then
                local id=line.id
                if not ordinary(id) or (id~=nil and id~=qid) then omission=false end
                exactActor=nil
            elseif kind==types.QuestPlayer then
                local guid=field(line,"guid")
                if not is(guid,"string") or guid=="" then omission=false
                else exactActor=guid==myGUID or byGUID[guid] and byGUID[guid].connected end
            elseif kind==types.QuestObjective then
                if exactActor and not liveCount then
                    local current,total=field(line,"numFulfilled"),field(line,"numRequired")
                    liveCount=number(current) and number(total) and total>0 and current<=total and current%1==0 and total%1==0
                end
            end
        end
        if kind==nil then active=nil
        else
            if kind==types.QuestTitle then
                local namedID=field(line,"id")
                sameQuest=namedID==nil or namedID==qid
                exactQuest=ordinary(line.id) and sameQuest
                active=nil
            elseif kind==types.QuestPlayer then
                local guid=field(line,"guid")
                active=nil
                local member
                if is(guid,"string") and guid~="" then
                    member=byGUID[guid]
                elseif not is(myGUID,"string") or not eq(field(line,"guid"),myGUID) then
                    local name=plain(field(line,"leftText"))
                    if name then member=byName[name] end
                end
                if sameQuest and member then
                    local previous=parsed[member.guid]
                    active=previous or {counts={},hasUnknown=false}
                    -- Name-only, opaque or duplicate actor rows are still
                    -- display context, never exact objective identity.
                    active.exactActor=not previous and stableProvider and exactQuest
                        and is(guid,"string") and guid==member.guid or false
                    active.nativeTooltip,active.nativeReader=tooltip,reader
                    parsed[member.guid]=active
                end
            elseif sameQuest and kind==types.QuestObjective and active then
                local current,total,desc=objective(line)
                -- An unreadable numeric field is not permission to use its
                -- rendered text as proof that a completed count regressed.
                if not ordinary(line.numFulfilled) or not ordinary(line.numRequired)
                    or not ordinary(line.leftText) or not ordinary(line.rightText) then active.opaqueCount=true end
                if readyLine(line) then
                    active.ready=true
                elseif number(current) and number(total) and total>0 and current<=total then
                    active.counts[#active.counts+1]={current=current,total=total,desc=is(desc,"string") and desc or nil}
                    if current<total then active.needs=true end
                else
                    active.hasUnknown=true
                end
            end
        end
    end
    if active and #lines>160 then active.hasUnknown=true end
    return parsed,omission and liveCount
end


local PREFIX="NQTQuestState1"
local remote,outbound,departed={},{},{}
local nativeDone,waitingForNativeReset={},{}
local sharedScope
local localWatchState,localWatchDirty
-- Only an already published, exact ordinary visible held row may later
-- contribute from a collapsed, unwatched log. The FIFO is session/party/
-- provider-owned and never enumerates unknown or historical quest IDs.
local localPublishedHeld
local function forgetPublishedHeld(qid)
    local state=localPublishedHeld
    if not state or not state.ids[qid] then return end
    state.ids[qid]=nil
    for i,id in ipairs(state.order) do if id==qid then table.remove(state.order,i);break end end
end
local sentFor,queuedRefresh,queuedBagScan,queuedCompleteScan,refreshDirty
local refreshQuestIDs,refreshDelay={},0
local syncFrame,syncControls,syncRunning,nativeSetting,syncCanChat
local syncAccepted,syncRetry,lastSyncCheck={},{},nil
local syncSubscriptions
local syncControlEvents={"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"}
local syncNativeEvents={"UNIT_QUEST_LOG_CHANGED"}
local syncWorkEvents={"CHAT_MSG_ADDON","QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE","QUEST_WATCH_LIST_CHANGED","BAG_UPDATE_DELAYED",
    "QUEST_COMPLETE","QUEST_TURNED_IN","QUEST_REMOVED","QUEST_ACCEPTED"}
local function questID(v) return number(v) and v>0 and v<=99999999 and v%1==0 end

local function groupChannel()
    if not AT.IsQuestPartyProgressActive() then return end
    if LE_PARTY_CATEGORY_INSTANCE then
        local instance=call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)
        if eq(instance,true) then return "INSTANCE_CHAT" end
        if not eq(instance,false) then return end
    end
    return "PARTY"
end

-- A packet belongs to the exact current ordinary party audience and
-- profile. Never carry a positive progress receipt into another group.
local function sharedRosterScope(roster,channel)
    local keys={}
    for _,m in ipairs(roster) do if m.connected then keys[#keys+1]=m.guid end end
    table.sort(keys)
    local signature=(channel or "?").."|"..table.concat(keys,"|")
    local owner,profile=AT.char,AT.db
    local valid=ordinary(owner) and ordinary(profile)
    if not valid or not sharedScope or sharedScope.signature~=signature
        or not rawequal(owner,sharedScope.owner) or not rawequal(profile,sharedScope.profile) then
        remote,nativeDone,waitingForNativeReset,cache,pending={},{},{},{},{}
        localPublishedHeld=nil
        queuedRefresh,refreshDirty=nil,nil;refreshQuestIDs,refreshDelay={},0
        local connected={}
        for _,guid in ipairs(keys) do connected[guid]=true end
        sharedScope=valid and {signature=signature,owner=owner,profile=profile,channel=channel,connected=connected,online=#keys} or nil
    end
    return channel and valid and signature or nil
end

local function senderKey(name,realm)
    if not is(name,"string") or name=="" then return end
    if not name:find("-",1,true) then
        if not is(realm,"string") or realm=="" then realm=call(GetNormalizedRealmName) end
        if is(realm,"string") and realm~="" then name=name.."-"..realm end
    end
    return name:gsub("%s",""):lower()
end

local function scanTicket(delay)
    local now=call(GetTime)
    return {delay=delay,expires=number(now) and now+delay+.6 or nil}
end
local function ticketAlive(ticket)
    if not ticket then return false end
    local now=call(GetTime)
    if not number(now) then return true end
    if not ticket.expires then ticket.expires=now+ticket.delay+.6;return true end
    return now<ticket.expires
end
local function refreshAfterMessage(quests,delay)
    refreshDirty=true
    if quests then
        local n=0;for _ in pairs(refreshQuestIDs) do n=n+1 end
        for qid in pairs(quests) do
            if questID(qid) and not refreshQuestIDs[qid] and n<128 then refreshQuestIDs[qid]=true;n=n+1 end
        end
    end
    refreshDelay=math.max(refreshDelay,delay or 0)
    if ticketAlive(queuedRefresh) and queuedRefresh.delay>=refreshDelay then return end
    local ticket=scanTicket(refreshDelay)
    queuedRefresh=ticket
    local function refresh()
        if queuedRefresh~=ticket then return end
        local involved=refreshQuestIDs
        queuedRefresh,refreshDirty=nil,nil;refreshQuestIDs,refreshDelay={},0
        -- A HUD read between the synchronous native event and the
        -- deferred publication must not keep the previous native row.
        for qid in pairs(involved) do cache[qid]=nil end
        if AT.IsQuestPartyProgressActive() and AT.RefreshQuestHUD
            and call(AT.QueueQuestHUDPartyRefresh)~=true then AT.RefreshQuestHUD() end
    end
    if C_Timer and type(C_Timer.After)=="function" then
        if not armAfter(ticket.delay,refresh) and queuedRefresh==ticket then queuedRefresh=nil end
    else refresh() end
end

local function activeSync()
    return AT.IsQuestPartyProgressActive()
end

-- P carries only objective slots and counts; never send names or chat text.
local function decodeProgress(payload)
    local raw,partial,needs,entries=payload:match("^P:(%d+):([01])([01]):([%d/,]+)$")
    local qid=tonumber(raw)
    if not questID(qid) then return end
    local counts,previous={},0
    for index,a,b in entries:gmatch("(%d+)/(%d+)/(%d+),") do
        index,a,b=tonumber(index),tonumber(a),tonumber(b)
        if index<=previous or index>12 or b<1 or b>100000 or a>b or (a<b and needs=="0") then return end
        counts[#counts+1]={index=index,current=a,total=b}
        previous=index
    end
    if #counts==0 then return end
    local canonical={}
    for i,o in ipairs(counts) do canonical[i]=o.index.."/"..o.current.."/"..o.total.."," end
    if table.concat(canonical)~=entries then return end
    return qid,{counts=counts,hasUnknown=partial=="1",needs=needs=="1"}
end

local function completeReport(data)
    return data and not data.needs and not data.hasUnknown and #data.counts>0
end

local function coversSharedObjectives(data,shared)
    if not completeReport(data) or #data.counts<#shared.counts then return false end
    if shared.hasUnknown and #data.counts<=#shared.counts then return false end
    local fullButPending=shared.needs
    for _,o in ipairs(shared.counts) do
        local row=data.counts[o.index]
        if not row or row.total~=o.total then return false end
        if o.current<o.total then fullButPending=false end
    end
    -- The sender can know an objective is unfinished after every reported
    -- counter fills. More full numbers are not an explicit Ready status.
    return not fullButPending
end

local function receive(payload,channel,sender)
    local ownChannel=groupChannel()
    if not ownChannel or not activeSync() or not is(payload,"string") or #payload>220 or not eq(channel,ownChannel) then return end
    local state,raw=payload:match("^([DLO]):(%d+)$")
    local qid=tonumber(raw)
    if not state then qid,state=decodeProgress(payload) end
    if not state or not questID(qid) then return end
    local incoming=senderKey(sender)
    if not incoming then return end
    local roster=partyRoster()
    if not sharedRosterScope(roster,ownChannel) then return end
    local receiptScope=sharedScope
    local match
    for _,member in ipairs(roster) do
        local name,realm=call(UnitFullName,member.unit)
        local exactName=is(name,"string") and name
        if not exactName and UnitFullName==nil and is(member.name,"string") and member.name:find("-",1,true) then exactName=member.name end
        if member.connected and exactName and ordinary(realm)
            and (realm==nil or is(realm,"string")) and senderKey(exactName,realm)==incoming then
            if match then return end
            match=member
        end
    end
    if not match or groupChannel()~=ownChannel or not eq(call(UnitGUID,match.unit),match.guid)
        or not eq(call(UnitIsConnected,match.unit),true) or not receiptScope or receiptScope~=sharedScope
        or not ordinary(AT.char) or not ordinary(AT.db) or not rawequal(AT.char,receiptScope.owner)
        or not rawequal(AT.db,receiptScope.profile) then return end
    local guid=match.guid
    local states=remote[guid]
    local previous=states and states[qid]
    if is(state,"table") then
        local clock=GetTime
        local now=call(clock)
        if not number(now) or not ordinary(GetTime) or not rawequal(clock,GetTime) then return end
        if is(previous,"table") and previous.wire==payload
            and number(previous.at) and now>=previous.at and now-previous.at<=LAST_KNOWN_SECONDS then
            local same=#previous.counts==#state.counts
            for i,o in ipairs(state.counts) do
                local old=previous.counts[i]
                if not old or old.index~=o.index or old.total~=o.total or old.current~=o.current then same=false;break end
            end
            if same then return end
        end
        state.wire=payload;state.at=now;state.channel=ownChannel
        state.owner,state.profile,state.clock=AT.char,AT.db,clock
        state.groupReader,state.guidReader,state.connectionReader=IsInGroup,UnitGUID,UnitIsConnected
        -- The first native observation is a baseline, not permission to
        -- override this newer peer message with a possibly old tooltip.
    end
    local seenDone=nativeDone[guid]
    if state=="O" or is(state,"table") then
        -- Explicit restart/regression beats a completed native snapshot from the previous pass.
        if previous=="D" or previous=="L" or (seenDone and seenDone[qid]) then
            if not waitingForNativeReset[guid] then waitingForNativeReset[guid]={} end
            waitingForNativeReset[guid][qid]=true
        end
        if seenDone then seenDone[qid]=nil end
    end
    if state=="O" then
        if states then states[qid]=nil end
    else
        if not states then states={};remote[guid]=states end
        if states[qid]==nil then
            local n=0;for _ in pairs(states) do n=n+1 end
            if n>=128 then return end
        end
        states[qid]=state
    end
    if pending[qid] then pending[qid][guid]=nil end
    cache[qid]=nil
    refreshAfterMessage({[qid]=true})
end

local function announce(qid,state,progress,valid)
    if not questID(qid) then return end
    local payload=state..":"..qid..(progress and (":"..progress) or "")
    -- An exact duplicate cannot send. Keep the second check after
    -- sampling the channel in case that read re-enters group handling.
    if #payload>220 or outbound[qid]==payload then return end
    local channel=groupChannel()
    if not channel or outbound[qid]==payload then return end
    local send=field(C_ChatInfo,"SendAddonMessage")
    if type(send)~="function" or groupChannel()~=channel or not outgoingOpen() then return end
    if valid and (call(valid)~=true or groupChannel()~=channel or not outgoingOpen() or field(C_ChatInfo,"SendAddonMessage")~=send) then return end
    local result=call(send,PREFIX,payload,channel)
    local success=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success
    if eq(result,true) or eq(result,0) or (success~=nil and eq(result,success)) then outbound[qid]=payload;return true end
end

local function encodeProgress(objectives)
    if not is(objectives,"table") then return end
    local first,counts,partial,needs=nil,nil,#objectives>12,false
    for i=1,math.min(#objectives,12) do
        local entry=objectives[i]
        local current,total=objective(entry,true)
        if eq(field(entry,"finished"),false) then needs=true end
        if number(current) and number(total) and current%1==0 and total%1==0 and total<=100000 then
            local part=i.."/"..current.."/"..total..","
            if first then
                counts=counts or {first}
                counts[#counts+1]=part
            else first=part end
            if current<total then needs=true end
        else
            partial=true
        end
    end
    if first then return (partial and "1" or "0")..(needs and "1" or "0")..":"..(counts and table.concat(counts) or first) end
end

local function rosterChanged()
    local seen,keys={},{}
    local roster=partyRoster()
    local previousScope=sharedScope
    sharedRosterScope(roster,groupChannel())
    if sharedScope~=previousScope then localWatchState=nil;localWatchDirty={};queuedBagScan=nil end
    for _,member in ipairs(roster) do
        if member.connected then seen[member.guid]=true;keys[#keys+1]=member.guid end
    end
    for _,store in ipairs({remote,nativeDone,waitingForNativeReset}) do
        for guid in pairs(store) do if not seen[guid] then store[guid]=nil end end
    end
    for qid,states in pairs(pending) do
        for guid in pairs(states) do if not seen[guid] then states[guid]=nil end end
        if not next(states) then pending[qid]=nil end
    end
    table.sort(keys)
    local channel=groupChannel()
    if not channel then sentFor=nil;outbound={};cache={};return end
    local signature=channel.."|"..table.concat(keys,"|")
    if signature~=sentFor then
        sentFor=signature
        outbound={}
        cache={}
    end
end

-- Additional native watched rows must belong to the exact current party.
local function localScopeCurrent(scope,channel)
    if (channel~="PARTY" and channel~="INSTANCE_CHAT") or not scope or scope~=sharedScope or not ordinary(AT.char) or not ordinary(AT.db)
        or not rawequal(AT.char,scope.owner) or not rawequal(AT.db,scope.profile) or groupChannel()~=channel then return false end
    local count=call(GetNumSubgroupMembers)
    if not number(count) or count<1 or count>4 or count%1~=0 then return false end
    -- This validation runs twice per published quest. Verify the same
    -- live fields without constructing four full peer records per check.
    if not AT.IsQuestPartyProgressActive() or not eq(call(GetNumSubgroupMembers),count) then return false end
    local first,second,third
    local online=0
    for i=1,count do
        local unit="party"..i
        local guid=call(UnitGUID,unit)
        local name=call(GetUnitName,unit,true)
        if not is(name,"string") then name=call(UnitName,unit) end
        if not is(guid,"string") or guid=="" or not is(name,"string") or name=="" or guid==first or guid==second or guid==third then return false end
        if i==1 then first=guid elseif i==2 then second=guid elseif i==3 then third=guid end
        local connected=call(UnitIsConnected,unit)
        if eq(connected,true) then
            if not scope.connected[guid] then return false end
            online=online+1
        elseif not eq(connected,false) then return false end
    end
    return scope==sharedScope and groupChannel()==channel and online==scope.online and scope.channel==channel
        and ordinary(AT.char) and ordinary(AT.db) and rawequal(AT.char,scope.owner) and rawequal(AT.db,scope.profile)
end
local function scanLocal(specificQuest,requiredScope,requiredChannel)
    if not syncCanChat then return end
    local q=C_QuestLog
    if not is(q,"table") then localPublishedHeld=nil;return end
    if requiredScope and (not localScopeCurrent(requiredScope,requiredChannel) or not outgoingOpen()) then
        if localPublishedHeld and localPublishedHeld.scope==requiredScope then localPublishedHeld=nil end
        return
    end
    local scope,channel=sharedScope,groupChannel()
    local watchCount,watchSlot,watchType,heldRead=field(q,"GetNumQuestWatches"),field(q,"GetQuestIDForQuestWatchIndex"),field(q,"GetQuestWatchType"),field(q,"IsOnQuest")
    local readyRead,objectiveRead=AT.IsQuestReadyForTurnIn or field(q,"ReadyForTurnIn"),field(q,"GetQuestObjectives")
    local function sourceCurrent()
        return ordinary(C_QuestLog) and rawequal(q,C_QuestLog) and scope==sharedScope and channel==groupChannel()
            and rawequal(readyRead,AT.IsQuestReadyForTurnIn or field(q,"ReadyForTurnIn")) and rawequal(objectiveRead,field(q,"GetQuestObjectives"))
            and ordinary(AT.char) and ordinary(AT.db) and scope and rawequal(AT.char,scope.owner) and rawequal(AT.db,scope.profile)
    end
    local function watchCurrent(qid)
        if not sourceCurrent() or type(watchType)~="function" or type(heldRead)~="function"
            or not rawequal(watchType,field(q,"GetQuestWatchType")) or not rawequal(heldRead,field(q,"IsOnQuest")) then return false end
        local kind=call(watchType,qid)
        return number(kind) and kind%1==0 and eq(call(heldRead,qid),true) and sourceCurrent()
    end
    local version,build=call(GetBuildInfo)
    local currentBuild=eq(version,"1.60.1") and (eq(build,"71619") or eq(build,71619))
    local logCount,logInfo,logIndex,titleRead=field(q,"GetNumQuestLogEntries"),field(q,"GetInfo"),field(q,"GetLogIndexForQuestID"),field(q,"GetTitleForQuestID")
    local function publishedOwnerCurrent(state)
        local v,b=call(GetBuildInfo)
        return state and currentBuild and eq(v,"1.60.1") and (eq(b,"71619") or eq(b,71619)) and sourceCurrent()
            and is(AT.char,"table") and is(AT.db,"table") and state.scope==scope and state.channel==channel
            and state.q==q and state.held==heldRead and state.watch==watchType and state.ready==readyRead and state.objectives==objectiveRead
            and state.count==logCount and state.info==logInfo and state.index==logIndex and state.title==titleRead
            and type(heldRead)=="function" and type(watchType)=="function" and type(logCount)=="function" and type(logInfo)=="function"
            and type(logIndex)=="function" and type(titleRead)=="function" and type(readyRead)=="function" and type(objectiveRead)=="function"
            and rawequal(heldRead,field(q,"IsOnQuest")) and rawequal(watchType,field(q,"GetQuestWatchType"))
            and rawequal(logCount,field(q,"GetNumQuestLogEntries")) and rawequal(logInfo,field(q,"GetInfo"))
            and rawequal(logIndex,field(q,"GetLogIndexForQuestID")) and rawequal(titleRead,field(q,"GetTitleForQuestID"))
            and is(state.guid,"string") and state.guid:match("^Player%-%d+%-%x+$") and ordinary(UnitGUID) and rawequal(state.guidRead,UnitGUID)
            and eq(call(UnitGUID,"player"),state.guid) and localScopeCurrent(scope,channel) and outgoingOpen()
            and sourceCurrent() and eq(call(UnitGUID,"player"),state.guid)
    end
    if localPublishedHeld and not publishedOwnerCurrent(localPublishedHeld) then localPublishedHeld=nil end
    local function visibleIdentity(info,qid,index)
        local title=field(info,"title")
        return eq(field(info,"questID"),qid) and eq(field(info,"questLogIndex"),index)
            and eq(field(info,"isHeader"),false) and eq(field(info,"isHidden"),false) and eq(field(info,"isTask"),false)
            and is(title,"string") and title~="" and title or nil
    end
    -- Repeated visible rows add no authority. Keep only identical previously
    -- published IDs through this census and validate their common scope once
    -- at each boundary. A changed publication or hidden row still uses all
    -- of its original independent gates before it can be sent.
    local retainedScope
    local function rememberVisible(qid,info,index,published)
        if not currentBuild or not published and not (localPublishedHeld and localPublishedHeld.ids[qid]) then return end
        local title=visibleIdentity(info,qid,index)
        if not title then forgetPublishedHeld(qid);return end
        local state=localPublishedHeld
        if not published and state then
            retainedScope=state
            if state.ids[qid]~=title or not sourceCurrent() or not outgoingOpen()
                or not rawequal(heldRead,field(q,"IsOnQuest")) or not eq(call(heldRead,qid),true) then
                forgetPublishedHeld(qid)
            end
            return
        end
        if not state then
            state={scope=scope,channel=channel,q=q,held=heldRead,watch=watchType,ready=readyRead,objectives=objectiveRead,
                count=logCount,info=logInfo,index=logIndex,title=titleRead,guidRead=UnitGUID,guid=call(UnitGUID,"player"),ids={},order={}}
        end
        if not publishedOwnerCurrent(state) or not eq(call(heldRead,qid),true)
            or published and (not eq(call(logIndex,qid),index) or not eq(visibleIdentity(call(logInfo,index),qid,index),title)
                or not eq(call(titleRead,qid),title)) or not publishedOwnerCurrent(state) then
            forgetPublishedHeld(qid);return
        end
        if state==localPublishedHeld and state.ids[qid] and state.ids[qid]~=title then forgetPublishedHeld(qid);return end
        if not state.ids[qid] then
            if not published then return end
            if #state.order>=64 then state.ids[table.remove(state.order,1)]=nil end
            state.ids[qid]=title;state.order[#state.order+1]=qid
        end
        localPublishedHeld=state
    end
    local function publishedCurrent(qid)
        local state=localPublishedHeld
        local title=state and state.ids[qid]
        if not title then return false end
        if departed[qid] or not publishedOwnerCurrent(state) or not eq(call(titleRead,qid),title) then forgetPublishedHeld(qid);return false end
        -- The watched branch owns current watched rows. Only an ordinary
        -- successful nil from the documented nullable watch getter proves
        -- that this exact already-published held row is now unwatched.
        local ok,kind=pcall(watchType,qid)
        if not ok or not ordinary(kind) then forgetPublishedHeld(qid);return false end
        if state~=localPublishedHeld or not eq(call(heldRead,qid),true) or not publishedOwnerCurrent(state) then
            forgetPublishedHeld(qid);return false
        end
        if kind~=nil then
            if not number(kind) or kind%1~=0 then forgetPublishedHeld(qid) end
            return false
        end
        return true
    end
    local function check(qid,watchOnly,requireExact,publishedOnly)
        if questID(qid) and not departed[qid] and (not watchOnly or watchCurrent(qid)) then
            local function valid()
                return sourceCurrent() and (not watchOnly or watchCurrent(qid)) and (not publishedOnly or publishedCurrent(qid)) and localScopeCurrent(scope,channel)
            end
            if requireExact and not sourceCurrent() then return end
            local gate=(watchOnly or requireExact or publishedOnly) and valid or nil
            local ready=call(readyRead,qid)
            if publishedOnly and not (eq(ready,true) or eq(ready,false)) then forgetPublishedHeld(qid);return end
            if eq(ready,true) or eq(ready,1) then
                return announce(qid,"D",nil,gate)
            else
                local objectives=call(objectiveRead,qid)
                if publishedOnly then
                    -- This continuation adds no authority for unknown or
                    -- partially opaque objective rows. Leave the existing
                    -- visible/watched protocol unchanged.
                    if not is(objectives,"table") or #objectives<1 or #objectives>12 then forgetPublishedHeld(qid);return end
                    for _,entry in ipairs(objectives) do
                        local n,total=field(entry,"numFulfilled"),field(entry,"numRequired")
                        if not number(n) or not number(total) or n%1~=0 or total%1~=0 or total<1 or total>100000 or n>total
                            or not is(field(entry,"finished"),"boolean") then forgetPublishedHeld(qid);return end
                    end
                end
                local progress=encodeProgress(objectives)
                if progress and (progress:sub(2,2)=="1" or progress:sub(1,2)=="00") then
                    return announce(qid,"P",progress,gate)
                elseif outbound[qid]=="D:"..qid and is(objectives,"table") then
                    for _,entry in ipairs(objectives) do
                        if eq(field(entry,"finished"),false) then announce(qid,"O",nil,gate);break end
                    end
                end
            end
        end
    end
    local function checkPublished(qid)
        if localPublishedHeld and localPublishedHeld.ids[qid] and publishedCurrent(qid) then
            check(qid,false,true,true)
            -- Even a duplicate/no-op read must not retain a provider or
            -- owner receipt that changed during native objective sampling.
            if localPublishedHeld and localPublishedHeld.ids[qid] then publishedCurrent(qid) end
        end
    end
    if questID(specificQuest) then
        -- Existing ordinary specific-watch route; never infer a hidden hold.
        local version,build=call(GetBuildInfo)
        if eq(version,"1.60.1") and (eq(build,"71619") or eq(build,71619)) and type(watchType)=="function" then
            if localScopeCurrent(scope,channel) and outgoingOpen() then
                check(specificQuest,true,true);checkPublished(specificQuest)
            end
        else check(specificQuest,false,requiredScope~=nil) end
        return
    end
    local count=call(q.GetNumQuestLogEntries)
    if not number(count) then localPublishedHeld=nil;return end
    local seen={}
    local visibleReceipts,duplicate
    local censusOrdinary=count%1==0 and count<=1000
    for i=1,math.min(count,1000) do
        local info=call(q.GetInfo,i)
        local id,header=field(info,"questID"),field(info,"isHeader")
        if not is(info,"table") or not is(header,"boolean") or header==false and not questID(id) then censusOrdinary=false end
        if not eq(header,true) and questID(id) then
            if not seen[id] then
                seen[id]=true
                local published=check(id,false,requiredScope~=nil)
                if currentBuild and (published==true or localPublishedHeld and localPublishedHeld.ids[id]) then
                    visibleReceipts=visibleReceipts or {};visibleReceipts[#visibleReceipts+1]={id=id,info=info,index=i,published=published==true}
                end
            else
                duplicate=duplicate or {};duplicate[id]=true;forgetPublishedHeld(id)
            end
        end
    end
    if not censusOrdinary then localPublishedHeld=nil
    else
        for _,row in ipairs(visibleReceipts or {}) do
            if not (duplicate and duplicate[row.id]) then rememberVisible(row.id,row.info,row.index,row.published) end
        end
        if retainedScope and retainedScope==localPublishedHeld and not publishedOwnerCurrent(retainedScope) then
            localPublishedHeld=nil
        end
        -- Only previously published exact visible held identities can take
        -- this bounded branch. No second log census, expansion, or timer.
        local published=localPublishedHeld
        if published then
            local ids={};for _,id in ipairs(published.order) do if not seen[id] then ids[#ids+1]=id end end
            for _,id in ipairs(ids) do if published==localPublishedHeld then checkPublished(id) end end
        end
    end
    -- Stock visible log rows omit collapsed headers. Discover the bounded
    -- current watched identities on existing activation/roster/watch events
    -- and recheck only unseen current watched/held IDs on ordinary scans.
    local state=localWatchState
    if not state or state.scope~=scope or state.q~=q or state.count~=watchCount or state.slot~=watchSlot
        or state.watch~=watchType or state.held~=heldRead then localWatchState=nil;localWatchDirty={};state=nil end
    if state and not localWatchDirty then
        local unseen=false
        for _,id in ipairs(state.ids) do if not seen[id] then unseen=true;break end end
        if not unseen then return end
    end
    local version,build=call(GetBuildInfo)
    if not (eq(version,"1.60.1") and (eq(build,"71619") or eq(build,71619)))
        or not localScopeCurrent(scope,channel) or not outgoingOpen()
        or type(watchCount)~="function" or type(watchSlot)~="function" or type(watchType)~="function" or type(heldRead)~="function" then return end
    local function providers()
        return sourceCurrent() and rawequal(watchCount,field(q,"GetNumQuestWatches")) and rawequal(watchSlot,field(q,"GetQuestIDForQuestWatchIndex"))
            and rawequal(watchType,field(q,"GetQuestWatchType")) and rawequal(heldRead,field(q,"IsOnQuest"))
    end
    if localWatchDirty then
        local ticket=localWatchDirty
        local n=call(watchCount)
        if not (number(n) and n%1==0 and n<=64 and providers() and localWatchDirty==ticket) then return end
        local ids,visited={},{}
        for i=1,n do
            local id=call(watchSlot,i)
            if not questID(id) or not providers() or localWatchDirty~=ticket then return end
            if not visited[id] then visited[id]=true;ids[#ids+1]=id end
        end
        if call(watchCount)~=n or not providers() or not localScopeCurrent(scope,channel) or localWatchDirty~=ticket then return end
        state={scope=scope,q=q,count=watchCount,slot=watchSlot,watch=watchType,held=heldRead,ids=ids}
        localWatchState=state;localWatchDirty=nil
    end
    if state and state==localWatchState and providers() then
        for _,id in ipairs(state.ids) do if not seen[id] then check(id,true,true) end end
    end
end

-- Native 71619 UNIT_QUEST_LOG_CHANGED is a synchronous unit-token event,
-- including ordinary party members, independent of addon-message delivery.
-- Invalidate only existing involved quest receipts, not the whole log.
local function nativePeerChanged(unit)
    if not is(unit,"string") or not unit:match("^party[1-4]$") then return end
    local channel=groupChannel()
    if not channel then return end
    local roster=partyRoster()
    local scope=sharedScope
    local guid=call(UnitGUID,unit)
    if not is(guid,"string") or guid=="" or not eq(call(UnitIsConnected,unit),true) then return end
    local member
    for _,m in ipairs(roster) do
        if m.unit==unit and m.guid==guid and m.connected then
            if member then return end
            member=m
        end
    end
    if not member or not eq(call(UnitGUID,unit),guid) or not eq(call(UnitIsConnected,unit),true)
        or groupChannel()~=channel or sharedScope~=scope then return end
    if not sharedRosterScope(roster,channel) then return end
    local involved={}
    local shared=remote[guid]
    for qid,receipt in pairs(shared or {}) do
        if questID(qid) then
            involved[qid]=true
            if type(receipt)=="table" and receipt.covered then receipt.covered.changed=true end
        end
    end
    for qid,entries in pairs(pending) do if questID(qid) and entries[guid] then involved[qid]=true end end
    for qid,entry in pairs(cache) do
        if questID(qid) and entry.value then
            for _,m in ipairs(entry.value.members or {}) do
                if m.guid==guid and (m.counts or m.lastCounts or m.status=="Objectives complete"
                    or eq(call(C_QuestLog and C_QuestLog.IsOnQuest,qid),true)) then
                    involved[qid]=true;break
                end
            end
        end
    end
    if not next(involved) or not eq(call(UnitGUID,unit),guid)
        or not eq(call(UnitIsConnected,unit),true) or groupChannel()~=channel then return end
    for qid in pairs(involved) do cache[qid]=nil end
    -- One bounded peer-only delay lets native tooltip credit settle.
    -- Existing addon packets retain their immediate coalesced path.
    refreshAfterMessage(involved,.2)
end

local function queueLocalBagOrPlayerScan()
    if queuedBagScan then return end -- existing bag/player coalescing lease
    local scope,channel=sharedScope,groupChannel()
    if not syncCanChat or not localScopeCurrent(scope,channel) or not outgoingOpen() then localPublishedHeld=nil;return end
    if not C_Timer or type(C_Timer.After)~="function" then scanLocal(nil,scope,channel);return end
    local ticket=scanTicket(.2);ticket.scope,ticket.channel=scope,channel
    queuedBagScan=ticket
    if not armAfter(.2,function()
        if queuedBagScan~=ticket then return end
        queuedBagScan=nil
        if activeSync() then scanLocal(nil,scope,channel) end
    end) and queuedBagScan==ticket then local now=call(GetTime);ticket.expires=number(now) and now+.2 or nil end
end

-- First ordinary census is synchronous. Repeated generic invalidations in
-- the same frame get one trailing read of current data, never a saved payload.
-- Addressed watch, acceptance, removal and completion events remain immediate.
local lastCensus,queuedCensus
local function census(force)
    if not syncCanChat then return end
    local now=call(GetTime)
    local scope,channel=sharedScope,groupChannel()
    local q=C_QuestLog
    if not force and number(now) and scope and channel and is(q,"table") and lastCensus
        and lastCensus.at==now and lastCensus.scope==scope and lastCensus.channel==channel
        and rawequal(lastCensus.q,q) and ordinary(AT.char) and ordinary(AT.db)
        and rawequal(scope.owner,AT.char) and rawequal(scope.profile,AT.db) then
        if queuedCensus==lastCensus then return end
        local ticket=lastCensus
        queuedCensus=ticket
        if armAfter(0,function()
            if queuedCensus~=ticket then return end
            queuedCensus=nil
            if ticket~=lastCensus or not syncRunning or not activeSync()
                or scope~=sharedScope or not ordinary(C_QuestLog) or not rawequal(q,C_QuestLog) then return end
            ticket.at=call(GetTime)
            scanLocal(nil,scope,channel)
        end) then return end
    end
    queuedCensus=nil
    lastCensus=number(now) and scope and channel and is(q,"table") and {at=now,scope=scope,channel=channel,q=q} or nil
    scanLocal()
end

local function onSyncEvent(_,event,a,b,c,d)
    -- CHAT_MSG_ADDON is shared with unrelated addons. An ordinary
    -- non-NQT prefix owns no sync, roster or quest-recovery work.
    -- Preserve the existing path for our prefix and unreadable payloads;
    -- genuine native quest/roster events still own timer recovery.
    if event=="CHAT_MSG_ADDON" and is(a,"string") and a~=PREFIX then return end
    if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
        if event=="PLAYER_ENTERING_WORLD" then localWatchDirty={};localPublishedHeld=nil end
        AT.RefreshQuestPartySync(true,event=="PLAYER_ENTERING_WORLD")
        return
    end
    if not syncRunning then if syncSubscriptions then syncSubscriptions(false) end;return end
    if not activeSync() then AT.RefreshQuestPartySync();return end
    if syncSubscriptions then syncSubscriptions(false) end
    if refreshDirty and not ticketAlive(queuedRefresh) then refreshAfterMessage() end
    -- Recover a silently lost accepted bag/ready callback on the next
    -- ordinary native event. Its old closure can no longer publish.
    local bag=queuedBagScan
    local lostBag=bag and not ticketAlive(bag)
    local lostComplete=queuedCompleteScan and not ticketAlive(queuedCompleteScan)
    if lostBag then queuedBagScan=nil end
    if lostComplete then queuedCompleteScan=nil;scanLocal()
    elseif lostBag then scanLocal(nil,bag.scope,bag.channel) end
    if event=="UNIT_QUEST_LOG_CHANGED" then
        if eq(a,"player") then queueLocalBagOrPlayerScan() else nativePeerChanged(a) end
    elseif event=="CHAT_MSG_ADDON" then
        if syncCanChat and eq(a,PREFIX) then receive(b,c,d) end
    elseif event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" then
        if questID(a) then forgetPublishedHeld(a);departed[a]=true;announce(a,"L") end
    elseif event=="QUEST_ACCEPTED" then
        local qid=questID(b) and b or a
        if questID(qid) then forgetPublishedHeld(qid);departed[qid]=nil;announce(qid,"O") end
    elseif event=="QUEST_COMPLETE" then
        -- This event can be a quest dialog; only announce after the quest log confirms ready.
        scanLocal()
        if not queuedCompleteScan and C_Timer and C_Timer.After then
            local ticket=scanTicket(.2)
            queuedCompleteScan=ticket
            if not armAfter(.2,function()
                if queuedCompleteScan~=ticket then return end
                queuedCompleteScan=nil
                if activeSync() then scanLocal() end
            end) and queuedCompleteScan==ticket then local now=call(GetTime);ticket.expires=number(now) and now+.2 or nil end
        end
    elseif event=="QUEST_LOG_UPDATE" then
        census(false)
    elseif event=="BAG_UPDATE_DELAYED" or event=="QUEST_WATCH_LIST_CHANGED" then
        if event=="QUEST_WATCH_LIST_CHANGED" then localWatchDirty={} end
        queueLocalBagOrPlayerScan()
    else
        if event=="QUEST_WATCH_UPDATE" then localWatchDirty={} end
        scanLocal(event=="QUEST_WATCH_UPDATE" and a or nil)
    end
end

-- Settings own the control events; a real non-raid party owns quest/bag/chat
-- subscriptions. Preserve native tooltip sampling even without addon chat.
local function syncEvents(events,enable)
    local apply=enable and syncFrame.RegisterEvent or syncFrame.UnregisterEvent
    local getter=syncFrame.IsEventRegistered
    if type(apply)~="function" then return end
    for _,event in ipairs(events) do
        local current
        if type(getter)=="function" then current=call(getter,syncFrame,event) end
        if eq(current,enable) or getter==nil and (syncAccepted[event]==true)==enable then
            syncAccepted[event]=enable or nil;syncRetry[event]=nil
        else
            local now=call(GetTime)
            local retry=syncRetry[event]
            if not retry or retry.want~=enable or number(now) and (not retry.at or now>=retry.at) then
                local ok,result=pcall(apply,syncFrame,event)
                if type(getter)=="function" then current=call(getter,syncFrame,event) end
                if eq(current,enable) or getter==nil and ok and ordinary(result) and result~=false then
                    syncAccepted[event]=enable or nil;syncRetry[event]=nil
                else syncRetry[event]={want=enable,at=number(now) and now+.5 or nil} end
            end
        end
    end
end
syncSubscriptions=function(force)
    if not syncFrame then return end
    local now=call(GetTime)
    if not force and number(now) and number(lastSyncCheck) and now-lastSyncCheck>=0 and now-lastSyncCheck<.5 then return end
    lastSyncCheck=number(now) and now or nil
    -- Reconcile actual own event state only on ordinary callbacks. No
    -- extra permanent ticker or additional chat message is introduced.
    syncEvents(syncControlEvents,syncControls==true)
    syncEvents(syncNativeEvents,syncRunning==true)
    syncEvents(syncWorkEvents,syncRunning==true and syncCanChat==true)
end

-- Only the active native subscription can own the deferred peer paint.
-- Never suppress the HUD fallback after a failed/retired registration.
function AT.IsNativeQuestPartyRefreshOwned()
    return syncRunning==true and syncFrame~=nil and activeSync()
        and eq(call(syncFrame.IsEventRegistered,syncFrame,"UNIT_QUEST_LOG_CHANGED"),true)
end

function AT.RefreshQuestPartySync(rosterEvent,entering)
    local controls=progressEnabled()
    if not syncFrame then
        -- Native reports still work if addon chat is missing or denied.
        if nativeSetting~=false and not controls then AT.ClearRankQuestPartyProgress() end
        nativeSetting=controls
        return
    end
    if controls~=syncControls then syncControls=controls end
    local running=controls and activeSync() or false
    if running~=syncRunning then
        syncRunning=running
        if not running then
            queuedRefresh,queuedBagScan,queuedCompleteScan,refreshDirty=nil,nil,nil,nil
            refreshQuestIDs,refreshDelay={},0
            AT.ClearRankQuestPartyProgress()
        else
            rosterEvent=true
        end
    end
    syncSubscriptions(true)
    if running and rosterEvent then rosterChanged();census(entering~=false) end
end

function AT.InitQuestPartySync()
    if syncFrame or type(CreateFrame)~="function" then return end
    local nativeReader=field(C_TooltipInfo,"GetQuestPartyProgress")
    local native=type(nativeReader)=="function"
    local accepted=false
    if is(C_ChatInfo,"table") and type(C_ChatInfo.SendAddonMessage)=="function" then
        -- Native current RegisterAddonMessagePrefix returns an enum:
        -- Success=0, DuplicatePrefix=1, InvalidPrefix=2, MaxPrefixes=3.
        -- Keep legacy bool true and exact duplicate registration proof.
        local result=call(C_ChatInfo.RegisterAddonMessagePrefix,PREFIX)
        accepted=eq(result,true) or eq(result,0)
            or (eq(result,1) and eq(call(C_ChatInfo.IsAddonMessagePrefixRegistered,PREFIX),true))
    end
    -- The native party tooltip and native peer-change event do not need
    -- addon chat. A refused/missing prefix never opens the send path.
    if not accepted and not native then return end
    syncCanChat=accepted
    syncFrame=CreateFrame("Frame")
    syncControls,syncRunning=false,false
    syncFrame:SetScript("OnEvent",onSyncEvent)
    AT.RefreshQuestPartySync()
end

local function clear(store)
    for key in pairs(store) do store[key]=nil end
end
function AT.ClearRankQuestPartyProgress()
    lastCensus,queuedCensus=nil,nil
    clear(cache);clear(pending);clear(remote);clear(outbound);clear(departed)
    clear(nativeDone);clear(waitingForNativeReset)
    sentFor=nil;sharedScope=nil;localWatchState,localWatchDirty=nil,nil;localPublishedHeld=nil
    queuedRefresh,refreshDirty=nil,nil;refreshQuestIDs,refreshDelay={},0
end

-- Match only a unique ordinary local objective label, kind and total
-- against a current exact-GUID native tooltip row. An ordinal alone
-- cannot identify a mob: tooltip rows can omit uncounted objectives.
local function objectiveIdentity(line)
    local current,total,desc=objective(line)
    if not number(current) or not number(total) or current%1~=0 or total%1~=0 or total<=0
        or not is(desc,"string") then return end
    desc=desc:gsub("^%s*%d+%s*/%s*%d+[%s:]+","")
        :gsub("[%s:]+%d+%s*/%s*%d+%s*$","")
        :gsub("%s*%(%d+%s*/%s*%d+%)%s*$",""):match("^%s*(.-)%s*$")
    if not desc or desc=="" or desc:match("^%d+%s*/%s*%d+$") then return end
    return desc,total,current
end

local function exactObjective(localObjectives,index,total)
    local entry=field(localObjectives,index)
    local label,required=objectiveIdentity(entry)
    local kind=field(entry,"type")
    if not label or required~=total or (kind~="item" and kind~="monster" and kind~="kill") then return end
    for i=1,math.min(#localObjectives,12) do
        if i~=index then
            local other,t=objectiveIdentity(field(localObjectives,i))
            if other==label and t==required then return end
        end
    end
    return label,kind
end

local function receiptObjective(shared,localObjectives,o)
    local label,kind=exactObjective(localObjectives,o.index,o.total)
    if not label then return end
    shared.objectiveIDs=shared.objectiveIDs or {}
    local old=shared.objectiveIDs[o.index]
    if old then
        if old.invalid or old.label~=label or old.kind~=kind or old.total~=o.total then old.invalid=true;return end
    else shared.objectiveIDs[o.index]={label=label,kind=kind,total=o.total} end
    return label,kind
end
local function reconcileNativeCounts(shared,native,localObjectives,localSource,localReader)
    if not native or not native.exactActor or not is(localObjectives,"table") or #localObjectives>12 then return end
    local tooltip=C_TooltipInfo
    local reader=field(tooltip,"GetQuestPartyProgress")
    local quests=C_QuestLog
    local objectives=field(quests,"GetQuestObjectives")
    if type(reader)~="function" or type(objectives)~="function"
        or not rawequal(native.nativeTooltip,tooltip) or not rawequal(native.nativeReader,reader)
        or not rawequal(localSource,quests) or not rawequal(localReader,objectives) then return end
    if not shared.nativeProof or shared.nativeTooltip~=tooltip or shared.nativeReader~=reader
        or shared.nativeQuests~=quests or shared.nativeObjectives~=objectives then
        shared.nativeProof={}
        shared.nativeTooltip,shared.nativeReader,shared.nativeQuests,shared.nativeObjectives=tooltip,reader,quests,objectives
    end
    for _,o in ipairs(shared.counts) do
        local label,kind=receiptObjective(shared,localObjectives,o)
        if label then
            local count,matches
            matches=0
            for _,row in ipairs(native.counts) do
                local desc,total,current=objectiveIdentity({text=row.desc,numFulfilled=row.current,numRequired=row.total})
                if desc==label and total==o.total then matches=matches+1;count=current end
            end
            if matches==1 and number(count) then
                local previous=shared.nativeProof[o.index]
                if previous and previous.label==label and previous.kind==kind and previous.total==o.total
                    and previous.current~=count then
                    -- A changed exact native witness observed after this
                    -- packet is current evidence, including real loot loss.
                    o.current=count
                end
                shared.nativeProof[o.index]={label=label,kind=kind,total=o.total,current=count}
            end
        end
    end
end

-- A completed native count can fall again (for example, a lost quest
-- item). Never resurrect the earlier packet. Require a subsequent event
-- for this peer and two comparable, exact, complete sets of native rows.
local function reopenedCounts(qid,member,shared,native,scope,channel)
    local prior=shared.covered
    if not prior or not prior.changed or not native or not native.needs or native.ready
        or not native.exactActor or native.hasUnknown or native.opaqueCount or native.nativeTooltip~=prior.nativeTooltip
        or native.nativeReader~=prior.nativeReader or #native.counts~=#prior.counts then return false end
    local quests=C_QuestLog
    local reader=field(quests,"GetQuestObjectives")
    local onQuest=field(quests,"IsUnitOnQuest")
    if not is(reader,"function") or not is(onQuest,"function") or not rawequal(prior.quests,quests)
        or not rawequal(prior.objectives,reader) or not rawequal(prior.onQuest,onQuest) then return false end
    local rows=call(reader,qid)
    if not is(rows,"table") or #rows~=#native.counts or #rows~=#shared.counts or #rows>12 then return false end
    for i,o in ipairs(shared.counts) do
        local old,new=prior.counts[i],native.counts[i]
        local label,kind=exactObjective(rows,i,o.total)
        local previous=shared.objectiveIDs and shared.objectiveIDs[i]
        if not label or o.index~=i or old.total~=o.total or new.total~=o.total
            or old.current~=o.total or not number(new.current) or new.current%1~=0
            or objectiveIdentity({text=old.desc,numRequired=old.total,numFulfilled=old.current})~=label
            or objectiveIdentity({text=new.desc,numRequired=new.total,numFulfilled=new.current})~=label
            or previous and (previous.invalid or previous.label~=label or previous.kind~=kind) then return false end
    end
    return eq(call(UnitIsVisible,member.unit),true) and eq(call(onQuest,member.unit,qid),true)
        and eq(call(UnitGUID,member.unit),member.guid) and eq(call(UnitIsConnected,member.unit),true)
        and groupChannel()==channel and sharedScope==scope and remote[member.guid] and remote[member.guid][qid]==shared
        and ordinary(C_QuestLog) and rawequal(quests,C_QuestLog) and rawequal(reader,field(quests,"GetQuestObjectives"))
        and rawequal(onQuest,field(quests,"IsUnitOnQuest")) and ordinary(C_TooltipInfo)
        and rawequal(native.nativeTooltip,C_TooltipInfo) and rawequal(native.nativeReader,field(C_TooltipInfo,"GetQuestPartyProgress"))
end

-- Only recycle an unpublished cache-hit probe. Detach before the first
-- native read so reentrant observers cannot share a mutable roster.
local spareProbe
-- A HUD pass requests many quests for one party. Compare every fresh
-- ordinary roster before reusing its derived keys. Never retain the
-- mutable probe, published members, tooltip contents or quest results here.
local function snapshotRosterIndex(roster,channel)
    local scope=sharedScope
    local index=scope and scope.rosterIndex
    if index and scope.channel==channel and #index==#roster
        and ordinary(AT.char) and ordinary(AT.db)
        and rawequal(scope.owner,AT.char) and rawequal(scope.profile,AT.db) then
        local same=true
        for i=1,#roster do
            local a,b=index[i],roster[i]
            if a.guid~=b.guid or a.unit~=b.unit or a.name~=b.name
                or a.connected~=b.connected or a.offline~=b.offline then same=false;break end
        end
        if same then return index end
    end
    sharedRosterScope(roster,channel)
    local keys={}
    index={byGUID={},byName={}}
    for i,m in ipairs(roster) do
        local row={unit=m.unit,guid=m.guid,name=m.name,connected=m.connected,offline=m.offline}
        index[i]=row
        index.byGUID[m.guid]=row
        index.byName[m.name]=index.byName[m.name]==nil and row or false
        keys[i]=m.guid..(m.connected and "+" or m.offline and "-" or "?")
    end
    index.membership=table.concat(keys,"|")
    if sharedScope then sharedScope.rosterIndex=index end
    return index
end
function AT.GetQuestPartySnapshot(qid,force)
    if not number(qid) or qid<=0 then return end
    local storage=spareProbe
    spareProbe=nil
    local roster=partyRoster(storage)
    if #roster==0 then AT.ClearRankQuestPartyProgress(); return end
    local channel=groupChannel()
    local index=snapshotRosterIndex(roster,channel)
    local scope=sharedScope
    local membership=index.membership
    local checkOmission
    for _,m in ipairs(roster) do
        if m.connected and nativeDone[m.guid] and nativeDone[m.guid][qid]
            and not (remote[m.guid] and remote[m.guid][qid]) then checkOmission=true;break end
    end
    local now=call(GetTime)
    local oldCache=cache[qid]
    if not force and number(now) and oldCache and oldCache.membership==membership
        and now>=oldCache.time and now-oldCache.time<.55
        and (not oldCache.expires or now<=oldCache.expires) and ordinary(GetTime)
        and rawequal(oldCache.clock,GetTime) and ordinary(IsInGroup) and rawequal(oldCache.groupReader,IsInGroup)
        and ordinary(UnitGUID) and rawequal(oldCache.guidReader,UnitGUID)
        and ordinary(UnitIsConnected) and rawequal(oldCache.connectionReader,UnitIsConnected) then
        for i=1,#roster do
            local member=roster[i]
            member.unit,member.guid,member.name,member.offline,member.connected=nil,nil,nil,nil,nil
        end
        spareProbe=roster
        return oldCache.value
    end
    local reported,currentOmission=parse(qid,index,checkOmission)
    if scope~=sharedScope or not scope or not ordinary(AT.char) or not ordinary(AT.db)
        or not rawequal(AT.char,scope.owner) or not rawequal(AT.db,scope.profile)
        or groupChannel()~=channel then return end
    local remembered=pending[qid] or {}
    local nextPending={}
    local snapshot={members=roster}
    local localObjectives,localSource,localReader,expires
    for _,member in ipairs(roster) do
        if member.connected and (not eq(call(UnitGUID,member.unit),member.guid)
            or not eq(call(UnitIsConnected,member.unit),true)) then member.connected=false end
        local shared=remote[member.guid] and remote[member.guid][qid]
        local liveCounts=is(shared,"table")
        if liveCounts and (not member.connected or not number(now) or not number(shared.at)
            or now<shared.at or now-shared.at>LAST_KNOWN_SECONDS or shared.channel~=channel
            or not ordinary(GetTime) or not rawequal(shared.clock,GetTime)
            or not ordinary(IsInGroup) or not rawequal(shared.groupReader,IsInGroup)
            or not ordinary(UnitGUID) or not rawequal(shared.guidReader,UnitGUID)
            or not ordinary(UnitIsConnected) or not rawequal(shared.connectionReader,UnitIsConnected)
            or not ordinary(AT.char) or not ordinary(AT.db)
            or not rawequal(shared.owner,AT.char) or not rawequal(shared.profile,AT.db)) then
            remote[member.guid][qid]=nil;shared=nil;liveCounts=false
            remembered[member.guid]=nil
        end
        if liveCounts then expires=math.min(expires or math.huge,shared.at+LAST_KNOWN_SECONDS) end
        local native=reported[member.guid]
        -- A visible, ordinary current exact peer with no quest and no
        -- native actor report explicitly invalidates its old positive P.
        if liveCounts and member.connected and not native and eq(call(UnitIsVisible,member.unit),true)
            and eq(call(UnitGUID,member.unit),member.guid)
            and eq(call(C_QuestLog and C_QuestLog.IsUnitOnQuest,member.unit,qid),false)
            and eq(call(UnitGUID,member.unit),member.guid) and eq(call(UnitIsConnected,member.unit),true) then
            remote[member.guid][qid]=nil;shared=nil;liveCounts=false
            remembered[member.guid]=nil
        end
        local seenDone=nativeDone[member.guid]
        local blocked=waitingForNativeReset[member.guid]
        if blocked and blocked[qid] and native and native.needs and not native.ready then blocked[qid]=nil end
        local mayUseNative=not (blocked and blocked[qid])
        local nativeReady=mayUseNative and native and native.ready
        local nativeCompletes=liveCounts and mayUseNative and coversSharedObjectives(native,shared)
        if liveCounts and member.connected and mayUseNative then
            if nativeReady or nativeCompletes then
                local prior=shared.covered
                shared.covered=nativeCompletes and not nativeReady and native.exactActor and not native.opaqueCount
                    and shared.needs and not shared.hasUnknown and native or nil
                if shared.covered and is(C_QuestLog,"table") then
                    native.quests=C_QuestLog
                    native.objectives=field(C_QuestLog,"GetQuestObjectives")
                    native.onQuest=field(C_QuestLog,"IsUnitOnQuest")
                end
                -- The immediate HUD read may still see the previous full
                -- count before the existing deferred peer refresh runs.
                if shared.covered and prior and prior.changed and prior.nativeReader==native.nativeReader
                    and prior.nativeTooltip==native.nativeTooltip and prior.quests==native.quests
                    and prior.objectives==native.objectives and prior.onQuest==native.onQuest then native.changed=true end
            elseif seenDone and seenDone[qid] and reopenedCounts(qid,member,shared,native,scope,channel) then
                remote[member.guid][qid]=nil
                shared,liveCounts=nil,false
                remembered[member.guid]=nil
            end
        end
        if not member.offline and (nativeReady or nativeCompletes) then
            if not seenDone then seenDone={};nativeDone[member.guid]=seenDone end
            seenDone[qid]=true
        elseif not liveCounts and native and native.needs and seenDone then
            seenDone[qid]=nil
        end
        local data=liveCounts and shared or (mayUseNative and native or nil)
        if not member.connected then
            member.status=member.offline and "Offline" or "Progress unavailable"
        elseif not liveCounts and shared then
            snapshot.hasSharedResolution=true
            member.status=shared=="D" and "Objectives complete" or "No longer on this quest"
        elseif seenDone and seenDone[qid] then
            if member.connected and not shared and not native and currentOmission and eq(call(UnitIsVisible,member.unit),true)
                and eq(call(UnitGUID,member.unit),member.guid)
                and eq(call(C_QuestLog and C_QuestLog.IsUnitOnQuest,member.unit,qid),false)
                and eq(call(UnitGUID,member.unit),member.guid) then
                -- Current native absence for this same visible member is
                -- stronger than a previously reported completion.
                seenDone[qid]=nil
                member.status="Not on this quest"
            else
                -- An old addon progress packet must not hold the HUD after the client sees completion.
                snapshot.hasSharedResolution=true
                member.counts=nativeCompletes and native.counts or nil
                member.status="Objectives complete"
            end
        elseif data and data.needs then
            if liveCounts then
                snapshot.hasSharedResolution=true -- render fresh rows, not the stock tooltip
                if localObjectives==nil then
                    localSource=C_QuestLog;localReader=field(localSource,"GetQuestObjectives")
                    localObjectives=call(localReader,qid) or false
                    if not ordinary(C_QuestLog) or not rawequal(localSource,C_QuestLog)
                        or not rawequal(localReader,field(localSource,"GetQuestObjectives")) then localObjectives=false end
                end
                if mayUseNative and eq(call(UnitGUID,member.unit),member.guid)
                    and eq(call(UnitIsConnected,member.unit),true) and sharedScope==scope
                    and groupChannel()==channel then
                    reconcileNativeCounts(data,native,localObjectives,localSource,localReader)
                end
                local counts,countedFull={},true
                for i,o in ipairs(data.counts) do
                    if o.current<o.total then countedFull=false end
                    local entry=field(localObjectives,o.index)
                    local _,total,desc=objective(entry)
                    if desc then
                        -- Do not copy the receiver's own count into another player's label.
                        desc=desc:gsub("^%s*%d+%s*/%s*%d+[%s:]+","")
                            :gsub("[%s:]+%d+%s*/%s*%d+%s*$","")
                        if desc=="" or desc:match("^%d+%s*/%s*%d+$") then desc=nil end
                    end
                    local label,kind
                    if is(localObjectives,"table") and #localObjectives<=12 then label,kind=receiptObjective(shared,localObjectives,o) end
                    counts[i]={index=o.index,current=o.current,total=o.total,
                        kind=kind,objectiveLabel=label,
                        desc=total==o.total and desc or "Objective "..o.index}
                end
                data={counts=counts,hasUnknown=data.hasUnknown}
                -- The sender positively reports an unfinished objective. It
                -- can be uncounted, or its counter can fill before credit.
                -- Native descriptions alone are not this proof.
                if countedFull then
                    member.countedFullPending=true
                    member.status="More quest progress pending"
                end
            end
            member.counts=data.counts
            member.countsPartial=data.hasUnknown
            if number(now) then nextPending[member.guid]={counts=data.counts,partial=data.hasUnknown,at=liveCounts and shared.at or now} end
            member.verifiedPending=true
            member.objectiveEvidence=liveCounts and "peer" or native and native.exactActor and "native" or nil
            if member.objectiveEvidence=="native" then
                member.objectiveTooltip,member.objectiveReader=native.nativeTooltip,native.nativeReader
            end
        elseif data and #data.counts>0 and not data.hasUnknown then
            if liveCounts then snapshot.hasSharedResolution=true end
            member.counts=data.counts
            member.status="Objectives complete"
        else
            local onQuest=C_QuestLog and call(C_QuestLog.IsUnitOnQuest,member.unit,qid)
            local visible=eq(call(UnitIsVisible,member.unit),true)
            if eq(onQuest,false) and visible then
                member.status="Not on this quest"
            elseif remembered[member.guid] and number(now) and now-remembered[member.guid].at<=LAST_KNOWN_SECONDS then
                member.lastCounts=remembered[member.guid].counts
                member.countsPartial=remembered[member.guid].partial
                nextPending[member.guid]=remembered[member.guid]
                snapshot.lastPending=true
                member.status="Current progress unavailable; last reported:"
            else
                member.status="Progress unavailable"
            end
        end
        if member.verifiedPending then
            if eq(call(UnitGUID,member.unit),member.guid) and eq(call(UnitIsConnected,member.unit),true) then
                snapshot.verifiedPending=true
            else
                member.counts,member.countsPartial,member.countedFullPending,member.verifiedPending=nil,nil,nil,nil
                member.objectiveEvidence,member.objectiveTooltip,member.objectiveReader=nil,nil,nil
                member.status="Progress unavailable";nextPending[member.guid]=nil
                if remote[member.guid] then remote[member.guid][qid]=nil end
            end
        end
    end
    if scope~=sharedScope or not scope or groupChannel()~=channel
        or not ordinary(AT.char) or not ordinary(AT.db) or not rawequal(AT.char,scope.owner)
        or not rawequal(AT.db,scope.profile) then return end
    pending[qid]=next(nextPending) and nextPending or nil
    snapshot.pending=snapshot.verifiedPending or snapshot.lastPending or false
    if number(now) then cache[qid]={time=now,membership=membership,value=snapshot,expires=expires,clock=GetTime,
        groupReader=IsInGroup,guidReader=UnitGUID,connectionReader=UnitIsConnected} end
    return snapshot
end

-- Optional read-only consumer: one query per held quest/update, never
-- per nameplate scan. Only positive exact objective rows are returned.
-- Absence means no verified positive need, not evidence of completion.
function AT.GetQuestPartyObjectiveNeeds(qid)
    if not questID(qid) then return end
    local channel=groupChannel()
    local snapshot=AT.GetQuestPartySnapshot(qid)
    local scope=sharedScope
    if not snapshot or not scope then return end
    local quests=C_QuestLog
    local reader=field(quests,"GetQuestObjectives")
    local localObjectives=call(reader,qid)
    if not is(localObjectives,"table") or #localObjectives>12 or not ordinary(C_QuestLog)
        or not rawequal(quests,C_QuestLog) or not rawequal(reader,field(quests,"GetQuestObjectives"))
        or scope~=sharedScope or not ordinary(AT.char) or not ordinary(AT.db)
        or not rawequal(AT.char,scope.owner) or not rawequal(AT.db,scope.profile)
        or not AT.IsQuestPartyProgressActive() then return end
    local found={}
    local function currentPeer(unit,guid)
        if not eq(call(UnitGUID,unit),guid) or not eq(call(UnitIsConnected,unit),true) then return false end
        if eq(call(UnitIsVisible,unit),true) and eq(call(quests and quests.IsUnitOnQuest,unit,qid),false) then
            -- Contradictory visible ordinary membership is not positive
            -- mob evidence even if an older native tooltip still lists it.
            return false
        end
        return eq(call(UnitGUID,unit),guid) and eq(call(UnitIsConnected,unit),true)
    end
    local function nativeID(o,keys)
        if not is(o,"table") then return end
        local id
        for _,key in ipairs(keys) do
            local v=o[key]
            if not ordinary(v) then return end
            if v~=nil then
                if not number(v) or v<=0 or v%1~=0 or id and id~=v then return end
                id=v
            end
        end
        return id
    end
    local function publish(member,index,label,kind,current,total)
        if not number(current) or not number(total) or current%1~=0 or total%1~=0 or current>=total
            or not label or not kind then return end
        local o=field(localObjectives,index)
        found[#found+1]={index=index,label=label,kind=kind,current=current,total=total,guid=member.guid,unit=member.unit,
            objectiveID=nativeID(o,{"objectiveID","objectiveId"}),
            itemID=kind=="item" and nativeID(o,{"itemID","itemId"}) or nil,
            npcID=kind~="item" and nativeID(o,{"npcID","creatureID","monsterID"}) or nil}
    end
    for _,member in ipairs(snapshot.members or {}) do
        if member.verifiedPending and member.objectiveEvidence and currentPeer(member.unit,member.guid) then
            if member.objectiveEvidence=="peer" then
                for _,row in ipairs(member.counts or {}) do
                    local label,kind=exactObjective(localObjectives,row.index,row.total)
                    if label==row.objectiveLabel and kind==row.kind then
                        publish(member,row.index,label,kind,row.current,row.total)
                    end
                end
            elseif member.objectiveEvidence=="native" and ordinary(C_TooltipInfo)
                and rawequal(member.objectiveTooltip,C_TooltipInfo)
                and rawequal(member.objectiveReader,field(C_TooltipInfo,"GetQuestPartyProgress")) then
                for index,o in ipairs(localObjectives) do
                    local _,total=objectiveIdentity(o)
                    local label,kind=exactObjective(localObjectives,index,total)
                    if label then
                        local matches,current=0,nil
                        for _,row in ipairs(member.counts or {}) do
                            local desc,required,count=objectiveIdentity({text=row.desc,numFulfilled=row.current,numRequired=row.total})
                            if desc==label and required==total then matches=matches+1;current=count end
                        end
                        if matches==1 then publish(member,index,label,kind,current,total) end
                    end
                end
            end
        end
    end
    if scope~=sharedScope or not ordinary(AT.char) or not ordinary(AT.db)
        or not rawequal(AT.char,scope.owner) or not rawequal(AT.db,scope.profile) or not AT.IsQuestPartyProgressActive() or groupChannel()~=channel
        or not ordinary(C_QuestLog) or not rawequal(quests,C_QuestLog) or not rawequal(reader,field(quests,"GetQuestObjectives")) then return end
    for i=#found,1,-1 do
        local row=found[i]
        if not currentPeer(row.unit,row.guid) then table.remove(found,i)
        else row.unit=nil end
    end
    return #found>0 and found or nil
end

function AT.TrimRankQuestPartyProgress(held)
    for qid in pairs(cache) do if not held[qid] then cache[qid]=nil end end
    for qid in pairs(pending) do if not held[qid] then pending[qid]=nil end end
    for _,store in ipairs({nativeDone,waitingForNativeReset}) do
        for guid,entries in pairs(store) do
            for qid in pairs(entries) do if not held[qid] and not (remote[guid] and remote[guid][qid]) then entries[qid]=nil end end
            if not next(entries) then store[guid]=nil end
        end
    end
end

-- Visible party announcements are independent of the addon-to-addon sync.
do
    local Q=C_QuestLog
    local prior,departed,queue,accepting,removedProof={},{},{},{},{}
    local sessionSettings,sessionChar,sendBlockedArm
    local active,scanPending,sendPending,rosterKey,sendBlocked,scanFallbackAt,paused
    local watchDirty,watchReading
    local unknownPause,sessionProof,coldAudience
    local objectiveRetries,lateRetries={},{}
    local sendFailureNoted
    -- Ephemeral local counters only. Never keep a quest ID/name, actor,
    -- payload, SavedVariables, or additional native query for diagnostics.
    local diagnostic={event="none",flow="inactive",objectives=0,whole=0,attempts=0,lastCall="none",lastChannel="none"}
    local diagnosticEvents={PLAYER_ENTERING_WORLD=true,GROUP_ROSTER_UPDATE=true,QUEST_LOG_UPDATE=true,QUEST_WATCH_UPDATE=true,
        UNIT_QUEST_LOG_CHANGED=true,QUEST_LOG_CRITERIA_UPDATE=true,QUEST_ACCEPTED=true,QUEST_REMOVED=true,QUEST_TURNED_IN=true,
        QUEST_COMPLETE=true,QUEST_AUTOCOMPLETE=true,BAG_UPDATE_DELAYED=true,PLAYER_REGEN_ENABLED=true,
        ADDON_RESTRICTION_STATE_CHANGED=true,ZONE_CHANGED_NEW_AREA=true,QUEST_WATCH_LIST_CHANGED=true,QUEST_DATA_LOAD_RESULT=true}
    -- Native objective labels in the held quest log include both countable
    -- item/kill rows and interaction, exploration and criteria rows.
    local objectiveKinds={item=true,monster=true,event=true,talkTo=true,criteriaTree=true,
        object=true,area=true,progressbar=true,interact=true,npc=true,talk=true,escort=true}
    local function id(v) return number(v) and v>0 and v%1==0 end
    -- Native stock chat explicitly redirects a user PARTY message to
    -- INSTANCE_CHAT when the home group is absent and instance group
    -- present. Raw addon sends have no such edit-box routing. Only a
    -- positively identified single ordinary non-raid party may own chat.
    local function announcementChannel()
        local home,instance=LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE
        if not ordinary(home) or not ordinary(instance) then return end
        if home==nil and instance==nil then
            local version,build=call(GetBuildInfo)
            if eq(version,"1.60.1") and (eq(build,"71619") or eq(build,71619)) then return end
            return "PARTY" -- legacy clients lacking native categories
        end
        if not number(home) or not number(instance) or home==instance then return end
        local h,i=call(IsInGroup,home),call(IsInGroup,instance)
        -- With a smaller home party inside a larger instance group, the
        -- active party tokens cannot attest to the home audience. Require
        -- exact per-GUID instance membership in rosterIdentity as well.
        if eq(h,true) and eq(i,true) and eq(call(IsInRaid,home),false)
            and eq(call(IsInRaid,instance),false) then
            local n,a,b=call(GetNumSubgroupMembers),call(GetNumSubgroupMembers,home),call(GetNumSubgroupMembers,instance)
            if id(n) and id(a) and id(b) and n==b and n<=4 then
                if a<n then return "INSTANCE_CHAT",instance,true end
                -- Equal-sized groups can have different members. A count
                -- tie is not proof that active party tokens belong to home.
                -- Preserve PARTY for an identical audience; use instance
                -- only when every ordinary active GUID belongs to instance
                -- and at least one is positively not in the home party.
                if a==n and is(C_PartyInfo,"table") and is(UnitGUID,"function") then
                    local api,readGUID=C_PartyInfo,UnitGUID
                    local member=field(api,"IsGUIDInGroup")
                    local different,valid=false,is(member,"function")
                    local seen={}
                    for index=0,n do
                        if not valid then break end
                        local guid=call(readGUID,index==0 and "player" or "party"..index)
                        if not is(guid,"string") or not guid:match("^Player%-[%w%-]+$") or seen[guid]
                            or not eq(call(member,guid,instance),true) then valid=false;break end
                        seen[guid]=true
                        local inHome=call(member,guid,home)
                        if eq(inHome,false) and index>0 then different=true
                        elseif not eq(inHome,true) then valid=false;break end
                    end
                    if valid and different and ordinary(C_PartyInfo) and rawequal(C_PartyInfo,api)
                        and rawequal(field(api,"IsGUIDInGroup"),member) and rawequal(UnitGUID,readGUID)
                        and eq(call(IsInGroup,home),true) and eq(call(IsInGroup,instance),true)
                        and eq(call(IsInRaid,home),false) and eq(call(IsInRaid,instance),false)
                        and eq(call(GetNumSubgroupMembers,home),n) and eq(call(GetNumSubgroupMembers,instance),n)
                        and eq(call(GetNumSubgroupMembers),n) then return "INSTANCE_CHAT",instance,true end
                end
            end
        end
        if eq(h,true) and (eq(i,false) or eq(i,true)) and eq(call(IsInRaid,home),false) then return "PARTY",home,i==true end
        if eq(h,false) and eq(i,true) and eq(call(IsInRaid,instance),false) then return "INSTANCE_CHAT",instance end
    end
    local function partySession()
        if not ordinary(C_QuestLog) or not rawequal(C_QuestLog,Q) then return end
        if not AT.db or AT.db.enabled==false or AT.db.rankQuestPartyAnnouncements~=true
            or not eq(call(IsInGroup),true) or not eq(call(IsInRaid),false)
            or not ordinary(C_ChatInfo) or (C_ChatInfo~=nil and type(C_ChatInfo)~="table") then return end
        local ok,send=pcall(chatMember,"SendChatMessage")
        if not ok or not ordinary(send) then return end
        if send==nil then send=SendChatMessage end
        if is(send,"function") then
            local channel,category=announcementChannel()
            if channel then return send,channel,category end
        end
    end
    local function partyChat()
        local send,channel,category=partySession()
        if send and outgoingOpen() then return send,channel,category end
        return nil
    end
    -- Party announcements do not depend on the optional party-progress
    -- feature. Coalesce a roster notification only when the complete public
    -- membership is positively unchanged (slot order is not membership).
    local function rosterIdentity()
        local channel,category,dual=announcementChannel()
        if not channel then return end
        if type(GetNumSubgroupMembers)~="function" or type(UnitGUID)~="function" then
            if category==nil then return false end
            return
        end
        local count
        if category~=nil then count=call(GetNumSubgroupMembers,category) else count=call(GetNumSubgroupMembers) end
        if not id(count) or count>4 then return end
        if category~=nil and not eq(call(GetNumSubgroupMembers),count) then return end
        local owner=call(UnitGUID,"player")
        if not is(owner,"string") or not owner:match("^Player%-[%w%-]+$") then return end
        local a,b,c,d
        local partyAPI,memberRead
        if dual then
            partyAPI=C_PartyInfo
            if not is(partyAPI,"table") then return end
            memberRead=field(partyAPI,"IsGUIDInGroup")
            if not is(memberRead,"function") or not eq(call(memberRead,owner,category),true) then return end
        end
        for i=1,count do
            local guid=call(UnitGUID,"party"..i)
            if not is(guid,"string") or not guid:match("^Player%-[%w%-]+$") or guid==owner or guid==a or guid==b or guid==c then return end
            if dual and not eq(call(memberRead,guid,category),true) then return end
            if i==1 then a=guid elseif i==2 then b=guid elseif i==3 then c=guid else d=guid end
        end
        if dual then
            local ch,cat,both=announcementChannel()
            if ch~=channel or cat~=category or both~=true
                or not ordinary(C_PartyInfo) or not rawequal(C_PartyInfo,partyAPI)
                or not rawequal(field(partyAPI,"IsGUIDInGroup"),memberRead)
                or not eq(call(GetNumSubgroupMembers,category),count)
                or not eq(call(GetNumSubgroupMembers),count) then return end
        end
        -- At most four validated peers. Sort the current values in locals
        -- so even a nested roster read needs no scratch tables or cache.
        if b and b<a then a,b=b,a end
        if d and d<c then c,d=d,c end
        if c and c<a then a,c=c,a end
        if d and d<b then b,d=d,b end
        if c and c<b then b,c=c,b end
        local peers
        if d then peers=a.."|"..b.."|"..c.."|"..d
        elseif c then peers=a.."|"..b.."|"..c
        elseif b then peers=a.."|"..b
        else peers=a end
        return channel..":"..owner..":"..peers
    end
    local function cleanChatText(text)
        if not is(text,"string") then return end
        -- Already clean single-spaced native titles and objectives.
        if text=="" then return end
        if not text:find("[^ -~]") and not text:find("[|{}]") and not text:find("^ ")
            and not text:find(" $") and not text:find("  ",1,true) then return text end
        text=text:gsub("|H.-|h(.-)|h","%1"):gsub("|[TA].-|[ta]","")
            :gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            :gsub("[%c|{}]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
        if text~="" then return text end
    end
    local function objectiveLabel(row)
        local label=cleanChatText(field(row,"text"))
        if label then
            -- Localized objectives can have a suffix after the live count.
            -- Remove an interior ratio only when the native row agrees.
            local n,total=field(row,"numFulfilled"),field(row,"numRequired")
            if number(n) and number(total) and label:find("%D%d+%s*/%s*%d+%s+%S") then
                label=label:gsub("(%d+)%s*/%s*(%d+)",function(a,b)
                    if tonumber(a)==n and tonumber(b)==total then return " " end
                end,1):gsub("%s+"," "):gsub("^ ",""):gsub(" $","")
            end
            label=label:gsub("^%s*[(]?%s*%d+%s*/%s*%d+%s*[)]?%s*[:%-]?%s*","")
                :gsub("%s*[(]?%s*%d+%s*/%s*%d+%s*[)]?%s*$",""):gsub("[%s:]+$","")
        end
        return label and label~="" and label or nil
    end
    local function clip(text,max)
        if #text<=max then return text end
        local cut=max-3
        while cut>0 and text:byte(cut+1)>=128 and text:byte(cut+1)<192 do cut=cut-1 end
        return text:sub(1,cut).."..."
    end
    local function acceptanceReadersCurrent(ticket)
        if not (ticket and ticket.log==Q and ordinary(C_QuestLog) and rawequal(Q,C_QuestLog)) then return false end
        local function same(key,name)
            local ok,reader=pcall(checkedMember,Q,name)
            return ok and ordinary(reader) and ordinary(ticket[key]) and rawequal(reader,ticket[key])
        end
        return same("ready","ReadyForTurnIn") and same("complete","IsComplete")
            and same("index","GetLogIndexForQuestID") and same("info","GetInfo") and same("heldRead","IsOnQuest")
    end
    local function acceptedCurrent(ticket)
        return ticket and ticket.held==true and acceptanceReadersCurrent(ticket)
    end
    local function clearRetryLane(lane,qid)
        local ticket=lane[qid]
        if not ticket then return end
        lane[qid]=nil
        for _,slot in pairs(ticket.slots) do
            if not slot.row.completed then slot.row.retryUsed=nil end
        end
    end
    local function clearObjectiveRetry(qid)
        clearRetryLane(objectiveRetries,qid)
        clearRetryLane(lateRetries,qid)
    end
    local function clearObjectiveRetries()
        for qid in pairs(objectiveRetries) do clearObjectiveRetry(qid) end
        for qid in pairs(lateRetries) do clearObjectiveRetry(qid) end
    end
    local function membershipReader(info)
        return info and info.IsGUIDInGroup
    end
    local function proofSource()
        local send,channel,category=partySession()
        local chat,partyInfo=C_ChatInfo,C_PartyInfo
        if not is(send,"function") or not is(channel,"string") or not number(category) or not is(chat,"table")
            or not ordinary(partyInfo) or partyInfo~=nil and type(partyInfo)~="table" then return end
        local ok,membership=pcall(membershipReader,partyInfo)
        if not ok or not ordinary(membership) or membership~=nil and type(membership)~="function" then return end
        local indexOK,index=pcall(checkedMember,Q,"GetLogIndexForQuestID")
        if not indexOK or not ordinary(index) or index~=nil and type(index)~="function" then return end
        local r={send=send,channel=channel,category=category,log=Q,chat=chat,group=IsInGroup,raid=IsInRaid,count=GetNumSubgroupMembers,guid=UnitGUID,clock=GetTime,
            partyInfo=partyInfo or false,membership=membership or false,
            ready=Q.ReadyForTurnIn,complete=Q.IsComplete,index=index or false,info=Q.GetInfo,heldRead=Q.IsOnQuest,objectives=Q.GetQuestObjectives,
            restriction=call(checkedMember,chat,"AreOutgoingAddonChatMessagesRestricted"),lock=call(checkedMember,chat,"InChatMessagingLockdown")}
        for _,k in ipairs({"group","raid","count","guid","clock","ready","complete","info","heldRead","objectives","restriction","lock"}) do
            if not is(r[k],"function") then return end
        end
        return r
    end
    local function sameProof(r)
        local live=proofSource()
        if not r or not live then return false end
        for k,v in pairs(r) do if not rawequal(v,live[k]) then return false end end
        return true
    end
    local function reset()
        diagnostic.flow="reset"
        clearObjectiveRetries()
        unknownPause,sessionProof,coldAudience=nil,nil,nil
        prior,departed,queue,accepting,removedProof={},{},{},{},{}
        sessionSettings,sessionChar,sendBlockedArm=nil,nil,nil
        active,scanPending,sendPending,rosterKey,sendBlocked,scanFallbackAt,paused=nil,nil,nil,nil,nil,nil,nil
        watchDirty,watchReading={},nil
    end
    -- Chat security gates are never bypassed. Only the previously
    -- observed, ordinary baseline and already queued permitted messages
    -- can survive a temporary restriction with the exact same party.
    -- Do not read quest progress or originate messages while paused.
    local function notePausedAcceptance(qid)
        if not paused or unknownPause then return end
        if paused==true then
            local now=call(GetTime)
            paused={at=number(now) and now or nil,proof=sessionProof,ids={},count=0}
        end
        local quiet=paused.paidQuiet
        if not quiet then quiet={count=0,ids={}};paused.paidQuiet=quiet end
        if quiet.ids[qid] then return end
        if quiet.count>=32 then quiet.overflow=true;return end
        quiet.count=quiet.count+1;quiet.ids[qid]=true
    end
    local function pause(logEvent,bagEvent)
        diagnostic.flow="paused"
        local live=rosterIdentity()
        if not partySession() or not active or not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char) then reset();return end
        clearObjectiveRetries()
        if unknownPause then
            local now=call(GetTime)
            if outgoingOpen() or not number(now) or now<unknownPause.at or now-unknownPause.at>120 or not sameProof(unknownPause.proof)
                or type(live)=="string" and live~=rosterKey then reset() end
            return
        end
        if type(live)~="string" then
            if outgoingOpen() then reset();return end
            -- Previously ordinary objective witnesses are inert while
            -- the native audience is unreadable. Never retain old queued
            -- sends, paid intents or acceptance callbacks in this case.
            local now=call(GetTime)
            if type(rosterKey)~="string" or not number(now) or not sameProof(sessionProof) then reset();return end
            local saved={}
            for qid,state in pairs(prior) do
                local rows,incompleteWitness={},false
                if not accepting[qid] then
                    for i,row in pairs(state.rows or {}) do
                        if type(row.label)=="string" and type(row.completed)=="boolean" then
                            rows[i]={kind=row.kind,total=row.total,completed=row.completed,label=row.label,inert=true}
                            if row.completed==false then incompleteWitness=true end
                        end
                    end
                end
                if state.completed or next(rows) then
                    saved[qid]={rows=rows,title=state.title,completed=state.completed==true or nil,
                        readyKnown=state.completed==true and true or nil,
                        inertReady=incompleteWitness and state.readyKnown==false or nil,
                        inertProof=incompleteWitness and sessionProof or nil,inertAt=now,inertRoster=rosterKey,
                        inertSettings=sessionSettings,inertChar=sessionChar}
                end
            end
            unknownPause={at=now,proof=sessionProof,prior=saved}
            prior,queue,accepting,removedProof={},{},{},{}
            scanPending,scanFallbackAt,sendPending,sendBlocked,sendBlockedArm=nil,nil,nil,nil,nil
            paused=true
            return
        end
        if live~=rosterKey then reset();return end
        paused=paused or true
        -- A player log notification has no quest ID. Preserve the same
        -- bounded prior witnesses once if chat closes before its scan.
        -- No quest API reads here. Resume validates each held ID again.
        if (logEvent==true or scanPending and scanPending.playerLog)
            and (paused==true or not paused.playerLog) and sameProof(sessionProof) then
            local now=call(GetTime)
            if number(now) and paused then
                if paused==true then paused={at=now,proof=sessionProof,ids={},count=0} end
                paused.playerLog=true
                for qid,state in pairs(prior) do
                    if paused.count>=32 then break end
                    if not paused.ids[qid] and not state.completed and not state.inertProof
                        and not accepting[qid] and not departed[qid] and next(state.rows or {}) then
                        paused.ids[qid]=state
                        paused.count=paused.count+1
                    end
                end
            end
        end
        -- A bag notification is a narrower wake than a player log change.
        -- Keep only previously held, incomplete item owners. Never consult
        -- the quest API during a restriction, even on a bag-event storm.
        if (bagEvent or scanPending and scanPending.logWake) and (paused==true or not paused.items and not paused.playerLog)
            and sameProof(sessionProof) then
            local now=call(GetTime)
            if number(now) and paused then
                if paused==true then paused={at=now,proof=sessionProof,ids={},count=0} end
                local items,count={},0
                paused.items=items
                for qid,state in pairs(prior) do
                    if count>=32 then break end
                    if not state.completed and not state.inertProof and not accepting[qid] and not departed[qid] then
                        for _,old in pairs(state.rows or {}) do
                            if old.kind=="item" and old.heldSample and old.completed==false and old.label
                                and number(old.observedCount) and old.observedCount>=0 and old.observedCount<old.total then
                                items[qid]=state
                                count=count+1
                                break
                            end
                        end
                    end
                end
            end
        end
        scanPending,scanFallbackAt=nil,nil
        for qid,ticket in pairs(accepting) do
            notePausedAcceptance(qid)
            local state=prior[qid]
            -- A quiet-only receipt cannot carry the old party's evidence.
            -- A known baseline since re-established in this same validated
            -- party (or an already-complete suppression) is still ordinary.
            if not (state and state.completed) and not acceptedCurrent(ticket)
                and not (ticket.quietOnly and state and state.readyKnown==false and acceptedCurrent(ticket.baselineProof)) then
                prior[qid]=nil
            end
        end
        accepting={}
        if sendPending then
            sendPending=nil
            local now=call(GetTime)
            sendBlocked=number(now) and now+1 or true;sendBlockedArm=nil
        end
    end
    -- An accepted native callback can be lost. A fresh ordinary event
    -- may retire only that expired receipt. No polling or extra timer.
    local function announcementTicket(delay)
        local now=call(GetTime)
        return {delay=delay,started=number(now) and now or nil}
    end
    local function announcementExpired(ticket)
        if not ticket then return false end
        local now=call(GetTime)
        if not number(now) then return false end
        if not number(ticket.started) or now<ticket.started then ticket.started=now;return false end
        return now-ticket.started>=ticket.delay+.6
    end
    local function completionMessage(qid,state,detail)
        local quest=state.title or cleanChatText(call(Q.GetTitleForQuestID,qid)) or ("Quest #"..qid)
        local mark=call(AT.GetPrimaryMarker)
        if not id(mark) or mark>8 then mark=8 end
        return ("{rt%d} [%s] %s"):format(mark,clip(quest,85),detail)
    end
    local function paidCurrent(proof,maxAge)
        if proof and proof.logExit and (proof.source~=sessionProof or not sameProof(proof.source)) then return false end
        if proof and (proof.nativePaidEvent or proof.lateReadyPaid)
            and (proof.source~=sessionProof or not sameProof(proof.source)) then return false end
        local reader=GetTime
        if not (proof and type(rosterKey)=="string" and proof.roster==rosterKey
            and rawequal(proof.settings,AT.db) and rawequal(proof.character,AT.char)
            and is(reader,"function") and rawequal(proof.clock,reader)) then return false end
        local now=call(reader)
        return number(now) and number(proof.at) and now>=proof.at and now-proof.at<=maxAge
            and rawequal(proof.settings,AT.db) and rawequal(proof.character,AT.char)
    end
    -- Under pressure only the last pending objective slot changes.
    -- Keep one count and one short example per quest, so removal or a
    -- new acceptance can revoke just that quest before the send.
    local function burstMessage(entry)
        local ids,total={},0
        for qid,part in pairs(entry.parts) do
            ids[#ids+1]=qid
            total=total+part.count
        end
        if total==0 then return end
        table.sort(ids)
        local text=entry.mark.." "..total..(total==1 and " objective complete" or " objectives complete")
        for i,qid in ipairs(ids) do
            local part=entry.parts[qid]
            local label=#ids<=3 and (": "..part.label) or ""
            local nextText=text..(i==1 and " - " or "; ").."["..part.title.."] x"..part.count..label
            if #nextText>220 then return text.." + "..(#ids-i+1).." more quests" end
            text=nextText
        end
        return text
    end
    local pendingFinalDetail
    local function sendNext()
        if not active or not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char) then reset();return end
        if announcementExpired(sendPending) then sendPending=nil end
        if sendPending then return end
        local send,channel=partyChat()
        if type(send)~="function" then pause();return end
        local live=rosterIdentity()
        if live==nil or live~=rosterKey then
            -- A timer can run before GROUP_ROSTER_UPDATE is delivered.
            -- Keep the legacy event-only behavior only when APIs are absent.
            reset();return
        end
        local currentSend,currentChannel=partyChat()
        if currentSend~=send or currentChannel~=channel then pause();return end
        if rosterIdentity()~=rosterKey then reset();return end
        paused=nil
        if queue[1]==nil then return end
        if not outgoingOpen() then pause();return end
        if sendBlocked then
            local now=call(GetTime)
            if not number(now) then return end
            if sendBlocked==true then sendBlocked=now+1 end
            if now<sendBlocked then
                if sendBlockedArm==sendBlocked then return end
                sendBlockedArm=sendBlocked
                -- A permitted queue can wake before the retained spacing
                -- deadline after a restriction/roster change. Use its same
                -- bounded spacing observer, not a new poll or resend.
                local delay=sendBlocked-now
                local ticket=announcementTicket(delay)
                sendPending=ticket
                if not armAfter(delay,function()
                    if sendPending~=ticket then return end
                    sendPending=nil;sendNext()
                end) and sendPending==ticket then sendPending=nil end
                return
            end
            sendBlocked,sendBlockedArm=nil,nil
        end
        while queue[1] and queue[1].paid and not paidCurrent(queue[1].paid,120) do table.remove(queue,1) end
        local entry=queue[1]
        if not entry then return end
        local message=entry.message
        if entry.paid then
            -- The ordinary native paid event was retained while sending
            -- was blocked. Resolve title/marker only after permission.
            -- A paid event can arrive while the verified final objective
            -- is waiting for chat permission. Keep its detail only for
            -- the same audience and unchanged native readers.
            if entry.paid.finalText and entry.paid.source==sessionProof and sameProof(sessionProof) then
                message=entry.paid.finalText
            else
                message=completionMessage(entry.qid,entry.paid,"Quest complete!")
            end
            if queue[1]~=entry or not paidCurrent(entry.paid,120) then return end
        end
        if entry.coldFinal then
            -- Consume once before any native read can reenter sendNext.
            local ticket=entry.coldFinal
            entry.coldFinal=nil
            message=call(pendingFinalDetail,entry,ticket) or message
            if queue[1]~=entry then return end
        end
        local finalSend,finalChannel=partyChat()
        if finalSend~=send or finalChannel~=channel then pause();return end
        if rosterIdentity()~=rosterKey then reset();return end
        if not outgoingOpen() then pause();return end
        -- Format after all potentially reentrant native permission reads.
        if queue[1]~=entry then return end
        if entry.parts then message=burstMessage(entry) end
        if not message then return end
        if not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char) then reset();return end
        table.remove(queue,1)
        diagnostic.attempts=diagnostic.attempts+1;diagnostic.lastChannel=channel;diagnostic.flow="native call attempted"
        -- The stock visible-chat API is void. A normal nil return is not a
        -- delivery receipt; an explicit refusal or error is never retried.
        local ok,result=pcall(send,message,channel)
        if not ok or eq(result,false) then diagnostic.lastCall="refused/error (not resent)"
        elseif ordinary(result) then diagnostic.lastCall="returned (delivery unconfirmed)"
        else diagnostic.lastCall="unreadable return (delivery unconfirmed)" end
        if (not ok or eq(result,false)) and not sendFailureNoted then
            sendFailureNoted=true
            call(AT.Say,"WoW did not confirm a quest announcement request. It was not resent.")
        end
        -- Space out simultaneous completions; never resend an attempted message.
        local ticket=announcementTicket(1)
        sendPending=ticket
        if not armAfter(1,function()
            if sendPending~=ticket then return end
            sendPending=nil;sendNext()
        end) and sendPending==ticket then
            sendPending=nil
            -- The attempted message is not retried. A later fresh event can
            -- drain the same-roster queue only after the native rate window.
            local now=call(GetTime)
            sendBlocked=number(now) and now+1 or true;sendBlockedArm=nil
        end
    end
    -- Removal cancels queued rows. If Ready already owns the final row,
    -- fold this acceptance's other unsent credits into that same notice.
    -- Use only queued, sanitized text. No native reads during chat lockdown.
    local function exitDetail(qid,entry)
        if not entry.finalBytes then return (entry.credit or entry.folded) and entry.message end
        -- Ready may follow an earlier scan which queued every finished
        -- objective. Count only credits still waiting for this acceptance.
        local last=entry.credit
        local count,extra=last and 1 or 0,nil
        for _,pending in ipairs(queue) do
            local part=pending.parts and pending.parts[qid]
            local row=pending.qid==qid and not pending.whole and pending.credit
            if part or row then
                count=count+(part and part.count or 1)
                if not extra then extra={} end
                if #extra<4 then
                    local label=part and part.label or row.label
                    if row and row.total>0 then label=label..": "..row.total.."/"..row.total end
                    extra[#extra+1]=clip(label,46)
                end
            end
        end
        if not extra then return last and entry.message end
        local summary=table.concat(extra,", ")
        if last then
            local amount=last.total>0 and (": "..last.total.."/"..last.total) or ""
            summary=clip(last.label..amount,46)..", "..summary
        end
        if count>1 then summary=count.." objectives complete - "..summary end
        return entry.message:sub(1,-entry.finalBytes-1)..clip(summary,125).." - Quest complete!"
    end
    -- A rate-limited message belongs to one acceptance of one quest.
    -- Keep the current send window and the order of all other quests.
    local function retireQuest(qid,rowsOnly,pausedAccepted)
        if pausedAccepted then notePausedAcceptance(qid) end
        local pendingWhole
        clearObjectiveRetry(qid)
        for i=#queue,1,-1 do
            local entry=queue[i]
            if entry.parts then
                if entry.parts[qid] then
                    entry.parts[qid]=nil
                    entry.partCount=entry.partCount-1
                end
                if not next(entry.parts) then table.remove(queue,i) end
            elseif entry.qid==qid and rowsOnly and entry.whole then
                if entry.finalBytes then
                    local detail=exitDetail(qid,entry)
                    if detail then entry.message,entry.folded=detail,true end
                    entry.finalBytes=nil
                end
                pendingWhole=true
            elseif entry.qid==qid then
                table.remove(queue,i)
                -- Removal can precede a real turn-in. The unsent ready
                -- notice must not suppress that subsequent event.
                if entry.whole and prior[qid] then prior[qid].completed=nil end
            end
        end
        return pendingWhole
    end
    local function knownPaidWitness(qid,xp,money)
        local state=prior[qid]
        local queued
        for _,entry in ipairs(queue) do
            if entry.qid==qid and entry.whole then queued=entry;break end
        end
        local nativePaidEvent
        local source=sessionProof
        -- A live first-Ready was silent, but its ordinary held receipt can
        -- identify this unannounced quest for a later native paid event.
        -- No quest API read while native chat is restricted.
        local function lateCurrent()
            return state and state.lateReady==true and state.completed==true
                and prior[qid]==state and not accepting[qid]
                and (not departed[qid] or departed[qid]=="removed")
                and active and source and sessionProof==source and sameProof(source)
                and rawequal(sessionSettings,AT.db) and rawequal(sessionChar,AT.char)
                and type(rosterKey)=="string" and rosterIdentity()==rosterKey
                and partySession() and prior[qid]==state and not accepting[qid]
                and (not departed[qid] or departed[qid]=="removed")
        end
        local lateReadyPaid=lateCurrent() and true or nil
        if not (queued or lateReadyPaid or state and state.readyKnown==false and not state.completed
            and (not accepting[qid] or acceptedCurrent(accepting[qid]))) then
            -- A collapsed or unwatched quest may have no prior held-row
            -- receipt. QUEST_TURNED_IN is a synchronous ordinary paid
            -- witness, not a quest query. Use only the exact same paused
            -- audience, with a positive native reward and unchanged
            -- source; never revive an acceptance/removal/ready receipt.
            local quiet=type(paused)=="table" and paused.paidQuiet
            if state or not paused or unknownPause or accepting[qid] or departed[qid]
                or quiet and (quiet.overflow or quiet.ids[qid])
                or not id(qid) or not number(xp) or xp%1~=0 or not number(money) or money%1~=0
                or xp==0 and money==0 or not active or type(rosterKey)~="string"
                or not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char)
                or not sessionProof or not sameProof(sessionProof) or rosterIdentity()~=rosterKey
                or not partySession() or outgoingOpen() then return end
            nativePaidEvent=true
        end
        local now=call(GetTime)
        if number(now) and type(rosterKey)=="string" and rosterIdentity()==rosterKey and is(GetTime,"function") then
            if nativePaidEvent and (not active or not paused or unknownPause or prior[qid] or accepting[qid]
                or departed[qid] or not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char)
                or not sameProof(sessionProof) or rosterIdentity()~=rosterKey or outgoingOpen()) then return end
            if lateReadyPaid and not lateCurrent() then return end
            return {title=state and state.title,roster=rosterKey,at=now,clock=GetTime,settings=AT.db,character=AT.char,
                finalText=queued and exitDetail(qid,queued),source=sessionProof,nativePaidEvent=nativePaidEvent,lateReadyPaid=lateReadyPaid}
        end
    end
    local function rememberRemoved(qid,proof)
        local count=0
        for id,old in pairs(removedProof) do
            if not paidCurrent(old,10) then removedProof[id]=nil else count=count+1 end
        end
        if proof and (removedProof[qid] or count<32) then removedProof[qid]=proof end
    end
    local function queuePaid(qid,proof)
        if not paidCurrent(proof,10) then return end
        local n=0
        for _,entry in ipairs(queue) do
            if entry.qid==qid and entry.whole then return end
            if entry.paid then n=n+1 end
        end
        local now=call(GetTime)
        if n<32 and number(now) then
            proof.at=now
            queue[#queue+1]={qid=qid,whole=true,paid=proof}
            diagnostic.whole=diagnostic.whole+1;diagnostic.flow="queued"
        end
    end
    local function announceCompletion(qid,state,detail,whole,example)
        local entry={qid=qid,whole=whole,message=completionMessage(qid,state,detail),example=example}
        queue[#queue+1]=entry
        if whole then diagnostic.whole=diagnostic.whole+1 else diagnostic.objectives=diagnostic.objectives+1 end
        diagnostic.flow="queued"
        return entry
    end
    -- The shared HUD helper intentionally returns false for unknown
    -- readiness. Announcements need a positively ordinary old false,
    -- or a native paid event, not an invented incomplete baseline.
    local function observedReady(qid,guard)
        local ready=call(Q.ReadyForTurnIn,qid)
        if eq(ready,true) or eq(ready,1) then return true end
        if guard and not guard() then return end
        local complete=call(Q.IsComplete,qid)
        if eq(complete,true) or eq(complete,1) then return true end
        if guard and not guard() then return end
        local index=call(Q.GetLogIndexForQuestID,qid)
        if guard and not guard() then return end
        local row=id(index) and call(Q.GetInfo,index)
        local state=field(row,"questID")==qid and field(row,"isComplete")
        if eq(state,true) or eq(state,1) then return true end
        if eq(ready,false) or eq(ready,0) or eq(complete,false) or eq(complete,0)
            or field(row,"questID")==qid and (eq(state,false) or eq(state,0)) then return false end
    end
    local function objectiveCompleteMessage(qid,state,kind,total,label,index)
        if not label then return end
        if #queue>=12 then
            for i=#queue,1,-1 do
                local entry=queue[i]
                if not entry.whole then
                    if not entry.parts then
                        local old=prior[entry.qid]
                        entry.mark=entry.message:match("^{rt%d}") or "{rt8}"
                        entry.parts={[entry.qid]={count=1,title=clip(old and old.title or ("Quest #"..entry.qid),29),
                            label=clip(entry.example,29)}}
                        entry.partCount=1
                        entry.qid,entry.message,entry.example=nil,nil,nil
                    end
                    local part=entry.parts[qid]
                    if not part then
                        -- Match the 512-entry active log scan ceiling even under malformed event floods.
                        if entry.partCount>=512 then return end
                        entry.partCount=entry.partCount+1
                        part={count=0,title=clip(state.title or ("Quest #"..qid),29),label=clip(label,29)}
                        entry.parts[qid]=part
                    end
                    part.count=part.count+1
                    diagnostic.objectives=diagnostic.objectives+1;diagnostic.flow="queued"
                    return
                end
            end
            -- A queue consisting solely of independent Ready/paid notices
            -- has no objective slot yet. Never replace a turn-in receipt.
        end
        local example=label
        label=clip(label,120)..(total>0 and (": "..total.."/"..total) or "")
        local entry=announceCompletion(qid,state,clip(label,138).." (complete)",nil,example)
        entry.index,entry.credit=index,state.rows[index]
    end
    local function finalCredit(old,row)
        local count=field(row,"numFulfilled")
        return old and old.completed==false and old.label and not old.inert
            and old.kind==field(row,"type") and old.total==field(row,"numRequired")
            and number(count) and count%1==0 and count>=old.total
            and field(row,"finished")==true and old.label==objectiveLabel(row)
    end
    -- Ready can precede its objective list. Only an already rate-limited
    -- unsent Ready may gain detail. No timer, new message or resend.
    pendingFinalDetail=function(entry,ticket)
        local qid,state=entry.qid,ticket.state
        local now=call(GetTime)
        local function current()
            return active and not paused and not unknownPause and not state.inertProof
                and ticket.roster==rosterKey and partyChat() and active
                and rawequal(sessionSettings,AT.db) and rawequal(sessionChar,AT.char)
                and queue[1]==entry and prior[qid]==state and not departed[qid] and not accepting[qid]
        end
        if not number(now) or now<=ticket.at or now-ticket.at>30 or not current() or not sameProof(ticket.proof)
            or not eq(call(Q.IsOnQuest,qid),true) or not current()
            or observedReady(qid,current)~=true or not current() or not sameProof(ticket.proof)
            or rosterIdentity()~=ticket.roster or not current() then return end
        local rows=call(ticket.proof.objectives,qid)
        if not is(rows,"table") or not current() then return end
        local n,detail=0,""
        for i=1,math.min(#rows,32) do
            local old=state.rows[i]
            if finalCredit(old,field(rows,i)) then
                n=n+1
                if #detail<125 then
                    local amount=old.total>0 and (": "..old.total.."/"..old.total) or ""
                    detail=detail..(n>1 and ", " or "")..old.label..amount
                end
            end
        end
        if n==0 or not current() or not eq(call(Q.IsOnQuest,qid),true) or not current()
            or not sameProof(ticket.proof) or rosterIdentity()~=ticket.roster or not current() then return end
        if n>1 then detail=n.." objectives complete - "..detail end
        return completionMessage(qid,state,clip(detail,125).." - Quest complete!")
    end
    -- Ready and objective credit can arrive in the same scan. Include
    -- every proven last-row transition, folding Ready into the last notice.
    local function finalMessage(qid,state,last,lastIndex)
        local detail="Quest complete!"
        if last then
            local amount=last.total>0 and (": "..last.total.."/"..last.total) or ""
            detail=clip(last.label..amount,125).." - "..detail
        end
        local entry=announceCompletion(qid,state,detail,true)
        entry.index,entry.credit=lastIndex,last
        entry.finalBytes=#detail
        return entry
    end
    local function announceFinal(qid,state,held,confirmedRows)
        -- A deferred Ready check may already have proved the last row.
        -- Use that same synchronous list for detail, never a cached event
        -- payload or a second potentially empty native read.
        local ok,rows=confirmedRows~=nil,confirmedRows
        if not ok and eq(held,true) and next(state.rows) then ok,rows=pcall(Q.GetQuestObjectives,qid) end
        if not ok then rows=nil end
        if prior[qid]~=state or departed[qid] or not active then return end
        local last,lastIndex
        if is(rows,"table") and not state.inertProof and eq(call(Q.IsOnQuest,qid),true)
            and prior[qid]==state and not departed[qid] then
            for i=1,math.min(#rows,32) do
                local old,row=state.rows[i],field(rows,i)
                if finalCredit(old,row) then
                    if last then objectiveCompleteMessage(qid,state,last.kind,last.total,last.label,lastIndex) end
                    last,lastIndex=old,i
                end
            end
        end
        local entry=finalMessage(qid,state,last,lastIndex)
        if ok and ordinary(rows) and rows==nil and not state.inertProof and not accepting[qid]
            and type(rosterKey)=="string" and sessionProof and (sendPending or queue[1]~=entry or sendBlocked) then
            local at=call(GetTime)
            if number(at) then entry.coldFinal={state=state,at=at,proof=sessionProof,roster=rosterKey} end
        end
    end
    -- Native Ready can settle after the last visible objective is already
    -- finished. A whole-quest wake needs every ordinary current objective
    -- and the same earlier observed row identity, not full counts alone.
    local function finishedQuestWitness(state,list)
        if state.readyKnown~=false or state.completed or not is(list,"table") or #list<1 or #list>32 then return end
        local witness={}
        for key in pairs(list) do if not id(key) or key>#list then return end end
        for i=1,#list do
            local row=field(list,i)
            local old=state.rows[i]
            local label,kind,total,count=objectiveLabel(row),field(row,"type"),field(row,"numRequired"),field(row,"numFulfilled")
            if not old or old.completed~=true or not label or not objectiveKinds[kind]
                or old.label~=label or old.kind~=kind or old.total~=total or not number(total) or total%1~=0
                or not number(count) or count%1~=0 or count<total or field(row,"finished")~=true
                or total==0 and (kind=="item" or kind=="monster" or count~=0) then return end
            witness[i]=old
        end
        return witness
    end
    local function sameFinishedQuest(state,witness,list)
        local live=finishedQuestWitness(state,list)
        if not live or #live~=#witness then return false end
        for i,row in ipairs(live) do if row~=witness[i] then return false end end
        return true
    end
    -- A spent partial check may be reopened once by a later scoped signal.
    -- Require the same held row and unique label/total in both snapshots.
    -- Index each snapshot once. A duplicate label/total disqualifies
    -- both occurrences, regardless of traversal order.
    local function uniqueProgress(rows,raw)
        local labels,unique={},{}
        for i=1,32 do
            local ok,row=pcall(checkedMember,rows,i)
            if not ok or not ordinary(row) then return false end
            if row~=nil then
                if not is(row,"table") then return false end
                local name,needed
                if raw then name,needed=objectiveLabel(row),field(row,"numRequired")
                else name,needed=row.label,row.total end
                if not name or not number(needed) then return false end
                local totals=labels[name]
                if not totals then totals={};labels[name]=totals end
                local first=totals[needed]
                if first then unique[first]=nil
                else totals[needed]=i;unique[i]=true end
            end
        end
        return unique
    end
    -- An ordinary empty objective array can precede publication. A sparse
    -- or unreadable table is not evidence of an empty list.
    local function emptyObjectives(list)
        if not is(list,"table") then return false end
        local ok,key=pcall(next,list)
        return ok and ordinary(key) and key==nil
    end
    local function retryObjective(qid,state,index,previous,label,early,wholeRows,signal)
        local reopened
        if state.completed or accepting[qid] or unknownPause then return end
        if wholeRows then
            if state.finalReadyTried then return end
        else
            if not previous or not label then return end
            if early~=nil and previous.earlyWakeCount==early then
                local activeTicket=objectiveRetries[qid]
                if not signal or not previous.heldSample
                    or previous.partialCount~=early or previous.observedCount~=early
                    or previous.completed~=false or previous.label~=label
                    or state.rows[index]~=previous then return end
                if signal.watch then
                    if previous.partialTree~="watch" and previous.partialTree~="log" then return end
                elseif signal.tree~=previous.partialTree or signal.label~=label
                    or signal.count~=previous.total or signal.total~=previous.total then return end
                if signal.unique==nil then signal.unique=uniqueProgress(state.rows,false) end
                if not signal.unique or not signal.unique[index] then return end
                if activeTicket and activeTicket.signal~=signal then
                    -- The final criteria event can overtake the partial check.
                    -- Keep that exact row on its original clock. A watch alone
                    -- cannot extend the check, and the event never grants credit.
                    local slot=activeTicket.slots[index]
                    if signal.watch or activeTicket.state~=state or not slot or slot.row~=previous
                        or not slot.early or slot.earlyCount~=early or slot.label~=label then return end
                    previous.partialTree,previous.partialCount=nil,nil
                    activeTicket.reopened=true
                    slot.reopened,slot.late,slot.finalSignal=true,true,true
                    return
                end
                reopened=true
            elseif previous.retryUsed then return end
        end
        local ticket=objectiveRetries[qid]
        local now=call(GetTime)
        if not number(now) or type(rosterKey)~="string" then return end
        if not ticket then
            local count=0;for _ in pairs(objectiveRetries) do count=count+1 end
            local proof=proofSource()
            if count>=16 or not proof or rosterIdentity()~=rosterKey or not partyChat() then return end
            ticket={state=state,roster=rosterKey,settings=sessionSettings,char=sessionChar,proof=proof,at=now,attempt=0,slots={},signal=signal}
            objectiveRetries[qid]=ticket
        elseif ticket.state~=state then return end
        if wholeRows then
            state.finalReadyTried=true;ticket.wholeRows=wholeRows
        else
            if reopened then
                previous.partialTree,previous.partialCount=nil,nil
                ticket.reopened=true
            end
            previous.retryUsed=true
            if early~=nil then previous.earlyWakeCount=early end
            local priorSlot=ticket.slots[index]
            local late=early==nil and ticket.attempt==2 and (not priorSlot
                or priorSlot.early and priorSlot.row==previous and priorSlot.label==label)
            -- A second partial advance can arrive after the first check.
            -- Let the same witnessed row share the existing final check,
            -- only for a strictly higher count, never a repeated wake.
            if ticket.attempt==2 and priorSlot and priorSlot.early and priorSlot.row==previous
                and priorSlot.label==label and number(early) and number(priorSlot.earlyCount)
                and priorSlot.earlyCount>=0 and early>priorSlot.earlyCount and early<previous.total then
                late=true
            end
            ticket.slots[index]={row=previous,label=label,early=early~=nil,earlyCount=early,late=late,reopened=reopened}
        end
        if ticket.attempt~=0 then return end
        local lane=objectiveRetries
        local function current()
            local time=call(GetTime)
            return lane[qid]==ticket and active and not paused and not unknownPause
                and prior[qid]==state and not departed[qid] and not accepting[qid] and not state.completed
                and rawequal(ticket.settings,AT.db) and rawequal(ticket.char,AT.char)
                and type(rosterKey)=="string" and ticket.roster==rosterKey and number(time) and time>=ticket.at and time-ticket.at<=2
                and partyChat()~=nil and sameProof(ticket.proof) and rosterIdentity()==ticket.roster and partyChat()~=nil
        end
        local function finish() if lane[qid]==ticket then lane[qid]=nil end end
        local function settle()
            if not current() then finish();return end
            local held=call(Q.IsOnQuest,qid)
            if not eq(held,true) or not current() then finish();return end
            local ready=observedReady(qid,current)
            if not current() then finish();return end
            -- GetQuestObjectives may return nothing during publication.
            -- Keep the existing second check only for an ordinary missing
            -- result. Never grant credit, restart a spent ticket or retry
            -- through a denied reader, a changed audience or stale owner.
            local function armLate(slots)
                if not current() or lateRetries[qid] then finish();return end
                -- Free the regular lane for new objectives during this one
                -- last check. Neither ticket can retire the other.
                local n=0;for _ in pairs(lateRetries) do n=n+1 end
                if n>=16 then finish();return end
                finish()
                lane=lateRetries;lane[qid]=ticket
                ticket.slots,ticket.wholeRows,ticket.attempt=slots,nil,3
                if armAfter(.65,settle) then return end
                finish()
            end
            local function readRows()
                local ok,list=pcall(ticket.proof.objectives,qid)
                if ok and ordinary(list) and current() then
                    if ticket.reopened and emptyObjectives(list) then list=nil end
                    if type(list)=="table" then
                        if ticket.reopened then
                            local unique=uniqueProgress(list,true)
                            for i,slot in pairs(ticket.slots) do
                                if slot.reopened and (not unique or not unique[i] or not slot.row.heldSample
                                    or slot.row.observedCount~=slot.earlyCount) then
                                    ticket.slots[i]=nil
                                    if ticket.siblings then ticket.siblings[i]=nil end
                                end
                            end
                        end
                        return list
                    end
                    if list==nil and ticket.attempt<2 then
                        ticket.attempt=ticket.attempt+1
                        if armAfter(.65,settle) then return end
                    elseif list==nil and ticket.attempt==2 and ticket.reopened then
                        local late
                        for i,slot in pairs(ticket.slots) do
                            if slot.finalSignal then late=late or {};late[i]=slot end
                        end
                        if late then armLate(late);return end
                    end
                end
                finish()
            end
            if eq(ready,true) or eq(ready,1) then
                local fullWitness
                if ticket.wholeRows then
                    local list=readRows()
                    if not list then return end
                    fullWitness=sameFinishedQuest(state,ticket.wholeRows,list)
                    if not fullWitness then ticket.wholeRows=nil end
                end
                for _,slot in pairs(ticket.slots) do if not slot.early then fullWitness=true;break end end
                local confirmedRows
                if not fullWitness then
                    local list=readRows()
                    if not list then return end
                    local matched=false
                    for i,slot in pairs(ticket.slots) do
                        local row=field(list,i)
                        local count=field(row,"numFulfilled")
                        if state.rows[i]==slot.row and slot.row.completed==false and objectiveLabel(row)==slot.label
                            and field(row,"type")==slot.row.kind and field(row,"numRequired")==slot.row.total
                            and field(row,"finished")==true and number(count) and count%1==0
                            and count>=slot.row.total then matched=true;break end
                    end
                    if not matched or not current() then finish();return end
                    confirmedRows=list
                end
                local newComplete=state.readyKnown==false
                state.completed,state.readyKnown=true,true
                finish()
                if newComplete then announceFinal(qid,state,true,confirmedRows);sendNext() end
                return
            end
            local list=readRows()
            if not list then return end
            local pending,transition,late=false,false,nil
            for i=1,32 do
                local slot=ticket.slots[i]
                local sibling=not slot and ticket.attempt<=2 and ticket.siblings and ticket.siblings[i]
                if sibling and sibling.heldBefore and not sibling.advanced and sibling.count>=0
                    and state.rows[i]==sibling.row and sibling.row.heldSample
                    and sibling.row.observedCount==sibling.count and sibling.row.label==sibling.label
                    and finalCredit(sibling.row,field(list,i)) then
                    if not current() then finish();return end
                    sibling.row.completed=true;transition=true
                    objectiveCompleteMessage(qid,state,sibling.row.kind,sibling.row.total,sibling.label,i)
                elseif slot then
                if not current() then finish();return end
                local row=field(list,i)
                local previous=state.rows[i]
                if previous==slot.row and previous.completed==false and objectiveLabel(row)==slot.label
                    and field(row,"type")==previous.kind and field(row,"numRequired")==previous.total then
                    local count,finished=field(row,"numFulfilled"),field(row,"finished")
                    if number(count) and count%1==0 and count>=previous.total and finished==true then
                        previous.completed=true;transition=true
                        objectiveCompleteMessage(qid,state,previous.kind,previous.total,slot.label,i)
                        ticket.slots[i]=nil
                    elseif number(count) and count%1==0 and (count>=previous.total or slot.early and number(slot.earlyCount) and count>=slot.earlyCount) then
                        local ok,raw=pcall(checkedMember,row,"finished")
                        if ok and ordinary(raw) and (raw==false or raw==nil) then
                            pending=true
                            -- A different full counter may have joined just before
                            -- the last check. Give only that new row its second
                            -- confirmation, within the original two-second lease.
                            if slot.late and ticket.attempt==2 and raw==false then
                                late=late or {};late[i]=slot
                            end
                        else ticket.slots[i]=nil end
                    else ticket.slots[i]=nil end
                else ticket.slots[i]=nil end
                end
            end
            if not current() then finish();return end
            if ticket.wholeRows then
                if eq(ready,false) and sameFinishedQuest(state,ticket.wholeRows,list) then pending=true
                else ticket.wholeRows=nil end
            elseif transition and eq(ready,false) and not state.finalReadyTried and ticket.attempt<2 then
                local witness=finishedQuestWitness(state,list)
                if witness then state.finalReadyTried=true;ticket.wholeRows=witness;pending=true end
            end
            if current() then sendNext() end
            if late and ticket.attempt==2 then armLate(late);return
            elseif pending and ticket.attempt<2 and current() then
                ticket.attempt=ticket.attempt+1
                if armAfter(.65,settle) then return end
            end
            finish()
        end
        ticket.attempt=1
        if not armAfter(.55,settle) then finish() end
    end
    local function clearInert(state)
        state.inertReady,state.inertProof,state.inertAt,state.inertRoster,state.inertSettings,state.inertChar=nil,nil,nil,nil,nil,nil
    end
    local function inertCurrent(state)
        if not state or not state.inertProof then return true end
        local now=call(GetTime)
        return number(now) and number(state.inertAt) and now>=state.inertAt and now-state.inertAt<=120
            and state.inertRoster==rosterKey and rawequal(state.inertSettings,AT.db) and rawequal(state.inertChar,AT.char)
            and sameProof(state.inertProof) and partyChat()~=nil and rosterIdentity()==state.inertRoster and partyChat()~=nil
    end
    local function publishWatch(qid,state,guard)
        if guard() and not prior[qid] and not departed[qid] and not accepting[qid] and eq(call(Q.IsOnQuest,qid),true) and guard() and not prior[qid] and not departed[qid] and not accepting[qid] then prior[qid]=state end
    end
    local function observe(qid,allow,title,requireHeld,guard,scopeWake,resume,logProgress,baselineOnly,finalWake,criterion)
        if not partyChat() then pause();return false end
        if not id(qid) or departed[qid] or guard and (prior[qid] or accepting[qid]) then return end
        local quiet=accepting[qid]
        local proof
        if quiet and quiet.quietOnly and not quiet.baselineProof then
            proof={log=Q,ready=Q.ReadyForTurnIn,complete=Q.IsComplete,index=Q.GetLogIndexForQuestID,
                info=Q.GetInfo,heldRead=Q.IsOnQuest}
        end
        local held=call(Q.IsOnQuest,qid)
        if eq(held,false) or requireHeld and not eq(held,true) then return end
        if removedProof[qid] and removedProof[qid].logExit then removedProof[qid]=nil end
        -- A native held query can itself be followed by a new restriction.
        -- Recheck before asking any native readiness/goal questions.
        if not partyChat() then pause();return false end
        if guard and not guard() then return end
        if proof then proof.held=eq(held,true) end
        local state=prior[qid]
        -- An acceptance row cannot authorize later timer or full-log
        -- credit through an unknown held result or a different reader.
        if state and state.confirmingReady then return end
        local accepted=state and state.acceptedReader
        if accepted and (not eq(held,true) or not rawequal(accepted.log,C_QuestLog)
            or not rawequal(accepted.heldRead,Q.IsOnQuest)
            or not rawequal(accepted.objectives,Q.GetQuestObjectives)) then return end
        if not inertCurrent(state) then reset();return false end
        -- The first accepted already-ready state remains silent. Once
        -- an ordinary incomplete baseline exists, a real subsequent
        -- objective/ready event is not suppressed by the quiet window.
        local rowWake=allow and quiet and state and not state.completed and not quiet.quietOnly
        allow=allow and (not accepting[qid] or state and state.readyKnown==false and acceptedCurrent(accepting[qid]))
        local ready=observedReady(qid,guard)
        if resume and not resume() then return end
        if not partyChat() then pause();return false end
        if guard and not guard() then return end
        if not inertCurrent(state) then reset();return false end
        local complete=eq(ready,true) or eq(ready,1)
        local incomplete=eq(ready,false) or eq(ready,0)
        if baselineOnly and complete then return end
        if state and state.inertReady then
            if complete then
                -- Whole ready may be the last objective completing during
                -- an unreadable audience window. Restore its pre-window
                -- ordinary incomplete receipt only after exact same native
                -- objective identity and positive full/finished data now.
                if not eq(held,true) then return end
                local evidence=call(Q.GetQuestObjectives,qid)
                if not partyChat() then pause();return false end
                if not inertCurrent(state) then reset();return false end
                if prior[qid]~=state or departed[qid] or accepting[qid] then return end
                if not is(evidence,"table") then return end
                local matched=false
                for i,old in pairs(state.rows) do
                    if old.inert and old.completed==false then
                        local row=field(evidence,i)
                        local count=field(row,"numFulfilled")
                        if objectiveLabel(row)==old.label and field(row,"type")==old.kind
                            and field(row,"numRequired")==old.total and field(row,"finished")==true
                            and number(count) and count%1==0 and count>=old.total then matched=true;break end
                    end
                end
                clearInert(state)
                if matched then state.readyKnown=false end
            elseif incomplete then state.inertReady=nil end
        end
        local newComplete=complete and state and state.readyKnown==false and not state.completed
        if guard and state then return end -- a newer native event already owns this quest
        if not state then
            state={rows={}}
            -- A held quest under a collapsed, unwatched header can first
            -- be discovered already Ready on a later live progress wake.
            -- Do not invent a Ready transition, but don't let this silent
            -- first observation suppress its independently paid event.
            if allow and not guard and not quiet and complete and eq(held,true) then state.lateReady=true end
            if not guard then prior[qid]=state end
        end
        state.title=title or state.title
        -- A quiet acceptance timer can see the last kill before the
        -- native progress event. Do not consume an already proven held
        -- incomplete baseline on that silent read. A paid turn-in still
        -- follows the normal independent event path.
        if newComplete and not allow and quiet and not quiet.progress and not quiet.quietOnly
            and quiet.heldRows and eq(held,true) and type(rosterKey)=="string" and quiet.roster==rosterKey
            and quiet.rowProof==sessionProof and sameProof(sessionProof) and acceptedCurrent(quiet) then
            for i,old in pairs(quiet.heldRows) do
                if old==state.rows[i] and old.heldSample and old.completed==false and old.label
                    and number(old.observedCount) and old.observedCount<old.total then
                    local now=call(GetTime)
                    if number(now) and prior[qid]==state and accepting[qid]==quiet and not departed[qid] then
                        state.quietReady=now
                        return
                    end
                end
            end
        end
        local confirmed
        if state.quietReady then
            -- Only an actual scoped or player-log wake can confirm this
            -- transition. Unrelated scans, timers and metadata cannot.
            if not (scopeWake or logProgress or finalWake) then return end
            local at=state.quietReady
            if newComplete then
                local now=call(GetTime)
                if allow and not quiet and not state.inertProof and eq(held,true)
                    and number(now) and now>=at and now-at<=2 and sameProof(sessionProof)
                    and partyChat() and rosterIdentity()==rosterKey and partyChat() then
                    state.confirmingReady=true
                    local list=call(Q.GetQuestObjectives,qid)
                    state.confirmingReady=nil
                    if is(list,"table") then
                        for i,old in pairs(state.rows) do
                            if old.heldSample and number(old.observedCount) and old.observedCount<old.total
                                and finalCredit(old,field(list,i)) then confirmed=list;break end
                        end
                    end
                end
                if not partyChat() then pause();return false end
                if prior[qid]~=state or departed[qid] or accepting[qid] or state.completed then return end
                allow=confirmed and eq(call(Q.IsOnQuest,qid),true) and sameProof(sessionProof)
                    and rosterIdentity()==rosterKey and partyChat() and prior[qid]==state and not departed[qid]
                    and not state.completed
                if not allow and number(now) and now>=at and now-at<=2 then return end
            elseif not incomplete then return end
            state.quietReady=nil
        end
        if complete then state.completed,state.readyKnown=true,true
        elseif incomplete then
            state.readyKnown=false
            state.exitSource=eq(held,true) and sessionProof or nil
            -- QUEST_ACCEPTED may precede publication of the held quest.
            -- The first later ordinary held + incomplete observation can
            -- establish the same acceptance's baseline, never a first-ready
            -- state or a new party/provider. This observation remains silent.
            if quiet and not quiet.quietOnly and quiet.held~=true and eq(held,true)
                and type(quiet.roster)=="string" and quiet.roster==rosterKey
                and acceptanceReadersCurrent(quiet) and rosterIdentity()==rosterKey
                and partyChat() and acceptanceReadersCurrent(quiet)
                and accepting[qid]==quiet and prior[qid]==state and not departed[qid]
                and not state.completed and state.readyKnown==false and quiet.roster==rosterKey then
                quiet.held=true
            end
            -- The old acceptance callback is retired. A separately proven
            -- new-party baseline can survive a same-roster gate interruption
            -- only while its exact ordinary native readers remain current.
            if proof and accepting[qid]==quiet and type(rosterKey)=="string"
                and rosterIdentity()==rosterKey and acceptedCurrent(proof) then
                quiet.baselineProof=proof
            end
        end
        if allow and newComplete then announceFinal(qid,state,held,confirmed) end
        -- Quest-wide readiness and native objective credit are independent.
        -- A first Ready cannot authorize a whole-quest notice, but the same
        -- event can finish a previously witnessed held objective.
        local rowOnly=complete and not newComplete and rowWake and quiet.heldRows
        if state.completed and not rowOnly then if guard then publishWatch(qid,state,guard) end;return end
        if guard and not guard() then return end
        local readOK,list=pcall(Q.GetQuestObjectives,qid)
        if resume and not resume() then return end
        if not partyChat() then pause();return false end
        if guard and not guard() then return end
        if not inertCurrent(state) then reset();return false end
        -- Only a scoped notification may reopen a witnessed partial row.
        -- Use the same clock and fresh credit proof as a missing result.
        local empty=readOK and criterion and scopeWake and allow and not quiet and emptyObjectives(list)
        if empty or not readOK or not is(list,"table") then
            if guard then publishWatch(qid,state,guard)
            -- A scoped native wake can precede the entire objective list.
            -- Use the existing bounded early check only for a witnessed
            -- unfinished counter. A missing result never grants credit.
            elseif readOK and ordinary(list) and (list==nil or empty) and scopeWake and allow and eq(held,true)
                and not quiet and not state.inertProof and type(rosterKey)=="string"
                and sameProof(sessionProof) and rosterIdentity()==rosterKey and partyChat()
                and prior[qid]==state and not departed[qid] and not accepting[qid] then
                for i,row in pairs(state.rows) do
                    if row.completed==false and row.label and number(row.observedCount)
                        and row.observedCount<row.total and (not empty or row.heldSample
                            and row.partialCount==row.observedCount and row.earlyWakeCount==row.observedCount) then
                        retryObjective(qid,state,i,row,row.label,row.observedCount,nil,criterion)
                    end
                end
            end
            return
        end
        -- Attach witnesses to this short-lived acceptance ticket only.
        -- Neither a cold IsOnQuest nor a new log reader/party grants credit.
        local receipts
        if quiet and quiet.rowProof and eq(held,true) and type(quiet.roster)=="string"
            and quiet.roster==rosterKey and sameProof(quiet.rowProof)
            and rosterIdentity()==quiet.roster and partyChat() and eq(call(Q.IsOnQuest,qid),true)
            and sameProof(quiet.rowProof) and accepting[qid]==quiet and not departed[qid]
            and prior[qid]==state and quiet.roster==rosterKey then
            quiet.heldRows=quiet.heldRows or {}
            receipts=quiet.heldRows
        end
        local rows=state.rows
        local earlyRows,changed,finalTransition
        if scopeWake and allow and eq(held,true) and not accepting[qid] and not state.inertProof
            and type(rosterKey)=="string" and sameProof(sessionProof) and rosterIdentity()==rosterKey and partyChat() then
            earlyRows={}
        end
        for i=1,math.min(#list,32) do
            local row=list[i]
            local kind,total,count=field(row,"type"),field(row,"numRequired"),field(row,"numFulfilled")
            local finished=field(row,"finished")
            if objectiveKinds[kind] and number(total) and total%1==0 and number(count) and count%1==0
                and (total>0 or total==0 and count==0 and kind~="item" and kind~="monster") then
                -- A full counter can precede native credit. An unavailable
                -- completion flag is not evidence that this step just changed.
                local complete
                if finished==false then complete=false
                elseif finished==true and count>=total then complete=true end
                local previous=rows[i]
                local label=objectiveLabel(row)
                if previous and previous.partialCount and (count~=previous.partialCount or complete~=false) then
                    previous.partialTree,previous.partialCount=nil,nil
                end
                if earlyRows then
                    if previous and previous.kind==kind and previous.total==total and label and previous.label==label
                        and previous.completed==false and complete==false and number(previous.observedCount)
                        and count>=previous.observedCount and count>=0 and count<total then
                        -- A scoped native objective wake may publish a partial
                        -- count first, including when another row completes.
                        -- Retain only this exact monotonic ordinary row.
                        -- Record only an actual held advance, never the event count alone.
                        if criterion and previous.heldSample and count>previous.observedCount then
                            if criterion.watch then
                                previous.partialTree,previous.partialCount="watch",count
                            elseif criterion.label==label and criterion.total==total and criterion.count==count then
                                previous.partialTree,previous.partialCount=criterion.tree,count
                            end
                        end
                        earlyRows[i]={row=previous,label=label,count=count,advanced=count>previous.observedCount,
                            heldBefore=previous.heldSample}
                    end
                    if previous and (previous.observedCount~=count or complete~=previous.completed) then changed=true end
                end
                local ticket=objectiveRetries[qid]
                local slot=ticket and ticket.slots[i]
                local staleRetry=previous and previous.retryUsed and previous.label and label~=previous.label
                if slot and (not label or label~=slot.label or previous~=slot.row
                    or previous.kind~=kind or previous.total~=total
                    or slot.early and number(slot.earlyCount) and count<slot.earlyCount) then
                    staleRetry=true;ticket.slots[i]=nil
                    if previous then previous.retryUsed=nil end
                end
                if not previous or previous.kind~=kind or previous.total~=total or staleRetry
                    or not label or previous.label~=label then
                    rows[i]={kind=kind,total=total,completed=complete,label=label,observedCount=count}
                elseif previous.completed==nil then
                    previous.completed=complete;previous.label=label or previous.label
                elseif previous.quietAt and (scopeWake or logProgress or complete~=true) then
                    -- The silent acceptance scan saw credit before the native
                    -- progress wake. Consume its hint once. Only a fresh exact
                    -- held completion in the same short confirmation window
                    -- and audience can now announce that objective.
                    local at=previous.quietAt
                    previous.quietAt=nil
                    local now=call(GetTime)
                    if (scopeWake or logProgress) and allow and not quiet and not state.completed and incomplete and not state.inertProof
                        and complete==true and count==total and eq(held,true)
                        and number(now) and now>=at and now-at<=2 and type(rosterKey)=="string"
                        and sameProof(sessionProof) and rosterIdentity()==rosterKey and partyChat()
                        and eq(call(Q.IsOnQuest,qid),true) and sameProof(sessionProof)
                        and rows[i]==previous and prior[qid]==state and not departed[qid] and not accepting[qid] then
                        finalTransition=true
                        objectiveCompleteMessage(qid,state,kind,total,label,i)
                    end
                elseif complete==true and previous.completed==false then
                    if not allow and quiet and not quiet.progress and not quiet.quietOnly
                        and receipts and receipts[i]==previous and previous.heldSample and incomplete
                        and total>0 and count==total and number(previous.observedCount)
                        and previous.observedCount>=0 and previous.observedCount<total and acceptedCurrent(quiet) then
                        local at=call(GetTime)
                        if number(at) then previous.quietAt=at end
                    end
                    previous.completed=true;previous.inert=nil
                    if (allow and not state.completed) or (rowWake and receipts and receipts[i]==previous
                        and accepting[qid]==quiet and prior[qid]==state and not departed[qid]) then
                        finalTransition=true
                        objectiveCompleteMessage(qid,state,kind,total,label,i)
                    end
                elseif previous.completed==false then
                    -- A held, untracked row can advance solely through the
                    -- coalesced log scan. Allow one later data publication
                    -- to recheck credit, just as for a scoped watch wake.
                    -- A metadata read itself must never rearm this gate.
                    if state.metadataWoken and not requireHeld and not quiet and allow and complete==false
                        and eq(held,true) and not state.inertProof and number(previous.observedCount)
                        and previous.observedCount>=0 and count>previous.observedCount and count<=total
                        and prior[qid]==state and sameProof(sessionProof) then
                        state.metadataWoken=nil
                    end
                    if count<total then
                        previous.retryUsed=nil
                        -- A full log update may be the only wake on an
                        -- untracked quest. Only an actual advance on the
                        -- same readable unfinished row earns a bounded retry.
                        if not scopeWake and allow and complete==false and eq(held,true)
                            and number(previous.observedCount) and count>previous.observedCount
                            and not state.inertProof and prior[qid]==state and sameProof(sessionProof) then
                            retryObjective(qid,state,i,previous,label,count)
                            -- A bag or log scan may see a real partial advance
                            -- before the next scoped watch notification. Retain
                            -- only its held counter for that one bounded recheck.
                            if logProgress and previous.heldSample and not quiet
                                and not state.completed and previous.observedCount>=0
                                and previous.earlyWakeCount==count and rows[i]==previous then
                                previous.partialTree,previous.partialCount="log",count
                            end
                        end
                    end
                    if allow and total>0 and count>=total and label and previous.label==label then
                        -- A full ordinary counter is only a bounded wake,
                        -- never the native completion credit itself.
                        local readOK,value=pcall(checkedMember,row,"finished")
                        if readOK and ordinary(value) and (value==false or value==nil) then
                            -- A partial counter can spend its confirmation before
                            -- this same row reaches the total. Only that positive
                            -- advance earns a full-counter check. The observed
                            -- count below prevents repeat wakes at the total.
                            if (scopeWake or not requireHeld) and value==false and count==total
                                and eq(held,true) and previous.heldSample
                                and number(previous.observedCount) and previous.observedCount>=0
                                and previous.observedCount<total and previous.earlyWakeCount==previous.observedCount
                                and not state.inertProof and not quiet and prior[qid]==state
                                and sameProof(sessionProof) then
                                previous.retryUsed=nil
                            end
                            retryObjective(qid,state,i,previous,label,nil,nil,criterion)
                        end
                    end
                    if label then
                        previous.label=label
                        if complete==false then previous.inert=nil end
                    end
                end
                if receipts and complete==false and count>=0 and count<=total and label and not state.completed then
                    state.acceptedReader=quiet.rowProof
                    receipts[i]=rows[i]
                end
                if rows[i] then
                    rows[i].observedCount=count
                    rows[i].heldSample=eq(held,true) and complete~=nil
                end
            end
        end
        if earlyRows and changed then state.metadataWoken=nil end
        if earlyRows and not state.completed and prior[qid]==state
            and sameProof(sessionProof) and rosterIdentity()==rosterKey and partyChat() then
            for i,slot in pairs(earlyRows) do
                -- A scoped quest wake can publish one finished row before a
                -- sibling. Preserve the same bounded early check for that
                -- already-held unfinished sibling. Only a fresh matching
                -- full count and finished flag can grant objective credit.
                if (not changed or slot.advanced or finalTransition and slot.heldBefore)
                    and rows[i]==slot.row and slot.row.completed==false then
                    retryObjective(qid,state,i,slot.row,slot.label,slot.count,nil,criterion)
                    -- A partial publication can precede another row's credit.
                    -- Share only this already armed read. Do not consume a
                    -- sibling's future wake or schedule another confirmation.
                    local ticket=objectiveRetries[qid]
                    if slot.advanced and slot.heldBefore and not finalTransition and ticket
                        and ticket.state==state and ticket.slots[i] and ticket.slots[i].row==slot.row then
                        ticket.siblings=earlyRows
                    end
                end
            end
        end
        -- Reuse the same bounded per-quest native objective confirmation
        -- lane for a real last-objective transition. Initial/quiet/unknown
        -- data, unfinished rows and unchanged scans never arm this wake.
        if finalTransition and incomplete and eq(held,true) and not accepting[qid] and not state.inertProof
            and prior[qid]==state and not state.finalReadyTried and type(rosterKey)=="string"
            and sameProof(sessionProof) and rosterIdentity()==rosterKey and partyChat() then
            local witness=finishedQuestWitness(state,list)
            if witness then retryObjective(qid,state,nil,nil,nil,nil,witness) end
        end
        if state.inertProof then
            local pending=false
            for _,old in pairs(rows) do if old.inert and old.completed==false then pending=true;break end end
            if not pending then clearInert(state) end
        end
        if guard then publishWatch(qid,state,guard) end
    end
    -- The ordinary quest log enumerates only shown rows (collapsed headers
    -- can hide quests). Native watches are another bounded, read-only
    -- identity source, not a reason to mark a first-ready quest complete.
    -- Discover unseen watches on activation/roster/list changes. No new
    -- polling or watch mutation; known hidden quests use the existing scan.
    local function countReader()return Q.GetNumQuestWatches end
    local function slotReader()return Q.GetQuestIDForQuestWatchIndex end
    local function progressReaders()return {log=Q,ready=Q.ReadyForTurnIn,complete=Q.IsComplete,index=Q.GetLogIndexForQuestID,info=Q.GetInfo,heldRead=Q.IsOnQuest,objectives=Q.GetQuestObjectives} end
    local function objectiveReader()return Q.GetQuestObjectives end
    local function discoverWatched(seen)
        if not watchDirty or watchReading then return end
        local ticket=watchDirty
        local roster=rosterKey
        if type(roster)~="string" or rosterIdentity()~=roster then return end
        local countRead,slotRead=call(countReader),call(slotReader)
        if not is(countRead,"function") or not is(slotRead,"function") then return end
        local proof=call(progressReaders)
        if not is(proof,"table") or not is(proof.heldRead,"function") or not ordinary(proof.objectives) or not acceptanceReadersCurrent(proof) then return end
        local function current()
            if not (watchDirty==ticket and rosterKey==roster and rosterIdentity()==roster and partyChat()) then return end
            local countNow,slotNow=call(countReader),call(slotReader)
            local objectivesNow=call(objectiveReader)
            return is(countNow,"function") and is(slotNow,"function") and rawequal(countNow,countRead) and rawequal(slotNow,slotRead) and ordinary(objectivesNow) and rawequal(objectivesNow,proof.objectives) and acceptanceReadersCurrent(proof)
        end
        if not current() then return end
        watchReading=ticket
        local count=call(countRead)
        local complete=number(count) and count%1==0 and count<=64
        if complete then
            local visited={}
            for i=1,count do
                if not current() then complete=false;break end
                local qid=call(slotRead,i)
                if not current() then complete=false;break end
                if not id(qid) then complete=false
                elseif not visited[qid] then
                    visited[qid]=true
                    if not seen[qid] and not prior[qid] and not departed[qid] and not accepting[qid] then
                        local held=call(Q.IsOnQuest,qid)
                        if not current() then complete=false;break end
                        if eq(held,true) then
                            if observe(qid,false,nil,true,current)==false then complete=false;break end
                            if prior[qid] then seen[qid]=true end
                            if not prior[qid] or prior[qid].readyKnown==nil then complete=false end
                        else complete=false end
                    end
                end
            end
        end
        if watchReading==ticket then watchReading=nil end
        if complete and current() then watchDirty=nil end
    end
    local function activeQuestScan(allow,logProgress,finalWake)
        if not Q then return end
        if not partyChat() then pause();return end
        local count=call(Q.GetNumQuestLogEntries)
        if not number(count) then return end
        local seen={}
        for i=1,math.min(count,512) do
            local row=call(Q.GetInfo,i)
            local qid=field(row,"questID")
            if field(row,"isHeader")==false and id(qid) then
                seen[qid]=true
                if observe(qid,allow,cleanChatText(field(row,"title")),nil,nil,nil,nil,logProgress,nil,finalWake)==false then return end
            end
        end
        discoverWatched(seen)
        -- Preserve previously observed quests hidden by collapsed headers.
        -- An unreadable held query cannot establish removal. Retain its
        -- ordinary prior baseline only for the same witnessed membership;
        -- never read progress through an unknown held receipt.
        for qid in pairs(prior) do
            if not seen[qid] then
                if not partyChat() then pause();return end
                local held=call(Q.IsOnQuest,qid)
                if eq(held,true) then
                    if observe(qid,allow,nil,nil,nil,nil,nil,logProgress,nil,finalWake)==false then return end
                elseif not departed[qid] then
                    -- A full log publication may precede QUEST_REMOVED.
                    -- Withdraw this quest's pending rows only on an explicit
                    -- negative held result. Preserve independent paid/Ready.
                    if eq(held,false) then
                        local state=prior[qid]
                        -- A full log can drop a held quest before its reward
                        -- event arrives during chat lockdown. Keep only its
                        -- short-lived audience witness, never credit removal.
                        if state and state.exitSource and state.exitSource==sessionProof and state.readyKnown==false
                            and not state.completed and not state.inertProof
                            and not accepting[qid] and sameProof(sessionProof) then
                            local witness=knownPaidWitness(qid)
                            if witness and witness.source==sessionProof and not witness.finalText
                                and prior[qid]==state and not departed[qid] then
                                witness.logExit=true
                                rememberRemoved(qid,witness)
                            end
                        end
                        if state and state.lateReady then
                            -- Preserve only the exact same-audience receipt if
                            -- a normal log exit precedes a gated paid event.
                            local witness=knownPaidWitness(qid)
                            if witness and witness.lateReadyPaid and prior[qid]==state then rememberRemoved(qid,witness) end
                        end
                        local pending=retireQuest(qid,true)
                        prior[qid]=nil
                        if state and state.completed then
                            -- A missing log row must not turn already announced
                            -- Ready into a second announcement at turn-in.
                            if pending then
                                prior[qid]={rows={},completed=true,readyKnown=true,title=state.title}
                            else
                                -- A silent live first-Ready is not a sent
                                -- completion. The independently paid event
                                -- still owns its native fallback if it arrives.
                                departed[qid]=state.lateReady and "removed" or "removed-complete"
                            end
                        end
                    elseif type(rosterKey)~="string" or rosterIdentity()~=rosterKey then prior[qid]=nil end
                end
            end
        end
        sendNext()
    end
    -- A roster event may arrive before the party tokens have GUIDs. Do
    -- not read quest data for that audience or consume its first objective
    -- event to establish a baseline if membership becomes readable first.
    local function beginAudience(live)
        active=true;sessionSettings,sessionChar=AT.db,AT.char;rosterKey=live;sessionProof=proofSource()
        diagnostic.flow="baseline"
        activeQuestScan(false)
    end
    local function settleAudience(ticket)
        if not ticket or ticket~=coldAudience or active or not rawequal(ticket.db,AT.db)
            or not rawequal(ticket.owner,AT.char) or not partyChat() then return end
        local current=rosterIdentity()
        if type(current)~="string" or current~=rosterIdentity() or ticket~=coldAudience or active then return end
        coldAudience=nil
        beginAudience(current)
    end
    local function waitForAudience()
        local delayed=sendPending or sendBlocked
        reset()
        if delayed then
            local now=call(GetTime)
            sendBlocked=number(now) and now+1 or true
        end
        local ticket={db=AT.db,owner=AT.char}
        coldAudience=ticket
        -- One layout-settle opportunity. Further discovery is event driven.
        armAfter(.2,function() settleAudience(ticket) end)
    end
    function AT.RefreshRankQuestAnnouncements()
        reset()
        if type(partyChat())=="function" then
            local live=rosterIdentity()
            if live==nil then waitForAudience();return end
            beginAudience(live)
        else diagnostic.flow="inactive" end
    end
    -- An ordinary loading screen is not a login. Keep the silent new
    -- baseline, but let the original pacing timer finish exact unsent
    -- objective credits if the new held log confirms them independently.
    local transfer
    -- Carry only an unannounced late-discovered Ready flag through an
    -- ordinary same-party loading screen. Never carry old quest data,
    -- a completion credit, a message, or an initial/reload baseline.
    local function loadingLateReady()
        local old,key,proof=prior,rosterKey,sessionProof
        local settings,character=sessionSettings,sessionChar
        local function current()
            return active and not paused and not unknownPause and prior==old and rosterKey==key
                and type(key)=="string" and proof and sessionProof==proof and sameProof(proof)
                and rawequal(settings,AT.db) and rawequal(character,AT.char)
                and partyChat() and rosterIdentity()==key and partyChat()
                and prior==old and rosterKey==key and sessionProof==proof
        end
        if not current() then return end
        local ids,count={},0
        for q,state in pairs(old) do
            if count>=512 then break end
            if id(q) and state.lateReady==true and state.completed==true and state.readyKnown==true
                and not departed[q] and not accepting[q] then ids[q]=true;count=count+1 end
        end
        if count>0 and current() then return {ids=ids,key=key,proof=proof,settings=settings,character=character} end
    end
    local function restoreLoadingLateReady(witness,transaction)
        if not witness then return end
        local fresh=prior
        local function current(q,state)
            return active and not paused and not unknownPause and transfer==transaction and prior==fresh
                and prior[q]==state and not departed[q] and not accepting[q]
                and rosterKey==witness.key and rawequal(witness.settings,AT.db)
                and rawequal(witness.character,AT.char) and sameProof(witness.proof)
                and partyChat() and rosterIdentity()==witness.key and partyChat()
                and transfer==transaction and prior==fresh and prior[q]==state
                and not departed[q] and not accepting[q]
        end
        for q in pairs(witness.ids) do
            local state=fresh[q]
            if state and state.completed==true and state.readyKnown==true and current(q,state)
                and eq(call(Q.IsOnQuest,q),true) and current(q,state)
                and observedReady(q,function()return current(q,state) end)==true and current(q,state)
                and eq(call(Q.IsOnQuest,q),true) and current(q,state) then
                state.lateReady=true
            end
        end
    end
    local function loadingLogCredits(owner,old,quiet,eligible,logTicket,oldProof)
        local fresh,entries,earned=prior,queue,{}
        for q,state in pairs(fresh) do
            local before=old[q]
            if before and not quiet[q] and not before.inertProof and not before.completed
                and before.readyKnown==false and next(before.rows) and not accepting[q] and not departed[q] then
                local list
                if state.completed then
                    if not eligible() or fresh~=prior or entries~=queue then return end
                    if eq(call(Q.IsOnQuest,q),true) and partyChat() and transfer==owner then
                        list=call(Q.GetQuestObjectives,q)
                    end
                end
                local last
                for i=1,32 do
                    local a,r=before.rows[i],state.rows[i]
                    if a and a.heldSample and a.completed==false and a.label and not a.inert
                        and ((state.completed and finalCredit(a,field(list,i))) or
                        (not state.completed and r and r.heldSample and r.completed and r.kind==a.kind
                            and r.total==a.total and r.label==a.label)) then
                        last={qid=q,state=state,row=r or a,index=i}
                        earned[#earned+1]=last
                    end
                end
                if last then
                    if not eligible() or not eq(call(Q.IsOnQuest,q),true) then return end
                    last.whole=state.completed
                end
            elseif before and not quiet[q] and not before.inertProof and not before.completed
                and before.readyKnown==false and not next(before.rows) and not accepting[q] and not departed[q]
                and oldProof and before.exitSource==oldProof and logTicket and logTicket.playerLog==true
                and state.completed and state.readyKnown==true then
                local function current()
                    return eligible() and sameProof(oldProof) and fresh==prior and entries==queue
                        and prior[q]==state and not departed[q] and not accepting[q] and partyChat()
                end
                if current() and eq(call(Q.IsOnQuest,q),true) and current()
                    and observedReady(q,current)==true and current()
                    and eq(call(Q.IsOnQuest,q),true) and current() then
                    earned[#earned+1]={qid=q,state=state,whole=true}
                end
            end
        end
        if not earned[1] or not eligible() or fresh~=prior or entries~=queue then return end
        for _,item in ipairs(earned) do
            if transfer~=owner or fresh~=prior or entries~=queue then return end
            local r=item.row
            if item.whole then finalMessage(item.qid,item.state,r,item.index)
            else objectiveCompleteMessage(item.qid,item.state,r.kind,r.total,r.label,item.index) end
        end
        return transfer==owner and fresh==prior and entries==queue
    end
    -- A short same-party loading transition can supersede an untracked
    -- log wake before its scan runs. Reconcile only exact held row changes
    -- against the new silent baseline. Never carry a timer or an old send.
    local function pendingLogEntry(ticket)
        local lateReady=loadingLateReady()
        local old,key,proof,quiet=prior,rosterKey,sessionProof,accepting
        local settings,character=sessionSettings,sessionChar
        local at=call(GetTime)
        local function eligible()
            return active and type(key)=="string" and rosterKey==key and sameProof(proof)
                and partyChat() and rosterIdentity()==key and partyChat()
                and rawequal(settings,AT.db) and rawequal(character,AT.char) and transfer==ticket
        end
        transfer=ticket
        -- An empty queue can still have a spacing timer for a previous
        -- send. Carry only its absolute deadline, never a message or callback.
        local pacing=sendPending
        local keep=number(at) and number(ticket.started) and at>=ticket.started
            and (not pacing or number(pacing.started) and at>=pacing.started)
            and at-ticket.started<=(ticket.playerLog==true and 120 or ticket.delay) and eligible() and scanPending==ticket
            and sendPending==pacing and not queue[1] and not sendBlocked
        AT.RefreshRankQuestAnnouncements()
        restoreLoadingLateReady(lateReady,ticket)
        if not keep or not eligible() or sendPending or sendBlocked or queue[1] then return end
        if pacing then sendBlocked=pacing.started+pacing.delay end
        if loadingLogCredits(ticket,old,quiet,eligible,ticket,proof) then sendNext() end
    end
    local function enterWorld(carryLateReady)
        local lateReady=carryLateReady and loadingLateReady() or nil
        local resume={}
        transfer=resume
        local pending,old,key,proof,oldDeparted=sendPending,queue,rosterKey,sessionProof,departed
        local settings,character=sessionSettings,sessionChar
        local logTicket,oldPrior,oldQuiet=scanPending,prior,accepting
        local at=call(GetTime)
        local keep=pending and old[1] and number(pending.started) and number(at)
            and number(pending.delay) and at>=pending.started and at-pending.started<=120
            and type(key)=="string" and sameProof(proof) and rosterIdentity()==key
            and partyChat() and queue==old and sendPending==pending
        local keepLog=keep and logTicket and logTicket.logWake and number(logTicket.started)
            and at>=logTicket.started and at-logTicket.started<=(logTicket.playerLog==true and 120 or logTicket.delay) and scanPending==logTicket
        AT.RefreshRankQuestAnnouncements()
        restoreLoadingLateReady(lateReady,resume)
        if transfer~=resume or not keep or not active or rosterKey~=key or not sameProof(proof)
            or not rawequal(settings,AT.db) or not rawequal(character,AT.char)
            or queue[1] or sendPending or not partyChat() then return end
        local fresh=queue
        local retainedPaid={}
        -- The existing queue may contain more than twelve independent whole
        -- notices; the objective aggregation threshold is not a paid cap.
        for i=1,math.min(#old,512) do
            if transfer~=resume or fresh~=queue or sendPending or fresh[1] then return end
            local entry=old[i]
            local q,credit=entry.qid,entry.credit
            local state=prior[q]
            local wholeOnly=entry.whole and not credit and not entry.paid and is(entry.message,"string")
            local function current()
                return active and transfer==resume and fresh==queue and not sendPending and not fresh[1]
                    and rosterKey==key and prior[q]==state and not departed[q] and not accepting[q]
                    and rawequal(settings,AT.db) and rawequal(character,AT.char)
                    and partyChat() and rosterIdentity()==key and sameProof(proof) and partyChat()
            end
            local paid=entry.whole and id(q) and oldDeparted[q]=="turned-in"
            if paid and current() and eq(call(Q.IsOnQuest,q),false) and current() then
                local carried=entry
                if entry.paid then
                    carried=nil
                    local receipt,newProof=entry.paid,sessionProof
                    -- Refresh established a new quiet proof table for the
                    -- same audience. Only a paid receipt owned by the exact
                    -- prior proof, with both unchanged native readers, can
                    -- follow that new proof. Copy, never mutate the retired
                    -- queue or renew its original event timestamp/clock.
                    if receipt.source==proof and newProof and sameProof(proof)
                        and sameProof(newProof) and current() and sessionProof==newProof then
                        local witness={}
                        for k,v in pairs(receipt) do witness[k]=v end
                        witness.source=newProof
                        if paidCurrent(witness,120) and current() and sessionProof==newProof then
                            carried={}
                            for k,v in pairs(entry) do carried[k]=v end
                            carried.paid=witness
                        end
                    end
                end
                if carried and current() then resume[#resume+1]=carried;retainedPaid[q]=true end
            elseif (credit or wholeOnly) and state and (not entry.whole or state.completed)
                and current() and eq(call(Q.IsOnQuest,q),true) and current() then
                local verified
                if wholeOnly then
                    verified=state.readyKnown==true and observedReady(q,current)==true
                else
                    local row=state.rows[entry.index]
                    verified=row and row.completed and row.kind==credit.kind and row.total==credit.total and row.label==credit.label
                    if state.completed then
                        local rowNow=field(call(Q.GetQuestObjectives,q),entry.index)
                        local count=field(rowNow,"numFulfilled")
                        verified=field(rowNow,"finished")==true and field(rowNow,"type")==credit.kind
                            and field(rowNow,"numRequired")==credit.total and objectiveLabel(rowNow)==credit.label
                            and number(count) and count%1==0 and count>=credit.total
                    end
                end
                if verified and current() and eq(call(Q.IsOnQuest,q),true) and current() then resume[#resume+1]=entry end
            end
        end
        if (resume[1] or keepLog) and active and partyChat() and sameProof(proof) and rosterIdentity()==key
            and rawequal(settings,AT.db) and rawequal(character,AT.char) and rosterKey==key
            and transfer==resume and queue==fresh and not fresh[1] and not sendPending then
            queue,sendPending=resume,pending
            for q in pairs(retainedPaid) do departed[q]="turned-in" end
            if keepLog then
                local function eligible()
                    return active and transfer==resume and queue==resume and sendPending==pending
                        and rosterKey==key and sameProof(proof) and partyChat() and rosterIdentity()==key
                        and partyChat() and rawequal(settings,AT.db) and rawequal(character,AT.char)
                end
                if loadingLogCredits(resume,oldPrior,oldQuiet,eligible,logTicket,proof) then sendNext() end
            end
            local now=call(GetTime)
            if transfer==resume and queue==resume and sendPending==pending
                and number(now) and now>=pending.started+pending.delay then
                sendPending=nil;sendNext()
            end
        end
    end
    -- A same-party roster wake can be the only event after chat reopens.
    -- It normally skips the full quest scan. Reconcile exact item rows
    -- only, without consuming unrelated kill or exploration transitions.
    local function resumeItems(ticket,live)
        for qid,state in pairs(ticket.items) do
            local function current()
                return active and not paused and ticket.proof==sessionProof and sameProof(ticket.proof)
                    and live==rosterKey and partyChat() and rosterIdentity()==live and partyChat()
                    and prior[qid]==state and not state.completed and not state.inertProof
                    and not accepting[qid] and not departed[qid]
                    and rawequal(AT.db,sessionSettings) and rawequal(AT.char,sessionChar)
            end
            if not ticket.ids[qid] and current() and eq(call(Q.IsOnQuest,qid),true) and current() then
                local rows=call(Q.GetQuestObjectives,qid)
                if is(rows,"table") and current() then
                    for i=1,math.min(#rows,32) do
                        local old,row=state.rows[i],field(rows,i)
                        if old and old.kind=="item" and old.heldSample and number(old.observedCount)
                            and old.observedCount>=0 and old.observedCount<old.total and finalCredit(old,row)
                            and field(row,"numFulfilled")==old.total then
                            local ready=observedReady(qid,current)
                            if not current() or not eq(call(Q.IsOnQuest,qid),true) or not current()
                                or state.rows[i]~=old or not finalCredit(old,row) then break end
                            if state.readyKnown==false and (eq(ready,true) or eq(ready,1)) then
                                state.completed,state.readyKnown=true,true
                                announceFinal(qid,state,true,rows)
                                break
                            end
                            old.completed,old.observedCount=true,old.total
                            objectiveCompleteMessage(qid,state,old.kind,old.total,old.label,i)
                        end
                    end
                end
            end
        end
    end
    local function onEvent(_,event,a,b,description,fulfilled,required)
        if event=="PARTY_MEMBER_ENABLE" or event=="UNIT_CONNECTION" or event=="UNIT_NAME_UPDATE" then
            if (event~="UNIT_CONNECTION" or eq(b,true))
                and type(issecretvalue)=="function" and not issecretvalue(a) and type(a)=="string" and (a=="player" or a:match("^party[1-4]$")) then
                if coldAudience then
                    settleAudience(coldAudience)
                elseif not active and partyChat() then
                    -- Login can precede removal of the native chat gate.
                    -- A party-member readiness wake may now be the only
                    -- ordinary event before the player's next completion.
                    -- Establish a quiet baseline, never replay a completion.
                    AT.RefreshRankQuestAnnouncements()
                end
            end
            return
        end
        transfer=nil
        -- Synchronous native unit updates include other party members.
        -- Only the player's own ordinary event may wake visible local chat.
        if event=="UNIT_QUEST_LOG_CHANGED" and not eq(a,"player") then return end
        if event=="QUEST_LOG_CRITERIA_UPDATE" and not id(a) then return end
        if event=="QUEST_DATA_LOAD_RESULT" and (not id(a) or not eq(b,true)
            or not active or not prior[a] or departed[a] or prior[a].completed or prior[a].metadataWoken
            or type(rosterKey)~="string" or not partyChat() or not sameProof(sessionProof) or rosterIdentity()~=rosterKey) then return end
        if event=="QUEST_DATA_LOAD_RESULT" and accepting[a] then
            -- A successful publication can be the only readable baseline
            -- between acceptance and the first kill/loot update. Sample once
            -- without consuming either early log read. Never grant progress from it.
            local ticket,state=accepting[a],prior[a]
            local function current()
                return active and not ticket.quietOnly and ticket.held==true
                    and rawequal(sessionSettings,AT.db) and rawequal(sessionChar,AT.char)
                    and ticket.roster==rosterKey and ticket.rowProof and sameProof(ticket.rowProof)
                    and acceptanceReadersCurrent(ticket) and partyChat() and eq(call(Q.IsOnQuest,a),true)
                    and partyChat() and rosterIdentity()==rosterKey
                    and accepting[a]==ticket and prior[a]==state and not departed[a]
                    and partyChat() and not state.completed and not next(state.rows)
            end
            if state and not ticket.dataRead and current() then
                ticket.dataRead=true
                observe(a,false,nil,true,nil,nil,current,nil,true)
            end
            return
        end
        if is(event,"string") and diagnosticEvents[event] then diagnostic.event=event;diagnostic.flow="event observed" end
        if active and (not rawequal(sessionSettings,AT.db) or not rawequal(sessionChar,AT.char)) then reset() end
        if type(partyChat())~="function" then
            if event=="PLAYER_ENTERING_WORLD" then reset();return end
            pause(event=="QUEST_LOG_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED",event=="BAG_UPDATE_DELAYED")
            if unknownPause then
                if event=="GROUP_ROSTER_UPDATE" then reset();return end
                local qid=event=="QUEST_ACCEPTED" and (id(b) and b or a) or a
                if event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then
                    if not id(qid) then reset();return end
                    unknownPause.prior[qid]=nil
                    if event=="QUEST_ACCEPTED" then departed[qid]=nil
                    else departed[qid]=event=="QUEST_REMOVED" and "removed" or "turned-in" end
                end
                return
            end
            -- Record only the ID and prior ordinary owner of a blocked
            -- native wake. Never read quest progress during the pause.
            if paused and (event=="QUEST_WATCH_UPDATE" or event=="QUEST_LOG_CRITERIA_UPDATE")
                and id(a) and prior[a] and not prior[a].completed and not prior[a].inertProof
                and not accepting[a] and not departed[a] and type(rosterKey)=="string"
                and (paused==true or not paused.ids[a]) and sameProof(sessionProof) then
                local now=call(GetTime)
                if number(now) and paused then
                    if paused==true then paused={at=now,proof=sessionProof,ids={},count=0} end
                    if paused.count<32 and not paused.ids[a] then
                        paused.ids[a]=prior[a];paused.count=paused.count+1
                    end
                end
            end
            if event=="QUEST_WATCH_LIST_CHANGED" then watchDirty={} end
            -- Acceptance/removal/paid identities can change while the
            -- reader is paused. Retire their prior receipt, never read
            -- or announce their restricted state.
            local qid=event=="QUEST_ACCEPTED" and (id(b) and b or a) or a
            if active and id(qid) and (event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") then
                if event=="QUEST_ACCEPTED" then
                    retireQuest(qid,nil,true);removedProof[qid]=nil
                    prior[qid],accepting[qid],departed[qid]=nil,nil,nil
                elseif departed[qid]~="turned-in" then
                    local proof=knownPaidWitness(qid,event=="QUEST_TURNED_IN" and b,description) or removedProof[qid]
                    local complete=prior[qid] and prior[qid].completed and not proof
                    retireQuest(qid)
                    prior[qid],accepting[qid]=nil,nil
                    if event=="QUEST_REMOVED" then
                        if not departed[qid] then
                            rememberRemoved(qid,proof)
                            departed[qid]=complete and "removed-complete" or "removed"
                        end
                    else
                        if departed[qid]~="removed-complete" then queuePaid(qid,proof) end
                        removedProof[qid]=nil;departed[qid]="turned-in"
                    end
                end
            end
            return
        end
        local resumed
        if unknownPause then
            local ticket=unknownPause
            local now=call(GetTime)
            local live=rosterIdentity()
            if event=="GROUP_ROSTER_UPDATE" or not number(now) or now<ticket.at or now-ticket.at>120
                or not sameProof(ticket.proof) or type(live)~="string" or live~=rosterKey or not partyChat() then reset()
            else prior=ticket.prior;unknownPause,paused=nil,nil end
        elseif paused then
            local live=rosterIdentity()
            if type(live)~="string" or live~=rosterKey then reset()
            else resumed,paused=paused,nil end
        end
        if event=="QUEST_LOG_CRITERIA_UPDATE" and not eq(call(Q.IsOnQuest,a),true) then return end
        if active and event=="PLAYER_ENTERING_WORLD" and eq(a,false) and eq(b,false)
            and scanPending and scanPending.logWake and not resumed and not queue[1] and not sendBlocked then
            pendingLogEntry(scanPending)
            transfer=nil
            return
        end
        if active and event=="PLAYER_ENTERING_WORLD" and eq(a,false) and eq(b,false) then
            enterWorld(not resumed)
            transfer=nil
            return
        end
        if not active or event=="PLAYER_ENTERING_WORLD" then
            -- QUEST_TURNED_IN is synchronous. It can be the first event
            -- with a readable party. Capture its current audience before
            -- establishing the quiet log baseline, never a past completion.
            local settings,character=AT.db,AT.char
            local paidRoster=event=="QUEST_TURNED_IN" and id(a) and is(settings,"table")
                and is(character,"table") and rosterIdentity()
            if coldAudience and event~="PLAYER_ENTERING_WORLD"
                and rawequal(coldAudience.db,AT.db) and rawequal(coldAudience.owner,AT.char) then
                settleAudience(coldAudience)
            else
                AT.RefreshRankQuestAnnouncements()
            end
            if not active then return end
            if event~="QUEST_ACCEPTED" and not (event=="QUEST_TURNED_IN"
                and type(paidRoster)=="string" and rosterKey==paidRoster
                and rawequal(settings,AT.db) and rawequal(character,AT.char)
                and rawequal(sessionSettings,settings) and rawequal(sessionChar,character)
                and sameProof(sessionProof) and rosterIdentity()==paidRoster and partyChat()) then return end
        end
        if announcementExpired(scanPending) then scanPending=nil end
        if announcementExpired(sendPending) then sendPending=nil end
        -- A silently accepted one-shot may never execute. Fresh events
        -- retire only its expired exact receipt; the old full witness
        -- does not earn another callback on every repeated progress event.
        local retryNow=call(GetTime)
        if number(retryNow) then
            for qid,ticket in pairs(objectiveRetries) do
                if retryNow<ticket.at or retryNow-ticket.at>2 then objectiveRetries[qid]=nil end
            end
            for qid,ticket in pairs(lateRetries) do
                if retryNow<ticket.at or retryNow-ticket.at>2 then lateRetries[qid]=nil end
            end
        end
        -- An accepted .2s baseline timer may never arrive. Keep the
        -- actual quiet acceptance window, then allow a later ordinary
        -- transition from a positively observed incomplete baseline.
        for qid,ticket in pairs(accepting) do
            if not ticket.fallback and announcementExpired(ticket) then
                local state=prior[qid]
                if not state or state.readyKnown==nil then observe(qid,false) end
                accepting[qid]=nil
            end
        end
        -- A scoped update for another quest can reopen chat before the
        -- same-party roster event. Only revisit exact interrupted IDs;
        -- the incoming scope still owns its own normal observation.
        if type(resumed)=="table" and (event=="GROUP_ROSTER_UPDATE"
            or event=="QUEST_LOG_CRITERIA_UPDATE" or event=="QUEST_DATA_LOAD_RESULT") then
            local live=rosterIdentity()
            if type(live)=="string" and live==rosterKey and resumed.proof==sessionProof then
                local now=call(GetTime)
                if number(now) and now>=resumed.at and now-resumed.at<=120 then
                    if event=="GROUP_ROSTER_UPDATE" and resumed.items and not resumed.playerLog then
                        resumeItems(resumed,live)
                    end
                    for qid,state in pairs(resumed.ids) do
                        if not active or paused or live~=rosterKey or not sameProof(resumed.proof)
                            or rosterIdentity()~=live or not partyChat() then return end
                        local function current()
                            return active and not paused and live==rosterKey and resumed.proof==sessionProof
                                and sameProof(resumed.proof) and rosterIdentity()==live and partyChat()
                                and eq(call(Q.IsOnQuest,qid),true) and prior[qid]==state
                                and not departed[qid] and not accepting[qid]
                        end
                        if (event=="GROUP_ROSTER_UPDATE" or not eq(qid,a))
                            and prior[qid]==state and not state.completed and not departed[qid] and not accepting[qid]
                            and observe(qid,true,nil,true,nil,nil,current)==false then return end
                    end
                end
            end
            if not active or paused or live~=rosterKey or not partyChat() or rosterIdentity()~=live then return end
        end
        if event=="GROUP_ROSTER_UPDATE" then
            local live=rosterIdentity()
            if type(live)=="string" and live==rosterKey then
                if queue[1] then sendNext() end
                return
            end
            if live==nil then waitForAudience();return end
            clearObjectiveRetries()
            queue,removedProof={},{} -- do not replay pending chat to a changed or unknown roster
            -- The previous party's incomplete/milestone evidence cannot
            -- authorize an announcement to the new audience. Retain only
            -- quest IDs for collapsed-header discovery and already-complete
            -- suppression (not a completion trigger).
            for qid,state in pairs(prior) do
                prior[qid]={rows={},title=state.title}
                if state.completed then prior[qid].completed,prior[qid].readyKnown=true,true end
            end
            -- Retire exact old callbacks but preserve the original quiet
            -- acceptance deadline. No old provider/progress witness may
            -- authorize a transition in the new party's baseline window.
            for qid,ticket in pairs(accepting) do
                accepting[qid]={delay=ticket.delay,started=ticket.started,quietOnly=true}
            end
            scanPending,scanFallbackAt=nil,nil
            if sendPending then
                -- Do not let the old roster callback send a new group's queue.
                sendPending=nil
                local now=call(GetTime)
                sendBlocked=number(now) and now+1 or true;sendBlockedArm=nil
            end
            rosterKey=live
            sessionProof=proofSource()
            watchDirty={}
            activeQuestScan(false)
            return
        end
        if event=="QUEST_WATCH_LIST_CHANGED" then
            -- Removal does not remove the held quest baseline. A known
            -- duplicate add needs no extra reads or refresh.
            if eq(b,false) or eq(b,true) and id(a) and prior[a] then return end
            watchDirty={}
            discoverWatched({})
            if not watchDirty then return end
        end
        if event=="QUEST_TURNED_IN" then
            if id(a) and departed[a]~="turned-in" then
                clearObjectiveRetry(a)
                local removed=removedProof[a]
                if removed and (removed.logExit or not paidCurrent(removed,10)) then removed=nil end
                local state=prior[a] or removed or {}
                if departed[a]~="removed-complete" and (not state.completed or state.lateReady)
                    and (not accepting[a] or state.readyKnown==false and acceptedCurrent(accepting[a])) then
                    local entry=announceCompletion(a,state,"Quest complete!",true)
                    if removed and removed.finalText and removed.source==sessionProof and sameProof(sessionProof) then
                        entry.message=removed.finalText
                    end
                end
                departed[a],prior[a],accepting[a],removedProof[a]="turned-in",nil,nil,nil
                sendNext()
            end
            return
        elseif event=="QUEST_REMOVED" then
            if id(a) and not departed[a] then
                -- Removal alone cancels unsent work. Only a separate paid
                -- event may reuse a witnessed final row for this audience.
                if prior[a] and prior[a].completed and queue[1] then
                    local proof=knownPaidWitness(a)
                    if proof and proof.finalText then rememberRemoved(a,proof) end
                end
                retireQuest(a);departed[a]="removed"
            end
            return
        end
        if event=="QUEST_LOG_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED" or event=="QUEST_LOG_CRITERIA_UPDATE"
            or event=="QUEST_WATCH_UPDATE" or event=="QUEST_AUTOCOMPLETE" or event=="QUEST_COMPLETE" or event=="BAG_UPDATE_DELAYED" then
            local now=call(GetTime)
            if number(now) then
                for qid,ticket in pairs(accepting) do
                    if event~="QUEST_WATCH_UPDATE" and event~="QUEST_AUTOCOMPLETE" and event~="QUEST_LOG_CRITERIA_UPDATE"
                        or id(a) and a==qid then ticket.progress=true end
                    -- A native log publication can be the only ordinary
                    -- incomplete witness before the next ready event.
                    -- A cold event needs only the ordinary held predicate.
                    -- Bound progress reads to two positive publications per
                    -- acceptance; never miss the ordinary held wake after a
                    -- burst of cold events. No broad immediate scan or timer.
                    -- Held membership can precede the first objective list.
                    -- Use this same bounded window until a row exists. Keep
                    -- any independently witnessed whole-quest transition.
                    local waitingRows=ticket.held==true and prior[qid] and not next(prior[qid].rows)
                    if (event=="QUEST_LOG_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED") and not ticket.quietOnly
                        and (ticket.earlyReads or 0)<2
                        and (ticket.held~=true or waitingRows and ticket.rowProof and sameProof(ticket.rowProof))
                        and not (prior[qid] and prior[qid].completed)
                        and type(ticket.roster)=="string" and ticket.roster==rosterKey then
                        if not partyChat() then pause();return end
                        if eq(call(Q.IsOnQuest,qid),true) and accepting[qid]==ticket
                            and acceptanceReadersCurrent(ticket) and rosterIdentity()==rosterKey then
                            ticket.earlyReads=(ticket.earlyReads or 0)+1
                            if observe(qid,waitingRows==true,nil,true)==false then return end
                        end
                    end
                    if ticket.fallback then
                        if not number(ticket.at) then ticket.at=now+.2
                        elseif now>=ticket.at and eq(call(Q.IsOnQuest,qid),true) then
                            observe(qid,ticket.progress==true);accepting[qid]=nil
                        end
                    end
                end
            end
        end
        if event=="QUEST_ACCEPTED" then
            local qid=id(b) and b or a
            if id(qid) then
                retireQuest(qid)
                departed[qid],prior[qid],removedProof[qid]=nil,nil,nil
                -- Ready and objective data can arrive on the log update just
                -- after acceptance. Establish this quest's baseline silently.
                local ticket=announcementTicket(.2)
                ticket.roster=rosterKey
                ticket.rowProof=sessionProof
                ticket.log,ticket.ready,ticket.complete=Q,Q.ReadyForTurnIn,Q.IsComplete
                ticket.index,ticket.info,ticket.heldRead=Q.GetLogIndexForQuestID,Q.GetInfo,Q.IsOnQuest
                ticket.held=is(ticket.heldRead,"function") and eq(call(ticket.heldRead,qid),true)
                accepting[qid]=ticket
                observe(qid,false)
                if C_Timer and type(C_Timer.After)=="function" then
                    if not armAfter(.2,function()
                        if accepting[qid]~=ticket then return end
                        if type(partyChat())~="function" then pause();return end
                        if rosterIdentity()~=rosterKey then reset();return end
                        observe(qid,ticket.progress==true)
                        accepting[qid]=nil
                        sendNext()
                    end) and accepting[qid]==ticket then
                        local now=call(GetTime)
                        ticket.fallback=true;ticket.at=number(now) and now+.2 or nil
                    end
                else accepting[qid]=nil end
            end
        elseif event=="QUEST_DATA_LOAD_RESULT" then
            -- Data publication is not completion credit. Re-read only the
            -- exact already-observed held quest, never unrelated objectives.
            local owner=prior[a]
            if owner and not accepting[a] and not departed[a] and not owner.completed
                and not owner.metadataWoken and rosterIdentity()==rosterKey and partyChat()
                and eq(call(Q.IsOnQuest,a),true) and partyChat() and sameProof(sessionProof)
                and rosterIdentity()==rosterKey and prior[a]==owner and not accepting[a] and not departed[a] then
                owner.metadataWoken=true
                observe(a,true,nil,true)
                sendNext()
            end
            return
        elseif (event=="QUEST_WATCH_UPDATE" or event=="QUEST_AUTOCOMPLETE" or event=="QUEST_LOG_CRITERIA_UPDATE")
            and id(a) and eq(call(Q.IsOnQuest,a),true) then
            local criterion=event=="QUEST_WATCH_UPDATE" and {watch=true} or nil
            if event=="QUEST_LOG_CRITERIA_UPDATE" and id(b) and is(description,"string")
                and number(fulfilled) and id(required) then
                criterion={tree=b,label=description,count=fulfilled,total=required}
            end
            observe(a,true,nil,true,nil,event~="QUEST_AUTOCOMPLETE",nil,nil,nil,true,criterion)
            sendNext()
        end
        local logWake=event=="QUEST_LOG_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED" or event=="BAG_UPDATE_DELAYED"
        local playerLog=event=="QUEST_LOG_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED"
        if scanPending then
            if event=="QUEST_COMPLETE" then scanPending.finalWake=true end
            if playerLog then scanPending.playerLog=true end
            if logWake then scanPending.logWake=true end
            -- An exact criteria-only wake must not authorize unrelated
            -- progress. A normal own log update can promote it to the
            -- existing full-log transaction; other criteria coalesce.
            if scanPending.criteria then
                if event~="QUEST_LOG_CRITERIA_UPDATE" then scanPending.criteria=nil
                elseif not scanPending.criteria[a] and scanPending.criteriaCount<32 then
                    scanPending.criteria[a]=true;scanPending.criteriaCount=scanPending.criteriaCount+1
                end
            end
            return
        end
        if not (C_Timer and C_Timer.After) then
            if event~="QUEST_LOG_CRITERIA_UPDATE" then activeQuestScan(true) end
            return
        end
        local now=call(GetTime)
        if scanFallbackAt then
            if not number(now) then return end
            if scanFallbackAt==true then scanFallbackAt=now;return end
            if now>=scanFallbackAt and now-scanFallbackAt<.2 then return end
        end
        local ticket=announcementTicket(.2)
        ticket.logWake=logWake
        ticket.playerLog=playerLog
        ticket.finalWake=event=="QUEST_COMPLETE"
        if event=="QUEST_LOG_CRITERIA_UPDATE" then ticket.criteria={[a]=true};ticket.criteriaCount=1 end
        local function scan()
            if not ticket.criteria then activeQuestScan(true,ticket.logWake,ticket.finalWake);return end
            for qid in pairs(ticket.criteria) do
                if observe(qid,true,nil,true)==false then return end
            end
            sendNext()
        end
        scanPending=ticket
        if not armAfter(.2,function()
            if scanPending~=ticket then return end
            scanPending=nil
            if type(partyChat())=="function" then
                if rosterIdentity()~=rosterKey then reset();return end
                scan()
            else pause(ticket.playerLog,ticket.logWake) end
        end) and scanPending==ticket then
            scanPending=nil
            -- Rejected/inline registration cannot strand the current
            -- real event. Bound immediate fallback/native retries to
            -- the same .2s scan cadence under a burst of real updates.
            scanFallbackAt=number(now) and now or true
            scan()
        else scanFallbackAt=nil end
    end
    -- This diagnostic is local and opt-in; only the explicit slash command
    -- reads current ordinary gates. It never samples quest progress, sends
    -- a chat message, schedules a timer, or displays character/quest data.
    local function announceDiagnostic()
        local function gate(name)
            local v=call(field(C_ChatInfo,name))
            if eq(v,false) then return "open" elseif eq(v,true) then return "restricted" end
            return "unknown"
        end
        local realm=gate("AreOutgoingAddonChatMessagesRestricted")
        local lock=gate("InChatMessagingLockdown")
        local settings=field(AT.db,"rankQuestPartyAnnouncements")
        local master=field(AT.db,"enabled")
        local grouped,raided=call(IsInGroup),call(IsInRaid)
        local channel=eq(grouped,true) and eq(raided,false) and announcementChannel() or nil
        local reason
        if eq(master,false) or eq(settings,false) then reason="setting off"
        elseif not eq(settings,true) or not is(master,"boolean") then reason="setting unknown"
        elseif realm~="open" then reason="realm "..realm
        elseif lock~="open" then reason="lockdown "..lock
        elseif not eq(grouped,true) or not eq(raided,false) then reason="ordinary party unavailable"
        elseif not is(Q,"table") or not rawequal(C_QuestLog,Q) or not is(field(Q,"GetQuestObjectives"),"function") then reason="quest API unavailable"
        elseif not is(channel,"string") then reason="party channel unknown"
        elseif not is((rosterIdentity()),"string") then reason="party identity unknown"
        elseif not partySession() then reason="native chat unavailable"
        else reason="open" end
        local line=("Quest announcements: setting=%s; channel=%s; realm=%s; lockdown=%s; gate=%s; last event=%s; flow=%s; session queued obj=%d/whole=%d; pending=%d; native calls=%d; last call=%s [%s].")
            :format(eq(settings,true) and "on" or eq(settings,false) and "off" or "unknown",channel or "unknown",realm,lock,reason,
                diagnostic.event,diagnostic.flow,diagnostic.objectives,diagnostic.whole,#queue,diagnostic.attempts,diagnostic.lastCall,diagnostic.lastChannel)
        call(AT.Say,line)
    end
    function AT.InitRankQuestAnnouncements()
        if is(SlashCmdList,"table") and eq(SlashCmdList.NQTANNOUNCEDIAG,nil) and eq(_G.SLASH_NQTANNOUNCEDIAG1,nil) then
            SLASH_NQTANNOUNCEDIAG1="/nqtannouncediag";SlashCmdList.NQTANNOUNCEDIAG=announceDiagnostic
        end
        if not Q or type(Q.GetQuestObjectives)~="function" then return end
        local f=CreateFrame("Frame")
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE",
            "PARTY_MEMBER_ENABLE","UNIT_CONNECTION","UNIT_NAME_UPDATE",
            "UNIT_QUEST_LOG_CHANGED","QUEST_LOG_CRITERIA_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","QUEST_COMPLETE","QUEST_AUTOCOMPLETE","BAG_UPDATE_DELAYED",
            "PLAYER_REGEN_ENABLED","ADDON_RESTRICTION_STATE_CHANGED","ZONE_CHANGED_NEW_AREA","QUEST_WATCH_LIST_CHANGED","QUEST_DATA_LOAD_RESULT"}) do
            pcall(f.RegisterEvent,f,event)
        end
        f:SetScript("OnEvent",onEvent)
        AT.RefreshRankQuestAnnouncements()
    end
end

