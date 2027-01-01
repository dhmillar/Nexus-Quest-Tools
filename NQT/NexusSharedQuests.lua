local _,AT=...
-- Ordinary UI-only intent from an existing user-initiated Nexus share.
-- A packet is never a quest, a click, or proof of the sender's software.
-- Only the actual native player quest giver and exact live offer can match it.
local PREFIX="NQTShare1"
local TTL=3
local frame,receiving,registeredAPI,offer,queued
local intents,seen={},{}
local sequence=0
local replayBlockedUntil=0
local function ordinary(v)
    if type(issecretvalue)~="function" then return true end
    local ok,value=pcall(issecretvalue,v)
    return ok and value==false
end
local function plain(v,t) return ordinary(v) and type(v)==t end
local function read(fn,...)
    if not plain(fn,"function") then return nil,false end
    local ok,a,b=pcall(fn,...)
    if not ok or not ordinary(a) or not ordinary(b) then return nil,false end
    return a,true,b
end
local function value(fn,...)
    local v,ok=read(fn,...)
    if ok then return v end
end
local function member(obj,key)
    if not ordinary(obj) or not obj then return end
    local ok,v=pcall(function()return obj[key]end)
    if ok and ordinary(v) then return v end
end
local function method(obj,key,...)
    return value(member(obj,key),obj,...)
end
local function positive(n)
    return plain(n,"number") and n>0 and n<2147483648 and n%1==0
end
local function guid(s)
    return plain(s,"string") and #s<=48 and s:match("^Player%-%d+%-%x+$")~=nil
end
local function time()
    local t=value(GetTime)
    if plain(t,"number") and t>=0 and t<math.huge then return t end
end
local function currentBuild()
    local version,ok,build=read(GetBuildInfo)
    return ok and version=="1.60.1" and (build=="71619" or build==71619)
end
local function enabled()
    return plain(AT.db,"table") and AT.db.enabled~=false and AT.db.nexusAutoAcceptShared==true
        and plain(AT.char,"table") and currentBuild()
end
local function channel()
    if value(IsInGroup)~=true or value(IsInRaid)~=false then return end
    if positive(LE_PARTY_CATEGORY_INSTANCE) then
        local v=value(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)
        if v==true then return "INSTANCE_CHAT" end
        if v~=false then return end
    end
    return "PARTY"
end
local function fullName(name,realm)
    if not plain(name,"string") or name=="" or #name>120 or name:find("[%c|]") then return end
    if not name:find("-",1,true) then
        if realm==nil or realm=="" then realm=value(GetNormalizedRealmName) end
        if not plain(realm,"string") or realm=="" or #realm>80 or realm:find("[%c|]") then return end
        name=name.."-"..realm
    end
    return name:gsub("%s",""):lower()
