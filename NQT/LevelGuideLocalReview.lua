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
    return "Possible quest",colors.muted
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
-- The local review may contain a confirmed native-held-only quest that
-- is intentionally absent from the prospective reward catalog. The selected
-- row and fresh current indexed native identity must both agree. Do not
-- convert a chain preview/locked follow-up into an eligible reward source.
local function heldRewardRef(q,s)
    if not (matches(s) and q and id(q.id) and text(q.name) and id(q.level)
        and q.held==true and q.confirmed==true
        and (q.status=="In log" or q.status=="Turn in")
        and not (q.journeyFailed or q.journeyUnavailable)
        and not get(s.hiddenQuestIDs,q.id) and not get(s.pendingAccepted,q.id)
        and not get(s.retiredPending,q.id) and type(s.completed)=="table"
        and plain(s.completed) and plain(s.completed[q.id]) and s.completed[q.id]~=true) then return end
    local r,d=safe(AT.GetCurrentHeldLevelGuideRewardRecord,q.id)
    if not (r and d and d[9]==q.name and d[2]==q.level and r[2]==q.name
        and r[4]==q.level and (q.min==nil or q.min==d[1])) then return end
    return r,d
end
local function rewardRef(n,s,q)
    local d=id(n.id) and get(AT.ForeverLevelGuideQuests,n.id)
    local r=id(n.id) and get(AT.ForeverLevelGuideEquipmentRewards,n.id)
    if not d and q and n.id==q.id and n.title==q.name and (n.level==nil or n.level==q.level) then
        local hr,hd=heldRewardRef(q,s)
        if hr and hd then return hr,hd,q.id end
    end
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
        if id(amount) or amount==0 then return amount,"Estimated XP" end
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
    p.left,p.right,p.map=panel(),panel(),panel()
    p.leftTitle=label(p.left,"QUESTS","GameFontNormal",colors.gold)
    p.leftCount=label(p.left,"",nil,colors.muted)
    p.rightTitle=label(p.right,"QUEST CHAIN / REWARDS / INFORMATION","GameFontNormal",colors.gold)
    p.listScroll,p.listContent=scroll(p.left)
    p.detailScroll,p.detailContent=scroll(p.right)
    p.listRows,p.detailWidgets,p.rewardSlots,p.chainCards={},{},{},{}
    p.mapTitle=label(p.map,"ZONE MAP","GameFontNormal",colors.gold)
    p.mapNote=label(p.map,"",nil,colors.muted)
    p.mapArt=CreateFrame("Frame",nil,p.map)
    if p.mapArt.SetClipsChildren then p.mapArt:SetClipsChildren(true) end
    p.mapEmpty=label(p.mapArt,"Map artwork unavailable.",nil,colors.muted)
    p.mapTiles,p.mapPins={},{}
    if AT.AttachLevelGuideAtlasCamera then AT.AttachLevelGuideAtlasCamera(p,p.mapArt,theme,function(self)self:PaintMap()end) end
    p.mapMinus=theme.button(p.map,"−",22,20,0,0,function()if p.ZoomAtlas then p:ZoomAtlas(-1) end end)
    p.mapPlus=theme.button(p.map,"+",22,20,0,0,function()if p.ZoomAtlas then p:ZoomAtlas(1) end end)
    local icons={quest="Interface\\GossipFrame\\AvailableQuestIcon",flight="Interface\\Minimap\\Tracking\\FlightMaster",
        inn="Interface\\Minimap\\Tracking\\Innkeeper",["item-area"]="Interface\\AddOns\\NQT\\LevelGuideItemPouch.tga"}
    local function closeTooltip(f)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(f) then GameTooltip:Hide() end
    end
    local function candidates(m)
        local out,seen={},{}
        for _,entry in ipairs(m.members or {m}) do
            for _,q in ipairs(entry.quests or {}) do
                if p.byID and p.byID[q.id] and p.byID[q.id].name==q.title and not seen[q.id] then
                    out[#out+1]=q.id;seen[q.id]=true
                end
            end
            if entry.kind=="item-area" and id(entry.questID) and p.byID and p.byID[entry.questID] and not seen[entry.questID] then
                out[#out+1]=entry.questID;seen[entry.questID]=true
            end
        end
        return out
    end
    local function pin()
        local f=CreateFrame("Button",nil,p.mapArt)
        f.circle=f:CreateTexture(nil,"ARTWORK");f.circle:SetAllPoints()
        f.circle:SetTexture("Interface\\AddOns\\NQT\\LevelGuideQuestCircle.tga")
        f.icon=f:CreateTexture(nil,"OVERLAY")
        f.count=label(f,"",nil,colors.ink)
        f:RegisterForClicks("LeftButtonUp")
        f:SetScript("OnEnter",function(self)
            if not (self.marker and matches(p.snapshot) and p:IsVisible() and GameTooltip) then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.marker.name or "Map location")
            for _,r in ipairs(safe(AT.GetSuggestedAtlasLocationLines,self.marker) or {}) do
                GameTooltip:AddLine(r.title.." · "..r.detail,.9,.9,.85,true)
            end
            local list=candidates(self.marker)
            if #list>0 then GameTooltip:AddLine(#list>1 and "Click to cycle local quests" or "Click to review this quest",1,.8,.4,true) end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave",closeTooltip);f:SetScript("OnHide",closeTooltip)
        theme.wheel(f,function(_,delta)if p.ZoomAtlas then p:ZoomAtlas(delta) end end)
        f:SetScript("OnClick",function(self)
            if not (self.marker and self:IsVisible() and p:IsVisible() and matches(p.snapshot)) then return end
            local list=candidates(self.marker)
            if #list>0 then
                local n=1
                for i,v in ipairs(list) do if p.selected==v then n=i%#list+1;break end end
                p:Select(list[n])
            end
        end)
        return f
    end
    function p:PaintMap()
        if not self.mapW then return end
        for _,f in ipairs(self.mapTiles) do f:Hide() end
        for _,f in ipairs(self.mapPins) do f.marker=nil;f:Hide() end
        local art=self.atlas and self.atlas.art
        local w,h=self.mapArt:GetWidth(),self.mapArt:GetHeight()
        if not (art and type(art.width)=="number" and art.width>0 and type(art.height)=="number" and art.height>0
            and type(art.tiles)=="table" and #art.tiles>0 and w>0 and h>0) then
            box(self.mapEmpty,self.mapArt,8,math.max(4,h/2-12),math.max(1,w-16),36)
            self.mapEmpty:Show();self.mapNote:SetText("Exact map locations are unavailable.");return
        end
        self.mapEmpty:Hide()
        local g=AT.GetLevelGuideAtlasView and AT.GetLevelGuideAtlasView(art,w,h,self.mapCamera)
        if not g then return end
        self.mapGeometry=g
        local scale,aw,ah,x0,y0=g.scale,g.aw,g.ah,g.x0,g.y0
        for i,t in ipairs(art.tiles) do
            local f=self.mapTiles[i]
            if not f then f=self.mapArt:CreateTexture(nil,"ARTWORK");self.mapTiles[i]=f end
            f:SetTexture(t.file)
            if f.SetDrawLayer then f:SetDrawLayer("ARTWORK",t.sublevel or 0) end
            if f.SetTexCoord then f:SetTexCoord(0,t.u or 1,0,t.v or 1) end
            box(f,self.mapArt,x0+t.x*scale,y0+t.y*scale,t.w*scale,t.h*scale);f:Show()
        end
        local markers=safe(AT.ClusterSuggestedAtlasDisplay,self.atlas,{quest=true,flight=true,inn=true,["item-area"]=true},aw,ah) or {}
        local n=0
        for _,m in ipairs(markers) do
            if icons[m.kind] and type(m.x)=="number" and m.x>=0 and m.x<=1 and type(m.y)=="number" and m.y>=0 and m.y<=1
                and x0+m.x*aw>=0 and x0+m.x*aw<=w and y0+m.y*ah>=0 and y0+m.y*ah<=h then
                n=n+1
                local f=self.mapPins[n] or pin();self.mapPins[n]=f;f.marker=m
                local selected=false
                for _,q in ipairs(candidates(m)) do if q==self.selected then selected=true end end
                local size=selected and 24 or 18
                box(f,self.mapArt,math.max(0,math.min(w-size,x0+m.x*aw-size/2)),math.max(0,math.min(h-size,y0+m.y*ah-size/2)),size,size)
                f.circle:SetShown(m.kind=="quest" or selected)
                if f.circle.SetVertexColor then f.circle:SetVertexColor(selected and .42 or 1,selected and 1 or .8,selected and .58 or .35) end
                local inset=m.kind=="quest" and 3 or 1
                box(f.icon,f,inset,inset,size-2*inset,size-2*inset);f.icon:SetTexture(icons[m.kind])
                local count=#candidates(m)
                f.count:SetText(count>1 and tostring(count) or "")
                box(f.count,f,size-10,size-12,12,12)
                f:Show()
            end
        end
        local c=self.atlas.coverage or {}
        self.mapNote:SetText(("%d quest sites · %d flight · %d inns"):format(c.questStartLocations or 0,c.flightMasters or 0,c.innkeepers or 0))
    end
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
    -- Requests belong to the currently displayed quest and character, never the
    -- full catalog. A refused or lost native request must not blacklist an item.
    local requested,shownRewardIDs={},{}
    local rewardScope,rewardOwner,retryReceipt,retryGeneration=nil,nil,nil,0
    local paintingRewards=false
    local function now()
        local t=safe(GetTime)
        return type(t)=="number" and t==t and t>=0 and t<math.huge and t or nil
    end
    local function resetRequests()
        requested,shownRewardIDs={},{}
        retryReceipt=nil;retryGeneration=retryGeneration+1
    end
    local function queueRewardRetry()
        if paintingRewards or not p:IsVisible() or not matches(p.snapshot) then return end
        local t=now()
        if not t or type(C_Timer and C_Timer.After)~="function" then return end
        if retryReceipt and t<retryReceipt.deadline then return end
        retryReceipt=nil
        local soon
        for i in pairs(shownRewardIDs) do
            local r=requested[i]
            if r and r.attempts<3 and type(r.provider)=="function" then
                local due=math.max(.05,(r.nextAt or t)-t)
                soon=not soon and due or math.min(soon,due)
            end
        end
        if not soon then return end
        retryGeneration=retryGeneration+1
        local receipt={generation=retryGeneration,deadline=t+soon+1}
        retryReceipt=receipt
        local scheduling=true
        local ok,answer=pcall(C_Timer.After,soon,function()
            if retryReceipt~=receipt or receipt.generation~=retryGeneration then return end
            retryReceipt=nil
            if scheduling or not p:IsVisible() or not matches(p.snapshot) then return end
            p:PaintDetail()
        end)
        scheduling=false
        if not ok or not plain(answer) or answer==false then
            if retryReceipt==receipt then retryReceipt=nil end
        end
    end
    local function itemInfo(i,budget)
        local name,link,quality,_,_,_,_,_,_,icon=safe(C_Item and C_Item.GetItemInfo,i)
        local linkID=type(link)=="string" and tonumber(link:match("|Hitem:(%d+):") or link:match("|Hitem:(%d+)|h"))
        if linkID and linkID~=i then name,link,quality,icon=nil,nil,nil,nil
        elseif linkID~=i then link=nil end
        shownRewardIDs[i]=true
        local ready=text(name) and link
        if ready then requested[i]=nil
        else
            local t=now()
            local provider=C_Item and C_Item.RequestLoadItemDataByID
            local r=requested[i]
            if r and r.provider~=provider then requested[i]=nil;r=nil end
            if not r then r={attempts=0,provider=provider};requested[i]=r end
            if p:IsVisible() and matches(p.snapshot) and budget.n>0 and r.attempts<3
                and (not t or not r.nextAt or t>=r.nextAt) and type(provider)=="function" then
                r.attempts=r.attempts+1
                budget.n=budget.n-1
                -- Account before calling native code: synchronous delivery cannot
                -- recursively issue another request or repeat the same paint.
                r.nextAt=t and t+({.35,1.0,2.0})[r.attempts] or nil
                pcall(provider,i)
            end
        end
        if not id(icon) then
            local found,_,_,_,image=safe(C_Item and C_Item.GetItemInfoInstant,i)
            if found==i and id(image) then icon=image end
        end
        return text(name) or ("Item #"..i.." (details unavailable)"),id(icon) and icon or nil,link,quality
    end
    local function rewardSlot()
        local f=CreateFrame("Button",nil,p.detailContent)
        local bg=theme.fill(f,nil,{.14,.13,.10,1});bg:SetAllPoints()
        f.icon=f:CreateTexture(nil,"ARTWORK")
        f.count=label(f,"",nil,colors.ink)
        f.name=label(f,"","GameFontNormal",colors.gold)
        f:SetScript("OnEnter",function(self)
            if not (self.reward and p:IsVisible() and self:IsVisible() and matches(p.snapshot) and GameTooltip) then return end
            local r=self.reward
            if r.heldQuestID then
                local q=p.byID and p.byID[p.selected]
                local hr=q and q.id==r.heldQuestID and heldRewardRef(q,p.snapshot)
                if not hr then
                    closeTooltip(self)
                    if not paintingRewards then p:PaintDetail() end
                    return
                end
            end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            if r.link and GameTooltip.SetHyperlink then
                GameTooltip:SetHyperlink(r.link)
            else
                GameTooltip:SetText(r.name)
                GameTooltip:AddLine("Quest reward item #"..r.id.." · item details unavailable.",.85,.85,.85,true)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave",closeTooltip);f:SetScript("OnHide",closeTooltip)
        return f
    end
    local function rewards(items,choice,budget,heldQuestID)
        local entries={}
        for _,r in ipairs(items or {}) do if id(r[1]) and id(r[2]) then entries[#entries+1]=r end end
        if #entries==0 then return 0 end
        line(choice and "Choose one reward:" or "You will receive:",colors.gold)
        local cols=p.rightW>=395 and 2 or 1
        local gap=5;local width=math.floor((p.rightW-20-gap*(cols-1))/cols)
        for i,r in ipairs(entries) do
            p.rewardIndex=p.rewardIndex+1
            local f=p.rewardSlots[p.rewardIndex] or rewardSlot();p.rewardSlots[p.rewardIndex]=f
            local name,icon,link,quality=itemInfo(r[1],budget)
            local previous=f.reward
            if previous and (previous.id~=r[1] or previous.heldQuestID~=heldQuestID) then closeTooltip(f) end
            f.reward={id=r[1],link=link,name=name,heldQuestID=heldQuestID}
            local col=(i-1)%cols;local row=math.floor((i-1)/cols)
            box(f,p.detailContent,col*(width+gap),p.detailY+row*46,width,42)
            box(f.icon,f,3,3,36,36);f.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            box(f.count,f,19,24,18,17);f.count:SetText(r[2]>1 and tostring(r[2]) or "")
            box(f.name,f,44,3,width-47,36);f.name:SetText(name)
            local qc=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
            f.name:SetTextColor(qc and qc.r or .96,qc and qc.g or .9,qc and qc.b or .72)
            f:Show()
            if previous and previous.id==r[1] and previous.link~=link and GameTooltip
                and GameTooltip.IsOwned and GameTooltip:IsOwned(f) then
                local onEnter=f.GetScript and f:GetScript("OnEnter")
                if onEnter then onEnter(f) end
            end
        end
        p.detailY=p.detailY+math.ceil(#entries/cols)*46
        return #entries
    end
    local function chainCard(i,n,name,st,col,selected,details)
        p.chainIndex=p.chainIndex+1
        local f=p.chainCards[p.chainIndex]
        if not f then
            f=CreateFrame("Frame",nil,p.detailContent)
            f.bg=theme.fill(f,nil,{.12,.13,.15,1});f.bg:SetAllPoints()
            f.edge=f:CreateTexture(nil,"ARTWORK")
            f.connector=f:CreateTexture(nil,"ARTWORK")
            f.num=label(f,"","GameFontNormal",colors.gold)
            f.title=label(f,"","GameFontNormal",colors.ink)
            f.state=label(f,"",nil,colors.muted)
            f.links=label(f,"",nil,colors.muted)
            p.chainCards[p.chainIndex]=f
        end
        local width=math.max(1,p.rightW-20)
        local chosen=n.status=="ready" or n.status=="in_progress"
        local h=details~="" and 72 or 51
        box(f,p.detailContent,0,p.detailY,width,h)
        f.bg:SetColorTexture(chosen and .24 or .12,chosen and .19 or .13,chosen and .09 or .15,1)
        box(f.edge,f,0,0,3,h);f.edge:SetColorTexture(unpack(col))
        box(f.connector,f,18,h,2,9);f.connector:SetColorTexture(.55,.48,.32,1)
        f.connector:SetShown(i>0)
        box(f.num,f,7,6,25,22);f.num:SetText(("%02d"):format(i))
        box(f.title,f,36,4,width-40,23);f.title:SetText((selected and "SELECTED · " or "")..name)
        box(f.state,f,36,26,width-40,20);f.state:SetText(st);f.state:SetTextColor(unpack(col))
        box(f.links,f,36,44,width-40,26);f.links:SetText(details);f.links:SetShown(details~="")
        if details~="" then
            local actual=safe(f.links.GetStringHeight,f.links) or 26
            h=math.max(h,46+actual+4);f:SetHeight(h);f.edge:SetHeight(h);box(f.connector,f,18,h,2,9)
        end
        f:Show();p.detailY=p.detailY+h+9
        return f
    end
    function p:PaintDetail()
        if not self.rightW or paintingRewards then return end
        paintingRewards=true
        if rewardScope~=self.selected or rewardOwner~=AT.char or not matches(self.snapshot) then
            rewardScope,rewardOwner=self.selected,AT.char;resetRequests()
        end
        shownRewardIDs={}
        self.drawIndex,self.detailY,self.chainIndex,self.rewardIndex=0,0,0,0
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
                line(current and ("Current quest: "..current.." / "..#chain.nodes)
                    or "Current step unknown. Active quests are marked CURRENT.",colors.muted)
                if chain.chainCoverage~="connected" then
                    line(chain.chainCoverage=="partial" and "Partial quest chain · some steps are missing."
                        or "No linked quests available.",colors.muted)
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
                    local details={}
                    for _,e in ipairs(incoming[n.id] or {}) do
                        local kind=e.kind=="hard_all" and "Requires" or e.kind=="hard_any" and "Alternative prerequisite"
                            or "Story link"
                        details[#details+1]=kind.." "..tostring(indices[e.from] or "?")
                    end
                    if (outgoing[n.id] or 0)>1 then details[#details+1]="Branch point" end
                    local card=chainCard(i,n,(id(n.level) and "["..n.level.."] " or "")..name,st,col,n.id==q.id,table.concat(details," · "))
                    -- Only a recorded, unambiguous single sequential edge receives a connector.
                    local nextNode=chain.nodes[i+1]
                    local linked=false
                    if nextNode and outgoing[n.id]==1 then
                        local links=incoming[nextNode.id] or {}
                        linked=#links==1 and links[1].from==n.id
                    end
                    card.connector:SetShown(linked)
                end
                if #(chain.missingChoices or {})>0 then line("Some prerequisite alternatives are not identified.",colors.muted) end
            else line("No linked quests available.",colors.muted) end
            local n=selected or {id=q.id,title=q.name,level=q.level}
            line(" ",colors.muted)
            line("02  QUEST REWARDS",colors.gold,true)
            local xp,xpLabel=rewardXP(n,s,q)
            line(xp~=nil and (xpLabel..": "..xp.." XP") or "XP reward unavailable",xp~=nil and colors.ink or colors.muted)
            local r,d,heldQuestID=rewardRef(n,s,q)
            if r then
                line(r[1]==71619 and "Quest item rewards" or ("Earlier item reward list ("..r[1]..") · may differ"),colors.muted)
                if r[11] then line("Reward list is partial.",colors.muted) end
                local budget={n=8}
                local count=rewards(r[9],false,budget,heldQuestID)+rewards(r[10],true,budget,heldQuestID)
                if count==0 then line(r[11] and "Item reward list incomplete." or "No item rewards listed.",colors.muted) end
            else line("Item rewards unavailable.",colors.muted) end
            line(" ",colors.muted)
            line("03  QUEST INFORMATION",colors.gold,true)
            local stat,col=status(q);line(stat,col)
            line("Quest #"..q.id..(id(q.level) and " · Level "..q.level or "")..(id(q.min) and " · Min "..q.min or ""),colors.ink)
            if selected and text(selected.zoneLabel) then line("Quest area: "..selected.zoneLabel,colors.ink) end
            local giver=q.giver
            if giver and text(giver.name) then line("Starting contact: "..giver.name..(q.confirmed and "" or " (availability varies)"),colors.ink)
            else
                local info=safe(AT.GetLevelGuideQuestSearchGivers,q.id,true,true)
                if info and type(info.options)=="table" and #info.options>0 then
                    for _,g in ipairs(info.options) do if text(g.name) then line("Quest contact: "..g.name,colors.muted) end end
                else line("Starting contact unavailable",colors.muted) end
            end
            if q.held and q.confirmed then
                local objectives=safe(C_QuestLog and C_QuestLog.GetQuestObjectives,q.id)
                if type(objectives)=="table" then
                    for _,o in ipairs(objectives) do if text(get(o,"text")) then
                        line((get(o,"finished")==true and "Complete · " or "Objective · ")..o.text,colors.ink)
                    end end
                    local instruction=safe(AT.GetCurrentHeldLevelGuideManualInstruction,q.id,objectives)
                    if text(instruction) then line("Objective · "..instruction,colors.ink) end
                end
            elseif d and type(d[10])=="table" then
                for _,o in ipairs(d[10]) do if id(o[3]) then
                    local what=o[1]==1 and "Creature" or o[1]==2 and "Item" or "Objective"
                    line(what.." #"..tostring(o[2] or "?").." ×"..o[3].." (estimated)",colors.muted)
                end end
            end
        end
        for i=self.drawIndex+1,#self.detailWidgets do self.detailWidgets[i]:Hide() end
        for i=self.rewardIndex+1,#self.rewardSlots do self.rewardSlots[i].reward=nil;self.rewardSlots[i]:Hide() end
        for i=self.chainIndex+1,#self.chainCards do self.chainCards[i]:Hide() end
        self.detailContent:SetSize(math.max(1,self.rightW-20),math.max(1,self.detailY))
        self.detailScroll:SetVerticalScroll(math.min(self.detailScroll:GetVerticalScroll(),math.max(0,self.detailY-self.detailScroll:GetHeight())))
        paintingRewards=false
        for i in pairs(requested) do if not shownRewardIDs[i] then requested[i]=nil end end
        queueRewardRetry()
    end
    function p:Select(i)
        if not (self.byID and self.byID[i] and matches(self.snapshot)) then return end
        self.selected=i;self.detailScroll:SetVerticalScroll(0);self:PaintList();self:PaintDetail();self:PaintMap()
    end
    function p:Refresh(s,place,wanted)
        if self.snapshot~=s or self.atlasPlace~=place then
            if (not self.atlasPlace or not place or self.atlasPlace.id~=place.id) and self.ResetAtlasCamera then self:ResetAtlasCamera() end
            self.atlas=matches(s) and place and safe(AT.BuildSuggestedLevelingAtlas,place,s) or nil
            self.atlasPlace=place
        elseif self.atlas and AT.RefreshLevelGuideAtlasArtwork and matches(s) then
            safe(AT.RefreshLevelGuideAtlasArtwork,self.atlas)
        end
        self.snapshot=s
        local old=self.place
        self.place=place and place.id
        self.rows=AT.GetLevelGuideLocalReviewRows(place,s)
        self.byID={};for _,q in ipairs(self.rows) do self.byID[q.id]=q end
        if old~=self.place then self.selected=nil;self.listScroll:SetVerticalScroll(0);self.detailScroll:SetVerticalScroll(0) end
        self.selected=self.byID[self.selected] and self.selected or self.byID[wanted] and wanted or self.rows[1] and self.rows[1].id
        self.head:SetText(place and (place.name.." · Local quest review") or "Local quest review")
        self.sub:SetText(matches(s) and "Select a quest to view its chain, rewards and details."
            or "Waiting for the current character and quest history.")
        if self.layoutW then self:Layout(self.layoutW,self.layoutH) else self:PaintList();self:PaintDetail();self:PaintMap() end
    end
    function p:Layout(w,h)
        self.layoutW,self.layoutH=w,h
        local usable=math.max(300,w-42)
        local height=math.max(120,h-147)
        local wide=usable>=820
        self.leftW=math.floor(usable*(wide and .25 or .42))
        local art=self.atlas and self.atlas.art
        local ratio=art and type(art.width)=="number" and type(art.height)=="number" and art.height>0 and art.width/art.height or 1.5
        self.mapW=wide and math.max(math.floor(usable*.30),math.min(usable-self.leftW-255,math.floor((height-64)*ratio+10))) or self.leftW
        self.rightW=wide and usable-self.leftW-self.mapW or usable-self.leftW
        local mapH=wide and math.min(height,math.floor((self.mapW-10)/ratio+64))
            or math.min(math.floor(height*.60),math.floor((self.mapW-10)/ratio+64))
        local listH=wide and height or height-8-mapH
        local artW=math.min(self.mapW-10,math.max(1,mapH-64)*ratio)
        local artH=math.max(1,artW/ratio)
        box(self.head,self,17,77,usable,24);box(self.sub,self,17,101,usable,20)
        box(self.left,self,17,127,self.leftW,listH)
        box(self.map,self,wide and 25+self.leftW or 17,wide and 127 or 135+listH,self.mapW,mapH)
        box(self.right,self,wide and 33+self.leftW+self.mapW or 25+self.leftW,127,self.rightW,height)
        box(self.leftTitle,self.left,8,6,self.leftW-16,22);box(self.leftCount,self.left,8,28,self.leftW-16,17)
        box(self.rightTitle,self.right,9,6,self.rightW-18,24)
        box(self.listScroll,self.left,8,50,self.leftW-16,math.max(1,listH-56))
        box(self.detailScroll,self.right,10,35,self.rightW-20,math.max(1,height-41))
        box(self.mapTitle,self.map,8,6,self.mapW-68,21)
        box(self.mapMinus,self.map,self.mapW-54,5,22,20);box(self.mapPlus,self.map,self.mapW-28,5,22,20)
        box(self.mapArt,self.map,5+(self.mapW-10-artW)/2,31,artW,artH)
        box(self.mapNote,self.map,8,math.max(31,mapH-29),self.mapW-16,28)
        self:PaintList();self:PaintDetail();self:PaintMap()
    end
    if p.RegisterEvent then
        p:SetScript("OnEvent",function(self,_,i,success)
            if paintingRewards or not id(i) or not shownRewardIDs[i] or not requested[i]
                or not self:IsVisible() or not matches(self.snapshot) then return end
            if plain(success) and success==true then self:PaintDetail()
            else queueRewardRetry() end
        end)
    end
    p:SetScript("OnShow",function(self)
        pcall(self.RegisterEvent,self,"GET_ITEM_INFO_RECEIVED")
        pcall(self.RegisterEvent,self,"ITEM_DATA_LOAD_RESULT")
        if matches(self.snapshot) then self:PaintDetail() end
    end)
    p:SetScript("OnHide",function(self)
        pcall(self.UnregisterEvent,self,"GET_ITEM_INFO_RECEIVED")
        pcall(self.UnregisterEvent,self,"ITEM_DATA_LOAD_RESULT")
        resetRequests()
        for _,f in ipairs(self.rewardSlots) do closeTooltip(f) end
    end)
    return p
end
