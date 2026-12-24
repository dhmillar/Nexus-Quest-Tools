-- Original NQT decision workspace. The board draws already-proven plans,
-- never runs navigation, accepts quests or mutates players' waypoints.
local _, AT=...
local white,mint,gold,muted,blue={.96,.92,.82,1},{.48,.88,.78,1},{1,.78,.40,1},{.73,.71,.65,1},{.70,.83,.96,1}
local field,panel,rule={.064,.055,.045,1},{.108,.087,.061,1},{.29,.23,.15,1}
local function text(v)
    return type(v)=="string" and v~="" and #v<=240 and not v:find("[|%z\1-\31\127]") and v or nil
end
local function int(v)
    return type(v)=="number" and v>=0 and v%1==0 and v<=2147483647 and v or 0
end
local function numbers(n)
    return (tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local verbs={open_item="Open from your bags",pickup="Pick up",travel="Travel",enter="Enter",objectives="Objectives",turnin="Hand in",scout="Check with",inspect="Review"}
local route={verified="Travel connection verified",scene="Map location known, route not checked",unknown="Travel path not verified"}
local kinds={outdoor="OUTDOOR EXPEDITION",dungeon="DUNGEON PLAN",bag="IN YOUR BAGS",payout="READY HAND-IN"}
-- Use the stock game textures already supported by this client; no new
-- bitmap files, network calls or route assumptions are needed to draw.
local planArt={outdoor="Interface\\Icons\\INV_Misc_Map_01",dungeon="Interface\\Icons\\INV_Misc_Head_Dragon_01",
    bag="Interface\\Icons\\INV_Misc_Bag_08",payout="Interface\\GossipFrame\\ActiveQuestIcon"}
local stepArt={
    pickup={"Interface\\GossipFrame\\AvailableQuestIcon",gold},turnin={"Interface\\GossipFrame\\ActiveQuestIcon",mint},
    objectives={"Interface\\Icons\\INV_Misc_Book_11",blue},travel={"Interface\\Icons\\INV_Misc_Map_01",blue},
    enter={"Interface\\Icons\\INV_Misc_Head_Dragon_01",gold},open_item={"Interface\\Icons\\INV_Misc_Bag_08",gold},
    scout={"Interface\\Icons\\INV_Misc_Map_01",muted},inspect={"Interface\\Icons\\INV_Misc_Book_11",muted},
}
local function art(o,path)
    o:SetTexture(path)
    if o.SetTexCoord then o:SetTexCoord(.07,.93,.07,.93) end
end
local function tint(o,c)
    o:SetColorTexture(c[1],c[2],c[3],c[4] or 1)
end
local function buttonColor(b,selected)
    if b.bg then tint(b.bg,selected and {.37,.25,.105,1} or {.13,.15,.16,1}) end
    if b.caption and b.caption.SetTextColor then b.caption:SetTextColor(unpack(selected and gold or white)) end
end
-- No estimated portion is presented as game-reported. Missing reward
-- values do not contribute and are never treated as zero. Only the
-- already-produced evidence is read by these presentation helpers.
local function xpParts(p)
    if not p then return 0,0,0,0 end
    local e,h,stop=p.evidence or {},p.horizon or {},p.stopYield or {}
    return int(e.reportedXP),int(e.estimatedXP),int(e.unknownRewards),
        math.max(int(e.xpToLevel),int(h.gap),int(stop.needed))
end
local function box(o,target,x,y,w,h)
    o:ClearAllPoints();o:SetPoint("TOPLEFT",target,"TOPLEFT",x,-y);o:SetSize(math.max(1,w),math.max(1,h))
end
local function ink(theme,o,size,col,wrap)
    local l=theme.label(o,"GameFontHighlight","",col)
    local f,_,flags=l:GetFont()
    if f then l:SetFont(f,size,flags) end
    l:SetWordWrap(wrap==true)
    if l.SetJustifyV then l:SetJustifyV("TOP") end
    return l
end
local function fieldText(o,target,x,y,w,h,s)
    box(o,target,x,y,w,h);o:SetText(s or "")
end
local function fill(theme,o,col)
    return theme.fill(o,"BORDER",col)
end
local function samePlan(a,b)
    return a and b and a.id==b.id and a.kind==b.kind and a.stage==b.stage
end
local function samePreview(a,b)
    if not samePlan(a,b) or a.disposition~=b.disposition or a.openMenuReview~=b.openMenuReview then return false end
    if a.kind=="outdoor" then
        local xx,yy=a.chapter or {},b.chapter or {}
        if #xx~=#yy then return false end
        for i,x in ipairs(xx) do
            local y=yy[i]
            local c,d=x.contact,y.contact
            if x.questID~=y.questID or x.requires~=y.requires or x.areaID~=y.areaID or x.dungeon~=y.dungeon
                or c.npc~=d.npc or c.actor~=d.actor or c.map~=d.map or c.x~=d.x or c.y~=d.y or c.faction~=d.faction then return false end
        end
    end
    if (a.stopOrder or b.stopOrder) and not AT.SameLevelingRewardStop(a.stopOrder,b.stopOrder) then return false end
    if (a.fieldPair or b.fieldPair) and not AT.SameLevelingFieldPair(a.fieldPair,b.fieldPair) then return false end
    if (a.heldField or b.heldField) and not AT.SameLevelingHeldFieldPair(a.heldField,b.heldField) then return false end
    if a.kind=="payout" and (a.evidence.reportedXP~=b.evidence.reportedXP
        or a.evidence.coversNextLevel~=b.evidence.coversNextLevel or a.evidence.xpToLevel~=b.evidence.xpToLevel) then return false end
    if a.horizon and a.horizon.kind=="quick_level" and (not b.horizon or b.horizon.kind~="quick_level") then return false end
    local p,q=a.token,b.token
    if p or q then
        if type(p)~="table" or type(q)~="table" then return false end
        for _,k in ipairs({"owner","guid","character","faction","actor","entity","method","questID","itemID","mapID","rawMapID","placeID","prepContactCompare","inPerson","actorGUID","menuLevel","earlyMenu","earlyMenuLevel"}) do
            if p[k]~=q[k] then return false end
        end
        if (p.prepContactCompare or p.inPerson or p.earlyMenu) and p.exactPickupXP~=q.exactPickupXP then return false end
    end
    if a.stage=="held_review" and not AT.SameLevelingHeldDungeonReview(a,b) then return false end
    if (a.dungeonRemaining or b.dungeonRemaining)
        and not AT.SameLevelingDungeonRemaining(a.dungeonRemaining,b.dungeonRemaining) then return false end
    if (a.dungeonRewardCourse or b.dungeonRewardCourse)
        and not AT.SameLevelingDungeonRewardCourse(a.dungeonRewardCourse,b.dungeonRewardCourse) then return false end
    -- Match all four displayed steps, including grouped pickup labels.
    -- A new member or later contact is a new preview even if the first
    -- quest and its verified point have not changed.
    for i=1,math.max(#a.steps,#b.steps) do
        local x,y=a.steps[i],b.steps[i]
        if (x==nil)~=(y==nil) then return false end
        if x then
            for _,k in ipairs({"kind","questID","actor","itemID","mapID","x","y","title","detail","routeEvidence","actionable"}) do
                -- Exact held-stage text can update in place. The quest,
                -- preparation/selection, reward and every action remain
                -- subject to the ordinary stale-preview identity checks.
                local captionRefresh=k=="detail" and x.kind=="objectives" and y.kind=="objectives"
                    and x.liveDungeonProgress and y.liveDungeonProgress
                if x[k]~=y[k] and not captionRefresh then return false end
            end
        end
    end
    return a.steps[1]~=nil
end
local function brief(value,cap)
    if not text(value) or #value<=cap then return value end
    local boundary=cap+1
    while boundary>1 do
        local byte=value:byte(boundary)
        if not byte or byte<128 or byte>191 then break end
        boundary=boundary-1
    end
    return value:sub(1,boundary-1).."…"
end
local function labels(e,dungeon)
    local a,r,s,u,l=int(e.available),int(e.reportedXP),int(e.estimatedXP),int(e.unknownRewards),int(e.scouts)
    local z,m=int(e.reportedZeroRewards),int(e.estimatedZeroOffers)
    if dungeon and e.dungeonOffers and e.dungeonOffers>=a then
        local scope=("%d at this stop"):format(a)
        if e.dungeonOffers>a then scope=scope..(" / %d dungeon-wide"):format(e.dungeonOffers) end
        local picked=r>0 or z>0
        local xp=picked and ("This quest: %s XP reported"):format(numbers(r))
            or s>0 and ("This quest: est. %s XP"):format(numbers(s)) or "This quest: XP unknown"
        return scope,xp,"Payout after quest completion"
    end
    return dungeon and (a==1 and "1 eligible pickup" or a.." eligible pickups")
        or (a==1 and "1 available quest" or a.." available quests"),
        ("Reported %s  /  Est. %s XP"):format((r>0 or z>0) and numbers(r) or "—",(s>0 or m>0) and numbers(s) or "—"),
        (dungeon and "Payout after quest completion"
            or (u.." unknown "..(u==1 and "reward" or "rewards"))..(m>0 and ("  /  %d at est. 0 XP"):format(m) or "")
                ..(l>0 and ("  /  %d scouts"):format(l) or ""))
end
local function sortedDecision(d)
    local out={}
    local function add(p)
        if type(p)=="table" and kinds[p.kind] and text(p.title) and type(p.steps)=="table" and #p.steps>0 then
            for _,a in ipairs(out) do if samePlan(a,p) then return end end
            out[#out+1]=p
        end
    end
    add(d.winner)
    local limit=d.compareAlternatives and 3 or 2
    for _,p in ipairs(d.alternatives or {}) do if #out<limit then add(p) end end
    return out
end

-- Keep only an explicitly reviewed native payout, not the active quest
-- log. The current eligible payout is independent from the actual receipt.
local function inPayoutScene(review,scope)
    local t=review and review.token
    return t and scope and scope.owner==t.owner and scope.guid==t.guid and scope.faction==t.faction
        and scope.rawMapID==t.rawMapID and scope.mapID==t.mapID and scope.inInstance==false and scope.onTaxi==false
        and (scope.level==t.level or scope.level==t.level+1)
end
local function withinPayoutReview(review,p)
    local t,u=review and review.token,p and p.kind=="payout" and p.token
    if not (t and u and t.owner==u.owner and t.guid==u.guid and t.faction==u.faction
        and t.mapID==u.mapID and t.rawMapID==u.rawMapID and t.actor==u.actor and t.entity==u.entity
        and t.method==u.method and t.actorGUID==u.actorGUID and t.x==u.x and t.y==u.y and #p.steps>0 and #p.steps<=3) then return false end
    for _,s in ipairs(p.steps) do
        if s.kind~="turnin" or not review.members[s.questID] or review.paid[s.questID]
            or s.actor~=t.actor or s.mapID~=t.mapID or s.x~=t.x or s.y~=t.y then return false end
    end
    return true
end
local function payoutReceiptText(receipt)
    local q=brief(receipt.title,46)
    if receipt.xp==nil then return q.." turned in. XP not available." end
    if receipt.xp==0 then return q.." turned in. No XP earned." end
    return numbers(receipt.xp).." XP earned · "..q
end

function AT.CreateLevelGuidePlanBoard(parent,theme,handlers)
    local sheet=CreateFrame("Frame",nil,parent)
    sheet:SetFrameLevel(parent:GetFrameLevel()+38)
    sheet:SetAllPoints(parent);sheet:EnableMouse(true);sheet:Hide()
    if sheet.SetClipsChildren then sheet:SetClipsChildren(true) end
    fill(theme,sheet,field):SetAllPoints()
    sheet.line=fill(theme,sheet,rule);sheet.tag=ink(theme,sheet,11,mint)
    sheet.title=ink(theme,sheet,21,white)
    sheet.caption=ink(theme,sheet,12,muted,true)
    sheet.foot=ink(theme,sheet,11,muted,true)
    local function button(parent,label,width,fn)
        return theme.button(parent,label,width,24,0,0,function(b)
            if sheet:IsShown() and b:IsShown() and handlers.allowed() then fn() end
        end)
    end
    -- Compare cards are pooled. An ordinary game event can put a
    -- different plan under the same button between press and release.
    -- A real mouse press belongs to the visible plan, not the widget.
    local function sameCardPress(c,b,press)
        return press and c.plan and b:IsVisible() and press.owner==AT.char
            and press.preview==(sheet.preview~=nil) and press.chapter==(sheet.chapterOnly==true)
            and press.label==b.caption:GetText()
            and (press.plan==c.plan or samePreview(press.plan,c.plan))
    end
    local function recheckCardPress(c,b)
        if b.planPress and not sameCardPress(c,b,b.planPress) then b.planPress=false end
    end
    local function cardButton(c,label,width,fn)
        local b=theme.button(c,label,width,24,0,0,function(self,mouse)
            if mouse=="LeftButton" then
                local press=self.planPress
                self.planPress=nil
                if press~=nil and not sameCardPress(c,self,press) then return end
            elseif mouse~=nil then return end
            if sheet:IsShown() and self:IsShown() and handlers.allowed() then fn() end
        end)
        b:SetScript("OnMouseDown",function(self,mouse)
            if mouse=="LeftButton" then
                self.planPress=self:IsVisible() and c.plan and {
                    plan=c.plan,owner=AT.char,label=self.caption:GetText(),
                    preview=sheet.preview~=nil,chapter=sheet.chapterOnly==true,
                } or false
            end
        end)
        b:HookScript("OnHide",function(self)
            if self.planPress~=nil then self.planPress=false end
        end)
        return b
    end
    local function rememberReview(p)
        local t=p and p.token
        if not (p and p.kind=="payout" and t and type(t.owner)=="table" and text(t.guid)
            and text(t.actor) and text(t.faction) and int(t.level)>0 and int(t.mapID)>0
            and t.mapID==t.rawMapID and (t.method=="native_ready_point" and #p.steps>=1 and #p.steps<=3
                or t.method=="native_reward_dialog" and #p.steps==1 and p.steps[1].questID==t.questID
                    and t.x==nil and t.y==nil and text(t.actorGUID)
                    and tonumber(t.actorGUID:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==t.entity)) then
            sheet.payoutReview=nil
            return
        end
        if withinPayoutReview(sheet.payoutReview,p) then return end
        local r={token=t,members={},paid={}}
        for _,s in ipairs(p.steps) do
            if s.kind~="turnin" or not text(s.title) or int(s.questID)<1 or r.members[s.questID]
                or s.actor~=t.actor or s.mapID~=t.mapID or s.x~=t.x or s.y~=t.y then return end
            r.members[s.questID]=s.title
        end
        sheet.payoutReview=r
    end
    function sheet:RecordReviewedHandIn(quest,xp)
        local r=self.payoutReview
        if not r or not r.members[quest] or r.paid[quest] then return end
        r.paid[quest]=true
        r.receipt={title=r.members[quest],xp=xp}
        -- Removal or a level tick can repaint first. Only the exact award
        -- clears the generic stale preview; unrelated previews stay intact.
        self.preview,self.reviewChange,self.notice,self.chapterOnly,self.stepAnchor=nil,nil,nil,nil,nil
    end
    sheet.close=button(sheet,"Back",82,function()
        if sheet.activeOneQuest then sheet:CloseOneQuest(true);return end
        sheet.payoutReview=nil
        if sheet.reviewChange then sheet:Close()
        elseif sheet.preview then sheet.preview,sheet.chapterOnly,sheet.stepAnchor=nil,nil,nil;handlers.refresh()
        elseif sheet.bagOnly then sheet.bagOnly,sheet.bagOffset=nil,nil;handlers.refresh()
        else sheet:Close() end
    end)
    local one=CreateFrame("Frame",nil,sheet)
    one:SetFrameLevel(sheet:GetFrameLevel()+4);one:EnableMouse(true);one:Hide()
    fill(theme,one,panel):SetAllPoints()
    one.header=ink(theme,one,11,mint)
    one.quest=ink(theme,one,18,gold,true)
    one.reward=ink(theme,one,12,blue,true)
    one.pickup=ink(theme,one,14,white,true)
    one.goal=ink(theme,one,13,white,true)
    one.finish=ink(theme,one,13,white,true)
    function sheet:CloseOneQuest(restore)
        local card=self.cards[1]
        if restore and self.oneQuestUse and card.plan==self.preview then card.use:Show() end
        self.activeOneQuest,self.oneQuestUse=nil,nil
        self.useOneQuest:Hide()
        if self.useOneQuest.press~=nil then self.useOneQuest.press=false end
        self.foot:Show()
        one:Hide();self.oneQuestButton.caption:SetText("Review one quest")
    end
    local function oneQuestConsent()
        local p,q=sheet.preview,sheet.activeOneQuest
        if p and q and p.oneQuest and AT.SameLevelingOneQuestReview(q,sheet.oneQuestShown)
            and AT.SameLevelingOneQuestReview(q,p.oneQuest) and sheet.oneQuestUse and one:IsVisible()
            and sheet:IsVisible() and handlers.allowed() then return {plan=p,quest=q} end
    end
    local function useReviewedOneQuest(b,mouse)
        local press=b.press
        b.press=nil
        if mouse and mouse~="LeftButton" then return end
        local now=oneQuestConsent()
        if not (now and b:IsVisible() and handlers.useOneQuest) then return end
        if press~=nil and (not press or press.plan~=now.plan or not AT.SameLevelingOneQuestReview(press.quest,now.quest)) then
            return
        end
        if not handlers.useOneQuest(now.plan,now.quest) then
            sheet:CloseOneQuest(true)
            sheet.notice="The one-quest plan changed. Review the current offers and XP."
            handlers.refresh()
        end
    end
    sheet.useOneQuest=theme.button(sheet,"Use one-quest plan",156,24,0,0,useReviewedOneQuest)
    sheet.useOneQuest:SetFrameLevel(sheet:GetFrameLevel()+6)
    sheet.useOneQuest:Hide()
    sheet.useOneQuest:SetScript("OnMouseDown",function(b,mouse)
        if mouse=="LeftButton" then b.press=oneQuestConsent() or false end
    end)
    sheet.oneQuestButton=button(sheet,"Review one quest",136,function()
        local p=sheet.preview
        local q=p and p.oneQuest
        if sheet.activeOneQuest then sheet:CloseOneQuest(true);return end
        if not (q and q.owner==AT.char and sheet.oneQuestShown==q) then return end
        sheet.activeOneQuest=q
        local card=sheet.cards[1]
        sheet.oneQuestUse=card.use:IsShown()
        card.use:Hide()
        sheet.oneQuestButton.caption:SetText("Return to bundle")
        one:Show()
        sheet.useOneQuest:SetShown(sheet.oneQuestUse and handlers.useOneQuest~=nil)
        if sheet.useOneQuest:IsShown() then sheet.foot:Hide() end
    end)
    sheet.oneQuestButton:SetFrameLevel(sheet:GetFrameLevel()+6)
    sheet.oneQuestButton:Hide()
    sheet.oneQuestRead=one
    sheet.dungeons=button(sheet,"Dungeons",88,function() sheet:Close();handlers.dungeons() end)
    sheet.bags=button(sheet,"Bag quests",113,function()
        sheet.payoutReview=nil
        sheet.preview,sheet.chapterOnly,sheet.stepAnchor=nil,nil,nil
        sheet.bagOnly,sheet.bagOffset=not sheet.bagOnly or nil,1
        if sheet.bagOnly and handlers.refreshBag then handlers.refreshBag() end
        handlers.refresh()
    end)
    sheet.bagMore=button(sheet,"More bag quests",145,function()
        if sheet.bagOnly then
            sheet.bagOffset=sheet.bagOffset+2
            handlers.refresh()
        end
    end)
    sheet.bags:Hide();sheet.bagMore:Hide()
    sheet.handIn=button(sheet,"Review hand-in",128,function()
        local before=sheet.payout
        if before then
            sheet.preview=handlers.inspectPayout and handlers.inspectPayout(before)
            if sheet.preview then rememberReview(sheet.preview) end
            sheet.stepAnchor=nil
            if not sheet.preview then sheet.notice="That hand-in changed. Review the refreshed plans." end
            handlers.refresh()
        end
    end)
    sheet.handIn:Hide()
    sheet.compareAlternative=button(sheet,"Compare zone plan",145,function()
        local nextMode,pressed=sheet.nextComparison,sheet.comparisonPress
        sheet.comparisonPress=nil
        if sheet:IsShown() and sheet.compareAlternative:IsShown() and not sheet.preview
            and not sheet.bagOnly and handlers.allowed() and nextMode then
            local lead=nextMode.dungeonLead
            if pressed and (pressed.dungeonLead or lead)
                and not samePreview(pressed.dungeonLead,lead) then return end
            if lead then
                sheet.preview,sheet.chapterOnly,sheet.stepAnchor=lead,nil,nil
            else
                sheet.compareLocal=nextMode.localZone
                sheet.compareOutdoor=nextMode.outdoor
                sheet.dungeonChoice=nil
            end
            handlers.refresh()
        end
    end)
    sheet.compareAlternative:SetScript("OnMouseDown",function(_,button)
        sheet.comparisonPress=button=="LeftButton" and sheet.nextComparison or nil
    end)
    sheet.compareAlternative:Hide()
    sheet.moreDungeons=button(sheet,"Other dungeon prep",154,function()
        local nextPlan=sheet.nextDungeon
        if not sheet.preview and not sheet.bagOnly and nextPlan~=nil then
            if nextPlan==false then
                sheet.dungeonChoice=nil
            elseif handlers.inspectDungeon and handlers.inspectDungeon(nextPlan) then
                sheet.dungeonChoice=nextPlan.id
            else
                sheet.dungeonChoice=nil
                sheet.notice=nextPlan.stage=="held_review" and "Those held dungeon quests changed. Review the refreshed plans."
                    or "That dungeon pickup changed. Review the refreshed plans."
            end
            sheet.compareOutdoor,sheet.compareLocal=nil,nil
            handlers.refresh()
        end
    end)
    sheet.moreDungeons:Hide()
    sheet.walks=button(sheet,"Check walks",112,function()
        if handlers.checkWalks then handlers.checkWalks() end
    end)
    sheet.walks:Hide()
    local walkRefresh=0
    local function updateWalk(_,elapsed)
        walkRefresh=walkRefresh+elapsed
        if walkRefresh>=1 then
            walkRefresh=0
            if handlers.walkPulse then handlers.walkPulse() end
        end
    end
    local function card()
        local c=CreateFrame("Frame",nil,sheet)
        c.chapterToggle=button(c,"Chapter details",127,function()
            if sheet.preview and sheet.preview.chapter and #sheet.preview.chapter>0 then
                sheet.chapterOnly=not sheet.chapterOnly or nil
                sheet.stepAnchor=nil
                handlers.refresh()
            end
        end)
        c.chapterToggle:Hide()
        c.otherPickup=button(c,"Next local pickup",156,function()
            local other=c.prepSibling
            if sheet.preview and other then
                if handlers.inspectDungeon and handlers.inspectDungeon(other) then sheet.preview=other
                else sheet.preview=nil;sheet.notice="That pickup changed. Review the refreshed plans." end
                sheet.stepAnchor=nil
                handlers.refresh()
            end
        end)
        c.otherPickup:Hide()
        fill(theme,c,panel):SetAllPoints()
        c.accent=fill(theme,c,rule)
        c.artBack=fill(theme,c,{.23,.19,.13,1})
        c.art=c:CreateTexture(nil,"ARTWORK")
        c.tag=ink(theme,c,11,mint)
        c.title=ink(theme,c,18,gold);c.available=ink(theme,c,13,mint)
        c.xp=ink(theme,c,12,blue);c.risk=ink(theme,c,11,muted)
        c.notice=ink(theme,c,11,muted,true)
        c.xpBack=fill(theme,c,{.20,.19,.16,1})
        c.xpReported=fill(theme,c,{.47,.78,.55,1})
        c.xpEstimated=fill(theme,c,{.42,.61,.86,1})
        c.xpBack:Hide();c.xpReported:Hide();c.xpEstimated:Hide()
        c.recordedTag=ink(theme,c,11,blue)
        c.recordedContact=ink(theme,c,11,muted,true)
        c.recordedStatus=ink(theme,c,11,muted)
        c.stepRange=ink(theme,c,12,mint)
        c.stepRange:SetJustifyH("CENTER")
        local function page(direction)
            if not sheet.preview or not c:IsShown() or not c.stepFirst then return end
            local target=c.stepFirst+direction*c.stepPage
            if target<1 or target>c.stepTotal then return end
            sheet.stepAnchor=target
            handlers.refresh()
        end
        c.prevStep=button(c,"‹ Earlier",80,function() page(-1) end)
        c.nextStep=button(c,"Later ›",80,function() page(1) end)
        c.steps={}
        c.stepDetails=CreateFrame("Frame",nil,c)
        c.stepDetails:SetFrameLevel(c:GetFrameLevel()+7)
        c.stepDetails:EnableMouse(true);c.stepDetails:Hide()
        fill(theme,c.stepDetails,{.065,.072,.078,1}):SetAllPoints()
        c.stepDetails.edge=fill(theme,c.stepDetails,gold)
        c.stepDetails.icon=c.stepDetails:CreateTexture(nil,"ARTWORK")
        c.stepDetails.title=ink(theme,c.stepDetails,17,gold,true)
        c.stepDetails.body=ink(theme,c.stepDetails,13,white,true)
        c.stepDetails.note=ink(theme,c.stepDetails,11,muted,true)
        c.stepDetails.close=button(c.stepDetails,"Close",72,function()
            c.openStep=nil;c.stepDetails:Hide()
        end)
        local function sameStep(a,b)
            if type(a)~="table" or type(b)~="table" then return false end
            for _,k in ipairs({"kind","questID","actor","itemID","mapID","x","y","title","detail","routeEvidence","actionable"}) do
                if a[k]~=b[k] then return false end
            end
            return true
        end
        local function closeStep()
            c.openStep=nil;c.stepDetails:Hide()
        end
        c.HideStepDetails=closeStep
        function c:PaintStepDetails(width,height)
            local open=self.openStep
            if not (open and self.plan and open.owner==AT.char and open.chapter==(sheet.chapterOnly==true)
                and (open.plan==self.plan or samePreview(open.plan,self.plan)) and self:IsVisible()
                and not sheet.activeOneQuest and height>=145) then closeStep();return end
            local row=self.steps[open.row]
            if not (row and row.stepIndex==open.index and sameStep(row.stepValue,open.step)) then closeStep();return end
            local step=row.stepValue
            local overlay=self.stepDetails
            local y=math.max(38,math.floor(height*.19))
            local oh=math.min(height-y-39,220)
            if oh<94 then closeStep();return end
            local ow=width-20
            box(overlay,self,10,y,ow,oh)
            box(overlay.edge,overlay,0,0,ow,2)
            box(overlay.icon,overlay,12,14,26,26)
            art(overlay.icon,(stepArt[step.kind] or stepArt.inspect)[1])
            fieldText(overlay.title,overlay,48,10,ow-140,46,(verbs[step.kind] or "Review")..": "..(text(step.title) or "Quest details"))
            box(overlay.close,overlay,ow-82,10,72,24)
            fieldText(overlay.body,overlay,12,59,ow-24,math.max(18,oh-92),
                text(step.detail) or text(step.actor) or route[step.routeEvidence] or "Review this quest in your guide.")
            fieldText(overlay.note,overlay,12,oh-31,ow-24,28,
                route[step.routeEvidence] or "Review only; map and tracking are separate.")
            overlay:Show()
        end
        for i=1,4 do
            local s={no=ink(theme,c,11,muted),title=ink(theme,c,14,white),detail=ink(theme,c,11,muted,true)}
            s.back=fill(theme,c,{.08,.095,.10,1})
            s.edge=fill(theme,c,rule)
            s.icon=c:CreateTexture(nil,"ARTWORK")
            s.hit=CreateFrame("Button",nil,c)
            s.hit:SetFrameLevel(c:GetFrameLevel()+2);s.hit:RegisterForClicks("LeftButtonUp")
            theme.fill(s.hit,"HIGHLIGHT",{.97,.72,.35,.12}):SetAllPoints()
            s.hit:SetScript("OnMouseDown",function(b,mouse)
                if mouse=="LeftButton" then
                    b.stepPress=s.stepValue and s.hit:IsVisible() and {owner=AT.char,plan=c.plan,step=s.stepValue,
                        index=s.stepIndex,chapter=sheet.chapterOnly==true} or false
                end
            end)
            s.hit:SetScript("OnClick",function(b,mouse)
                local pressed=b.stepPress;b.stepPress=nil
                if mouse~=nil and mouse~="LeftButton" then return end
                if not (sheet:IsVisible() and c:IsVisible() and b:IsVisible() and handlers.allowed()
                    and c.plan and s.stepValue and not sheet.activeOneQuest) then return end
                if pressed~=nil and not (pressed and pressed.owner==AT.char and pressed.index==s.stepIndex
                    and pressed.chapter==(sheet.chapterOnly==true) and (pressed.plan==c.plan or samePreview(pressed.plan,c.plan))
                    and sameStep(pressed.step,s.stepValue)) then return end
                if c.openStep and c.openStep.row==i then closeStep();return end
                c.openStep={owner=AT.char,plan=c.plan,step=s.stepValue,row=i,index=s.stepIndex,chapter=sheet.chapterOnly==true}
                c:PaintStepDetails(c:GetWidth(),c:GetHeight())
            end)
            s.hit:HookScript("OnHide",function(b)if b.stepPress~=nil then b.stepPress=false end end)
            c.steps[i]=s
        end
        c.preview=cardButton(c,"Preview",116,function()
            if not c.plan then return end
            sheet.chapterOnly,sheet.stepAnchor=nil,nil
            if c.plan.kind=="payout" then
                sheet.preview=handlers.inspectPayout and handlers.inspectPayout(c.plan)
                if sheet.preview then rememberReview(sheet.preview)
                else sheet.notice="That hand-in changed. Review the refreshed plans." end
            elseif c.plan.kind=="bag" then
                sheet.payoutReview=nil
                sheet.preview=handlers.inspectBag and handlers.inspectBag(c.plan)
                if not sheet.preview then sheet.notice="The bag quest changed. Review your remaining options." end
            elseif c.plan.kind=="dungeon" and (c.plan.stage=="prep" or c.plan.stage=="held_review")
                and c.plan.disposition=="actionable" and sheet.dungeonChoice==c.plan.id then
                sheet.payoutReview=nil
                if handlers.inspectDungeon and handlers.inspectDungeon(c.plan) then sheet.preview=c.plan
                else
                    sheet.dungeonChoice=nil
                    sheet.notice=c.plan.stage=="held_review" and "Those held dungeon quests changed. Review the refreshed plans."
                        or "That dungeon pickup changed. Review the refreshed plans."
                end
            else sheet.payoutReview=nil;sheet.preview=c.plan end
            handlers.refresh()
        end)
        c.use=cardButton(c,"Use this plan",112,function()
            if not c.plan or c.plan.kind=="bag" or c.plan.kind=="payout" or c.plan.disposition~="actionable" then return end
            handlers.use(c.plan,sheet.chapterOnly==true)
        end)
        return c
    end
    sheet.cards={card(),card()}
    sheet:HookScript("OnHide",function()
        for _,c in ipairs(sheet.cards) do
            if c.preview.planPress~=nil then c.preview.planPress=false end
            if c.use.planPress~=nil then c.use.planPress=false end
            c.HideStepDetails()
            for _,step in ipairs(c.steps) do
                if step.hit.stepPress~=nil then step.hit.stepPress=false end
            end
        end
    end)
    local function hideStepPager(c)
        c.stepFirst,c.stepPage,c.stepTotal=nil,nil,nil
        c.stepRange:Hide();c.prevStep:Hide();c.nextStep:Hide()
    end
    local recovery=CreateFrame("Frame",nil,sheet)
    fill(theme,recovery,panel):SetAllPoints()
    recovery.accent=fill(theme,recovery,rule)
    recovery.tag=ink(theme,recovery,11,mint)
    recovery.title=ink(theme,recovery,19,gold,true)
    recovery.copy=ink(theme,recovery,13,white,true)
    sheet.recovery=recovery
    sheet.reviewPlans=button(recovery,"Review updated plans",163,function()
        if not sheet.reviewChange then return end
        sheet.reviewChange,sheet.notice,sheet.payoutReview=nil,nil,nil
        handlers.refresh()
    end)
    sheet.reviewPlans:Hide();recovery:Hide()
    local function paintRecovery(self,w,h)
        for _,c in ipairs(self.cards) do
            c.plan,c.prepSibling=nil,nil
            c.HideStepDetails()
            for _,b in ipairs({c.preview,c.use,c.otherPickup,c.chapterToggle}) do b:Hide() end
            hideStepPager(c)
            c.recordedTag:Hide();c.recordedContact:Hide();c.recordedStatus:Hide()
            c:Hide()
        end
        self.nextDungeon=nil
        for _,b in ipairs({self.handIn,self.compareAlternative,self.moreDungeons,self.walks,self.dungeons,self.bags,self.bagMore}) do b:Hide() end
        self:SetScript("OnUpdate",nil)
        fieldText(self.tag,self,14,9,195,14,"LEVEL GUIDE / PLAN BOARD")
        fieldText(self.title,self,14,25,w-120,27,"Preview changed")
        box(self.close,self,w-94,11,82,24)
        fieldText(self.caption,self,14,53,w-28,32,self.reviewChange.reason
            or "The opening step or itinerary no longer matches what you were reviewing.")
        box(self.line,self,14,79,w-28,1)
        local rw=math.min(w-28,572)
        local rx=math.floor((w-rw)/2)
        local rh=math.min(202,h-99)
        box(recovery,self,rx,88,rw,rh)
        box(recovery.accent,recovery,0,0,3,rh)
        fieldText(recovery.tag,recovery,15,13,rw-30,16,"PREVIOUS PREVIEW")
        fieldText(recovery.title,recovery,15,34,rw-30,44,self.reviewChange.title)
        fieldText(recovery.copy,recovery,15,82,rw-30,45,"Review the updated choices before using a plan.")
        box(self.reviewPlans,recovery,15,rh-41,163,26)
        fieldText(self.foot,self,14,h-25,w-28,20,"This preview didn't select a plan or change your map pin.")
        recovery:Show();self.reviewPlans:Show()
    end
    local function paintJointFee(c)
        local p=c.plan
        local fee=p and p.jointFee
        if not c.jointFeeBase or not fee then return end
        local status=fee.status
        if not status then
            c.xp:SetText(c.jointFeeBase.xp)
            c.risk:SetText(c.jointFeeBase.risk)
            c.jointFeeBase=nil
            return
        end
        c.xp:SetText(("%s reported XP after hand-ins"):format(numbers(p.evidence.reportedXP)))
        c.risk:SetText(fee.cost.." fees / "..(status=="short" and "Not enough coin"
            or status=="covered" and "Funds cover both" or "Funds unverified"))
    end
    function sheet:RefreshJointFeeLabels(snapshot)
        if not self:IsVisible() or self.reviewChange or self.chapterOnly or self.activeOneQuest then return end
        for _,c in ipairs(self.cards) do
            if c:IsVisible() and c.plan and c.plan.token and c.plan.token.snapshot==snapshot then paintJointFee(c) end
        end
    end
    function sheet:Close()
        self:CloseOneQuest();self.oneQuestShown=nil;self.oneQuestButton:Hide()
        self.payoutReview=nil
        self.preview,self.compareOutdoor,self.bagOnly,self.bagOffset,self.payout,self.chapterOnly,self.reviewChange=nil,nil,nil,nil,nil,nil,nil
        self.stepAnchor,self.dungeonChoice,self.nextDungeon=nil,nil,nil
        self.compareLocal,self.nextComparison=nil,nil
        self.compareAlternative:Hide();self.moreDungeons:Hide()
        for _,c in ipairs(self.cards) do
            hideStepPager(c)
            c.jointFeeBase=nil
            c.HideStepDetails()
        end
        recovery:Hide();self.reviewPlans:Hide()
        self:SetScript("OnUpdate",nil);walkRefresh=0;self:Hide()
        if handlers.close then handlers.close() end
    end
    function sheet:Open()
        if handlers.allowed() then
            self.payoutReview=nil
            self.preview,self.compareOutdoor,self.bagOnly,self.bagOffset,self.reviewChange=nil,nil,nil,nil,nil
            self.stepAnchor,self.dungeonChoice,self.nextDungeon=nil,nil,nil
            self.compareLocal,self.nextComparison=nil,nil
            self:Show()
            if handlers.refreshBag then handlers.refreshBag() end
            handlers.refresh()
        end
    end
    function sheet:Paint(decision,context)
        if not self:IsShown() then return end
        local w,h=context.width,context.height
        local review,scope=self.payoutReview,context.activity
        if review and scope and scope.guid and not inPayoutScene(review,scope) then
            self.payoutReview,review=nil,nil
        end
        local receipt=review and inPayoutScene(review,scope) and review.receipt
        if self.reviewChange then
            self:CloseOneQuest();self.oneQuestShown=nil;self.oneQuestButton:Hide()
            paintRecovery(self,w,h);return
        end
        recovery:Hide();self.reviewPlans:Hide();self.dungeons:Show()
        self:SetScript("OnUpdate",decision.walkMonitor and updateWalk or nil)
        local choices=sortedDecision(decision)
        local localPlan=context.mode~="unknownLocation" and not self.bagOnly and decision.localComparison
        local bagPlans=type(decision.bagPlans)=="table" and decision.bagPlans or {}
        if #bagPlans==0 then self.bagOnly,self.bagOffset=nil,nil end
        if self.bagOnly then
            if not self.bagOffset or self.bagOffset>#bagPlans then self.bagOffset=1 end
            choices={bagPlans[self.bagOffset],bagPlans[self.bagOffset+1]}
        end
        local preview
        self.payout=decision.payout or decision.readyReview
        if receipt then
            if self.payout and not withinPayoutReview(review,self.payout) then self.payout=nil end
            -- A just-paid quest may briefly remain in a native marker or
            -- list. Never put it back on the Board, or swap in a different
            -- held route as the remainder of what the player reviewed.
            for i=#choices,1,-1 do
                local p=choices[i]
                if p.kind=="payout" and not withinPayoutReview(review,p) then table.remove(choices,i) end
            end
        end
        local prepOptions=decision.prepOptions
        local prepContacts=decision.prepDifferentContacts
        local extra=type(decision.otherDungeonPlans)=="table" and decision.otherDungeonPlans or {}
        local function prepGroup(p)
            if prepOptions then
                for _,q in ipairs(prepOptions) do if samePlan(p,q) then return prepOptions,prepContacts end end
            end
            for _,g in ipairs(extra) do
                if samePlan(g.plan,p) then return g.pickups,g.different,g.plan end
                for _,q in ipairs(g.pickups) do if samePlan(p,q) then return g.pickups,g.different,g.plan end end
            end
        end
        if self.preview then
            local before=self.preview
            local scope=before.remoteLead and {decision.remoteDungeonLead}
                or before.kind=="payout" and {self.payout} or before.kind=="bag" and bagPlans or choices
            if before.kind=="dungeon" and not before.remoteLead and (before.stage=="prep" or before.stage=="held_review") then
                local group,_,own=prepGroup(before)
                if samePreview(before,own) then preview=own end
                if before.stage=="prep" then scope=group or choices end
            end
            if before.localComparison and samePreview(before,localPlan) then preview=localPlan end
            if not preview then
                for _,p in ipairs(scope) do
                    if samePreview(before,p) then preview=p;break end
                end
            end
            if not preview then
                local step=before.steps and before.steps[1]
                local previous=before.kind=="outdoor" and text(step and step.title) or text(before.title)
                self.reviewChange={title=previous or "Selected plan",reason=text(context.notice)}
                self.preview,self.chapterOnly,self.stepAnchor=nil,nil,nil
                self:CloseOneQuest();self.oneQuestShown=nil;self.oneQuestButton:Hide()
                paintRecovery(self,w,h)
                return
            end
            self.preview=preview
        end
        if not (preview and preview.chapter and #preview.chapter>0) then self.chapterOnly=nil end
        local q=preview and not self.chapterOnly and context.mode~="unknownLocation" and preview.oneQuest
        if not (q and scope and scope.owner==q.owner and scope.guid==q.guid and scope.level==q.level
            and scope.faction==q.faction and scope.mapID==q.map and scope.rawMapID==q.map
            and scope.inInstance==false and scope.onTaxi==false and scope.raid==false) then q=nil end
        self.oneQuestShown=q
        if self.activeOneQuest and not AT.SameLevelingOneQuestReview(self.activeOneQuest,q) then self:CloseOneQuest() end
        self.oneQuestButton:SetShown(q~=nil)
        if q then
            box(self.oneQuestButton,self,w-236,11,136,24)
            box(self.useOneQuest,self,w-268,h-33,156,24)
            box(one,self,14,88,w-28,h-130)
            local width=w-54
            fieldText(one.header,one,13,10,width,14,"ONE QUEST TO LEVEL / PREVIEW ONLY")
            fieldText(one.quest,one,13,29,width,44,q.name)
            fieldText(one.reward,one,13,76,width,26,
                ("%s reported XP after hand-in / %s XP needed"):format(numbers(q.xp),numbers(q.gap)))
            fieldText(one.pickup,one,13,106,width,40,"1. Pick up only this quest from "..q.actor..". "..(q.point or ""))
            fieldText(one.goal,one,13,150,width,49,"2. "..(q.objective or "Complete the quest's objectives after accepting."))
            fieldText(one.finish,one,13,203,width,47,
                "3. Return to "..q.actor.." for the reward. Travel and completion time are not verified.")
        end
        local empty=#choices==0
        local heading=self.chapterOnly and "The rest of this chapter" or preview and (preview.kind=="bag" and "Review a bag quest"
                or preview.stage=="held_review" and "Review dungeon quests in your log"
                or preview.kind=="payout" and (preview.token and preview.token.method=="native_reward_dialog"
                    and "Review the open hand-in" or "Review the nearby hand-in") or "Review before you go")
            or self.bagOnly and "Quest starters in your bags" or receipt and "Hand-in recorded" or "Choose your next plan"
        fieldText(self.tag,self,14,9,195,14,preview and "PLAN PREVIEW" or "LEVEL GUIDE / PLAN BOARD")
        fieldText(self.title,self,14,25,w-120,27,heading)
        box(self.close,self,w-94,11,82,24)
        box(self.bags,self,w-215,11,113,24)
        self.bags.caption:SetText(self.bagOnly and "World plans" or ("Bag quests (%d)"):format(#bagPlans))
        self.bags:SetShown(#bagPlans>0 and not preview)
        local hint=text(context.notice) or self.bagOnly and "Open a quest-starting item yourself. An item is not an entrance, route or XP payout."
            or text(decision.reason)
            or "Compare the next steps before committing. Preview does not change your current guide or pin."
        local showPayout=self.payout and not self.bagOnly and not preview
            and not (choices[1] and choices[1].kind=="payout")
        self.handIn:SetShown(not not showPayout)
        if showPayout then
            local multi=self.payout.evidence.available>1
            self.handIn.caption:SetText(multi and "Review hand-ins" or "Review hand-in")
            box(self.handIn,self,w-142,51,128,23)
            if receipt then
                self.handIn.caption:SetText("Next hand-in")
            elseif not context.notice then
                if self.payout.evidence.coversNextLevel then
                    hint=multi and ("Level up nearby: %d hand-ins with %s."):format(self.payout.evidence.available,self.payout.steps[1].actor)
                        or ("Level up nearby: hand in %s to %s."):format(self.payout.title,self.payout.steps[1].actor)
                else
                    hint="Ready dungeon hand-in: "..self.payout.title.."."
                end
            end
        end
        if receipt and not preview then hint=payoutReceiptText(receipt) end
        fieldText(self.caption,self,14,53,w-(showPayout and 162 or 28),32,hint)
        box(self.line,self,14,79,w-28,1)
        local top,bottom=88,h-42
        local cardHeight=math.max(1,bottom-top)
        local cardW=math.floor((w-38)/2)
        local mode=context.mode
        local outdoor,dungeon
        if not self.bagOnly and decision.compareAlternatives and choices[1] and choices[1].kind=="outdoor" then
            for i=2,#choices do
                local a=choices[i]
                if a.disposition=="actionable" and a.kind=="outdoor" and not outdoor then outdoor=a
                elseif a.disposition=="actionable" and a.kind=="dungeon" and not dungeon then dungeon=a end
            end
        end
        local switch=outdoor and dungeon and mode~="unknownLocation"
        if not switch then self.compareOutdoor=nil end
        if not (localPlan and self.compareLocal==localPlan.id) and not preview and not self.bagOnly then
            self.compareLocal=nil
        end
        local comparingHere=localPlan and self.compareLocal==localPlan.id
        local primarySecond=comparingHere and localPlan
            or switch and (self.compareOutdoor and outdoor or dungeon) or choices[2]
        local selected,alternate
        if not self.bagOnly and mode~="unknownLocation" and not self.compareOutdoor and not comparingHere then
            for i,g in ipairs(extra) do
                if g.plan.id==self.dungeonChoice then selected,alternate=i,g.plan;break end
            end
        end
        if not alternate then self.dungeonChoice=nil end
        local nextGroup=extra[(selected or 0)+1]
        self.nextDungeon=nil
        if not self.bagOnly and not preview and mode~="unknownLocation" and #extra>0 then
            if nextGroup then self.nextDungeon=nextGroup.plan else self.nextDungeon=false end
        end
        local first,second=preview or choices[1],not preview and (alternate or primarySecond) or nil
        local waitingOutdoor,usableCard
        for i,c in ipairs(self.cards) do
            local p=i==1 and first or i==2 and second
            c.plan,c.prepSibling,c.jointFeeBase=p or nil,nil,nil
            c.otherPickup:Hide()
            hideStepPager(c)
            c.recordedTag:Hide();c.recordedContact:Hide();c.recordedStatus:Hide()
            c:SetShown(not not p or i==1 or not preview)
            if c:IsShown() then
                local width=preview and w-28 or cardW
                box(c,self,i==1 and 14 or 24+cardW,top,width,cardHeight)
                box(c.accent,c,0,0,3,cardHeight)
                tint(c.accent,p and samePlan(p,decision.winner) and gold or p and blue or rule)
                box(c.artBack,c,12,10,32,35)
                box(c.art,c,16,14,24,27)
                art(c.art,planArt[p and p.kind] or stepArt.inspect[1])
                c.artBack:SetShown(p~=nil);c.art:SetShown(p~=nil)
                local fieldW=width-24
                local dungeon=p and p.kind=="dungeon"
                local held=dungeon and p.stage=="held_review"
                local menuReview=dungeon and p.openMenuReview~=nil and p.disposition=="preview"
                local dungeonXP=dungeon and p.dungeonRewardCourse
                local remaining=dungeon and not dungeonXP and p.dungeonRemaining
                local aboveBand=dungeon and p.readiness and p.readiness.prepAboveBand
                local belowBand=dungeon and p.readiness and p.readiness.prepBelowBand
                local bag=p and p.kind=="bag"
                local payout=p and p.kind=="payout"
                local chapter=p and p.chapter
                local chapterVisible=chapter and preview and self.chapterOnly
                local h=p and p.horizon
                local short=h and h.kind=="quick_level"
                local steady=h and h.kind=="sustained"
                local earlier=h and h.kind=="early_pickup"
                -- The outdoor Use handler already needs an ordinary
                -- character key. Show that temporary limitation without
                -- changing plan ranking, XP or the read-only preview.
                local waiting=p and p.kind=="outdoor" and p.disposition=="actionable"
                    and mode~="unknownLocation" and (not chapterVisible or not short and p.canFollow==true)
                    and (context.awaitingOutdoorCharacter or p.token and p.token.character==nil)
                waitingOutdoor=waitingOutdoor or waiting
                local tag=waiting and "Waiting for character data"
                    or short and (h.unchecked and "NEXT LEVEL / TRAVEL NOT VERIFIED" or "NEXT LEVEL / ONE QUEST")
                    or steady and "SUSTAINED / ZONE PLAN"
                    or earlier and (h.yards and "SHORTER CHECKED WALK" or "EARLIER VERIFIED PICKUP")
                    or held and "DUNGEON / ALREADY IN LOG"
                    or menuReview and "OPEN DUNGEON QUEST / REVIEW"
                    or p and p.remoteLead and "DUNGEON / REMOTE LEAD"
                    or p and p.localComparison and "LOCAL PICKUPS / OPTIONAL"
                    or p and (samePlan(p,decision.winner) and "RECOMMENDED / " or "")
                    ..(dungeon and p.stage=="prep" and ((aboveBand or belowBand) and "DUNGEON QUEST ONLY" or "DUNGEON PREP") or kinds[p.kind])
                local infoW=fieldW
                if p and p==preview and not (chapter or p.remoteLead) and mode~="unknownLocation" and fieldW>=486
                    and handlers.recordedNext then
                    local title,actor,chart=handlers.recordedNext(p)
                    if text(title) and text(actor) and text(chart) then
                        local rw,x=248,width-260
                        infoW=x-26
                        fieldText(c.recordedTag,c,x,11,rw,16,"RECORDED NEXT CONTACT")
                        fieldText(c.recordedContact,c,x,32,rw,40,title.."\n"..actor.." · "..chart)
                        fieldText(c.recordedStatus,c,x,78,rw,16,"Pickup not confirmed")
                        c.recordedTag:Show();c.recordedContact:Show();c.recordedStatus:Show()
                    end
                end
                local headerX=p and 52 or 12
                fieldText(c.tag,c,headerX,10,math.max(1,infoW-headerX+12),15,tag or "PLAN STATUS")
                local title=p and p.title or empty and (i==1 and "No verified plan yet" or "Other options")
                    or "No second confirmed plan"
                fieldText(c.title,c,headerX,26,math.max(1,infoW-headerX+12),24,title)
                local avail,xp,risk=labels(p and p.evidence or {},dungeon)
                if dungeon and p.evidence then
                    if p.token and p.token.inPerson and int(p.evidence.reportedZeroRewards)>0 then
                        risk="Game reports no XP for this quest"
                    elseif int(p.evidence.unknownRewards)>0 then risk="This quest payout is unknown"
                    elseif p.evidence.coversNextLevel then risk="This payout would cover the next level after hand-in" end
                    local group,contacts,own=prepGroup(p)
                    if group and #group>0 and mode~="unknownLocation" then
                        local size=#group+(own and 1 or 0)
                        local first=own or group[1]
                        if preview then
                            local function sibling(i)
                                avail=p.evidence.dungeonOffers and avail or
                                    (contacts and "Same chart / pickup %d of %d" or
                                        "Same contact / pickup %d of %d"):format(i,size)
                                local following=i%size+1
                                c.prepSibling=own and following==1 and own or group[following-(own and 1 or 0)]
                            end
                            if own and samePlan(p,own) then sibling(1)
                            else
                                for j,localPick in ipairs(group) do
                                    if samePlan(p,localPick) then sibling(j+(own and 1 or 0));break end
                                end
                            end
                        elseif samePlan(p,first) and not p.evidence.dungeonOffers then
                            avail=(contacts and "Compare %d pickups on this map" or
                                "Compare %d pickups at this contact"):format(size)
                        end
                    end
                elseif short then
                    risk=("%s XP after hand-in / %s XP needed"):format(numbers(int(h.payout)),numbers(int(h.gap)))
                elseif steady then risk="Compare the full zone's confirmed opportunities"
                elseif p and p.localComparison then risk="Reported XP after hand-ins" end
                local stop=p and p.stopYield
                if stop and not short and not earlier and not chapterVisible then
                    risk=p.rewardFirst and ("%s reported XP / %s needed"):format(numbers(stop.xp),numbers(stop.needed))
                        or stop.solo and brief("One hand-in can level you: "..stop.solo.name,math.max(36,math.floor(fieldW*.19)))
                        or stop.covers and ("%s XP after %d hand-ins: enough to level")
                        :format(numbers(stop.xp),#stop.members)
                        or ("%s reported XP after %d hand-ins"):format(numbers(stop.xp),#stop.members)
                end
                if p and p.fieldPair and not chapterVisible then risk="Shared field work / pick up both first" end
                if p and p.heldField and not chapterVisible then risk="Shared work with a quest in your log" end
                local oneSlot=stop and stop.oneSlot==true and not chapterVisible
                if oneSlot then risk=("%s reported XP after two hand-ins"):format(numbers(stop.xp)) end
                if payout then
                    avail="Ready to hand in"
                    risk=p.evidence.coversNextLevel and ("%s XP needed to level"):format(numbers(p.evidence.xpToLevel))
                        or "Objectives complete. No new quest slot needed."
                elseif bag then
                    avail=p.disposition=="actionable" and "Verified in your bags" or "Waiting for quest-log space"
                    risk=p.provenance and p.provenance.reward=="gated" and "Reputation required for payout"
                        or "Payout only after completing the quest"
                end
                if held then
                    avail=("%d already in your log"):format(#p.heldMembers)
                    xp=("%s reported XP after hand-in%s"):format(numbers(p.evidence.reportedXP),#p.heldMembers==1 and "" or "s")
                    risk="No new quest slot needed"
                    if p.token and p.token.unavailableProgressQuest then
                        xp=("%s reported XP for this quest"):format(numbers(p.evidence.reportedXP))
                        risk="Other quest progress unavailable"
                    end
                elseif dungeonXP then
                    avail=("%d verified quest pickups"):format(#dungeonXP.own.members)
                    xp=("First quest: %s XP after hand-in"):format(numbers(int(p.evidence.reportedXP)))
                    risk=("%s XP after all hand-ins / %s needed"):format(numbers(dungeonXP.amount),numbers(dungeonXP.gap))
                elseif remaining then
                    avail=("%d in log / %d available"):format(remaining.heldCount,remaining.pickupCount)
                    xp=("%s held XP / %s pickup XP"):format(numbers(remaining.heldXP),numbers(remaining.pickupXP))
                    risk=remaining.gap and ("%s XP / %s to level"):format(numbers(remaining.amount),numbers(remaining.gap))
                        or ("%s XP after hand-ins"):format(numbers(remaining.amount))
                end
                if menuReview then
                    avail,xp,risk="Shown in the open NPC menu","Game XP not reported","Pickup review only"
                elseif p and p.remoteLead then
                    avail="Pickup in another area"
                elseif held and p.token and p.token.method=="compare_held_quest_without_reported_xp" then
                    avail,xp,risk="Already in your log","Game-reported XP unknown","Not included in plan XP"
                end
                if chapter then avail=avail..("  /  %d conditional follow-up%s"):format(#chapter,#chapter==1 and "" or "s") end
                fieldText(c.available,c,12,53,infoW,16,p and avail or "")
                fieldText(c.xp,c,12,71,infoW,16,p and xp or "")
                fieldText(c.risk,c,12,89,infoW,16,p and risk or "")
                c.xp:SetShown(not chapterVisible);c.risk:SetShown(not chapterVisible)
                -- Two segments, from the same reported / estimated fields in
                -- the labels. If the level gap is unknown, size relative to
                -- the sum of those known values, not a fabricated level.
                local rx,ex,ux,gap=xpParts(p)
                local total=rx+ex
                local showXP=p~=nil and not chapterVisible and total>0 and not menuReview
                    and not (dungeonXP or remaining or p.jointFee or p.token and p.token.method=="compare_held_quest_without_reported_xp")
                if showXP then
                    local barWidth=infoW
                    local denom=gap>0 and math.max(gap,total) or total
                    local rw,ew=math.floor(barWidth*rx/denom+.5),math.floor(barWidth*ex/denom+.5)
                    rw=math.min(barWidth,rw);ew=math.min(barWidth-rw,ew)
                    box(c.xpBack,c,12,105,barWidth,4)
                    box(c.xpReported,c,12,105,math.max(1,rw),4)
                    box(c.xpEstimated,c,12+rw,105,math.max(1,ew),4)
                    c.xpReported:SetShown(rx>0 and rw>0);c.xpEstimated:SetShown(ex>0 and ew>0)
                else c.xpReported:Hide();c.xpEstimated:Hide() end
                c.xpBack:SetShown(not not showXP)
                if p and p.jointFee and p.jointFee.status and not (chapterVisible or q or mode=="unknownLocation") then
                    c.jointFeeBase={xp=xp,risk=risk}
                    paintJointFee(c)
                end
                local note=p and type(p.blockers)=="table" and text(p.blockers[1])
                    or p and p.steps[1] and route[p.steps[1].routeEvidence]
                    or (i==1 and "Wait for the game to report your current location and quest offers." or
                        "Browse Dungeons for party requirements, pickups and entrance information.")
                if dungeon then
                    local ready=p.readiness or {}
                    local party=ready.party=="formed" and "Party formed, readiness unverified"
                        or ready.party=="raid" and "Switch from raid to a five-player party"
                        or ready.party=="not_formed" and "Party needed" or "Party status unknown"
                    note=menuReview and "Party, entry and travel not verified."
                        or p.token and p.token.menuLevel and "Quest in the open NPC menu. Party and entry not verified."
                        or p.token and p.token.inPerson and "Quest offer open. Party and entry are not verified."
                        or aboveBand and "Above the normal run range. Check party, entry and travel."
                        or belowBand and "Below the normal run range. Pick up only; entry not verified."
                        or ready.upperAccessCheck and "Confirm Upper-wing access and quest credit. Travel not verified."
                        or party..". Entry and travel not verified."
                end
                if held then
                    note="No pickup needed. Party, entry, travel and one run unverified."
                elseif dungeonXP then
                    note=("%s: %s XP. Entry, travel and one run unverified.")
                        :format(dungeonXP.comparedTitle,numbers(dungeonXP.comparedXP))
                elseif remaining then
                    note="Reported after hand-ins. Entry, travel and one run unverified."
                end
                if bag and p.disposition=="actionable" then note="No route needed to open the item. Use it in your bags." end
                if short then note="Returns to Auto after the quest closes or you level." end
                if steady then note="Stays selected until you switch or run out of eligible starts." end
                if h and h.yards then note=("Checked walk: about %s yd toward first pickup. No ETA."):format(numbers(math.floor(h.yards+.5)))
                elseif short and h.unchecked then note="Travel time not verified. Returns to Auto after the quest closes or you level." end
                if oneSlot then
                    note=stop.camp and ("Two contacts in %s. Hand in the first before rechecking the second."):format(stop.camp)
                        or "One slot: finish the first quest, then recheck the second. No time estimate."
                end
                if chapterVisible then note="Later chapters are not available now. Verify each new offer after the previous hand-in." end
                if mode=="unknownLocation" then note="Your location is still loading. Preview only." end
                local actionY=cardHeight-35
                local stepSize=chapterVisible and 42 or preview and 47 or 50
                local stepY=chapterVisible and 77 or showXP and 114 or 107
                local noteY=p and actionY-25 or 55
                local limit=math.min(preview and #c.steps or 3,math.max(1,math.floor((noteY-2-stepY)/stepSize)))
                local visibleSteps=p and (not preview and p.compactSteps or p.steps)
                local total=chapterVisible and #chapter or visibleSteps and #visibleSteps or 0
                local firstStep=1
                if preview and total>limit then
                    local anchor=math.min(total,self.stepAnchor or 1)
                    firstStep=math.floor((anchor-1)/limit)*limit+1
                    local lastStep=math.min(total,firstStep+limit-1)
                    c.stepFirst,c.stepPage,c.stepTotal=firstStep,limit,total
                    local x=math.floor((width-288)/2)
                    box(c.prevStep,c,x,actionY,80,24)
                    fieldText(c.stepRange,c,x+85,actionY+5,118,18,firstStep==lastStep
                        and ("Step %d of %d"):format(firstStep,total)
                        or ("Steps %d–%d of %d"):format(firstStep,lastStep,total))
                    box(c.nextStep,c,x+208,actionY,80,24)
                    c.prevStep:SetShown(firstStep>1);c.nextStep:SetShown(lastStep<total);c.stepRange:Show()
                end
                for j,row in ipairs(c.steps) do
                    local index=firstStep+j-1
                    local step=visibleSteps and j<=limit and visibleSteps[index]
                    if chapterVisible then
                        local edge=j<=limit and chapter[index]
                        step=edge and {kind="inspect",title=edge.title,
                            detail=("After the prior hand-in, check %s in %s%s."):format(edge.contact.actor,edge.contact.area,
                                edge.dungeon and ("; dungeon: "..edge.dungeon) or "")} or nil
                    end
                    local y=stepY+(j-1)*stepSize
                    local rowArt=step and (stepArt[step.kind] or stepArt.inspect)
                    box(row.back,c,9,y,fieldW+6,math.max(1,stepSize-4))
                    box(row.edge,c,9,y,2,math.max(1,stepSize-4))
                    if rowArt then
                        tint(row.edge,rowArt[2])
                        art(row.icon,rowArt[1])
                    end
                    box(row.icon,c,15,y+4,18,19)
                    fieldText(row.no,c,15,y+24,21,13,step and ("%02d"):format(index))
                    box(row.hit,c,9,y,fieldW+6,math.max(1,stepSize-4))
                    -- Rebind only after retiring a press whose step, plan,
                    -- quest or identity changed between down and up.
                    local pressed=row.hit.stepPress
                    if pressed and (pressed.owner~=AT.char or pressed.index~=index or not step
                        or pressed.chapter~=(self.chapterOnly==true)
                        or not (pressed.plan==p or samePreview(pressed.plan,p))
                        or pressed.step.kind~=step.kind or pressed.step.questID~=step.questID
                        or pressed.step.title~=step.title or pressed.step.detail~=step.detail) then
                        row.hit.stepPress=false
                    end
                    row.stepValue,row.stepIndex=step,index
                    row.back:SetShown(step~=nil);row.edge:SetShown(step~=nil)
                    row.icon:SetShown(step~=nil);row.hit:SetShown(step~=nil)
                    local stepTitle=step and (text(step.title) or "Quest details")
                    -- Non-clickable also describes valid secondary pickups.
                    -- Only the exact source row can identify a deferred group.
                    local verb=step and verbs[step.kind]
                    if step and index>1 and step.kind=="pickup" and step.actionable==false
                        and p.kind=="outdoor" and p.evidence and int(p.evidence.groupOffers)>0 and int(p.evidence.available)>0 then
                        local area=p.token and p.token.area
                        for _,row in ipairs(area and area.rows or {}) do
                            if row.id==step.questID and row.actionable and row.action=="pick_up"
                                and row.partyDeferred==true and row.groupAdvice then
                                verb="Group offer outside plan"
                                break
                            end
                        end
                    end
                    local name=step and (dungeon and index==1 and stepTitle or
                        ((verb or "Review")..": "..stepTitle))
                    if name then name=brief(name,preview and 100 or math.max(42,math.floor((fieldW-26)/8))) end
                    fieldText(row.title,c,38,y,fieldW-26,17,name)
                    local detail=step and (menuReview and index==1 and text(step.actor)
                        and "Offer shown by "..step.actor.."."
                        or dungeon and index==1 and p.token and p.token.menuLevel
                        and "Choose this quest in the open list with "..step.actor.."."
                        or text(step.detail) or text(step.actor) or route[step.routeEvidence])
                    fieldText(row.detail,c,38,y+18,fieldW-26,stepSize-18,
                        brief(detail,preview and math.max(85,math.floor((fieldW-26)*.23)) or math.max(65,math.floor((fieldW-26)*.23))))
                    row.no:SetShown(not not step);row.title:SetShown(not not step);row.detail:SetShown(not not step and (detail~=nil))
                end
                c.notice:SetShown(not chapterVisible or noteY>=stepY+math.min(limit,total)*stepSize)
                fieldText(c.notice,c,12,noteY,fieldW,p and 24 or 65,note)
                box(c.preview,c,12,actionY,116,24)
                local fullCount=not chapterVisible and p and p.compactSteps and #p.steps or total
                c.preview.caption:SetText(p and p.oneQuest and "Preview choices"
                    or fullCount>limit and ("Preview %d steps"):format(fullCount) or "Preview")
                c.chapterToggle:SetShown(not not (p and preview and chapter))
                c.chapterToggle.caption:SetText(chapterVisible and "Current plan" or "Chapter details")
                box(c.chapterToggle,c,12,actionY,127,24)
                box(c.otherPickup,c,12,actionY,156,24)
                c.otherPickup:SetShown(c.prepSibling~=nil)
                box(c.use,c,width-124,actionY,112,24)
                c.preview:SetShown(not not p and not preview and (not bag or p.disposition=="actionable"))
                local openedOffer=p and dungeon and p.token and (p.token.inPerson or p.token.earlyMenu)
                c.use.caption:SetText(chapterVisible and "Follow chapter" or held and "Review in guide" or openedOffer and "Review in guide"
                    or dungeon and "Use prep plan" or short and "Use next level"
                    or oneSlot and "Use one-slot plan" or steady and "Use zone plan" or "Use this plan")
                local canUse=not not p and not bag and not payout and p.disposition=="actionable" and mode~="unknownLocation"
                    and (not chapterVisible or not short and p.canFollow==true) and not waiting
                usableCard=usableCard or canUse
                if self.activeOneQuest and p==preview then
                    self.oneQuestUse=canUse
                    self.useOneQuest:SetShown(canUse and handlers.useOneQuest~=nil)
                    self.foot:SetShown(not self.useOneQuest:IsShown())
                end
                c.use:SetShown(canUse and not self.activeOneQuest)
                buttonColor(c.use,canUse)
                buttonColor(c.preview,false)
                c:PaintStepDetails(width,cardHeight)
            else c.HideStepDetails() end
            -- Retire a changed press at the rebind even if this plan
            -- returns to the same card before the eventual release.
            recheckCardPress(c,c.preview)
            recheckCardPress(c,c.use)
        end
        box(self.dungeons,self,w-102,h-33,88,24)
        local nextMode,label
        if not preview and not self.bagOnly then
            if comparingHere then
                nextMode,label={outdoor=switch and true or nil},switch and "Compare zone plan" or "Back to zone plans"
            elseif switch and self.compareOutdoor then
                nextMode,label={},"Compare dungeon"
            elseif localPlan then
                nextMode,label={localZone=localPlan.id},"Compare local"
            elseif switch then
                nextMode,label={outdoor=true},"Compare zone plan"
            elseif decision.remoteDungeonLead and mode~="unknownLocation" then
                nextMode,label={dungeonLead=decision.remoteDungeonLead},"Dungeon lead"
            end
        end
        self.nextComparison=nextMode
        local showSwitch=nextMode~=nil
        self.compareAlternative:SetShown(showSwitch)
        if showSwitch then
            box(self.compareAlternative,self,14,h-33,145,24)
            self.compareAlternative.caption:SetText(label)
        end
        local showMore=self.bagOnly and #bagPlans>2 and not preview
        self.bagMore:SetShown(not not showMore)
        if showMore then
            box(self.bagMore,self,14,h-33,145,24)
            self.bagMore.caption:SetText(self.bagOffset+1>=#bagPlans and "First bag quests" or "More bag quests")
        end
        local x=(showSwitch or showMore) and 170 or 14
        self.moreDungeons:SetShown(self.nextDungeon~=nil)
        if self.nextDungeon~=nil then
            box(self.moreDungeons,self,x,h-33,154,24)
            self.moreDungeons.caption:SetText(self.nextDungeon==false and "Back to first plans"
                or self.nextDungeon.stage=="held_review" and "Compare held quests"
                or ("Other dungeon prep (%d)"):format(#extra))
            x=x+162
        end
        local check=decision.walkCheck and not self.bagOnly and not preview and mode~="unknownLocation" and w-x>=245
        self.walks:SetShown(not not check)
        if check then
            box(self.walks,self,x,h-33,112,24)
            self.walks.caption:SetText(decision.walkBusy and "Checking walks…" or "Check walks")
            x=x+120
        end
        fieldText(self.foot,self,x,h-31,w-x-112,24,
            (self.bagOnly or preview and preview.kind=="bag") and "Bag quests never change your map pin, route or tracking."
                or (preview and preview.kind=="payout" or choices[1] and choices[1].kind=="payout") and "Manual hand-in; your selected plan and pin stay unchanged."
                or waitingOutdoor and not usableCard and "Preview only until character data is available."
                or showSwitch and "Preview keeps your guide and pin unchanged."
                or "Use a plan to open its next step. Track is separate and never runs from Preview.")
    end
    return sheet
end