end
local function roster()
    local own=value(UnitGUID,"player")
    local c=channel()
    local n=value(GetNumSubgroupMembers)
    if not c or not guid(own) or not positive(n) or n>4 or not plain(C_QuestLog,"table")
        or not plain(AT.char,"table") or not plain(AT.db,"table") or not plain(GetTime,"function") then return end
    local members,keys={},{}
    for i=1,n do
        local unit="party"..i
        local g=value(UnitGUID,unit)
        local name,ok,realm=read(UnitFullName,unit)
        local key=ok and fullName(name,realm)
        local connected=value(UnitIsConnected,unit)
        if not guid(g) or g==own or not key or members[g] or not plain(connected,"boolean") then return end
        members[g]={guid=g,unit=unit,key=key,connected=connected}
        keys[#keys+1]=g
    end
    table.sort(keys)
    return {members=members,signature=c.."|"..table.concat(keys,"|"),channel=c,own=own,
        owner=AT.char,settings=AT.db,clock=GetTime,questLog=C_QuestLog}
end
local function sameScope(a,b)
    return a and b and a.signature==b.signature and a.own==b.own
        and rawequal(a.owner,b.owner) and rawequal(a.settings,b.settings)
        and rawequal(a.clock,b.clock) and rawequal(a.questLog,b.questLog)
end
local function memberForSender(s,sender,claimed)
    if not s or not guid(claimed) then return end
    local key=fullName(sender)
    if not key then return end
    local match
    for _,m in pairs(s.members) do
        if m.connected and m.key==key then
            if match then return end
            match=m
        end
    end
    if match and match.guid==claimed and value(UnitGUID,match.unit)==claimed
        and value(UnitIsConnected,match.unit)==true then return match end
end
local function registerPrefix()
    local api=C_ChatInfo
    if not plain(api,"table") then return end
    if value(api.IsAddonMessagePrefixRegistered,PREFIX)==true then registeredAPI=api;return true end
    local r=value(api.RegisterAddonMessagePrefix,PREFIX)
    if not rawequal(api,C_ChatInfo) then return end
    if r==true or r==0 or r==1 and value(api.IsAddonMessagePrefixRegistered,PREFIX)==true then
        registeredAPI=api;return true
    end
end
local function chatOpen(api)
    return plain(api,"table") and value(api.AreOutgoingAddonChatMessagesRestricted)==false
        and value(api.InChatMessagingLockdown)==false
end
local function send(r,kind)
    local api=C_ChatInfo
    local s=roster()
    if not currentBuild() or value(InCombatLockdown)~=false or not sameScope(r.scope,s)
        or not chatOpen(api) or not registerPrefix() or not rawequal(api,C_ChatInfo)
        or not rawequal(registeredAPI,api) then return false end
    local wire=kind..r.wire
    if #wire>220 or not sameScope(r.scope,roster()) or not chatOpen(api) then return false end
    local result=value(api.SendAddonMessage,PREFIX,wire,s.channel)
    local success=member(member(Enum,"SendAddonMessageResult"),"Success")
    return result==true or result==0 or success~=nil and result==success
end
function AT.AdvertiseNexusQuestShare(q,recipients)
    local log=C_QuestLog
    if not plain(AT.db,"table") or AT.db.enabled==false or AT.db.questHUDEnabled~=true
        or not plain(AT.char,"table") or not positive(q) or not plain(log,"table")
        or value(log.IsOnQuest,q)~=true or value(log.IsPushableQuest,q)~=true
        or value(log.GetSelectedQuest)~=q then return end
    local s,t=roster(),time()
    if not s or not t then return end
    local targets={}
    for g,m in pairs(s.members) do
        if m.connected and (recipients==nil or plain(recipients,"table") and recipients[g]==true)
            and value(log.IsUnitOnQuest,m.unit,q)==false then targets[#targets+1]=g end
    end
    if #targets==0 then return end
    table.sort(targets);sequence=sequence+1
    local token=tostring(math.floor(t*1000)).."."..sequence
    local r={scope=s,wire=":"..q..":"..token..":"..s.own..":"..table.concat(targets,","),
        at=t,id=q,token=token}
    if value(log.GetSelectedQuest)~=q or value(log.IsOnQuest,q)~=true or value(log.IsPushableQuest,q)~=true then return end
    if send(r,"O") then return r end
end
function AT.CancelNexusQuestShareIntent(r)
    local t=time()
    if plain(r,"table") and r.at and t and t>=r.at and t-r.at<=TTL then send(r,"C") end
end
local function clearOffer()
    offer,queued=nil,nil
end
local function clearAll()
    clearOffer();intents={} -- keep replay evidence through native lifecycle transitions
end
local function fresh(r,t,s)
    return r and t and t>=r.at and t-r.at<=TTL and sameScope(r.scope,s)
end
local function trim(t,s)
    for g,r in pairs(intents) do if not fresh(r,t,s) then intents[g]=nil end end
    -- Pending receipts depend on the current roster; replay tombstones do not.
    -- Keep bounded cancellation/consumption evidence through temporary roster
    -- loss, loading, checkbox disable, and clock discontinuity.
    if t then
        for g,rows in pairs(seen) do
            for token,at in pairs(rows) do if t>=at and t-at>12 then rows[token]=nil end end
            if not next(rows) then seen[g]=nil end
        end
    end
end
local function remember(g,token,t)
    local rows=seen[g]
    if rows and rows[token] then return false end
    local n,total=0,0
    for owner,tokens in pairs(seen) do
        for _ in pairs(tokens) do total=total+1;if owner==g then n=n+1 end end
    end
    if t<replayBlockedUntil or n>=8 or total>=64 then
        -- Fail closed until all potentially unrecorded evidence is stale.
        replayBlockedUntil=math.max(replayBlockedUntil,t+12)
        return false
    end
    rows=rows or {};seen[g]=rows;rows[token]=t;return true
end
local function readableFrame(f)
    return ordinary(f) and f and method(f,"IsForbidden")==false
        and method(f,"IsProtected")==false and method(f,"CanBeAccessedInContext")==true
end
local function currentOffer(expected,allowCold)
    if not enabled() or value(InCombatLockdown)~=false then return end
    local log=C_QuestLog
    if not plain(log,"table") then return end
    local q,who,title=value(GetQuestID),value(UnitGUID,"questnpc"),value(GetTitleText)
    if not positive(q) or not guid(who) or not plain(title,"string") or title==""
        or value(UnitIsPlayer,"questnpc")~=true or value(QuestFlagsPVP)~=false
        or value(QuestGetAutoAccept)~=false or value(log.IsOnQuest,q)~=false then return end
    local s,t=roster(),time()
    local m=s and s.members[who]
    if not s or not t or not m or not m.connected or value(log.IsUnitOnQuest,m.unit,q)~=true then return end
    local quest,detail,accept=QuestFrame,QuestFrameDetailPanel,QuestFrameAcceptButton
    if not ordinary(quest) or not ordinary(detail) or not ordinary(accept) then return end
    if not (allowCold and quest==nil or readableFrame(quest))
        or not (allowCold and detail==nil or readableFrame(detail))
        or not (allowCold and accept==nil or readableFrame(accept)) then return end
    local fn=AcceptQuest
    if not plain(fn,"function") then return end
    local r={id=q,guid=who,title=title,scope=s,at=t,quest=quest,detail=detail,button=accept,accept=fn,
        reader=GetQuestID,actor=UnitGUID,player=UnitIsPlayer,titleReader=GetTitleText}
    if expected and (expected.id~=q or expected.guid~=who or expected.title~=title
        or not sameScope(expected.scope,s) or expected.quest~=nil and not rawequal(expected.quest,quest)
        or expected.detail~=nil and not rawequal(expected.detail,detail)
        or expected.button~=nil and not rawequal(expected.button,accept)
        or not rawequal(expected.accept,fn) or not rawequal(expected.reader,GetQuestID)
        or not rawequal(expected.actor,UnitGUID) or not rawequal(expected.player,UnitIsPlayer)
        or not rawequal(expected.titleReader,GetTitleText)) then return end
    return r
end
local function canAccept(r)
    if method(r.quest,"IsVisible")~=true or method(r.detail,"IsVisible")~=true
        or method(r.button,"IsVisible")~=true or method(r.button,"IsEnabled")~=true then return false end
    local readable,dialog=pcall(function()return r.quest.dialog end)
    if not readable or not ordinary(dialog) or dialog~=nil then return false end
    local autoOK,autoQuest=pcall(function()return r.quest.autoQuest end)
    if not autoOK or not ordinary(autoQuest) or autoQuest~=nil and autoQuest~=false then return false end
    -- Do not bypass the existing escort/group-start/PvP confirmation.
    local objective=value(GetObjectiveText)
    if not plain(objective,"string") then return false end
    local reason,ok=read(AT.GetGroupEscortReason,r.id,objective)
    if not ok or reason~=nil then return false end
    local log=C_QuestLog
    local _,countOK,count=read(log.GetNumQuestLogEntries)
    local max=value(log.GetMaxNumQuestsCanAccept)
    if not countOK or not plain(count,"number") or count<0 or count%1~=0
        or not positive(max) or count>=max then return false end
    return true
end
local function tryAccept()
    local r=offer
    if not r then return end
    local t,s=time(),roster()
    trim(t,s)
    local intent=intents[r.guid]
    if not fresh(r,t,s) or not fresh(intent,t,s) or intent.id~=r.id then return end
    local live=currentOffer(r,true)
    if not live then return end
    if not live.quest or not live.detail or not live.button
        or method(live.quest,"IsVisible")==false or method(live.detail,"IsVisible")==false
        or method(live.button,"IsVisible")==false then return "wait" end
    if method(live.button,"IsEnabled")==false and member(live.detail,"fading")==1 then
        return "fade" -- stock native description fade temporarily disables the button
    end
    if not canAccept(live) then return end
    -- Re-read the actual native prompt after every external classifier/
    -- roster/UI call, then consume once *before* invoking native API.
    local checked=currentOffer(r)
    if offer~=r or intents[r.guid]~=intent or not enabled() or not checked
        or checked.quest~=live.quest or checked.detail~=live.detail or checked.button~=live.button
        or not canAccept(checked) or not rawequal(AcceptQuest,r.accept)
        or value(InCombatLockdown)~=false then return end
    local finalAt,finalScope=time(),roster()
    if not fresh(r,finalAt,finalScope) or not fresh(intent,finalAt,finalScope)
        or offer~=r or intents[r.guid]~=intent or value(GetQuestID)~=r.id
        or value(UnitGUID,"questnpc")~=r.guid or value(UnitIsPlayer,"questnpc")~=true
        or value(QuestFlagsPVP)~=false or value(QuestGetAutoAccept)~=false
        or not rawequal(AcceptQuest,r.accept) or value(InCombatLockdown)~=false or not enabled() then return end
    intents[r.guid]=nil;clearOffer()
    -- Native acceptance only. Do not simulate clicks, dismiss prompts,
    -- use secure wrappers, retry failures, or claim native success.
    pcall(r.accept)
end
local function queueTry(retry)
    retry=retry or 0
    if not offer or queued or not intents[offer.guid] or not plain(C_Timer,"table")
        or not plain(C_Timer.After,"function") then return end
    local ticket={};queued=ticket
    local armed,premature
    local delays={.05,.15,.35,.7,.4,.45,.5}
    local ok,result=pcall(C_Timer.After,delays[retry+1],function()
        if armed==nil then premature=true;return end
        if not armed or queued~=ticket then return end
        queued=nil
        local outcome=tryAccept()
        if outcome=="wait" and retry==0 or outcome=="fade" and retry<6 then queueTry(retry+1) end
    end)
    armed=ok and ordinary(result) and result~=false and not premature
    if not armed and queued==ticket then queued=nil end
end
local function receive(prefix,payload,which,sender)
    if not enabled() or prefix~=PREFIX or not plain(payload,"string") or #payload>220 or not plain(which,"string") then return end
    local kind,raw,token,claimed,targets=payload:match("^([OC]):(%d+):(%d+%.%d+):(Player%-%d+%-%x+):([%w%-,]+)$")
    local q=tonumber(raw)
    if not kind or not positive(q) or tostring(q)~=raw or #token>28 then return end
    local s,t=roster(),time()
    if not s or not t or which~=s.channel then return end
    local m=memberForSender(s,sender,claimed)
    if not m then return end
    local listed,count,own={},0,false
    for g in targets:gmatch("[^,]+") do
        if not guid(g) or listed[g] or g==claimed or g~=s.own and not s.members[g] then return end
        count=count+1;if count>4 then return end
        listed[g]=true;if g==s.own then own=true end
    end
    local canonical={};for g in pairs(listed) do canonical[#canonical+1]=g end;table.sort(canonical)
    if not own or table.concat(canonical,",")~=targets then return end
    trim(t,s)
    local old=intents[m.guid]
    if kind=="C" then
        if old and old.token==token and old.id==q then intents[m.guid]=nil end
        remember(m.guid,token,t);return
    end
    if not remember(m.guid,token,t) then return end
    local latest=roster()
    if value(s.questLog.IsUnitOnQuest,m.unit,q)~=true or value(s.questLog.IsOnQuest,q)~=false
        or not sameScope(s,latest) or not memberForSender(latest,sender,claimed) then return end
    intents[m.guid]={id=q,token=token,at=t,scope=s}
    queueTry()
end
local events={"CHAT_MSG_ADDON","QUEST_DETAIL","QUEST_FINISHED","QUEST_GREETING","QUEST_PROGRESS","QUEST_COMPLETE",
    "QUEST_ACCEPT_CONFIRM","QUEST_ACCEPTED","GOSSIP_SHOW","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD",
    "PLAYER_REGEN_DISABLED"}
function AT.RefreshNexusSharedQuestAcceptance()
    if not frame then return end
    local wanted=enabled() and registerPrefix()==true
    if wanted==receiving then return end
    clearAll();receiving=wanted
    for _,event in ipairs(events) do
        local fn=wanted and frame.RegisterEvent or frame.UnregisterEvent
        pcall(fn,frame,event)
    end
end
function AT.InitNexusSharedQuests()
    if frame or type(CreateFrame)~="function" then return end
    frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,event,a,b,c,d)
        if not receiving or not enabled() then clearAll();return end
        if event=="CHAT_MSG_ADDON" then
            if ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) then receive(a,b,c,d) end
        elseif event=="QUEST_DETAIL" then
            clearOffer()
            -- The native event's optional item ID is not a party share.
            if not ordinary(a) or a~=nil and a~=0 then
                -- An item/opaque offer interrupts all live pending shares.
                -- Preserve replay/cancel tombstones even when stock close
                -- does not deliver QUEST_FINISHED before the next offer.
                intents={};return
            end
            offer=currentOffer(nil,true)
            if offer then queueTry() end
        elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD"
            or event=="PLAYER_REGEN_DISABLED" or event=="QUEST_ACCEPT_CONFIRM" then
            clearAll()
        else
            -- Offer closed/replaced/accepted; do not let its intent
            -- authorize another quest window after the native lifecycle.
            clearOffer();intents={}
        end
    end)
    receiving=false
    AT.RefreshNexusSharedQuestAcceptance()
end
