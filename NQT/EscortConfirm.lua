local _,AT=...
-- This guards only the normal non-protected native quest Accept button.
-- The game's party-start QUEST_ACCEPT_CONFIRM dialog remains untouched.
-- Never accept from an event, timer, another addon, or a direct Lua action.
local KEY="NQT_GROUP_ESCORT_CONFIRM"
local frame,button,original,wrapper,pending,ownedDialog
local notified=false
local offerSerial,passiveWarnedId,guardedEscortId=0,nil,nil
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
function AT.GetGroupEscortReason(id,objectiveText)
    if not qid(id) then return nil end
    local q=C_QuestLog
    local tag=read(q and q.GetQuestTagInfo,id)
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
    -- New or not-yet-cataloged quests are treated conservatively in groups.
    -- This lets future escorts prompt even before the catalog is refreshed.
    if not known(id) then return "unclassified" end
    return nil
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
local function sameWarningReceipt(receipt)
    return receipt and guardedEscortId==receipt and receipt.serial==offerSerial
        and ordinary(QuestFrame) and ordinary(QuestFrameDetailPanel)
        and sameOffer(receipt.owner)
end
local function passiveOfferWarning(expected,receipt)
    if not enabled() or detail()~=true then return end
    local owner=captureOffer()
    local id=read(GetQuestID)
    if not qid(id) or id~=expected or not sameOffer(owner) then return end
    if passiveWarnedId==id then return true end
    if not manualOffer(id) then return end
    local reason=AT.GetGroupEscortReason(id,read(GetObjectiveText))
    local group=grouped()
    if not sameOffer(owner) or receipt and (group~=false or not sameWarningReceipt(receipt)) then return end
    -- Solo warnings are restricted to positively identified escorts. A
    -- party-event flag alone does not identify an escort.
    if reason~="escort" and not (reason=="group-event" and group==true) then return end
    -- When the usual grouped Yes/No guard is available, its dialog is the
    -- warning. Otherwise the offer still gets a visible advisory notice.
    if group==true and read(InCombatLockdown)==false and rawequal(button,QuestFrameAcceptButton)
        and safeButton(button) and method(button,"GetScript","OnClick")==wrapper
        and StaticPopupDialogs and ownedDialog and rawequal(StaticPopupDialogs[KEY],ownedDialog)
        and type(StaticPopup_Show)=="function" then
        guardedEscortId=reason=="escort" and ordinary(QuestFrame) and QuestFrame
            and ordinary(QuestFrameDetailPanel) and QuestFrameDetailPanel
            and {id=id,serial=offerSerial,quest=QuestFrame,detail=QuestFrameDetailPanel,retries=0,owner=captureOffer()} or nil
        return true
    end
    local title=read(GetTitleText)
    if type(title)~="string" or title=="" then title="Quest #"..id end
    title=title:gsub("[%c]"," "):sub(1,200)
    if not sameOffer(owner) or not manualOffer(id) or not sameOffer(owner) then return end
    if receipt then
        if not enabled() or grouped()~=false or not manualOffer(id)
            or not sameWarningReceipt(receipt) then return end
        guardedEscortId=nil
        passiveWarnedId=id
    end
    guardedEscortId=nil
    passiveWarnedId=id
    local text=(reason=="escort" and "Escort quest: " or "Group event quest: ")..title
        .. (group==true and ". Make sure your group is ready before accepting." or ". Be ready before accepting.")
    say(text)
    method(UIErrorsFrame,"AddMessage",text,1,.75,.2,1)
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
        if id~=nil and id~=0 or not sameOffer(r) or (shown~=true and not (shown==false and grouped()==true))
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
    local label=reason=="escort" and "Escort quest" or reason=="group-event" and "Group event quest" or "Uncataloged group quest"
    local owner=captureOffer()
    if not sameOffer(owner) or not manualOffer(id) or not sameOffer(owner) then return end
    pending={id=id,mouse=mouse,button=button,callback=original,owner=owner}
    local confirmationShown=read(StaticPopup_Show,KEY,label..": "..title,nil,pending)
    if not confirmationShown then pending=nil;say("Confirmation window was unavailable. Click Accept again after closing other dialogs.") end
end
wrapper=guardedClick
-- A group-start invitation uses Blizzard's QUEST_ACCEPT popup instead of
-- QUEST_DETAIL. Match its live sender/title to the synchronous event. Only
-- announce a positive escort ID; never replace or forward the native click.
local invitation,announced
local function accessible(value)
    if not ordinary(value) then return false end
    return type(canaccessvalue)=="function" and read(canaccessvalue,value)==true
end
local function readablePopup(obj)
    return accessible(obj) and obj and method(obj,"IsForbidden")==false
        and method(obj,"CanBeAccessedInContext")==true and method(obj,"IsProtected")==false
end
local function popupField(obj,key) return obj[key] end
local function matchingDialog(find,r)
    local dialog=read(find,r.which)
    if not readablePopup(dialog) or method(dialog,"IsVisible")~=true then return end
    local label=read(popupField,dialog,"Text")
    if not readablePopup(label) or method(label,"IsVisible")~=true then return end
    local sender,title=read(popupField,label,"text_arg1"),read(popupField,label,"text_arg2")
    if not accessible(sender) or not accessible(title) or sender~=r.sender or title~=r.title then return end
    return dialog
