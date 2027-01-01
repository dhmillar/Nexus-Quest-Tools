-- Read-only itemized view of the exact ranked Top10 census. Opening this
-- panel does not rescan quests, request a map, or invoke the route solver.
local _,AT=...
local white={.91,.94,.93,1}
local subdued={.65,.76,.78,1}
local mint={.42,.84,.69,1}
local gold={.98,.77,.39,1}
local slate={.07,.10,.12,1}
local function number(v)
    return type(v)=="number" and v==v and v>=0 and v<9007199254740991
end
local function round(v)
    return number(v) and math.floor(v+.5) or nil
end
local function fmt(v)
    v=round(v)
    if not v then return "Unknown" end
    local s=tostring(v)
    return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function duration(v)
    if not number(v) then return "Unknown" end
    local m=math.ceil(v)
    if m>=60 then return ("%dh %02dm"):format(math.floor(m/60),m%60) end
    return ("%dm"):format(m)
end
local function clean(s,fallback)
    if type(s)~="string" or s=="" then return fallback or "Unknown" end
    return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("[\r\n\t]"," "))
end
local function namedMob(id)
    local row=AT.QuestMobData and AT.QuestMobData.creatures and AT.QuestMobData.creatures[id]
    return clean(row and row[1],"Creature #"..tostring(id))
end
local function namedItem(id)
    local names=AT.ForeverQuestItemNames
    local cold=AT.NQTDB and AT.NQTDB.CurrentColdQuestItemNames
    return clean(names and names[id] or cold and cold[id],"Item #"..tostring(id))
end
local function interaction(q,id)
    local rows=AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
    for _,r in ipairs(rows and rows[q] or {}) do
        if r[2]==id or r[4]==id then return clean(r[3],"Interact with "..namedMob(id)) end
    end
end
local function verifiedKill(q,id,count)
    local rows=AT.VerifiedNativeWorldKills and AT.VerifiedNativeWorldKills[q.id]
    if not rows or rows[1]~=q.name then return false end
    for _,r in ipairs(rows[4] or {}) do
        if r[2]=="monster" and r[3]==id and r[4]==count then return true end
    end
    return false
