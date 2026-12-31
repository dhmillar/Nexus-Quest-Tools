-- Offer manual replacements for direct lower-rank spell slots after a stock trainer visit.
-- Visit-boundary comparison inspired by Wowdee 2.1.46 (CurseForge file 10312126); no donor code or data.
local _,AT=...
local function enabled()
    return AT.db and AT.db.enabled==true
end
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function call(fn,...)
    if type(fn)~="function" then return false end
    local ok,a,b,c,d,e,f=pcall(fn,...)
    if not ok or not (ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e) and ordinary(f)) then
        return false
    end
    return true,a,b,c,d,e,f
end
local function value(fn,...)
    local ok,v=call(fn,...)
    if ok then return v end
end
local function accepted(fn,...)
    local ok,result=call(fn,...)
    return ok and result~=false
end
local function field(t,k)
    if ordinary(t) and type(t)=="table" and ordinary(t[k]) then return t[k] end
end
local function integer(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n==math.floor(n)
end
local function nonempty(s)
    return type(s)=="string" and s~=""
end
local ok,version,build,_,interface=call(GetBuildInfo)
-- Pinned Forever UI builds 71346 -> 71427 -> 71542 -> 71619.
-- The last two UI commits change language/network settings only; the
-- existing native trainer, spellbook and action-bar contracts are unchanged.
local supported={ [71346]=true,[71427]=true,[71542]=true,[71619]=true }
local nativeBuild=type(build)=="string" and tonumber(build) or build
if not ok or version~="1.60.1" or interface~=16001
    or (type(build)~="string" and type(build)~="number") or not supported[nativeBuild]
    or type(build)=="string" and build~=tostring(nativeBuild) then return end

local book,spell,bar,spec,trainer=C_SpellBook,C_Spell,C_ActionBar,C_SpecializationInfo,C_Trainer
local playerBank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
local spellItem=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
local futureItem=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell
local petTrainer=Enum and Enum.TrainerType and Enum.TrainerType.Pet
if not (book and spell and bar and spec and trainer and playerBank and spellItem and futureItem
    and petTrainer and StaticPopupDialogs and C_Timer and LE_ACTIONBAR_STATE_MAIN~=nil and VIEWABLE_ACTION_BAR_PAGES
    and NUM_ACTIONBAR_PAGES==6 and NUM_ACTIONBAR_BUTTONS==12) then return end
local required={
    {CreateFrame,hooksecurefunc,StaticPopup_Show,StaticPopup_Hide,BuyTrainerService,IsTradeskillTrainer,
     UnitGUID,InCombatLockdown,UnitInVehicle,UnitOnTaxi,UnitIsDeadOrGhost,GetTime,GetActionInfo,
     GetCursorInfo,ClearCursor,PlaceAction,ActionBarController_GetCurrentActionBarState,
     MultiActionBar_GetBarForPage,CursorHasSpell,C_Timer.After,n=20},
    {book.IsSpellKnown,book.FindSpellBookSlotForSpell,book.GetSpellBookItemInfo,
     book.GetSpellBookSkillLineInfo,book.PickupSpellBookItem,book.IsSpellBookItemLowRank,n=6},
    {spell.GetSpellInfo,spell.GetSpellSubtext,spell.IsSpellPassive,n=3},
    {bar.GetActionBarPage,bar.HasBonusActionBar,bar.HasVehicleActionBar,
     bar.HasOverrideActionBar,bar.HasTempShapeshiftActionBar,bar.GetBonusBarIndexForSlot,
     bar.GetVehicleBarIndex,bar.GetOverrideBarIndex,bar.GetTempShapeshiftBarIndex,n=9},
    {spec.GetActiveSpecGroup,spec.GetSpecialization,trainer.GetTrainerType,n=3},
}
for _,set in ipairs(required) do
    for i=1,set.n do if type(set[i])~="function" then return end end
end

local POPUP="NQT_CONFIRM_TRAINED_SPELL_RANK"
local SETTLE_SECONDS,MAX_SETTLE_SECONDS,PROMPT_SECONDS=1,3,30
local BOOK_SETTLE_SECONDS,COMBAT_DEFER_SECONDS=8,120
local generation,cursorSerial=0,0
local frame,visit,pending,prompt,promptDialog,applying
local watch,offer,scheduleSettle,deferCombat,observerLeaseCurrent,cancel
local function off(fn,...)
    local readable,result=call(fn,...)
    return readable and (result==false or result==nil)
end
local function shown(frame)
    return frame and value(frame.IsVisible,frame)==true
end
local function cooldownClock()
    local t=value(GetTime)
    if type(t)=="number" and t>=0 and t<math.huge then return t end
end
-- The native timer is preferred. A short, owned frame watchdog is
-- present only while a post-trainer receipt is settling. A refused,
-- early or lost timer cannot strand the notification, and neither
-- mechanism ever applies a spell to an action bar.
local settleTimers={}
local timerPump
local pumpElapsed=0
local function retirePump()
    if next(settleTimers) or not frame or not timerPump then return end
    local ok,current=call(frame.GetScript,frame,"OnUpdate")
    if ok and current==timerPump then call(frame.SetScript,frame,"OnUpdate",nil) end
    pumpElapsed=0
end
local function clearSettleTimers(keep)
    for r in pairs(settleTimers) do
        if r.owner~=keep then settleTimers[r]=nil end
    end
    retirePump()
end
local function deliverTimer(r,now)
    if not settleTimers[r] then return end
    settleTimers[r]=nil
    if pending==r.owner and enabled() then
        if not now or now<r.started or not observerLeaseCurrent() then
            if cancel then cancel() end
        else
            local ok=pcall(r.callback)
            if not ok and cancel then cancel() end
        end
    end
    retirePump()
end
timerPump=function(_,elapsed)
    local ok,current=call(frame.GetScript,frame,"OnUpdate")
    if not ok or current~=timerPump then return end
    if not enabled() or not pending then clearSettleTimers();return end
    if not ordinary(elapsed) or type(elapsed)~="number" or elapsed<0 or elapsed>=math.huge then return end
    pumpElapsed=pumpElapsed+elapsed
    if pumpElapsed<.1 then return end
    pumpElapsed=0
    local now=cooldownClock()
    -- At most two timers (the original expiry and one settle attempt).
    -- Snapshot due work before a callback can schedule a successor.
    local due={}
    for r in pairs(settleTimers) do
        if r.owner~=pending then settleTimers[r]=nil
        elseif not now or now<r.started or now>=r.due+(r.native and .25 or 0) then due[#due+1]=r end
    end
    for _,r in ipairs(due) do deliverTimer(r,now) end
    for r in pairs(settleTimers) do
        if r.owner~=pending then settleTimers[r]=nil end
    end
    retirePump()
end
local function armPump()
    local ok,current=call(frame.GetScript,frame,"OnUpdate")
    if not ok or current~=nil and current~=timerPump then return false end
    if current~=timerPump then
        call(frame.SetScript,frame,"OnUpdate",timerPump)
        ok,current=call(frame.GetScript,frame,"OnUpdate")
    end
    return ok and current==timerPump
end
local function after(a,delay,callback)
    local now=cooldownClock()
    if pending~=a or not now then return false end
    local r={owner=a,started=now,due=now+delay,callback=callback}
    settleTimers[r]=true
    local ok,result=call(C_Timer and C_Timer.After,delay,function()
        if not settleTimers[r] then return end
        if r.native==nil then r.premature=true;return end
        if r.native~=true then return end
        local t=cooldownClock()
        if not t or t<r.started or t>=r.due then deliverTimer(r,t) end
    end)
    r.native=ok and not r.premature and (result==nil or result==true)
    local pump=armPump()
    if r.native or pump then return true end
    settleTimers[r]=nil
    retirePump()
    return false
end
-- Native 71619 ActionBarMixin constructs MainActionBar.actionButtons
-- with the exact global ActionButton names, owner and index. The stock
-- controller maps active bonus index to actionpage only on base page 1.
-- Verify its accessible current paged IDs; never set protected attributes.
local function member(object,key)
    if not ordinary(object) or (type(object)~="table" and type(object)~="userdata") then return end
    local ok,v=pcall(function()return object[key]end)
    if ok and ordinary(v) then return v end
end
local function readableFrame(f)
    return value(member(f,"IsForbidden"),f)==false and value(member(f,"CanBeAccessedInContext"),f)==true
end
local nativePagedID=member(ActionBarActionButtonMixin,"GetPagedID")
local nativeBonusIndex=member(bar,"GetBonusBarIndex")
local nativeSlotBonusIndex=member(bar,"GetBonusBarIndexForSlot")
local function mainButton(index,page)
    if value(InCombatLockdown)~=false then return end
    local main=MainActionBar
    local name="ActionButton"..index
    local btn=_G[name]
    if not readableFrame(main) or not readableFrame(btn)
        or value(member(main,"GetName"),main)~="MainActionBar" or value(member(btn,"GetName"),btn)~=name
        or not rawequal(member(member(main,"actionButtons"),index),btn)
        or not rawequal(member(btn,"bar"),main) or member(btn,"index")~=index then return end
    local paged=member(btn,"GetPagedID")
    if type(paged)~="function" or not rawequal(paged,nativePagedID)
        or not rawequal(paged,member(ActionBarActionButtonMixin,"GetPagedID")) then return end
    local slot=(page-1)*12+index
    if value(paged,btn)==slot and member(btn,"action")==slot and value(InCombatLockdown)==false then return btn end
end
local function formBonus(page)
    local active=value(bar.HasBonusActionBar)
    if active==false then return 0 end
    if active~=true or page~=1 or not ordinary(C_ActionBar) or not rawequal(C_ActionBar,bar)
        or type(nativeBonusIndex)~="function" or not rawequal(member(bar,"GetBonusBarIndex"),nativeBonusIndex)
        or not rawequal(member(bar,"GetBonusBarIndexForSlot"),nativeSlotBonusIndex)
        or value(member(InputUtil,"IsMKBUIEnabled"))~=true
        or value(member(C_PetBattles,"IsInBattle"))~=false then return end
    local main=MainActionBar
    local index=value(nativeBonusIndex)
    local vehicle,override,temp=value(bar.GetVehicleBarIndex),value(bar.GetOverrideBarIndex),value(bar.GetTempShapeshiftBarIndex)
    if not integer(index,7,15) or not integer(vehicle,0,30) or not integer(override,0,30) or not integer(temp,0,30)
        or index==vehicle or index==override or index==temp
        or not mainButton(1,index) or not mainButton(12,index)
        or value(nativeSlotBonusIndex,(index-1)*12+1)~=index
        or value(nativeSlotBonusIndex,index*12)~=index
        or value(bar.HasBonusActionBar)~=true or value(nativeBonusIndex)~=index
        or value(bar.GetActionBarPage)~=page or value(bar.HasOverrideActionBar)~=false
        or value(bar.HasVehicleActionBar)~=false or value(bar.HasTempShapeshiftActionBar)~=false
        or value(member(InputUtil,"IsMKBUIEnabled"))~=true or value(member(C_PetBattles,"IsInBattle"))~=false
        or not ordinary(MainActionBar) or not rawequal(MainActionBar,main)
        or not rawequal(member(bar,"GetBonusBarIndex"),nativeBonusIndex)
        or not rawequal(member(bar,"GetBonusBarIndexForSlot"),nativeSlotBonusIndex) then return end
    return index,main
end
local function pose()
    if not enabled() or value(InCombatLockdown)~=false or not off(UnitInVehicle,"player") or not off(UnitOnTaxi,"player")
        or not off(UnitIsDeadOrGhost,"player") or value(bar.HasOverrideActionBar)~=false
        or value(bar.HasVehicleActionBar)~=false or value(bar.HasTempShapeshiftActionBar)~=false
        or shown(PossessActionBar) or value(ActionBarController_GetCurrentActionBarState)~=LE_ACTIONBAR_STATE_MAIN then return end
    local owner,group,page=value(UnitGUID,"player"),value(spec.GetActiveSpecGroup),value(bar.GetActionBarPage)
    local got,tree=call(spec.GetSpecialization)
    if nonempty(owner) and integer(group,1,20) and integer(page,1,6) and got
        and (tree==nil or integer(tree,1,100)) then
        local bonus,formRoot=formBonus(page)
        if bonus~=nil and value(InCombatLockdown)==false then return owner,group,tree or 0,page,bonus,formRoot end
    end
end
local function cursorLeaseCurrent()
    local ok,registered=call(frame and frame.IsEventRegistered,frame,"CURSOR_CHANGED")
    return ok and registered==true
end
local function unchanged(a)
    if not observerLeaseCurrent or not observerLeaseCurrent() then return false end
    if applying and not cursorLeaseCurrent() then return false end
    local who,group,tree,page,bonus,formRoot=pose()
    return who==a.owner and group==a.group and tree==a.tree and page==a.page and bonus==a.bonus
        and rawequal(formRoot,a.formRoot) and a.generation==generation
end
local function trainerIdentity()
    if not off(IsTradeskillTrainer) then return end
    local kind=value(trainer.GetTrainerType)
    if not integer(kind,0,255) or kind==petTrainer then return end
    local npc=value(UnitGUID,"npc")
    if nonempty(npc) and npc:match("^Creature%-") then return npc,kind end
end

local function matchingBookRow(d,id,line)
    return field(d,"actionID")==id and field(d,"spellID")==id and field(d,"itemType")==spellItem
        and field(d,"isPassive")==false and field(d,"isOffSpec")==false and field(d,"skillLineIndex")==line
        and integer(line,1,32)
end
local function captionMatches(d,caption)
    local observed=field(d,"subName")
    return type(observed)=="string" and (observed==caption or observed=="")
end
local function spellDetails(id,d)
    if not integer(id,1,2147483647) or not matchingBookRow(d,id,field(d,"skillLineIndex")) then return end
    local data=value(spell.GetSpellInfo,id)
    local name,icon=field(data,"name"),field(data,"iconID")
    local got,caption=call(spell.GetSpellSubtext,id)
    local bookCaption=field(d,"subName")
    -- In the exact supported native contract an ordinary empty subtext
    -- can mean spell text is still loading, in either public accessor.
    -- One ordinary nonempty rank caption suffices for the same exact
    -- known spell; absent, restricted or conflicting text is not empty.
    if not got or type(caption)~="string" or type(bookCaption)~="string" then return end
    if caption=="" then caption=bookCaption
    elseif bookCaption~="" and bookCaption~=caption then return end
    if field(data,"spellID")~=id or not nonempty(name) or not integer(icon,1,2147483647)
        or field(d,"name")~=name or field(d,"iconID")~=icon
        or not nonempty(caption) or value(spell.IsSpellPassive,id)~=false then return end
    -- Rank API is optional for class spells (the native contract also covers recipes).
    -- Only an exact native subtext with one ordinal and equal affixes can supply that ordinal.
    local prefix,digits,suffix=caption:match("^(%D-)([1-9]%d*)(%D*)$")
    if not prefix or (prefix=="" and suffix=="") then return end
    local rank=tonumber(digits)
    if not integer(rank,1,20) then return end
    if type(spell.GetSpellSkillLineAbilityRank)=="function" then
        local got,typed=call(spell.GetSpellSkillLineAbilityRank,id)
        if not got or (typed~=nil and typed~=rank) then return end
    end
    return {id=id,name=name,icon=icon,rank=rank,caption=caption,prefix=prefix,suffix=suffix}
end
local function exactBook(id)
    if value(book.IsSpellKnown,id,playerBank)~=true then return end
    local got,slot,bank=call(book.FindSpellBookSlotForSpell,id,true,false,false,false)
    if not got or bank~=playerBank or not integer(slot,1,4096) then return end
    local d=value(book.GetSpellBookItemInfo,slot,playerBank)
    local line=field(d,"skillLineIndex")
    if matchingBookRow(d,id,line) then
        return d,slot,line
    end
end
local function spellAction(slot)
    local got,kind,id,sub=call(GetActionInfo,slot)
    if got and kind=="spell" and (sub==nil or sub=="spell") and integer(id,1,2147483647) then return id end
end
local fixedNames={
    MultiBarBottomLeft="MultiBarBottomLeftButton", MultiBarBottomRight="MultiBarBottomRightButton",
    MultiBarLeft="MultiBarLeftButton", MultiBarRight="MultiBarRightButton",
    MultiBar5="MultiBar5Button", MultiBar6="MultiBar6Button", MultiBar7="MultiBar7Button",
}
local function specialPages()
    local vehicle,override,temp=value(bar.GetVehicleBarIndex),value(bar.GetOverrideBarIndex),value(bar.GetTempShapeshiftBarIndex)
    if not (integer(vehicle,0,30) and integer(override,0,30) and integer(temp,0,30)) then return end
    return {[vehicle]=true,[override]=true,[temp]=true}
end
-- Native 71619 ActionButtonUtil classifies BonusBar pages as
-- player-owned keyboard/mouse action slots. A typed bonus index alone
-- is not sufficient: use the exact current direct spell's documented Mkb
-- slot list as a second receipt. Do not include built-in stance buttons,
-- pet/possess or temporary/vehicle/override. Active form admission
-- additionally requires the exact currently mapped native button.
local function mkbSlotProof(slot)
    local set=Enum and Enum.ActionBarSet and Enum.ActionBarSet.Mkb
    local api=bar.FindSpellActionButtons
    local id=spellAction(slot)
    if not ordinary(set) or set~=1 or type(api)~="function" or not id then return end
    local rows=value(api,id,set)
    if type(rows)~="table" then return end
    local ok,found=pcall(function()
        local seen,count={},0
        for pos,index in pairs(rows) do
            count=count+1
            if count>180 or not ordinary(pos) or not ordinary(index)
                or not integer(pos,1,180) or not integer(index,1,180) or seen[index] then return false end
            seen[index]=true
        end
        return seen[slot]==true
    end)
    return ok and found and ordinary(C_ActionBar) and rawequal(C_ActionBar,bar)
        and bar.FindSpellActionButtons==api and spellAction(slot)==id
end
local function bonusSlotProof(slot,bonus,active)
    if not integer(bonus,1,30) then return end
    if active==0 then
        if value(bar.HasBonusActionBar)~=false then return end
    elseif bonus~=active or value(bar.HasBonusActionBar)~=true or value(nativeBonusIndex)~=active then return end
    if not mkbSlotProof(slot) or value(bar.GetBonusBarIndexForSlot,slot)~=bonus then return end
    if active==0 then return value(bar.HasBonusActionBar)==false end
    -- When a form is active, admit only its currently mapped native
    -- player bar, not a hidden different stance or stale native index.
    return bonus==active and value(bar.HasBonusActionBar)==true and value(bar.GetBonusBarIndex)==active
end
local function nativeSlot(slot,excluded,active)
    if active~=0 and (not integer(active,7,15) or value(InCombatLockdown)~=false
        or value(bar.HasBonusActionBar)~=true or value(nativeBonusIndex)~=active
        or not rawequal(member(bar,"GetBonusBarIndex"),nativeBonusIndex)
        or not rawequal(member(bar,"GetBonusBarIndexForSlot"),nativeSlotBonusIndex)) then return end
    local page=math.floor((slot-1)/12)+1
    if not excluded or excluded[page] then return end
    local got,bonus=call(bar.GetBonusBarIndexForSlot,slot)
    if not got then return end
    local fixed,frame=call(MultiActionBar_GetBarForPage,page)
    if not fixed then return end
    if bonus~=nil then
        if page>6 and frame==nil and bonusSlotProof(slot,bonus,active) then
            if active==0 then return ("bonus:%d:%d"):format(page,bonus) end
            if page==active then return mainButton((slot-1)%12+1,active) end
        end
        return
    end
    -- The existing normal/fixed slot proof remains, with an additional
    -- MKB membership receipt while the native form owns main page 1.
    if active~=0 and (not mkbSlotProof(slot) or value(bar.HasBonusActionBar)~=true
        or value(bar.GetBonusBarIndex)~=active) then return end
    if frame~=nil then
        local label=value(frame.GetName,frame)
        local prefix=fixedNames[label]
        if not prefix or _G[label]~=frame then return end
        local btn=_G[prefix..((slot-1)%12+1)]
        if btn and value(btn.GetPagedID,btn)==slot then return btn end
        return
    end
    if page<=6 and VIEWABLE_ACTION_BAR_PAGES[page]==1 then return true end
end

-- Only read skill lines belonging to direct native action-bar copies at visit start.
-- A row with the same name but contradictory metadata quarantines just that family.
local function readLine(line,names)
    local info=value(book.GetSpellBookSkillLineInfo,line)
    local offset,count=field(info,"itemIndexOffset"),field(info,"numSpellBookItems")
    local name,icon=field(info,"name"),field(info,"iconID")
    if not integer(offset,0,3840) or not integer(count,1,256) or not nonempty(name)
        or not integer(icon,1,2147483647) or field(info,"isGuild")~=false
        or not ordinary(info.offSpecID) or info.offSpecID~=nil then return end
    local out={name=name,icon=icon,families={}}
    for spellName in pairs(names) do
        out.families[spellName]={byID={},ranks={},future={}}
    end
    for slot=offset+1,offset+count do
        local d=value(book.GetSpellBookItemInfo,slot,playerBank)
        local kind,rowName=field(d,"itemType"),field(d,"name")
        if not integer(kind,0,255) or not nonempty(rowName) then return end
        local family=out.families[rowName]
        if family and not family.bad then
            local id=field(d,"spellID")
            local known=integer(id,1,2147483647) and value(book.IsSpellKnown,id,playerBank)
            if kind==futureItem and integer(id,1,2147483647) and known==false and not family.future[id] then
                family.future[id]=true
            else
                local verified,proof,which=exactBook(id)
                local old=verified and spellDetails(id,verified)
                local low=proof and value(book.IsSpellBookItemLowRank,proof,playerBank)
                if not old or old.name~=rowName or kind~=spellItem or proof~=slot or which~=line
                    or not matchingBookRow(d,id,line) or field(d,"iconID")~=old.icon or not captionMatches(d,old.caption)
                    or (low~=true and low~=false) or family.ranks[old.rank] or family.byID[id]
                    or (family.native and (family.native.icon~=old.icon or family.native.prefix~=old.prefix
                        or family.native.suffix~=old.suffix))
                    or (low==false and family.top) then
                    family.bad=true
                else
                    old.low,old.slot=low,slot
                    family.native=family.native or old
                    family.ranks[old.rank],family.byID[id]=old,old
                    if low==false then family.top=old end
                end
            end
        end
    end
    for spellName in pairs(names) do
        local f=out.families[spellName]
        if not f.bad and f.top then
            for _,r in pairs(f.byID) do
                if r.rank>f.top.rank or f.future[r.id] then f.bad=true end
            end
        end
    end
    return out
end

local function sameRank(a,b)
    return a and b and a.id==b.id and a.rank==b.rank and a.name==b.name and a.icon==b.icon and a.caption==b.caption
end
local function nextTop(before,after)
    if not before or not after or before.bad or after.bad or not before.top or not after.top then return end
    local old,next=before.top,after.top
    if next.rank<=old.rank or next.icon~=old.icon or next.prefix~=old.prefix or next.suffix~=old.suffix then return end
    -- All observed prior rows must still exist unchanged; the former highest must now be positively lower.
    for id,r in pairs(before.byID) do
        local fresh=after.byID[id]
        if not sameRank(r,fresh) or fresh.low~=true then return end
    end
    for id,r in pairs(after.byID) do
        if not before.byID[id] and r.rank<=old.rank then return end
    end
    -- One or several actual ranks may be learned during a visit, with no unexplained ordinal gap.
    for rank=old.rank+1,next.rank do
        if not after.ranks[rank] then return end
    end
    return next
end
local function currentSlot(row)
    local eligible=nativeSlot(row.slot,specialPages(),row.activeBonus)
    return not row.changed and eligible==row.origin and spellAction(row.slot)==row.id
end
local function bookRank(rank,line,low)
    local d,slot,actual=exactBook(rank.id)
    if not d or actual~=line or value(book.IsSpellBookItemLowRank,slot,playerBank)~=low then return end
    if sameRank(rank,spellDetails(rank.id,d)) then return slot end
end

local function snapshot(npc,kind)
    local owner,group,tree,page,bonus,formRoot=pose()
    local excluded=specialPages()
    if not (owner and excluded) then return end
    local a={owner=owner,group=group,tree=tree,page=page,bonus=bonus,formRoot=formRoot,npc=npc,kind=kind,generation=generation,rows={},lines={}}
    local details={}
    for slot=1,180 do
        local origin=nativeSlot(slot,excluded,bonus)
        local id=origin and spellAction(slot)
        if id then
            local r=details[id]
            if r==nil then
                local d,_,line=exactBook(id)
                r=d and spellDetails(id,d)
                if r then r.line=line end
                details[id]=r or false
            end
            if r then
                local l=a.lines[r.line]
                if not l then l={names={}};a.lines[r.line]=l end
                l.names[r.name]=true
                a.rows[#a.rows+1]={slot=slot,id=id,origin=origin,old=r,activeBonus=bonus}
            end
        end
    end
    if #a.rows==0 then return end
    for line,l in pairs(a.lines) do l.before=readLine(line,l.names) end
    return a
end

-- The explicit settings button deliberately upgrades previously placed
-- lower ranks, unlike automatic post-training prompts that preserve a
-- deliberate downrank. Native skill-line and exact known-ID proof stay.
local function readManualDestinations(a)
    for line,l in pairs(a.lines) do
        l.destinations=nil
        local before=l.before
        local fresh=before and readLine(line,l.names)
        if fresh and fresh.name==before.name and fresh.icon==before.icon then
            l.destinations={}
            for name,family in pairs(fresh.families) do
                local prior=before.families[name]
                if prior and not prior.bad and not family.bad and family.top
                    and sameRank(prior.top,family.top) then
                    l.destinations[name]=family.top
                end
            end
        end
    end
end

local function readDestinations(a,settling)
    local waiting=false
    for line,l in pairs(a.lines) do
        local before=l.before
        l.destinations=nil
        local after=before and readLine(line,l.names)
        -- Learned IDs can precede their spellbook rows, even across skill lines.
        -- Only wait for a previously observed future rank of a family on the bar.
        local learned=settling and a.observedLearned and a.observedLearned[line]
        if learned and before and not waiting then
            for name,prior in pairs(before.families) do
                local fresh=after and after.families[name]
                if prior.top and not prior.bad then
                    for id in pairs(prior.future) do
                        if learned[id] and not (fresh and fresh.byID[id]) then waiting=true;break end
                    end
                end
                if waiting then break end
            end
        end
        if after and after.name==before.name and after.icon==before.icon then
            l.destinations={}
            for name in pairs(l.names) do
                local prior,fresh=before.families[name],after.families[name]
                local target=nextTop(prior,fresh)
                if target and not a.hookedAttempt then
                    local observed=a.observedLearned and a.observedLearned[line]
                    local proof=false
                    for id in pairs(observed or {}) do
                        if fresh.byID[id] and not prior.byID[id] then proof=true;break end
                    end
                    if not proof then target=nil end
                end
                l.destinations[name]=target
            end
        end
    end
    return waiting
end
local function changes(a)
    local waiting=readDestinations(a,not a.shown and not a.browseUsed)
    local rows,names,count={},{},0
    for _,row in ipairs(a.rows) do
        local l=a.lines[row.old.line]
        local old=l.before and l.before.families[row.old.name]
        local next=l.destinations and l.destinations[row.old.name]
        -- Only follow the previous highest known rank. A lower rank
        -- was already below it before training and may be intentional.
        if next and (not row.browseTarget or sameRank(next,row.browseTarget))
            and sameRank(row.old,old.top) and sameRank(row.old,old.byID[row.id]) and currentSlot(row) and bookRank(row.old,row.old.line,true) then
            row.previous,row.target=old.top,next
            rows[#rows+1]=row
            if not names[next.id] then names[next.id]=true;count=count+1 end
        end
    end
    return rows,count,waiting
end

local function cursor()
    local got,kind,slot,bank,id,base,other=call(GetCursorInfo)
    if not got or other~=nil then return end
    local has=value(CursorHasSpell)
    if kind==nil and slot==nil and bank==nil and id==nil and base==nil and has==false then return "empty" end
    if kind=="spell" and has==true and (slot==nil or integer(slot,1,4096))
        and (bank==nil or bank==playerBank or bank=="spell")
        and (id==nil or integer(id,1,2147483647)) and (base==nil or integer(base,1,2147483647)) then
        return "spell",id,slot,base
    end
end
local function ownsSpell(id,slot,serial,allowSparse)
    local kind,dragID,source,base=cursor()
    if kind~="spell" or (dragID~=nil and dragID~=id) or (source~=nil and source~=slot)
        or (base~=nil and base~=id) or cursorSerial>serial+1 then return false end
    -- Opaque cursor form is usable only for our own single synchronous native transition.
    return dragID==id or (allowSparse and cursorSerial==serial+1)
end
local function say(s)
    local chat=DEFAULT_CHAT_FRAME
    if chat and type(chat.AddMessage)=="function" then chat:AddMessage("|cffdfbf67NQT:|r "..s) end
end

local function hidePrompt()
    local stale=prompt
    prompt,promptDialog=nil,nil
    if stale then call(StaticPopup_Hide,POPUP,stale) end
end
cancel=function(keep)
    visit,pending=nil,nil
    clearSettleTimers(keep)
    hidePrompt()
    if not applying then watch(false) end
end
local function currentOffer(a,now)
    return now and now>=a.shown and now<=a.shown+PROMPT_SECONDS and unchanged(a)
end
local function knownSlots(row)
    local line=row.old.line
    local previous=bookRank(row.previous,line,true)
    local old=bookRank(row.old,line,true)
    local target=bookRank(row.target,line,false)
    if previous and old and target then return target,old end
end
local function carries(row,id)
    return nativeSlot(row.slot,specialPages(),row.activeBonus)==row.origin and spellAction(row.slot)==id
end

-- Called synchronously from the single affirmative click. A failed readback or
-- foreign cursor never grants permission to try the next slot or undo another action.
local function transfer(a,row,from,fromSlot,to,toSlot,permitted)
    -- Recheck the same user-approved slot and ordinary combat state after all
    -- native inventory reads, not just at the beginning of the dialog click.
    if not unchanged(a) or not permitted() or cursor()~="empty" or not unchanged(a) then
        return false,cursor()~="empty"
    end
    local start=cursorSerial
    local picked=accepted(book.PickupSpellBookItem,toSlot,playerBank)
    if not picked or not unchanged(a) or not permitted()
        or not ownsSpell(to.id,toSlot,start,true) or not unchanged(a) then
        if unchanged(a) and ownsSpell(to.id,toSlot,start,false) then call(ClearCursor) end
        return false,cursor()~="empty"
    end
    local beforePlace=cursorSerial
    local placed=accepted(PlaceAction,row.slot)
    local actual=spellAction(row.slot)
    local refused=false
    if placed and actual==to.id and cursor()=="spell" and unchanged(a) then
        if ownsSpell(from.id,fromSlot,beforePlace,true) then call(ClearCursor) end
    elseif placed and actual==from.id and cursorSerial==beforePlace and unchanged(a)
        and ownsSpell(to.id,toSlot,start,false) then
        local cleared=accepted(ClearCursor)
        refused=cleared and cursor()=="empty" and unchanged(a) and permitted()
    end
    actual=spellAction(row.slot)
    if placed and actual==to.id then return true,cursor()~="empty" end
    return false,cursor()~="empty",actual~=from.id,refused and actual==from.id
end

local function applyRows(a,manual)
    local replaced,restored,cursorLeft,uncertain,refused=0,0,false,nil,false
    local committed={}
    a.written={}
    applying=a
    cursorSerial=0
    if manual then readManualDestinations(a) else readDestinations(a) end
    -- Re-check the same approved choices; never expand them from a newer book.
    for _,row in ipairs(a.rows) do
        if not unchanged(a) or cursor()~="empty" then break end
        local l=a.lines[row.old.line]
        local next=l.destinations and l.destinations[row.old.name]
        if sameRank(row.target,next) and currentSlot(row) then
            local target,old=knownSlots(row)
            if target then
                local function still()
                    local currentTarget,currentOld=knownSlots(row)
                    return currentTarget==target and currentOld==old and currentSlot(row)
                end
                local done,left,doubt,noOp=transfer(a,row,row.old,old,row.target,target,still)
                cursorLeft,refused=left,noOp
                if doubt then uncertain=row.slot end
                if done then
                    replaced=replaced+1
                    if not left and unchanged(a) then
                        committed[#committed+1]=row
                        a.written[row.slot]=row
                    end
                end
                if not done or left then break end
            end
        end
    end
    -- Roll back only a proven no-op refusal, during this same click. If either
    -- a slot or cursor no longer belongs to this transaction, leave it alone.
    if refused and not cursorLeft and not uncertain then
        for i=#committed,1,-1 do
            if not unchanged(a) or cursor()~="empty" then break end
            local row=committed[i]
            if not row.writeChanged and carries(row,row.target.id) then
                local target,old=knownSlots(row)
                if target then
                    local function still()
                        local currentTarget,currentOld=knownSlots(row)
                        return currentTarget==target and currentOld==old and not row.writeChanged and carries(row,row.target.id)
                    end
                    local done,left,doubt=transfer(a,row,row.target,target,row.old,old,still)
                    a.written[row.slot]=nil
                    cursorLeft=left
                    if doubt then uncertain=row.slot end
                    if done then restored=restored+1 end
                    if not done or left then break end
                end
            end
        end
    end
    a.written=nil
    applying=nil
    call(frame.UnregisterEvent,frame,"CURSOR_CHANGED")
    watch(false)
    local status=("Updated %d of %d action-bar slots."):format(replaced-restored,#a.rows)
    if restored>0 then
        status=status..(" Restored %d already-updated slot%s after the game refused another slot.")
            :format(restored,restored==1 and "" or "s")
    end
    if uncertain then status=status..(" The game return could not be verified for slot %d; check your action bar."):format(uncertain) end
    if cursorLeft then status=status.." Check your cursor before continuing." end
    say(status)
end

local function apply(dialog,a)
    if not a or a~=prompt or dialog~=promptDialog or not shown(dialog) then return end
    local valid=currentOffer(a,cooldownClock())
    if valid and visit and visit.browsedPrompt==a then
        say("Close the trainer before updating your action bars.")
        return true -- Keep this same native dialog and its original timeout.
    end
    if value(InCombatLockdown)==true and deferCombat(a) then return end
    if valid and cursor()~="empty" then
        say("Clear your cursor first, then click Yes again. No spell ranks were replaced.")
        return true
    end
    -- Do not consume an otherwise valid offer if the native cursor observer
    -- has not been armed. A second affirmative click may retry a declined
    -- registration; a timer or event never initiates the bar transaction.
    if valid then
        local armed=accepted(frame.RegisterEvent,frame,"CURSOR_CHANGED") and cursorLeaseCurrent()
        if not armed then
            call(frame.UnregisterEvent,frame,"CURSOR_CHANGED")
            say("The game could not observe cursor changes. No spell ranks were replaced. Click Yes to retry.")
            return true
        end
    end
    prompt,promptDialog=nil,nil
    if not valid then
        if not visit then watch(false) end
        say("The spell or action-bar layout changed. No spell ranks were replaced.")
        return
    end
    if cursor()~="empty" then
        call(frame.UnregisterEvent,frame,"CURSOR_CHANGED")
        watch(false)
        say("Clear your cursor first. No spell ranks were replaced.")
        return
    end
    applyRows(a,false)
end
local function dismissed(_,a)
    if a==prompt then
        prompt,promptDialog=nil,nil
        if not applying and not visit then watch(false) end
    end
end
StaticPopupDialogs[POPUP]={
    text="%s",button1=YES or "Yes",button2=NO or "No",timeout=PROMPT_SECONDS,
    hideOnEscape=true,whileDead=false,OnAccept=apply,OnEscape=dismissed,
    OnCancel=dismissed,OnHide=dismissed,
}
offer=function(a,checkedNow)
    if pending~=a then return end
    if a.browseCount==0 then
        pending=nil
        if not visit then watch(false) end
        return
    end
    local browsing=visit and visit.browsedPending==a and not visit.attempt and visit or nil
    local now=checkedNow or cooldownClock()
    if browsing and (pending~=a or visit~=browsing) then return end
    local untilTime=a.settleUntil or (a.closed+BOOK_SETTLE_SECONDS)
    -- Preserve the original short browse lease; a new ordinary NPC visit must
    -- not silently extend old trainer ownership.
    if browsing then untilTime=math.min(untilTime,a.closed+MAX_SETTLE_SECONDS) end
    if not now or now<a.closed or now>untilTime then
        pending=nil
        if not browsing then watch(false) end
        return
    end
    if value(InCombatLockdown)==true then deferCombat(a);return end
    if a.combatDeferred then return end
    -- The original timer can mature during a browse, but the trainer may
    -- not show or offer bar changes until the player closes it.
    if browsing then a.browseDue=true;return end
    if not unchanged(a) then pending=nil;watch(false);return end
    -- Native SPELLS_CHANGED can follow the trainer close and the first timer.
    -- A short quiet interval coalesces actual learned-rank bursts. Never
    -- write here; only the affirmative native dialog click may do that.
    if a.bookEventAt and now-a.bookEventAt<SETTLE_SECONDS and now<untilTime then
        if not scheduleSettle(a) then cancel() end
        return
    end
    local rows,count,waiting=changes(a)
    if not unchanged(a) then pending=nil;watch(false);return end
    if #rows==0 then
        if now<untilTime then
            if not scheduleSettle(a) then cancel() end
        else pending=nil;watch(false) end
        return
    end
    -- Leave time for native timer jitter. An unresolved family cannot
    -- hold otherwise proven slots past the original settlement window.
    if waiting and now+2*SETTLE_SECONDS<untilTime and scheduleSettle(a) then return end
    a.rows,a.shown=rows,now
    pending=nil
    clearSettleTimers()
    prompt=a
    local intro=count==1 and ("New rank after your trainer visit: %s (%s)."):format(rows[1].target.name,rows[1].target.caption)
        or ("%d spells have new ranks after your trainer visit."):format(count)
    local text=("%s\n\nUpdate all %d action-bar slot%s to their highest learned spell rank? Existing downranks, macros and other actions stay as placed.")
        :format(intro,#rows,#rows==1 and "" or "s")
    local shownDialog=value(StaticPopup_Show,POPUP,text,nil,a)
    if prompt==a and shownDialog then promptDialog=shownDialog else cancel() end
end
scheduleSettle=function(a)
    if pending~=a or a.settleQueued or a.combatDeferred then return pending==a end
    if (a.settleReads or 0)>=BOOK_SETTLE_SECONDS then return false end
    a.settleReads=(a.settleReads or 0)+1
    a.settleQueued=true
    local queued=after(a,SETTLE_SECONDS,function()
        a.settleQueued=nil
        if pending==a and not a.combatDeferred then offer(a) end
    end)
    if not queued then a.settleQueued=nil end
    return queued
end
deferCombat=function(a)
    if not a or not enabled() or applying or not observerLeaseCurrent() or value(InCombatLockdown)~=true then return false end
    local now=cooldownClock()
    if not now or prompt==a and (not a.shown or now>a.shown+PROMPT_SECONDS)
        or pending==a and not a.combatDeferred and a.settleUntil and now>a.settleUntil
        or a.combatLeaseUntil and now>a.combatLeaseUntil then cancel();return false end
    if not a.combatDeferred then
        a.combatDeferred=true
        a.combatLeaseUntil=a.combatLeaseUntil or now+COMBAT_DEFER_SECONDS
        a.deferUntil=a.combatLeaseUntil
    end
    -- A prior visible offer is retired, then re-proved after combat.
    -- Its approved candidate IDs may be narrowed, never expanded.
    if prompt==a then
        for _,row in ipairs(a.rows) do row.browseTarget=row.target end
        a.closed=a.closed or now
        pending=a
        hidePrompt()
    end
    return true
end
local function resumeCombat()
    local a=visit or pending
    if not a or not a.combatDeferred then return end
    local now=cooldownClock()
    if not now or now>a.deferUntil or not unchanged(a) then cancel();return end
    a.combatDeferred,a.deferUntil=nil,nil
    if visit==a then
        local prior=a.combatLinked
        if prior and (pending~=prior or now>prior.deferUntil or not unchanged(prior)) then cancel() end
        return
    end
    if a.awaitingLearn then
        if now>a.settleUntil then cancel() end
        return
    end
    a.settleUntil=now+BOOK_SETTLE_SECONDS
    a.settleReads=0
    a.bookEventAt=now
    if not scheduleSettle(a) then cancel() end
end
local function matchSettlingBrowse(old,fresh,previousGeneration)
    if not (old and fresh and old.attempt and old.closed and not old.browseUsed
        and old.generation==previousGeneration and fresh.generation==generation
        and generation==previousGeneration+1 and old.npc==fresh.npc and old.kind==fresh.kind
        and old.owner==fresh.owner and old.group==fresh.group and old.tree==fresh.tree and old.page==fresh.page and old.bonus==fresh.bonus and rawequal(old.formRoot,fresh.formRoot)) then return end
    -- The ordinary new visit already took this Book and action-slot
    -- snapshot. An observed trainer click alone is not purchase proof.
    local current,targets,linked,count={},{},{},0
    for _,row in ipairs(fresh.rows) do current[row.slot]=row end
    for _,row in ipairs(old.rows) do
        local counterpart=current[row.slot]
        local s=row.old
        if not row.changed and counterpart and not counterpart.changed and counterpart.id==row.id
            and counterpart.origin==row.origin and counterpart.old.line==s.line and sameRank(s,counterpart.old) then
            local family=targets[s.line]
            if not family then family={};targets[s.line]=family end
            if family[s.name]==nil then
                local before=old.lines[s.line]
                local after=fresh.lines[s.line]
                before,after=before and before.before,after and after.before
                family[s.name]=(before and after and before.name==after.name and before.icon==after.icon
                    and nextTop(before.families[s.name],after.families[s.name])) or false
            end
            if family[s.name] then
                row.browseTarget=family[s.name]
                linked[row.slot]=row
                count=count+1
            end
        end
    end
    if count==0 then return end
    for _,row in ipairs(old.rows) do if not linked[row.slot] then row.changed=true end end
    return linked,count
end
local function open()
    if not enabled() then cancel();return end
    local npc,kind=trainerIdentity()
    if visit and visit.npc==npc and visit.kind==kind and unchanged(visit) then return end
    local offered=prompt
    if npc and offered and offered.npc==npc and offered.kind==kind and shown(promptDialog)
        and currentOffer(offered,cooldownClock()) then
        -- Preserve only a visible, proved offer. A post-close timer is not a receipt.
        local reopened=snapshot(npc,kind)
        if reopened then
            reopened.browsedPrompt=offered
            visit=reopened
            return
        end
    end
    local settling,previousGeneration=not offered and pending or nil,generation
    generation=generation+1
    cancel(settling)
    if not npc then clearSettleTimers();return end
    visit=snapshot(npc,kind)
    if visit then
        local linked,count=matchSettlingBrowse(settling,visit,previousGeneration)
        if linked then
            settling.generation,settling.browseUsed,settling.browseCount=generation,true,count
            pending=settling
            visit.browsedPending,visit.pendingRows=settling,linked
        else
            clearSettleTimers()
        end
        if not watch(true) then cancel() end
    else
        clearSettleTimers()
    end
end
local function close()
    local a=visit
    visit=nil
    if not a then return end -- Duplicated or out-of-order close does not cancel a valid post-close lease.
    local now=cooldownClock()
    local linked=a.combatLinked
    if linked and pending==linked then
        if a.attempt then
            pending=nil
        else
            if linked.combatDeferred and value(InCombatLockdown)==true then return end
            if not now or not linked.deferUntil or now>linked.deferUntil or not unchanged(linked) then cancel();return end
            linked.combatDeferred,linked.deferUntil=nil,nil
            linked.closed=now
            linked.settleUntil=now+BOOK_SETTLE_SECONDS
            linked.settleReads=0
            linked.bookEventAt=now
            if not scheduleSettle(linked) then cancel() end
            return
        end
    end
    if prompt and a.browsedPrompt==prompt then
        if not a.attempt and unchanged(a) and shown(promptDialog) and currentOffer(prompt,now) then return end
        hidePrompt()
    end
    local earlier=a.browsedPending
    if earlier and pending==earlier then
        if not a.attempt and now and now>=earlier.closed and now<=earlier.closed+MAX_SETTLE_SECONDS then
            if earlier.browseDue then offer(earlier,now) end
            return
        end
        pending=nil
    end
    if not now or a.attempt and now<a.attempt then watch(false);return end
    if not a.attempt then
        if not unchanged(a) then watch(false);return end
        a.closed=now
        a.settleUntil=now+BOOK_SETTLE_SECONDS
        a.awaitingLearn=true
        pending=a
        if not after(a,BOOK_SETTLE_SECONDS,function()
            if pending==a and a.awaitingLearn then pending=nil;watch(false) end
        end) then pending=nil;watch(false) end
        return
    end
    if a.combatDeferred and value(InCombatLockdown)==true then
        a.closed=now
        pending=a
        return
    end
    if not unchanged(a) then watch(false);return end
    a.closed=now
    a.settleUntil=now+BOOK_SETTLE_SECONDS
    pending=a
    if not scheduleSettle(a) then cancel() end
end
local function attempted(index)
    local a=visit
    if a and pending and (a.browsedPending==pending or a.combatLinked==pending) then pending=nil;a.combatLinked=nil end
    if a and prompt and a.browsedPrompt==prompt then hidePrompt() end
    if not a or not ordinary(index) or not integer(index,1,4096) or not unchanged(a) then return end
    local npc,kind=trainerIdentity()
    if npc==a.npc and kind==a.kind then
        a.attempt=cooldownClock()
        a.hookedAttempt=a.attempt~=nil
    end
end

frame=CreateFrame("Frame")
local boundaries={
    PLAYER_REGEN_DISABLED=true,ACTIONBAR_PAGE_CHANGED=true,UPDATE_BONUS_ACTIONBAR=true,
    UPDATE_OVERRIDE_ACTIONBAR=true,UPDATE_VEHICLE_ACTIONBAR=true,
    ACTIVE_TALENT_GROUP_CHANGED=true,PLAYER_SPECIALIZATION_CHANGED=true,TRAIT_CONFIG_UPDATED=true,
    UPDATE_SHAPESHIFT_FORM=true,PLAYER_DEAD=true,UNIT_ENTERED_VEHICLE=true,UNIT_EXITED_VEHICLE=true,
    ACTIVE_PLAYER_SPECIALIZATION_CHANGED=true,
}
local isWatching,leaseLost=false,false
local callback
local fixedEvents={"TRAINER_SHOW","TRAINER_CLOSED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD"}
local activeEvents={"ACTIONBAR_SLOT_CHANGED","LEARNED_SPELL_IN_SKILL_LINE","SPELLS_CHANGED","PLAYER_REGEN_ENABLED"}
for event in pairs(boundaries) do activeEvents[#activeEvents+1]=event end
local function observes(event)
    local ok,registered=call(frame.IsEventRegistered,frame,event)
    return ok and registered==true
end
local function observerScript()
    local ok,handler=call(frame.GetScript,frame,"OnEvent")
    return ok and handler==callback
end
local function restoreFixed()
    -- An ordinary native lifecycle notification can repair an idle observer,
    -- but it cannot reconstruct an active visit's missing history.
    if not observerScript() then call(frame.SetScript,frame,"OnEvent",callback) end
    for _,event in ipairs(fixedEvents) do
        if not observes(event) then call(frame.RegisterEvent,frame,event) end
    end
end
observerLeaseCurrent=function()
    if not isWatching or leaseLost then return false end
    if not observerScript() then leaseLost=true;return false end
    for _,events in ipairs({fixedEvents,activeEvents}) do
        for _,event in ipairs(events) do
            if not observes(event) then leaseLost=true;return false end
        end
    end
    return true
end
watch=function(start)
    if start then
        if isWatching then return observerLeaseCurrent() end
        restoreFixed()
        isWatching,leaseLost=true,false
        for _,event in ipairs(activeEvents) do
            if not observes(event) then call(frame.RegisterEvent,frame,event) end
        end
        return observerLeaseCurrent()
    end
    isWatching,leaseLost=false,false
    if cursorLeaseCurrent() then call(frame.UnregisterEvent,frame,"CURSOR_CHANGED") end
    for _,event in ipairs(activeEvents) do
        local ok,registered=call(frame.IsEventRegistered,frame,event)
        if not ok or registered~=false then call(frame.UnregisterEvent,frame,event) end
    end
end
callback=function(_,event,x,line,guild)
    if not enabled() then
        if isWatching then generation=generation+1;cancel() end
        return
    end
    if isWatching and not observerLeaseCurrent() then
        generation=generation+1;cancel()
        -- Do not resume this visit or reconstruct a dropped slot-change receipt.
        return
    end
    if not isWatching then restoreFixed() end
    if event=="TRAINER_SHOW" then open()
    elseif event=="TRAINER_CLOSED" then close()
    elseif event=="LEARNED_SPELL_IN_SKILL_LINE" or event=="SPELLS_CHANGED" then
        local a=visit or pending
        if not a or applying or a.combatDeferred then return end
        local now=cooldownClock()
        if event=="LEARNED_SPELL_IN_SKILL_LINE" then
            if not ordinary(x) or not ordinary(line) or not ordinary(guild)
                or not integer(x,1,2147483647) or not integer(line,1,32) or guild~=false or not a.lines[line] then return end
            -- In a freshly observed native trainer, this synchronous event is
            -- a second receipt independent of BuyTrainerService's observer.
            -- Later exact known-family comparison must contain this new ID.
            if visit==a and now and unchanged(a) then
                local npc,kind=trainerIdentity()
                if npc==a.npc and kind==a.kind then
                    a.observedLearned=a.observedLearned or {}
                    a.observedLearned[line]=a.observedLearned[line] or {}
                    a.observedLearned[line][x]=true
                    a.attempt=a.attempt or now
                end
            elseif a==pending and (a.attempt or a.awaitingLearn) and now and now<=a.settleUntil and unchanged(a) then
                a.observedLearned=a.observedLearned or {}
                a.observedLearned[line]=a.observedLearned[line] or {}
                a.observedLearned[line][x]=true
                if a.awaitingLearn then
                    a.awaitingLearn=nil
                    a.attempt=now
                end
            end
        end
        if not a.attempt then return end
        if now and now>=a.attempt and (not a.settleUntil or now<=a.settleUntil) then
            a.bookEventAt=now
            if a==pending and not a.settleQueued and not scheduleSettle(a) then cancel() end
        end
    elseif event=="PLAYER_REGEN_ENABLED" then resumeCombat()
    elseif event=="PLAYER_REGEN_DISABLED" then
        if visit and not visit.attempt then
            local prior=visit.browsedPrompt==prompt and prompt or visit.browsedPending==pending and pending
            if prior and deferCombat(prior) and deferCombat(visit) then
                visit.combatLinked=prior
                return
            end
        end
        local a=visit or pending or prompt
        if not deferCombat(a) then generation=generation+1;cancel() end
    elseif event=="CURSOR_CHANGED" then
        if applying then cursorSerial=cursorSerial+1 end
    elseif boundaries[event] or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then
        if (event=="UNIT_ENTERED_VEHICLE" or event=="UNIT_EXITED_VEHICLE" or event=="PLAYER_SPECIALIZATION_CHANGED")
            and ordinary(x) and x~=nil and x~="player" then return end
        generation=generation+1
        cancel()
    elseif event=="ACTIONBAR_SLOT_CHANGED" then
        if applying then
            if not ordinary(x) or not integer(x,0,180) then
                generation=generation+1
                cancel()
            elseif x~=0 then
                local committed=applying.written[x]
                if committed then committed.writeChanged=true end
            else
                for _,row in pairs(applying.written) do
                    if not carries(row,row.target.id) then row.writeChanged=true end
                end
            end
            return
        end
        local a=visit or pending or prompt
        if not a then return end
        if not ordinary(x) or not integer(x,0,180) then
            generation=generation+1
            cancel()
        else
            -- Slot 0 is a stock "all slots" notice (for example a rank refresh). Use actual readback.
            local function markChanged(receipt,linked)
                for _,row in ipairs(receipt.rows) do
                    if not row.changed and (x==0 or row.slot==x) and spellAction(row.slot)~=row.id then
                        row.changed=true
                        local original=linked and linked[row.slot]
                        if original and not original.changed then
                            original.changed=true
                            local earlier=receipt.browsedPending
                            earlier.browseCount=earlier.browseCount-1
                        elseif pending==receipt and receipt.browseCount and row.browseTarget then
                            receipt.browseCount=receipt.browseCount-1
                        end
                    end
                end
            end
            markChanged(a,pending and a==visit and a.browsedPending==pending and a.pendingRows)
            if prompt and a==visit and a.browsedPrompt==prompt then markChanged(prompt) end
        end
    end
end
local hookAccepted
local hookOK,hookResult=call(hooksecurefunc,"BuyTrainerService",function(...)
    if hookAccepted then attempted(...) end
end)
hookAccepted=hookOK and (hookResult==nil or hookResult==true)
-- A refused/partial secure observer is inert. Actual native spell-learn
-- observation remains usable; no protected action is ever triggered here.
-- Synchronous, explicit button click. Never run this from a timer,
-- purchase observer, login callback or combat-deferred queue.
function AT.UpdateHighestRankSpells()
    if not enabled() then say("Enable NQT before updating spell ranks.");return end
    if applying then return end
    if value(InCombatLockdown)~=false then say("Leave combat before updating your action bars.");return end
    if visit then say("Close the trainer before updating your action bars.");return end
    if cursor()~="empty" then say("Clear your cursor first. No spell ranks were replaced.");return end
    generation=generation+1
    cancel()
    if not watch(true) then
        watch(false);say("The game could not verify action-bar changes. Try again.");return
    end
    local a=snapshot(nil,nil)
    if not a or not unchanged(a) then
        watch(false);say("No readable ranked spells on eligible action bars.");return
    end
    local updates={}
    for _,row in ipairs(a.rows) do
        local before=a.lines[row.old.line].before
        local family=before and before.families[row.old.name]
        local old=family and family.byID[row.id]
        local target=family and family.top
        if family and not family.bad and old and old.low==true and target and target.low==false
            and sameRank(row.old,old) and target.rank>old.rank and currentSlot(row)
            and bookRank(row.old,row.old.line,true) and bookRank(target,row.old.line,false) then
            row.previous,row.target=row.old,target
            updates[#updates+1]=row
        end
    end
    if #updates==0 then
        watch(false);say("No eligible lower-rank action-bar spells need updating.");return
    end
    a.rows=updates
    if not unchanged(a) or cursor()~="empty" then
        watch(false);say("The spell or action-bar layout changed. No spells were replaced.");return
    end
    if not accepted(frame.RegisterEvent,frame,"CURSOR_CHANGED") or not cursorLeaseCurrent() then
        watch(false);say("The game could not observe cursor changes. No spells were replaced.");return
    end
    if not unchanged(a) or cursor()~="empty" then
        watch(false);say("The spell or action-bar layout changed. No spells were replaced.");return
    end
    applyRows(a,true)
end

function AT.CancelTrainerRankPrompt()
    generation=generation+1
    cancel()
    if enabled() then restoreFixed() end
end
restoreFixed()