end
local function warnInvitation()
    local r=invitation
    if not r then return end
    local find=read(popupField,_G,"StaticPopup_FindVisible")
    local dialog=matchingDialog(find,r)
    if not dialog or rawequal(announced,dialog) then return end
    r.dialog=dialog
    local now=read(GetTime)
    if type(now)~="number" or not (now>=r.time and now-r.time<=1) or not enabled()
        or not rawequal(r.db,AT.db) or not rawequal(r.char,AT.char) or grouped()~=true
        or not rawequal(r.log,C_QuestLog) or read(r.log.IsOnQuest,r.id)~=false
        or AT.GetGroupEscortReason(r.id,nil)~="escort" then return end
    if not rawequal(find,(read(popupField,_G,"StaticPopup_FindVisible")))
        or not rawequal(dialog,(matchingDialog(find,r))) or invitation~=r then return end
    invitation=nil
    announced=dialog
    local msg="Escort quest: "..r.title:gsub("|","||")..". Make sure your group is ready before accepting."
    say(msg)
    method(UIErrorsFrame,"AddMessage",msg,1,.75,.2,1)
end
local function sharedOffer(sender,title,id)
    invitation=nil
    if not enabled() or not accessible(id) or not qid(id) or not accessible(sender) or not accessible(title)
        or type(sender)~="string" or sender=="" or type(title)~="string" or title==""
        or title:find("%c") or grouped()~=true or not ordinary(C_QuestLog) or not C_QuestLog
        or type(C_QuestLog.GetNumQuestLogEntries)~="function" then return end
    -- Blizzard enables the same full-log popup when space opens.
    -- Match that exact invitation before its native Yes becomes available.
    local limit=read(popupField,_G,"MAX_QUESTS")
    local ok,_,count=pcall(C_QuestLog.GetNumQuestLogEntries)
    if not ok or not accessible(count) or type(count)~="number" or count<0 or count%1~=0
        or not accessible(limit) or not qid(limit) or count>limit then return end
    local now=read(GetTime)
    if type(now)~="number" or not (now>=0 and now<math.huge) then return end
    local r={sender=sender,title=title,id=id,db=AT.db,char=AT.char,log=C_QuestLog,time=now,
        which=count==limit and "QUEST_ACCEPT_LOG_FULL" or "QUEST_ACCEPT"}
    invitation=r
    warnInvitation()
    -- NQT can precede Blizzard's listener. PopupOpened handles that order
    -- immediately. Expire any unmatched receipt on the next frame.
    if invitation~=r then return end
    local function finish()
        if invitation==r then warnInvitation() end
        if invitation==r then invitation=nil end
    end
    local armed,result=pcall(C_Timer and C_Timer.After,0,finish)
    if invitation==r and (not armed or not ordinary(result) or result==false) then invitation=nil end
end
function AT.RefreshEscortConfirm()
    if not frame then return end
    if not enabled() then
        invitation,announced=nil,nil
        guardedEscortId=nil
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
    local popups=read(popupField,_G,"PopupEventManager")
    local register=popups and read(popupField,popups,"RegisterCallback")
    if type(register)=="function" then
        pcall(register,popups,"PopupOpened",warnInvitation,frame)
        pcall(register,popups,"PopupClosed",function(_,dialog)
            if (announced or invitation) and accessible(dialog) then
                if rawequal(dialog,announced) then announced=nil end
                if invitation and rawequal(dialog,invitation.dialog) then invitation=nil end
            end
        end,frame)
    end
    frame:SetScript("OnEvent",function(_,event,sender,title,offerID)
        if event=="QUEST_ACCEPT_CONFIRM" then sharedOffer(sender,title,offerID);return end
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then announced=nil end
        if event~="PLAYER_REGEN_ENABLED" and event~="GROUP_ROSTER_UPDATE" then invitation=nil end
        if event=="PLAYER_REGEN_ENABLED" then AT.RefreshEscortConfirm();return end
        if event=="GROUP_ROSTER_UPDATE" then
            if invitation and grouped()~=true then invitation=nil end
            clear()
            -- The grouped dialog was the only warning. If the player
            -- leaves the party with that offer open, the next click is solo.
            local receipt=guardedEscortId
            if receipt and grouped()==false then
                -- Unknown detail/ID/held data can accompany a roster update.
                -- Keep only this exact open offer for at most two further
                -- ordinary roster events; never replay on a new offer.
                if not enabled() or not sameWarningReceipt(receipt) then
                    guardedEscortId=nil
                    return
                end
                local shown=detail()
                local id=read(GetQuestID)
                if shown==false or (qid(id) and id~=receipt.id) then
                    if guardedEscortId==receipt then guardedEscortId=nil end
                    return
                end
                if shown==true and id==receipt.id then
                    local auto=read(QuestGetAutoAccept)
                    local held=read(C_QuestLog and C_QuestLog.IsOnQuest,receipt.id)
                    if auto==true or held==true then
                        if guardedEscortId==receipt then guardedEscortId=nil end
                        return
                    end
                    if auto==false and held==false and sameWarningReceipt(receipt)
                        and passiveOfferWarning(receipt.id,receipt) then return end
                end
                if guardedEscortId==receipt then
                    receipt.retries=receipt.retries+1
                    if receipt.retries>=3 then guardedEscortId=nil end
                end
            end
            return
        end
        -- Quest-log changes for a different ID need not close an NPC offer.
        -- Invalidate any click consent, but keep the existing warning only
        -- while the exact same manual detail is still positively readable.
        if event=="QUEST_REMOVED" or event=="QUEST_ACCEPTED" or event=="QUEST_TURNED_IN" then
            local offer=guardedEscortId or pendingWarning
            if offer and qid(sender) and sender~=offer.id and enabled() then
                local owner=guardedEscortId and guardedEscortId.owner or pendingWarning
                if sameOffer(owner) and manualOffer(offer.id) and sameOffer(owner) then
                    clear()
                    return
                end
            end
        end
        pendingWarning=nil
        guardedEscortId=nil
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
