local _,AT=...
-- This guards only the normal non-protected native quest Accept button.
-- The game's party-start QUEST_ACCEPT_CONFIRM dialog remains untouched.
-- Never accept from an event, timer, another addon, or a direct Lua action.
local KEY="NQT_GROUP_ESCORT_CONFIRM"
local frame,button,original,wrapper,pending,ownedDialog
local notified=false
local offerSerial,passiveWarnedId=0,nil
local function ordinary(v)
    if type(issecretvalue)~="function" then return true end
    local ok,s=pcall(issecretvalue,v)
    return ok and s==false
end
local function read(f,...)
    if type(f)~="function" then return nil end
    local ok,v=pcall(f,...)
    if ok and ordinary(v) then return v end
end
local function method(obj,k,...)
    if not ordinary(obj) or not obj then return nil end
    local ok,f=pcall(function()return obj[k]end)
    if ok and ordinary(f) then return read(f,obj,...) end
end
local function say(msg)if AT.Say then AT.Say(msg)end end
local function warn(msg)
    say(msg)
    method(UIErrorsFrame,"AddMessage",msg,1,.75,.2,1)
end
local function cleanTitle(value,id)
    if not ordinary(value) or type(value)~="string" or value=="" then value="Quest #"..id end
    return value:gsub("[%c]"," "):sub(1,200):gsub("|","||")
end
local function positiveReason(reason)
    return reason=="escort" or reason=="escort-later" or reason=="group-event"
end
local function offerReason(reason)
    return positiveReason(reason) or reason=="encounter" or reason=="event-later"
end
local function offerLabel(reason)
    if reason=="escort" then return "Escort quest"
    elseif reason=="escort-later" then return "Escort later in quest"
    elseif reason=="event-later" then return "Scripted encounter or ritual later in quest"
    elseif reason=="encounter" then return "Encounter quest"
    elseif reason=="group-event" then return "Scripted event quest"
    end
    return "Group quest invitation"
end
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.groupEscortConfirm~=false
end
local function grouped()
    -- A positive group or raid state is sufficient, but an unreadable
    -- native value is not proof the player is solo. Avoid an unintended
    -- accept while the group roster is still settling.
    local group=read(IsInGroup)
    if group==true then return true end
    local raid=read(IsInRaid)
    if raid==true then return true end
    local home,instance=LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE
    local function category(v)
        return ordinary(v) and type(v)=="number" and v>=0 and v%1==0
    end
    if category(home) and category(instance) and home~=instance then
        -- The explicit home and instance channels can still resolve a
        -- genuine group when the default/active category has not settled.
        local hg,hr=read(IsInGroup,home),read(IsInRaid,home)
        local ig,ir=read(IsInGroup,instance),read(IsInRaid,instance)
        if hg==true or hr==true or ig==true or ir==true then return true end
        if group==false and raid==false and hg==false and hr==false and ig==false and ir==false then return false end
        return
    end
    if group==false and raid==false then return false end
end
local function qid(v)
    return ordinary(v) and type(v)=="number" and v>0 and v%1==0 and v<2147483648
end
local function known(id)
    local ranges=AT.EscortOfferKnownRanges or {}
    local low,high=1,#ranges
    while low<=high do
        local mid=math.floor((low+high)/2)
        local r=ranges[mid]
        if id<r[1] then high=mid-1 elseif id>r[2] then low=mid+1 else return true end
    end
    return false
end
local function escortText(text)
    if not ordinary(text) or type(text)~="string" or text=="" then return false end
    -- Strong objective phrases, not quest title/description substring guesses.
    text=text:lower()
    if text:find("%f[%a]escort%f[%A]") or text:find("%f[%a]escorting%f[%A]") then return true end
    if text:find("%f[%a]lead%f[%A].-to safety") or text:find("%f[%a]help%f[%A].-escape") or
       text:find("%f[%a]protect%f[%A].-until") or text:find("%f[%a]protect%f[%A].-while") or
       text:find("%f[%a]follow%f[%A].-protect") then return true end
    return false
