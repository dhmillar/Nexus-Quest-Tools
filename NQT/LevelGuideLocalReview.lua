local _,AT=...
local function plain(x) return not issecretvalue or not issecretvalue(x) end
local function get(t,k) if plain(t) and type(t)=="table" and plain(t[k]) then return t[k] end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j=pcall(fn,...)
    if ok and plain(a) and plain(b) and plain(c) and plain(d) and plain(e) and plain(f) and plain(g) and plain(h) and plain(i) and plain(j) then return a,b,c,d,e,f,g,h,i,j end
end
local function id(x) return plain(x) and type(x)=="number" and x>0 and x<2147483648 and x%1==0 end
local function text(x) return plain(x) and type(x)=="string" and #x>0 and #x<=240 and not x:find("[%c|]") and x or nil end
local colors={gold={.98,.78,.40},muted={.69,.70,.70},ink={.94,.93,.90},green={.46,.85,.63},amber={.91,.69,.35},red={.97,.48,.45}}
local function status(q)
    if q.journeyFailed then return "Failed",colors.red end
    if q.journeyUnavailable then return "Unavailable",colors.red end
    if q.held and q.confirmed then return q.status=="Turn in" and "Ready to turn in" or "In log",colors.green end
    if q.confirmed and q.status=="Pick up" then return "Available now",colors.green end
    if q.locked then return "Locked follow-up",colors.amber end
    return "Recorded quest · verify offer",colors.muted
end
local function matches(s)
    local stamp=get(s,"levelingOfferIdentity")
    return stamp and stamp.owner==AT.char and stamp.guid==safe(UnitGUID,"player")
        and stamp.level==safe(UnitLevel,"player") and stamp.faction==safe(UnitFactionGroup,"player")
        and s.historyLoaded==true