end
local function section(entries,title,sub)
    entries[#entries+1]={kind="section",title=title,sub=sub or ""}
end
local function entry(entries,title,sub,value,tone)
    entries[#entries+1]={kind="entry",title=title,sub=sub or "",value=value or "",tone=tone}
end
function AT.BuildTop10DetailModel(view)
    local z=view and view.stats and view.stats.zoneTotal
    local o=z and z.optimal
    local entries={}
    local model={title=clean(view and view.name,"Leveling area"),band=clean(view and view.band,"Level range unavailable"),
        metrics={},entries=entries}
    local function metric(label,value,tone)
        model.metrics[#model.metrics+1]={label=label,value=value,tone=tone}
    end
    if not o or (o.count or 0)==0 then
        model.coverage="Current eligible XP unavailable"
        for _,label in ipairs({"Current XP estimate","Quest reward XP","Monster XP estimate","Estimated kills","XP per hour","Estimated time"}) do metric(label,"Unknown",subdued) end
        section(entries,"Current leveling plan")
        entry(entries,"No verified current plan","This zone has no eligible current XP estimate in this census.")
        return model
    end
    local combatKnown=(o.killKnown or 0)>0 or (o.killUnknown or 0)==0 and number(o.killXP)
    local rewardKnown=(o.known or 0)>0
    local totalKnown=rewardKnown or (o.killKnown or 0)>0
    local partial=(o.unknown or 0)>0 or (o.killUnknown or 0)>0
    local rate=o.arrivalRate or o.xpHour
    model.coverage=partial and "Partial estimate • missing objective or reward data" or
        (o.killConditional or 0)>0 and "Estimated • conditional loot model" or "Current-level estimate"
    metric("Current XP estimate",totalKnown and fmt(o.xp)..(partial and "+" or "") or "Unknown",gold)
    metric("Quest reward XP",rewardKnown and fmt(o.questXP or o.xp)..((o.unknown or 0)>0 and "+" or "") or "Unknown",mint)
    metric("Monster XP estimate",combatKnown and fmt(o.killXP)..((o.killUnknown or 0)>0 and "+" or "") or "Unknown",gold)
    metric("Estimated kills",combatKnown and fmt(o.killCount)..((o.killUnknown or 0)>0 and "+" or "") or "Unknown",white)
    metric("XP per hour",number(rate) and fmt(rate)..(partial and "+" or "") or "Unknown",gold)
    metric("Estimated time",(o.timed or 0)>0 and duration(o.minutes)..(((o.timed or 0)<o.count or o.prerequisiteTimeUnknown) and "+" or "") or "Unknown",white)
    section(entries,"Coverage & assumptions")
    entry(entries,"Current eligible quests",("%d rewards covered • %d unknown • %d archived"):format(o.known or 0,o.unknown or 0,o.archived or 0),fmt(o.count))
    entry(entries,"Monster / collection evidence",("%d covered objectives • %d unavailable"):format(o.killKnown or 0,o.killUnknown or 0),
        (o.killConditional or 0)>0 and fmt(o.killConditional).." conditional" or "Estimated")
    entry(entries,"Work time coverage",("%d of %d quests timed • %d outside prerequisites"):format(o.timed or 0,o.count or 0,o.prerequisiteCount or 0),
        (o.prerequisiteTimeUnknown or (o.timed or 0)<(o.count or 0)) and "Partial" or "Modeled")
    entry(entries,"Shared monsters counted once","Overlapping quest objectives share kills; chained repeats may require extra work.")
    if (o.killConditional or 0)>0 then entry(entries,"Loot uncertainty","Opened-loot samples are conditional estimates, not guaranteed drops.") end
    if o.killTimeFloor then entry(entries,"Effort floor","Modeled time includes at least 30 seconds per expected kill.") end
    if o.killPartySize and o.killPartySize>1 then entry(entries,"Party XP estimate","Nominal shares use the current party, not guaranteed server rewards.",fmt(o.killPartySize).." players") end
    local quests={}
    for _,q in pairs(z.forecastByID or {}) do if q.now then quests[#quests+1]=q end end
    table.sort(quests,function(a,b)
        if not not a.held~=not not b.held then return a.held end
        if a.level~=b.level then return (a.level or 0)<(b.level or 0) end
        return a.id<b.id
    end)
    section(entries,("Current quests (%d)"):format(#quests),"Recorded objective requirements below are total quest requirements, not remaining counts.")
    for _,q in ipairs(quests) do
        local state=q.held and "In quest log" or q.locked and "Quest chain" or "Current-level plan"
        local status=("Lv %s  •  %s  •  %s"):format(fmt(q.level),state,number(q.minutes) and "Est. "..duration(q.minutes) or "Time unknown")
        local quality=q.quality=="reported" and "Reported reward" or q.quality=="observed" and "Observed reward"
            or q.quality=="archived" and "Older reward estimate" or number(q.xp) and "Estimated reward" or "Reward unknown"
        status=status.."  •  "..quality
        if q.conditional then status=status.."  •  Conditional" end
        entry(entries,clean(q.name,"Quest #"..tostring(q.id)),status,number(q.xp) and fmt(q.xp).." XP" or "XP unknown",mint)
        local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
        if d and d[9]==q.name and d[2]==q.level then
            local shown=0
            for _,ob in ipairs(d[10] or {}) do
                if (ob[1]==1 or ob[1]==2) and number(ob[2]) and number(ob[3]) and ob[3]>0 then
                    local inter=ob[1]==1 and interaction(q.id,ob[2])
                    local kill=ob[1]==1 and not inter and verifiedKill(q,ob[2],ob[3])
                    local title=inter or (ob[1]==1 and (kill and "Defeat " or "Target: ")..namedMob(ob[2])
                        or "Required item: "..namedItem(ob[2]))
                    local kind=inter and "Interaction objective (not a kill)" or kill and "Recorded monster kill requirement"
                        or ob[1]==1 and "Recorded target requirement (action not verified)" or "Recorded item requirement"
                    entry(entries,"  "..title,kind,"×"..fmt(ob[3]),subdued)
                    shown=shown+1
                end
            end
            if shown==0 and #(d[10] or {})>0 then
                entry(entries,"  Other objective","No verified monster or collection requirement available.","Unknown")
            end
        else
            entry(entries,"  Objective breakdown unavailable","No exact matching recorded quest identity.","Unknown")
        end
    end
    if #quests==0 then entry(entries,"No itemized current quest rows","Current summary is shown when the recorded plan is available.") end
    section(entries,"Estimated monster work","Shared per-creature work for the zone • overlapping quests are not summed twice.")
    local mobs={}
    for npc,work in pairs(o.killModels or {}) do
        if number(npc) and type(work)=="table" and number(work.kills) and number(work.xp) then
            mobs[#mobs+1]={id=npc,kills=work.kills,xp=work.xp,quality=work.quality}
        end
    end
    -- Allocate integer itemized XP by largest fractional remainder so
    -- displayed creature rows reconcile to the existing rounded chart
    -- subtotal, without changing any ranking or XP math.
    local floors=0
    for _,m in ipairs(mobs) do
        local raw=m.kills*m.xp
        m.amount=math.floor(raw);m.residual=raw-m.amount;floors=floors+m.amount
    end
    local delta=number(o.killXP) and round(o.killXP)-floors or 0
    if delta>=0 and delta<=#mobs then
        table.sort(mobs,function(a,b)
            if a.residual~=b.residual then return a.residual>b.residual end
            return a.id<b.id
        end)
        for i=1,delta do mobs[i].amount=mobs[i].amount+1 end
    else
        -- Original stored actor model unavailable or incomplete: never
        -- manufacture per-monster awards just to reconcile the subtotal.
        for _,m in ipairs(mobs) do m.amount=round(m.kills*m.xp) end
        if #mobs>0 then entry(entries,"Itemization coverage incomplete","Actor rows do not fully account for the estimated zone subtotal.","Partial",gold) end
    end
    table.sort(mobs,function(a,b)
        if a.kills*a.xp~=b.kills*b.xp then return a.kills*a.xp>b.kills*b.xp end
        return a.id<b.id
    end)
    for _,m in ipairs(mobs) do
        entry(entries,namedMob(m.id),("%s estimated kills  •  %s avg XP/kill%s"):format(fmt(m.kills),fmt(m.xp),
            m.quality==2 and "  •  Conditional loot" or ""),fmt(m.amount).." XP",gold)
    end
    if #mobs==0 then entry(entries,"No verified estimated monster work","See objective coverage above; unknown estimates are not counted as zero.") end
    if (o.killUnknown or 0)>0 then entry(entries,"Missing objective estimates",fmt(o.killUnknown).." objectives have insufficient evidence; combat total is a subtotal.","Unknown",gold) end
    section(entries,"Other quest opportunities","Excluded from the current combat forecast.")
    if z.total then entry(entries,"All remaining quest levels",fmt(z.total.count).." quests • future combat excluded",
        (z.total.known or 0)>0 and fmt(z.total.xp)..((z.total.unknown or 0)>0 and "+" or "").." XP" or "Unknown") end
    if z.dungeon then entry(entries,"Dungeon quests",fmt(z.dungeon.count).." quests • excluded from outdoor kill estimate",
        (z.dungeon.known or 0)>0 and fmt(z.dungeon.xp).." XP" or "Unknown") end
    return model
end
local function position(o,p,x,y,w,h)
    o:ClearAllPoints();o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);o:SetSize(math.max(1,w),math.max(1,h))
end
local function ink(theme,p,s,size,color)
    local t=theme.label(p,"GameFontHighlight",s or "",color)
    local face,_,flags=t:GetFont()
    if face then t:SetFont(face,size,flags) end
    t:SetWordWrap(false);t:SetJustifyH("LEFT")
    return t
end
local function tint(w,c)w:SetTextColor(unpack(c))end
function AT.CreateTop10DetailPanel(parent,theme)
    local p=CreateFrame("Frame","NQTTop10ZoneDetails",parent)
    p.scrim=CreateFrame("Button",nil,parent)
    p.scrim:SetAllPoints(parent);p.scrim:SetFrameLevel(parent:GetFrameLevel()+34)
    p.scrim:EnableMouse(true);p.scrim:RegisterForClicks("LeftButtonUp")
    local shade=theme.fill(p.scrim,"BACKGROUND",{0,0,0,.53});shade:SetAllPoints()
    p.scrim:SetScript("OnClick",function() p:Close() end);p.scrim:Hide()
    p:SetFrameLevel(parent:GetFrameLevel()+35);p:EnableMouse(true);p:SetClampedToScreen(true)
    p.back=theme.fill(p,"BACKGROUND",{.035,.055,.068,1});p.back:SetAllPoints()
    p.top=theme.fill(p,"BORDER",{.11,.18,.21,1})
    p.rule=theme.fill(p,"ARTWORK",{.70,.52,.26,1})
    p.title=ink(theme,p,"",22,gold)
    p.subtitle=ink(theme,p,"",13,subdued)
    p.close=theme.button(p,"Close",76,26,0,0,function() p:Close() end)
    p.preview=theme.button(p,"Quest preview",118,26,0,0,function()
        local receipt,open=p.receipt,p.openPreview
        if not (receipt and p:IsVisible()) then return end
        p:Close()
        if open then open(receipt) end
    end)
    p.foot=ink(theme,p,"",12,subdued)
    p.tiles={}
    for i=1,6 do
        local t={}
        t.back=theme.fill(p,"BORDER",{.085,.14,.16,1})
        t.label=ink(theme,p,"",12,subdued)
        t.amount=ink(theme,p,"",20,white)
        p.tiles[i]=t
    end
    p.scroll=CreateFrame("ScrollFrame",nil,p)
    p.scroll:EnableMouse(true);p.scroll:EnableMouseWheel(true)
    p.content=CreateFrame("Frame",nil,p.scroll);p.content:SetPoint("TOPLEFT",p.scroll,"TOPLEFT")
    p.scroll:SetScrollChild(p.content)
    p.track=theme.fill(p,"BORDER",{.11,.18,.20,1})
    p.thumb=theme.fill(p,"ARTWORK",{.67,.82,.78,1})
    p.rows={}
    p.jumps={}
    local rowH=45
    function p:Jump(title)
        for i,e in ipairs(self.model and self.model.entries or {}) do
            if e.kind=="section" and e.title:find(title,1,true)==1 then
                self:SetOffset((i-1)*rowH);return
            end
        end
    end
    for i,spec in ipairs({{"Overview","Coverage & assumptions"},{"Quest list","Current quests"},{"Monster work","Estimated monster work"}}) do
        local prefix=spec[2]
        p.jumps[i]=theme.button(p,spec[1],105,22,0,0,function() p:Jump(prefix) end)
    end
    function p:PaintRows(offset)
        local entries=self.model and self.model.entries or {}
        local first=math.max(1,math.floor(offset/rowH)+1)
        local count=math.min(24,math.ceil((self.scrollH or 1)/rowH)+2)
        for i=1,count do
            if not self.rows[i] then
                local r={root=CreateFrame("Frame",nil,self.content)}
                r.back=theme.fill(r.root,"BACKGROUND",slate);r.back:SetAllPoints()
                r.title=ink(theme,r.root,"",15,white)
                r.sub=ink(theme,r.root,"",12,subdued)
                r.value=ink(theme,r.root,"",15,mint);r.value:SetJustifyH("RIGHT")
                self.rows[i]=r
            end
            local r,e=self.rows[i],entries[first+i-1]
            if e then
                local k=first+i-1
                local sectionRow=e.kind=="section"
                local width=self.contentW
                local valueW=sectionRow and 1 or math.min(190,math.floor(width*.28))
                position(r.root,self.content,0,(k-1)*rowH,width,rowH)
                r.back:SetColorTexture(sectionRow and .10 or k%2==0 and .072 or .055,
                    sectionRow and .18 or k%2==0 and .11 or .09,
                    sectionRow and .20 or k%2==0 and .13 or .11,1)
                position(r.title,r.root,10,4,width-valueW-24,21)
                position(r.sub,r.root,10,25,width-20,17)
                position(r.value,r.root,width-valueW-10,4,valueW,21)
                r.title:SetText(e.title);r.sub:SetText(e.sub);r.value:SetText(e.value or "")
                tint(r.title,sectionRow and gold or e.tone or white)
                tint(r.value,e.tone or mint)
                r.value:SetShown(not sectionRow and e.value~="")
                r.root:Show()
            else r.root:Hide() end
        end
        for i=count+1,#self.rows do self.rows[i].root:Hide() end
        local limit=self.scrollMax or 0
        local shown=limit>0
        self.track:SetShown(shown);self.thumb:SetShown(shown)
        if shown then
            local h=self.scrollH
            local thumb=math.max(18,h*h/(h+limit))
            position(self.thumb,self,self.barX,self.barY+(h-thumb)*math.max(0,math.min(1,offset/limit)),5,thumb)
        end
        self.foot:SetText(("%d detail rows  •  %s"):format(#entries,shown and ("Scroll "..math.floor(offset/limit*100+.5).."%") or "All details visible"))
    end
    function p:SetOffset(offset)
        offset=math.max(0,math.min(self.scrollMax or 0,offset or 0));self.offset=offset
        self.scroll:SetVerticalScroll(offset);self:PaintRows(offset)
    end
    p.scroll:SetScript("OnMouseWheel",function(_,delta) p:SetOffset((p.offset or 0)-delta*rowH*2) end)
    p.scroll:SetScript("OnVerticalScroll",function(_,off) p.offset=off;p:PaintRows(off) end)
    p:SetScript("OnHide",function(self)
        self.scrim:Hide();self.receipt=nil;self.model=nil;self.openPreview=nil
    end)
    if type(UISpecialFrames)=="table" then
        local found=false
        for _,name in ipairs(UISpecialFrames) do if name=="NQTTop10ZoneDetails" then found=true;break end end
        if not found then table.insert(UISpecialFrames,"NQTTop10ZoneDetails") end
    end
    function p:Layout(width,available)
        local w=math.max(340,math.min(896,(width or 860)-30))
        local h=math.max(260,math.min(730,(available or 600)-24))
        self.layoutW,self.layoutH=width,available
        self:ClearAllPoints();self:SetPoint("CENTER",parent,"CENTER",0,0);self:SetSize(w,h)
        local topH=62
        position(self.top,self,0,0,w,topH)
        position(self.rule,self,0,topH-2,w,2)
        position(self.title,self,18,7,w-120,28)
        position(self.subtitle,self,18,35,w-120,20)
        position(self.close,self,w-90,16,76,26)
        local tileH=h<420 and 40 or 55
        local tw=math.floor((w-44)/3)
        for i,t in ipairs(self.tiles) do
            local x=15+(i-1)%3*(tw+7)
            local y=topH+10+math.floor((i-1)/3)*(tileH+7)
            position(t.back,self,x,y,tw,tileH)
            position(t.label,self,x+9,y+3,tw-18,16)
            position(t.amount,self,x+9,y+19,tw-18,tileH-20)
            local face,_,flags=t.amount:GetFont();if face then t.amount:SetFont(face,tileH<45 and 15 or 20,flags) end
            local m=self.model.metrics[i]
            t.label:SetText(m.label);t.amount:SetText(m.value);tint(t.amount,m.tone or white)
        end
        local navY=topH+10+2*(tileH+7)+4
        for i,b in ipairs(self.jumps) do
            local exists=false
            local prefix=({"Coverage & assumptions","Current quests","Estimated monster work"})[i]
            for _,e in ipairs(self.model.entries) do
                if e.kind=="section" and e.title:find(prefix,1,true)==1 then exists=true;break end
            end
            position(b,self,15+(i-1)*112,navY,105,22);b:SetShown(exists)
        end
        local scrollY=navY+30
        local scrollH=math.max(32,h-scrollY-47)
        self.scrollH,self.contentW=scrollH,w-39
        self.barX,self.barY=w-11,scrollY
        position(self.scroll,self,15,scrollY,self.contentW,scrollH)
        self.content:SetSize(self.contentW,math.max(scrollH,#self.model.entries*rowH))
        position(self.track,self,self.barX,scrollY,5,scrollH)
        self.scrollMax=math.max(0,#self.model.entries*rowH-scrollH)
        position(self.preview,self,w-132,h-36,118,26)
        position(self.foot,self,15,h-32,w-160,20)
        self:SetOffset(self.offset or 0)
    end
    function p:Open(receipt,width,height,preview)
        self.receipt,self.openPreview=receipt,preview
        self.offset=0;self.model=AT.BuildTop10DetailModel(receipt.view)
        self.title:SetText(self.model.title.."  •  Zone details")
        self.subtitle:SetText(self.model.band.."  •  "..self.model.coverage)
        self:Layout(width,height);self.scrim:Show();self:Show()
    end
    function p:Sync(receipt,width,height)
        local prior=self.receipt
        if not prior then return end
        self.receipt=receipt
        -- Rebuild detail text only when the ranked census's actual zone
        -- model changed; mere location/resize paints retain scroll.
        local before=prior.view.stats and prior.view.stats.zoneTotal
        local after=receipt.view.stats and receipt.view.stats.zoneTotal
        if before~=after or prior.snapshot~=receipt.snapshot then
            self.model=AT.BuildTop10DetailModel(receipt.view)
            self.title:SetText(self.model.title.."  •  Zone details")
            self.subtitle:SetText(self.model.band.."  •  "..self.model.coverage)
            self:Layout(width,height)
        elseif self.layoutW~=width or self.layoutH~=height then self:Layout(width,height) end
    end
    function p:Close()
        self.receipt=nil;self.model=nil;self.openPreview=nil
        self.offset=0;self.scrim:Hide();self:Hide()
        for _,r in ipairs(self.rows) do r.root:Hide() end
    end
    p:Hide()
    return p
end