end
-- Native QuestObjectiveInfo.type is independent of quest names. An
-- explicit, uncompleted escort row is affirmative evidence. A generic
-- event row is NOT scripted-start evidence: exact signed #92947 uses it
-- for "Report to Hyusaa Quickbreeze" (LevelGuideInteractionDetails /
-- NQTDB.ExactInteractionObjectives), as do ordinary object/visit goals.
-- Scripted events instead require exact authored party-start flags below.
-- This prevents ordinary reports and interactions being mislabeled.
local function nativeObjectiveReason(id)
    local q=C_QuestLog
    if not ordinary(q) or type(q)~="table" then return nil,false end
    local ok,reader=pcall(function()return q.GetQuestObjectives end)
    if not ok or not ordinary(reader) then return nil,false end
    local list=read(reader,id)
    if not ordinary(list) or type(list)~="table" then return nil,false end
    local got,count=pcall(function()return #list end)
    if not got or not ordinary(count) or type(count)~="number" or count<1 or count>64 then return nil,false end
    local escort,complete=false,true
    for i=1,count do
        local good,row=pcall(function()return list[i]end)
        if not good or not ordinary(row) or type(row)~="table" then complete=false
        else
            local valid,kind,finished=pcall(function()return row.type,row.finished end)
            if not valid or not ordinary(kind) or not ordinary(finished)
                or type(kind)~="string" or type(finished)~="boolean" then complete=false
            elseif finished==false then
                if kind=="escort" then escort=true end
            end
        end
    end
    if not ordinary(C_QuestLog) or not rawequal(q,C_QuestLog) then return nil,false end
    local current=read(function()return q.GetQuestObjectives end)
    if not ordinary(current) or not rawequal(reader,current) then return nil,false end
    if escort then return "escort",true end
    return nil,complete
end
local function exactWitness(witnesses,id)
    if type(witnesses)~="table" or type(GetBuildInfo)~="function" then return false end
    local ok,version,build=pcall(GetBuildInfo)
    local numeric=ok and ordinary(version) and version=="1.60.1" and ordinary(build)
        and (type(build)=="string" or type(build)=="number") and tonumber(build)
    local exact=numeric and witnesses[numeric]
    return exact and exact[id]==true
end
function AT.GetGroupEscortReason(id,objectiveText)
    if not qid(id) then return nil end
    if exactWitness(AT.EscortOfferLaterEscortWitness,id) then return "escort-later" end
    local q=C_QuestLog
    local tag=read(function() if ordinary(q) and q then return read(q.GetQuestTagInfo,id) end end)
    if ordinary(tag) and type(tag)=="table" then
        local ok,v=pcall(function()return tag.tagID end)
        if ok and ordinary(v) and v==84 then return "escort" end
    end
    local signedPlaceholder=false
    if id==95056 and ordinary(objectiveText) and type(objectiveText)=="string"
        and objectiveText=="Escort NAME to safety." then
        local ok,version,build=pcall(GetBuildInfo)
        signedPlaceholder=ok and ordinary(version) and version=="1.60.1" and ordinary(build)
            and (type(build)=="string" or type(build)=="number") and tonumber(build)==71619
    end
    if not signedPlaceholder and escortText(objectiveText) then return "escort" end
    -- A localized, blank or temporarily unreadable live objective must not
    -- lose a source-verified escort identity on its exact signed build.
    local witnesses=AT.EscortOfferObjectiveWitness
    if type(witnesses)=="table" and type(GetBuildInfo)=="function" then
        local ok,version,build=pcall(GetBuildInfo)
        local numeric=ok and ordinary(version) and version=="1.60.1" and ordinary(build)
            and (type(build)=="string" or type(build)=="number") and tonumber(build)
        local exact=numeric and witnesses[numeric]
        if exact and exact[id]==true then return "escort" end
    end
    if AT.EscortOfferPartyStart and AT.EscortOfferPartyStart[id] then return "group-event" end
    -- #95508 Unwelcome Guests: prior signed source has one monster
    -- objective and the authored survival-encounter summary. Require the
    -- exact ID AND matching ordinary live objective on this Forever build.
    -- This proves a survival encounter, not that accepting begins combat.
    if id==95508 and ordinary(objectiveText) and type(objectiveText)=="string"
        and objectiveText=="Help Walton survive the encounter with Terry Longdrink and the Kul Tiras marines."
        and type(AT.LevelGuideObjectiveSummaries)=="table"
        and AT.LevelGuideObjectiveSummaries[id]==objectiveText then
        local ok,version,build=pcall(GetBuildInfo)
        if ok and ordinary(version) and version=="1.60.1" and ordinary(build)
            and (type(build)=="string" or type(build)=="number") and tonumber(build)==71619 then return "encounter" end
    end
    local native=nativeObjectiveReason(id)
    if native then return native end
    -- New or not-yet-cataloged quests are treated conservatively in groups.
    -- This lets future escorts prompt even before the catalog is refreshed.
    if not known(id) then return "unclassified" end
    return nil
end
-- Later non-escort events are advisory only. Keep the existing manual
-- group confirmation and Nexus share eligibility unchanged for them.
local function warningReason(id,objectiveText)
    local reason=AT.GetGroupEscortReason(id,objectiveText)
    if not reason and exactWitness(AT.EscortOfferLaterEventWitness,id) then return "event-later" end
    return reason
end
local function warningPositive(reason)
    return positiveReason(reason) or reason=="event-later"
end
local function readiness(reason,group)
    if reason=="escort-later" then
        return group==true and ". Make sure your group is ready before starting the escort." or ". Be ready before starting the escort."
    elseif reason=="event-later" then
        return group==true and ". Make sure your group is ready before triggering the event." or ". Be ready before triggering the event."
    end
    return group==true and ". Make sure your group is ready before accepting." or ". Be ready before accepting."
end
local function detail()
    local quest=method(QuestFrame,"IsShown")
    if quest==false then return false end
    local detail=method(QuestFrameDetailPanel,"IsShown")
    if detail==false then return false end
    if quest==true and detail==true then return true end
end
local function manualOffer(id)
    if not qid(id) or not detail() or read(GetQuestID)~=id then return false end
    if read(QuestGetAutoAccept)~=false then return false end
    if read(C_QuestLog and C_QuestLog.IsOnQuest,id)~=false then return false end
    return true
end
local function safeButton(b)
    if not ordinary(b) or not b or method(b,"IsForbidden")~=false or method(b,"IsProtected")~=false then return false end
    local ok,get,set,can=pcall(function()return b.GetScript,b.SetScript,b.CanChangeProtectedState end)
    if not ok or not ordinary(get) or not ordinary(set) or not ordinary(can)
        or type(get)~="function" or type(set)~="function" then return false end
    if can~=nil and (type(can)~="function" or read(can,b)~=true) then return false end
    return true
end
local function stockScript(b)
    if not safeButton(b) then return nil,false end
    local ok,current=pcall(function()return b:GetScript("OnClick")end)
    if not ok or not ordinary(current) then return nil,false end
    return current,true
end
local function lateStock()
    if read(InCombatLockdown)~=false then return false end
    local current,readable=stockScript(QuestFrameAcceptButton)
    return readable and (current==nil or (ordinary(QuestDetailAcceptButton_OnClick)
        and type(QuestDetailAcceptButton_OnClick)=="function" and current==QuestDetailAcceptButton_OnClick))
end
-- Passive offer notice is independent of native Accept script ownership.
-- It is advisory only: never accepts/declines, and does not touch the native
-- party confirmation, protected controls, or another addon's handler.
local function captureOffer()
    if not ordinary(QuestFrame) or not QuestFrame or not ordinary(QuestFrameDetailPanel) or not QuestFrameDetailPanel
        or not ordinary(QuestFrameAcceptButton) or not QuestFrameAcceptButton or not ordinary(AT.db) or not AT.db
        or not ordinary(AT.char) or not ordinary(C_QuestLog) or not C_QuestLog then return end
    if not ordinary(GetQuestID) or not ordinary(GetTitleText) or not ordinary(GetObjectiveText)
        or not ordinary(QuestGetAutoAccept) or not ordinary(C_QuestLog.IsOnQuest) then return end
    return {serial=offerSerial,quest=QuestFrame,detail=QuestFrameDetailPanel,accept=QuestFrameAcceptButton,db=AT.db,char=AT.char,
        getID=GetQuestID,getTitle=GetTitleText,getObjective=GetObjectiveText,getAuto=QuestGetAutoAccept,questLog=C_QuestLog,held=C_QuestLog.IsOnQuest}
end
local function sameOffer(r)
    return r and r.serial==offerSerial and ordinary(QuestFrame) and ordinary(QuestFrameDetailPanel)
        and ordinary(QuestFrameAcceptButton) and ordinary(AT.db) and ordinary(AT.char) and ordinary(C_QuestLog)
        and rawequal(QuestFrame,r.quest) and rawequal(QuestFrameDetailPanel,r.detail) and rawequal(QuestFrameAcceptButton,r.accept)
        and rawequal(AT.db,r.db) and rawequal(AT.char,r.char) and rawequal(C_QuestLog,r.questLog)
        and ordinary(GetQuestID) and ordinary(GetTitleText) and ordinary(GetObjectiveText)
        and ordinary(QuestGetAutoAccept) and ordinary(C_QuestLog.IsOnQuest)
        and rawequal(GetQuestID,r.getID) and rawequal(GetTitleText,r.getTitle) and rawequal(GetObjectiveText,r.getObjective)
        and rawequal(QuestGetAutoAccept,r.getAuto) and rawequal(C_QuestLog.IsOnQuest,r.held)
end
local function passiveOfferWarning(expected)
    if not enabled() or detail()~=true then return end
    local owner=captureOffer()
    local id=read(GetQuestID)
    if not qid(id) or id~=expected or not sameOffer(owner) then return end
    if passiveWarnedId==id then return true end
    if not manualOffer(id) then return end
    local reason=warningReason(id,read(GetObjectiveText))
    local group=grouped()
    if not sameOffer(owner) then return end
    -- Advisory is visible in both solo and grouped play, including when
    -- the ordinary optional Accept-button confirmation is installed.
    -- Native controls and their actual acceptance remain separate.
    if not offerReason(reason) then return end
    local title=cleanTitle(read(GetTitleText),id)
    if not sameOffer(owner) or not manualOffer(id) or not sameOffer(owner) then return end
    passiveWarnedId=id
    local text=offerLabel(reason)..": "..title
        .. readiness(reason,group)
    warn(text)
    return true
end
local pendingWarning
local function checkOfferWarning()
    offerSerial=offerSerial+1
    local serial=offerSerial
    local r=captureOffer()
    local ok,id=pcall(GetQuestID)
    if not ok or not ordinary(id) then return end
    if not qid(id) then
        -- An ordinary empty ID at QUEST_DETAIL may precede native OnShow.
        -- For a positively grouped offer allow its same ordinary hidden
        -- panel one bounded read, requiring exact visible title/objective
        -- and positive current manual identity before any advisory.
        local shown=detail()
        if id~=nil and id~=0 or not sameOffer(r) or (shown~=true and shown~=false)
            or read(QuestGetAutoAccept)~=false then return end
        local title,objective=read(GetTitleText),read(GetObjectiveText)
        local now=read(GetTime)
        if type(title)~="string" or title=="" or type(objective)~="string" or objective==""
            or type(now)~="number" or now~=now or now<0 or now>=math.huge or not sameOffer(r)
            or not C_Timer or type(C_Timer.After)~="function" then return end
        local arming,armed=true,false
        local success,result=pcall(C_Timer.After,.10,function()
            if arming or not armed then return end
            armed=false
            local clock=read(GetTime)
            if type(clock)~="number" or clock~=clock or clock<now or clock-now>1 or not enabled() or not sameOffer(r)
                or detail()~=true or read(GetTitleText)~=title or read(GetObjectiveText)~=objective
                or not sameOffer(r) then return end
            local current=read(GetQuestID)
            if not qid(current) or not manualOffer(current) or not sameOffer(r) then return end
            if grouped()==true and lateStock() and sameOffer(r) then AT.RefreshEscortConfirm() end
            if sameOffer(r) then passiveOfferWarning(current) end
        end)
        arming=false
        armed=success and ordinary(result) and result~=false
        return
    end
    if passiveOfferWarning(id) and not (grouped()==true and lateStock() and sameOffer(r)) then return end
    -- Detail visibility and ordinary native manual-offer data can settle
    -- later than the first frame. Bounded read-only reconciliation of the
    -- same exact offer; if the ordinary stock handler appears meanwhile,
    -- use the existing narrow guarded installer. Never forward a click.
    -- A newer offer or close/accept event cancels all remaining work.
    if C_Timer and type(C_Timer.After)=="function" then
        local attempt=0
        local delays={0,.10,.25}
        local function retry()
            if pendingWarning==r then pendingWarning=nil end
            if serial~=offerSerial or not enabled() or not sameOffer(r) then return end
            local current=read(GetQuestID)
            if qid(current) and current~=id then return end
            if qid(current) and grouped()==true and manualOffer(id) and sameOffer(r) and lateStock() then AT.RefreshEscortConfirm() end
            if not sameOffer(r) then return end
            if qid(current) and passiveOfferWarning(id) and not (grouped()==true and lateStock()) then return end
            attempt=attempt+1
            if delays[attempt] and sameOffer(r) then
                pendingWarning=r
                pcall(C_Timer.After,delays[attempt],retry)
            end
        end
        attempt=1
        if sameOffer(r) then r.id=id;pendingWarning=r end
        pcall(C_Timer.After,delays[attempt],retry)
    end
end
local function clear()
    if not pending then return end
    pending=nil
    if StaticPopup_Hide and StaticPopupDialogs and rawequal(StaticPopupDialogs[KEY],ownedDialog) then
        pcall(StaticPopup_Hide,KEY)
    end
end
local function valid(data)
    return data and data==pending and enabled() and grouped()==true and read(InCombatLockdown)==false
        and rawequal(data.button,button) and rawequal(button,QuestFrameAcceptButton)
        and rawequal(data.callback,original) and StaticPopupDialogs and rawequal(StaticPopupDialogs[KEY],ownedDialog)
        and sameOffer(data.owner) and manualOffer(data.id) and safeButton(button) and method(button,"GetScript","OnClick")==wrapper
        and sameOffer(data.owner) and pending==data
end
local function installDialog()
    if not StaticPopupDialogs or not StaticPopup_Show then return false end
    if StaticPopupDialogs[KEY] then return rawequal(StaticPopupDialogs[KEY],ownedDialog) end
    local dialog={
        text="%s\n\nIs your group ready to start this quest now?",
        button1=YES or "Yes",button2=NO or "No",timeout=0,hideOnEscape=1,
        OnAccept=function(_,data)
            if not valid(data) then if pending==data then pending=nil end;return end
            local callback=data.callback;local b=data.button;local mouse=data.mouse
            pending=nil
            -- Native accept handler performs its own PvP confirmation and
            -- server validation. This is the user's explicit Yes click.
            if callback then pcall(callback,b,mouse) end
        end,
        OnCancel=function(_,data,reason)
            if reason~="clicked" or not valid(data) then if pending==data then pending=nil end;return end
            pending=nil
            -- Only an explicit No/Escape for this still-open offer declines.
            if DeclineQuest then pcall(DeclineQuest) end
        end,
        OnHide=function(_,data)if pending==data then pending=nil end end,
    }
    StaticPopupDialogs[KEY]=dialog;ownedDialog=dialog
    return true
end
local function guardedClick(self,mouse,...)
    -- A retired quest detail button cannot forward a click into the
    -- replacement offer, even if its numeric ID happens to be unchanged.
    if not rawequal(self,button) or not rawequal(button,QuestFrameAcceptButton)
        or not safeButton(button) or method(button,"GetScript","OnClick")~=wrapper then return end
    if not enabled() then return original(self,mouse,...) end
    local group=grouped()
    if group==false then return original(self,mouse,...) end
    local shown=detail()
    if shown==false then return original(self,mouse,...) end
    if shown~=true then
        say("Quest confirmation is waiting for the native quest window. Reopen the offer and try again.")
        return
    end
    local id=read(GetQuestID)
    if not qid(id) then
        say("Escort confirmation could not read this quest ID. Read the quest and use the native Accept button after disabling the guard if needed.")
        return
    end
    -- Already auto-accepted offers must go through Blizzard's own acknowledgement.
    if read(QuestGetAutoAccept)==true or read(C_QuestLog and C_QuestLog.IsOnQuest,id)==true then return original(self,mouse,...) end
    local reason=AT.GetGroupEscortReason(id,read(GetObjectiveText))
    if not reason then return original(self,mouse,...) end
    if group~=true then
        say("Escort confirmation is waiting for your group status. Click Accept again once it is available.")
        return
    end
    if read(InCombatLockdown)~=false or not manualOffer(id) or not installDialog() then
        say("Cannot confirm this group quest right now. Leave combat or open the quest offer again.")
        return
    end
    if pending and pending.id==id and sameOffer(pending.owner) then return end
    clear()
    local title=read(GetTitleText)
    if type(title)~="string" or title=="" then title="Quest #"..id end
    title=title:gsub("[%c]"," "):sub(1,200)
    local label=offerReason(reason) and offerLabel(reason) or "Uncataloged group quest"
    local owner=captureOffer()
    if not sameOffer(owner) or not manualOffer(id) or not sameOffer(owner) then return end
    pending={id=id,mouse=mouse,button=button,callback=original,owner=owner}
    local confirmationShown=read(StaticPopup_Show,KEY,label..": "..title,nil,pending)
    if not confirmationShown then pending=nil;say("Confirmation window was unavailable. Click Accept again after closing other dialogs.") end
end
wrapper=guardedClick
-- QUEST_ACCEPT_CONFIRM is a synchronous native invitation, with its own
-- exact ID and title. Advisory only: no popup inspection, replacement,
-- mutation or forwarded click; protected/unreadable popups remain native.
local inviteReceipt
local function sharedOffer(sender,title,id)
    if not enabled() or not qid(id) or not ordinary(sender) or not ordinary(title)
        or type(sender)~="string" or sender=="" or type(title)~="string" or title=="" then return end
    if type(canaccessvalue)=="function" and (read(canaccessvalue,id)~=true
        or read(canaccessvalue,sender)~=true or read(canaccessvalue,title)~=true) then return end
    local reason=warningReason(id,nil)
    -- The authoritative native group-start event is enough to advise a
    -- genuinely uncataloged group invitation, but not to claim scripted
    -- or escort mechanics. A known ordinary catalog identity is never
    -- upgraded merely because a generic native event row exists.
    if not warningPositive(reason) and not (reason=="unclassified" and not known(id) and grouped()==true) then return end
    local now=read(GetTime)
    if inviteReceipt and inviteReceipt.id==id and inviteReceipt.sender==sender
        and inviteReceipt.title==title and type(now)=="number" and now>=inviteReceipt.time
        and now-inviteReceipt.time<=1 then return end
    inviteReceipt=type(now)=="number" and {id=id,sender=sender,title=title,time=now} or nil
    warn(offerLabel(reason)..": "..cleanTitle(title,id)
        ..readiness(reason,true))
end

-- Native QUEST_ACCEPTED is the authoritative quest-start receipt, even
-- when the quest detail was never shown (auto-accepted/event offers), or
-- the native button/pop-up was protected or otherwise unavailable.
-- This lane NEVER accepts or declines. It only shows a local warning for
-- exact static evidence or an ordinary native objective linked to that ID.
local acceptedReceipts,acceptedSerial={},0
local function sameAccepted(r)
    return r and acceptedReceipts[r.id]==r and enabled() and ordinary(AT.db) and ordinary(AT.char)
        and ordinary(C_QuestLog) and rawequal(r.db,AT.db) and rawequal(r.char,AT.char)
        and rawequal(r.log,C_QuestLog)
end
local function acceptedTitle(id)
    local q=C_QuestLog
    local title=read(function()return q and read(q.GetTitleForQuestID,id) end)
    if type(title)~="string" or title=="" then
        local rows=AT.ForeverLevelGuideQuests
        if type(rows)=="table" and type(rows[id])=="table" then title=rows[id][9] end
    end
    return cleanTitle(title,id)
end
local function acceptedWarning(r)
    if not sameAccepted(r) or r.finished then return true end
    local reason=warningReason(r.id,nil)
    if not warningPositive(reason) then
        local held=read(function()return read(r.log.IsOnQuest,r.id)end)
        if held~=true then return false end
        local native,complete=nativeObjectiveReason(r.id)
        if not sameAccepted(r) then return true end
        if not native then return complete==true end
        reason=native
    elseif not sameAccepted(r) then return true end
    local title=acceptedTitle(r.id)
    if not sameAccepted(r) or r.finished then return true end
    r.finished=true
    if reason=="escort-later" or reason=="event-later" then
        warn(offerLabel(reason)..": "..title..readiness(reason,false))
    else
        warn((reason=="escort" and "Escort quest started: " or "Scripted event quest started: ")..title
            ..(reason=="escort" and ". Stay with and protect the escort." or ". Stay ready; the scripted event may begin immediately."))
    end
    return true
end
local function startAccepted(id)
    if not enabled() or not qid(id) or not ordinary(C_QuestLog) or type(C_QuestLog)~="table"
        or acceptedReceipts[id] then return end
    acceptedSerial=acceptedSerial+1
    -- A bounded receipt cache prevents duplicate notices on repeated
    -- event delivery, without per-frame scans or SavedVariables.
    local count,oldId,oldSerial=0,nil,nil
    for key,row in pairs(acceptedReceipts) do
        count=count+1
        if not oldSerial or row.serial<oldSerial then oldId,oldSerial=key,row.serial end
    end
    if count>=64 then acceptedReceipts[oldId]=nil end
    local r={id=id,serial=acceptedSerial,db=AT.db,char=AT.char,log=C_QuestLog}
    acceptedReceipts[id]=r
    if acceptedWarning(r) then r.finished=true;return end
    local delays={.10,.25,.65}
    local function retry(i)
        if not sameAccepted(r) or r.finished then return end
        if acceptedWarning(r) then r.finished=true;return end
        if delays[i+1] and C_Timer and type(C_Timer.After)=="function" then
            pcall(C_Timer.After,delays[i+1],function()retry(i+1)end)
        else r.finished=true end
    end
    if C_Timer and type(C_Timer.After)=="function" then
        pcall(C_Timer.After,delays[1],function()retry(1)end)
    end
end
function AT.RefreshEscortConfirm()
    if not frame then return end
    if not enabled() then
        inviteReceipt=nil
        acceptedReceipts={}
        clear()
        if button and read(InCombatLockdown)==false and safeButton(button)
            and method(button,"GetScript","OnClick")==wrapper then
            pcall(button.SetScript,button,"OnClick",original)
        end
        return
    end
    if read(InCombatLockdown)~=false then return end
    local b=QuestFrameAcceptButton
    if not safeButton(b) then return end
    local current,readable=stockScript(b)
    if not readable or current==nil or current==wrapper then return end
    -- Do not replace a handler installed by another addon, or taint a
    -- protected button. Native stock function is the only owned entry point.
    if not ordinary(QuestDetailAcceptButton_OnClick) or current~=QuestDetailAcceptButton_OnClick or type(current)~="function" then
        if not notified then notified=true;say("Escort confirmation cannot guard a modified quest Accept button. Disable conflicting quest auto-accept addons.") end
        return
    end
    if not installDialog() then return end
    -- Retire only our own old ordinary button handler, never a foreign or
    -- protected script. Its pending confirmation cannot cross the rebind.
    if button and not rawequal(button,b) then
        clear()
        if safeButton(button) and method(button,"GetScript","OnClick")==wrapper then
            pcall(button.SetScript,button,"OnClick",original)
        end
    end
    button,original=b,current
    pcall(b.SetScript,b,"OnClick",wrapper)
end
function AT.InitEscortConfirm()
    if frame then return end
    frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,event,sender,title,offerID)
        if event=="QUEST_ACCEPT_CONFIRM" then sharedOffer(sender,title,offerID);return end
        if event=="QUEST_ACCEPTED" then startAccepted(sender) end
        if (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and qid(sender) then acceptedReceipts[sender]=nil end
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then
            inviteReceipt=nil;acceptedReceipts={}
        end
        if event~="PLAYER_REGEN_ENABLED" and event~="GROUP_ROSTER_UPDATE" then inviteReceipt=nil end
        if event=="PLAYER_REGEN_ENABLED" then AT.RefreshEscortConfirm();return end
        if event=="GROUP_ROSTER_UPDATE" then
            if grouped()~=true then inviteReceipt=nil end
            clear()
            return
        end
        -- Quest-log changes for a different ID need not close an NPC offer.
        -- Invalidate any click consent, but keep the existing warning only
        -- while the exact same manual detail is still positively readable.
        if event=="QUEST_REMOVED" or event=="QUEST_ACCEPTED" or event=="QUEST_TURNED_IN" then
            local offer=pendingWarning
            if offer and qid(sender) and sender~=offer.id and enabled() then
                local owner=pendingWarning
                if sameOffer(owner) and manualOffer(offer.id) and sameOffer(owner) then
                    clear()
                    return
                end
            end
        end
        pendingWarning=nil
        if event=="QUEST_DETAIL" then
            clear();AT.RefreshEscortConfirm();checkOfferWarning();return
        end
        if event=="PLAYER_ENTERING_WORLD" then
            offerSerial=offerSerial+1;passiveWarnedId=nil
            clear();AT.RefreshEscortConfirm();return
        end
        offerSerial=offerSerial+1;passiveWarnedId=nil
        -- Native QUEST_ACCEPT_CONFIRM is intentionally not intercepted.
        clear()
    end)
    for _,event in ipairs({"QUEST_ACCEPT_CONFIRM","QUEST_DETAIL","QUEST_FINISHED","QUEST_ACCEPTED","QUEST_GREETING","QUEST_PROGRESS","QUEST_COMPLETE",
        "GOSSIP_SHOW","QUEST_TURNED_IN","QUEST_REMOVED","GROUP_ROSTER_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD"}) do
        pcall(frame.RegisterEvent,frame,event)
    end
    AT.RefreshEscortConfirm()
end