end
-- Local zone browsing is passive. Do not promote static catalog entries into
-- current offers, and retain known locked steps in the selected quest chain.
function AT.GetLevelGuideLocalReviewRows(place,s)
    local rows,seen={},{}
    local function add(q)
        if id(q.id) and text(q.name) and not seen[q.id]
            and not (get(s.completed,q.id)==true and not q.held)
            and not get(s.hiddenQuestIDs,q.id) and not get(s.retiredPending,q.id) then
            seen[q.id]=true
            rows[#rows+1]=q
        end
    end
    if not (matches(s) and place and place.kind=="zone") then return rows end
    for _,q in ipairs(place.quests or {}) do
        if q.held and q.confirmed or q.availableHere or q.top10Eligible then add(q) end
    end
    for _,q in ipairs(place.lockedChains or {}) do if q.top10Eligible==true then add(q) end end
    for _,r in pairs(place.top10Catalog or {}) do
        if r.top10Eligible==true and id(r.min) and r.min<=s.level then
            -- Never claim a native phase from the passive catalog alone.
            add({id=r.id,name=r.name,level=r.level,min=r.min,locked=r.locked==true,
                top10Eligible=true,status="Recorded start"})
        end
    end
    table.sort(rows,function(a,b)
        local function priority(q) return q.held and q.confirmed and (q.status=="Turn in" and 1 or 2)
            or q.confirmed and q.status=="Pick up" and 3 or q.locked and 5 or 4 end
        local x,y=priority(a),priority(b)
        if x~=y then return x<y end
        if a.level~=b.level and id(a.level) and id(b.level) then return a.level<b.level end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
    end)
    return rows
end
local function nodeState(n)
    local s=n.status
    if s=="completed" then return "Completed",colors.green end
    if s=="ready" then return "CURRENT · Ready to turn in",colors.gold end
    if s=="in_progress" then return "CURRENT · In log",colors.gold end
    if s=="failed" then return "In log · Failed",colors.red end
    if s=="unavailable" then return "In log · Unavailable",colors.red end
    if s=="not_completed" then return "Upcoming / not completed",colors.muted end
    return "Progress unknown",colors.muted
end
local function rewardRef(n)
    local d=id(n.id) and get(AT.ForeverLevelGuideQuests,n.id)
    local r=id(n.id) and get(AT.ForeverLevelGuideEquipmentRewards,n.id)
    if not (d and r and d[9]==n.title and d[2]==n.level and r[2]==n.title
        and r[3]==d[1] and r[4]==d[2] and r[5]==d[3] and r[6]==d[4] and r[7]==d[5] and r[8]==d[8]
        and (r[1]==71619 or r[1]==71542 or r[1]==71139)) then return end
    return r,d
end
local function rewardXP(n,s,q)
    if q and q.id==n.id and q.name==n.title and q.level==n.level and q.confirmed
        and (q.held or q.status=="Pick up") and not (q.levelingPayoutDelay or q.levelingReputationDelay)
        and (id(q.exactXP) or q.exactXP==0 and q.levelingNoPayout) then return q.exactXP,"Reported XP" end
    local _,rawBuild=safe(GetBuildInfo)
    local build=tonumber(rawBuild)
    if build==71619 or build==71542 then
        local amount,quality=safe(AT.EstimateLevelGuideQuestRewardForBuild,n.id,s.level,n.title,n.level,build)
        if id(amount) or amount==0 then return amount,"Estimated XP · "..(text(quality) or "catalog") end
    end
end
function AT.CreateLevelGuideLocalReview(parent,theme)
    if not CreateFrame then return end
    local p=CreateFrame("Frame",nil,parent)
    p:SetAllPoints(parent);p:Hide()
    local function panel()
        local f=CreateFrame("Frame",nil,p);local bg=theme.fill(f,nil,{.085,.09,.095,1});bg:SetAllPoints()
        if f.SetClipsChildren then f:SetClipsChildren(true) end
        return f
    end
    local function label(parent,value,font,color)
        local f=theme.label(parent,font or "GameFontHighlightSmall",value,color or colors.ink)
        f:SetWordWrap(true);return f
    end
    local function box(f,parent,x,y,w,h)
        f:ClearAllPoints();f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetSize(w,h)
    end
    local function scroll(parent)
        local s=CreateFrame("ScrollFrame",nil,parent)
        local f=CreateFrame("Frame",nil,s);f:SetSize(1,1);s:SetScrollChild(f)
        theme.wheel(s,function(self,delta)
            self:SetVerticalScroll(math.max(0,math.min(math.max(0,f:GetHeight()-self:GetHeight()),self:GetVerticalScroll()-delta*48)))
        end)
        return s,f
    end
    p.head=label(p,"Local quest review","GameFontNormalHuge",colors.gold)
    p.sub=label(p,"",nil,colors.muted)
    p.left,p.right=panel(),panel()
    p.leftTitle=label(p.left,"QUESTS","GameFontNormal",colors.gold)
    p.leftCount=label(p.left,"",nil,colors.muted)
    p.rightTitle=label(p.right,"QUEST CHAIN / REWARDS / INFORMATION","GameFontNormal",colors.gold)
    p.listScroll,p.listContent=scroll(p.left)
    p.detailScroll,p.detailContent=scroll(p.right)
    p.listRows,p.detailWidgets={},{}
    local function listRow(i)
        local f=p.listRows[i];if f then return f end
        f=theme.button(p.listContent,"",180,42,0,0,function(self)
            if p:IsVisible() and self.record then p:Select(self.record.id) end
        end)
        f.caption:Hide()
        f.title=label(f,"","GameFontNormal")
        f.state=label(f,"")
        theme.wheel(f,function(_,delta)
            local s=p.listScroll;s:SetVerticalScroll(math.max(0,math.min(math.max(0,p.listContent:GetHeight()-s:GetHeight()),s:GetVerticalScroll()-delta*48)))
        end)
        p.listRows[i]=f;return f
    end
    function p:PaintList()
        if not self.leftW then return end
        for i,q in ipairs(self.rows or {}) do
            local f=listRow(i);f.record=q
            box(f,self.listContent,0,(i-1)*49,self.leftW-16,45)
            box(f.title,f,8,3,self.leftW-32,22)
            box(f.state,f,8,25,self.leftW-32,17)
            f.title:SetText((id(q.level) and "["..q.level.."] " or "")..q.name)
            local str,col=status(q);f.state:SetText(str);f.state:SetTextColor(unpack(col))
            f.bg:SetColorTexture(q.id==self.selected and .24 or .12,q.id==self.selected and .18 or .13,.14,1)
            f:Show()
        end
        for i=#(self.rows or {})+1,#self.listRows do self.listRows[i]:Hide();self.listRows[i].record=nil end
        self.listContent:SetSize(math.max(1,self.leftW-16),math.max(1,#(self.rows or {})*49))
        self.leftCount:SetText(("%d local quests"):format(#(self.rows or {})))
    end
    -- Reuse a bounded set of text rows, to avoid accumulating widgets while
    -- selection/quest event changes. All content is one vertical scroll.
    local function line(str,col,heading)
        p.drawIndex=p.drawIndex+1
        local f=p.detailWidgets[p.drawIndex]
        if not f then
            f=label(p.detailContent,"");p.detailWidgets[p.drawIndex]=f
        end
        f:SetText(str);f:SetTextColor(unpack(col or colors.ink))
        box(f,p.detailContent,0,p.detailY,p.rightW-20,heading and 25 or 20)
        local h=math.max(heading and 25 or 20,(safe(f.GetStringHeight,f) or 16)+5)
        f:SetHeight(h);f:Show()
        p.detailY=p.detailY+h
    end
    local requested={}
    local function itemName(i,budget)
        local name,_,_,_,_,_,_,_,_,icon=safe(C_Item and C_Item.GetItemInfo,i)
        if not name and budget.n>0 and not requested[i] and type(C_Item and C_Item.RequestLoadItemDataByID)=="function" then
            requested[i]=true;budget.n=budget.n-1;pcall(C_Item.RequestLoadItemDataByID,i)
        end
        return text(name) or ("Item #"..i.." (details unavailable)"),id(icon) and icon or nil
    end
    function p:PaintDetail()
        if not self.rightW then return end
        self.drawIndex,self.detailY=0,0
        local q=self.byID and self.byID[self.selected]
        if not q then line("Select a local quest.",colors.muted,true)
        else
            local s=self.snapshot
            local search=safe(AT.GetLevelGuideQuestSearchSnapshot)
            local chain=safe(AT.GetLevelGuideQuestSearchChain,q.id,search)
            local selected
            line("01  QUEST CHAIN  ·  "..q.name,colors.gold,true)
            if chain and type(chain.nodes)=="table" then
                local incoming,outgoing={},{}
                for _,e in ipairs(chain.edges or {}) do
                    incoming[e.to]=incoming[e.to] or {};table.insert(incoming[e.to],e)
                    outgoing[e.from]=(outgoing[e.from] or 0)+1
                end
                local indices,nodes={},{ }
                for i,n in ipairs(chain.nodes) do indices[n.id]=i;nodes[n.id]=n end
                local current=chain.currentQuestID and indices[chain.currentQuestID]
                line(current and ("Current recorded step: "..current.." / "..#chain.nodes)
                    or "No single current step verified. In-log steps are marked CURRENT.",colors.muted)
                if chain.chainCoverage~="connected" then
                    line(chain.chainCoverage=="partial" and "Partial recorded chain · some links are missing or ambiguous."
                        or "No verified chain links recorded.",colors.muted)
                end
                for i,n in ipairs(chain.nodes) do
                    if n.id==q.id and n.title==q.name then selected=n end
                    local name=text(n.title) or ("Quest #"..tostring(n.id))
                    local st,col=nodeState(n)
                    if n.status=="not_completed" then
                        local locked,alternatives=false,{}
                        for _,e in ipairs(incoming[n.id] or {}) do
                            local before=nodes[e.from] and nodes[e.from].status
                            if e.kind=="hard_all" and before and before~="completed" and before~="unknown" then locked=true end
                            if e.kind=="hard_any" and e.group then
                                local g=alternatives[e.group] or {can=true};alternatives[e.group]=g
                                if not before or before=="completed" or before=="unknown" then g.can=false end
                            end
                        end
                        -- A missing alternative means we cannot conclude that
                        -- every path is unavailable from the recorded set.
                        if #(chain.missingChoices or {})==0 then
                            for _,g in pairs(alternatives) do if g.can then locked=true end end
                        end
                        if locked then st,col="Locked · prerequisite not completed",colors.amber end
                    end
                    local lead=n.id==q.id and "SELECTED  " or ""
                    line(("%02d   %s%s%s"):format(i,lead,id(n.level) and "["..n.level.."] " or "",name),n.id==q.id and colors.gold or colors.ink)
                    line("       "..st,col)
                    local edges=incoming[n.id] or {}
                    for _,e in ipairs(edges) do
                        local kind=e.kind=="hard_all" and "Requires" or e.kind=="hard_any" and "Alternative prerequisite"
                            or "Recorded link (not a verified requirement)"
                        line("       "..kind.." · step "..tostring(indices[e.from] or "?"),colors.muted)
                    end
                    if (outgoing[n.id] or 0)>1 then line("       Branch point · multiple recorded successors",colors.muted) end
                end
                if #(chain.missingChoices or {})>0 then line("Some prerequisite alternatives are not identified.",colors.muted) end
            else line("No matching recorded chain found.",colors.muted) end
            local n=selected or {id=q.id,title=q.name,level=q.level}
            line(" ",colors.muted)
            line("02  QUEST REWARDS",colors.gold,true)
            local xp,xpLabel=rewardXP(n,s,q)
            line(xp~=nil and (xpLabel..": "..xp.." XP") or "XP reward unverified",xp~=nil and colors.ink or colors.muted)
            local r,d=rewardRef(n)
            if r then
                line(r[1]==71619 and "Current-build equipment reference" or ("Prior-build equipment reference ("..r[1]..") · verify"),colors.muted)
                if r[11] then line("Reward list is partial.",colors.muted) end
                local budget={n=8}
                local count=0
                for group=9,10 do for _,it in ipairs(r[group] or {}) do
                    if id(it[1]) and id(it[2]) then
                        local name,icon=itemName(it[1],budget)
                        line((icon and ("|T"..icon..":15|t  ") or "")..(group==10 and "Choice · " or "Fixed · ")..name..(it[2]>1 and " ×"..it[2] or ""),colors.ink)
                        count=count+1
                    end
                end end
                if count==0 then line(r[11] and "No verified equipment reward in partial reference." or "No equipment items in recorded rewards.",colors.muted) end
            else line("Equipment rewards not verified for this quest.",colors.muted) end
            line(" ",colors.muted)
            line("03  QUEST INFORMATION",colors.gold,true)
            local stat,col=status(q);line(stat,col)
            line("Quest #"..q.id..(id(q.level) and " · Level "..q.level or "")..(id(q.min) and " · Min "..q.min or ""),colors.ink)
            if selected and text(selected.zoneLabel) then line("Recorded area: "..selected.zoneLabel,colors.ink) end
            local giver=q.giver
            if giver and text(giver.name) then line("Starting contact: "..giver.name..(q.confirmed and "" or " (recorded, not confirmed)"),colors.ink)
            else
                local info=safe(AT.GetLevelGuideQuestSearchGivers,q.id,true,true)
                if info and type(info.options)=="table" and #info.options>0 then
                    for _,g in ipairs(info.options) do if text(g.name) then line("Recorded contact: "..g.name,colors.muted) end end
                else line("Starting contact not verified",colors.muted) end
            end
            if q.held and q.confirmed then
                local objectives=safe(C_QuestLog and C_QuestLog.GetQuestObjectives,q.id)
                if type(objectives)=="table" then
                    for _,o in ipairs(objectives) do if text(get(o,"text")) then
                        line((get(o,"finished")==true and "Complete · " or "Objective · ")..o.text,colors.ink)
                    end end
                end
            elseif d and type(d[10])=="table" then
                for _,o in ipairs(d[10]) do if id(o[3]) then
                    local what=o[1]==1 and "Creature" or o[1]==2 and "Item" or "Objective"
                    line(what.." #"..tostring(o[2] or "?").." ×"..o[3].." (recorded)",colors.muted)
                end end
            end
        end
        for i=self.drawIndex+1,#self.detailWidgets do self.detailWidgets[i]:Hide() end
        self.detailContent:SetSize(math.max(1,self.rightW-20),math.max(1,self.detailY))
        self.detailScroll:SetVerticalScroll(math.min(self.detailScroll:GetVerticalScroll(),math.max(0,self.detailY-self.detailScroll:GetHeight())))
    end
    function p:Select(i)
        if not (self.byID and self.byID[i] and matches(self.snapshot)) then return end
        self.selected=i;self.detailScroll:SetVerticalScroll(0);self:PaintList();self:PaintDetail()
    end
    function p:Refresh(s,place,wanted)
        self.snapshot=s
        local old=self.place
        self.place=place and place.id
        self.rows=AT.GetLevelGuideLocalReviewRows(place,s)
        self.byID={};for _,q in ipairs(self.rows) do self.byID[q.id]=q end
        if old~=self.place then self.selected=nil;self.listScroll:SetVerticalScroll(0);self.detailScroll:SetVerticalScroll(0) end
        self.selected=self.byID[self.selected] and self.selected or self.byID[wanted] and wanted or self.rows[1] and self.rows[1].id
        self.head:SetText(place and (place.name.." · Local quest review") or "Local quest review")
        self.sub:SetText(matches(s) and "Select a quest to inspect its full recorded chain, rewards and information."
            or "Waiting for the current character and quest history.")
        self:PaintList();self:PaintDetail()
    end
    function p:Layout(w,h)
        local usable=math.max(300,w-38);self.leftW=math.floor(usable*.37);self.rightW=usable-self.leftW
        local height=math.max(120,h-115)
        box(self.head,self,17,77,usable,24);box(self.sub,self,17,101,usable,20)
        box(self.left,self,17,127,self.leftW,height-20)
        box(self.right,self,25+self.leftW,127,self.rightW,height-20)
        box(self.leftTitle,self.left,8,6,self.leftW-16,22);box(self.leftCount,self.left,8,28,self.leftW-16,17)
        box(self.rightTitle,self.right,9,6,self.rightW-18,24)
        box(self.listScroll,self.left,8,50,self.leftW-16,height-76)
        box(self.detailScroll,self.right,10,35,self.rightW-20,height-61)
        self:PaintList();self:PaintDetail()
    end
    if p.RegisterEvent then
        for _,e in ipairs({"GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT"}) do pcall(p.RegisterEvent,p,e) end
        p:SetScript("OnEvent",function(self) if self:IsVisible() and matches(self.snapshot) then self:PaintDetail() end end)
    end
    return p
end
