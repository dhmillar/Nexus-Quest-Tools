-- Read-only graphical overview for the Level Guide. The itinerary remains
-- the sole owner of route/quest controls; this surface does not track,
-- accept, move, open a quest menu, or select a reward.
local _,AT=...
local gold,mint,blue,ink,muted={1,.79,.39,1},{.48,.88,.73,1},{.60,.78,1,1},{.97,.94,.86,1},{.67,.73,.75,1}
local panel,deep,light={.078,.087,.10,1},{.045,.05,.06,1},{.115,.13,.15,1}
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(a)) then return a,b end
end
local function number(n) return type(n)=="number" and n==n and n>=0 and n<1e12 end
local function fmt(n)
    if not number(n) then return "Unknown" end
    return (tostring(math.floor(n+.5)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function shortXP(g)
    if not g or g.known==0 and g.count>0 then return "Unknown" end
    return fmt(g.xp)..(g.unknown>0 and "+" or "")
end
local function time(g)
    if not g or g.timed==0 then return "Unknown" end
    local m=math.ceil(g.minutes)
    return (m>=60 and ("%dh %02dm"):format(math.floor(m/60),m%60) or (m.."m"))..(g.count>g.timed and "+" or "")
end
local function clean(v)
    return type(v)=="string" and not v:find("[%z\1-\31|]") and v or nil
end
local kindIcon={quest="Interface\\GossipFrame\\AvailableQuestIcon",
    flight="Interface\\Minimap\\Tracking\\FlightMaster",inn="Interface\\Icons\\INV_Misc_Rune_01",
    ["item-area"]="Interface\\Icons\\INV_Misc_Bag_10"}
local kindColor={quest=gold,flight=blue,inn=mint,["item-area"]={.95,.69,.91,1}}
local kindTitle={quest="Quest starts",flight="Flight masters",inn="Inns",["item-area"]="Item areas"}
local function validContext(s)
    local t=s and s.levelingOfferIdentity
    return t and t.owner==AT.char and t.guid and t.guid==safe(UnitGUID,"player")
        and t.level==s.level and t.level==safe(UnitLevel,"player") and t.faction==safe(UnitFactionGroup,"player")
end
function AT.CreateSuggestedLevelingDashboard(parent,theme,showSteps)
    local d=CreateFrame("Frame",nil,parent)
    d:SetFrameLevel(parent:GetFrameLevel()+12);d:EnableMouse(true);d:Hide()
    local function box(o,p,x,y,w,h)
        o:ClearAllPoints();o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);o:SetSize(math.max(1,w),math.max(1,h))
    end
    local function text(p,color,size,wrap)
        local f=theme.label(p,"GameFontHighlight","",color)
        local font,_,flags=safe(f.GetFont,f)
        if font and f.SetFont then f:SetFont(font,size,flags) end
        f:SetWordWrap(wrap==true)
        if f.SetJustifyV then f:SetJustifyV("TOP") end
        return f
    end
    local function fill(p,c,layer) return theme.fill(p,layer or "BACKGROUND",c) end
    local function lab(o,p,x,y,w,h,v)
        box(o,p,x,y,w,h);o:SetText(v or "")
    end
    fill(d,deep):SetAllPoints()
    d.head=fill(d,panel);d.accent=fill(d,gold,"ARTWORK")
    d.heading=text(d,ink,24);d.subtitle=text(d,muted,12)
    d.steps=theme.button(d,"Quest steps  >",112,24,0,0,function()
        if d:IsShown() and validContext(d.snapshot) then showSteps() end
    end)
    d.metrics={}
    for i=1,5 do
        local f=CreateFrame("Frame",nil,d)
        f.bg=fill(f,light);f.bg:SetAllPoints()
        f.line=fill(f,i==1 and gold or (i==2 and mint or i==3 and blue or gold),"ARTWORK")
        f.value=text(f,i==1 and gold or ink,20)
        f.label=text(f,muted,11)
        f.note=text(f,muted,11)
        d.metrics[i]=f
    end
    d.mapPanel=CreateFrame("Frame",nil,d);fill(d.mapPanel,panel):SetAllPoints()
    d.mapTitle=text(d.mapPanel,ink,15)
    d.legend={}
    d.filters={quest=true,flight=true,inn=true,["item-area"]=true}
    d.mapFrame=CreateFrame("Frame",nil,d.mapPanel)
    d.mapFrame:EnableMouse(true)
    if d.mapFrame.SetClipsChildren then d.mapFrame:SetClipsChildren(true) end
    fill(d.mapFrame,{.025,.029,.034,1}):SetAllPoints()
    d.tiles={};d.pins={}
    d.noMap=text(d.mapFrame,muted,13,true);d.noMap:SetJustifyH("CENTER")
    d.mapNote=text(d.mapPanel,muted,11,true)
    d.mapSummary=text(d.mapPanel,mint,12)
    d.rewardPanel=CreateFrame("Frame",nil,d);fill(d.rewardPanel,panel):SetAllPoints()
    d.rewardTitle=text(d.rewardPanel,ink,16)
    d.rewardSubtitle=text(d.rewardPanel,muted,11,true)
    d.rewardCoverage=text(d.rewardPanel,muted,11,true)
    d.rewardRows={}
    d.rewardPage=1
    local function tooltipHide(o)
        if GameTooltip and safe(GameTooltip.IsOwned,GameTooltip,o)==true then GameTooltip:Hide() end
    end
    local function markerTooltip(btn)
        local m=btn.marker
        if not m or not validContext(d.snapshot) or not GameTooltip then return end
        GameTooltip:SetOwner(btn,"ANCHOR_CURSOR")
        GameTooltip:SetText(clean(m.name) or kindTitle[m.kind] or "Map location")
        GameTooltip:AddLine(("%.1f, %.1f"):format(100*m.x,100*m.y),.76,.83,.88)
        if m.members then
            for _,member in ipairs(m.members) do
                GameTooltip:AddLine((kindTitle[member.kind] or "Location").." · "..(clean(member.name) or "Recorded site"),1,.83,.52,true)
                for _,q in ipairs(member.quests or {}) do
                    if clean(q.title) then GameTooltip:AddLine("  "..(q.status=="confirmed" and "Available · " or q.status=="held" and "In log · " or q.status=="locked" and "Follow-up · " or "Catalog · ")..q.title,.84,.88,.92,true) end
                end
            end
        elseif m.kind=="quest" then
            for _,q in ipairs(m.quests or {}) do
                local title=clean(q.title)
                if title then GameTooltip:AddLine((q.status=="confirmed" and "Available · " or q.status=="held" and "In log · " or q.status=="locked" and "Follow-up · " or "Catalog · ")..title,1,.83,.52,true) end
            end
        elseif m.kind=="item-area" then GameTooltip:AddLine("Recorded item-source area; not an exact pickup point.",.95,.76,.55,true)
        elseif m.factionStatus then GameTooltip:AddLine(clean(m.factionStatus) or "Faction-compatible location",.73,.87,.79,true) end
        if m.source then GameTooltip:AddLine("Source: "..(clean(m.source) or "Recorded location"),.67,.73,.75,true) end
        GameTooltip:Show()
    end
    local function pin()
        local f=CreateFrame("Button",nil,d.mapFrame)
        f:SetFrameLevel(d.mapFrame:GetFrameLevel()+4)
        f.border=fill(f,gold,"BORDER");f.border:SetAllPoints()
        f.bg=fill(f,deep,"ARTWORK");box(f.bg,f,1,1,16,16)
        f.icon=f:CreateTexture(nil,"OVERLAY")
        box(f.icon,f,2,2,14,14)
        f.count=text(f,ink,9);f.count:SetJustifyH("RIGHT")
        f:SetScript("OnEnter",markerTooltip);f:SetScript("OnLeave",tooltipHide)
        f:SetScript("OnHide",tooltipHide)
        f:RegisterForClicks("LeftButtonUp")
        f:SetScript("OnClick",function(btn)
            if btn.marker and validContext(d.snapshot) and d:IsShown() then markerTooltip(btn) end
        end)
        return f
    end
    function d:DrawMap()
        local atlas=self.atlas
        for _,t in ipairs(self.tiles) do t:Hide() end
        for _,p in ipairs(self.pins) do p.marker=nil;p:Hide() end
        local art=atlas and atlas.art
        if not (art and number(art.width) and art.width>0 and number(art.height) and art.height>0 and type(art.tiles)=="table" and #art.tiles>0) then
            lab(self.noMap,self.mapFrame,8,math.max(6,self.mapFrame:GetHeight()/2-20),self.mapFrame:GetWidth()-16,45,"Map art unavailable\nExact locations are not plotted on a blank chart.")
            self.noMap:Show();return
        end
        self.noMap:Hide()
        local mw,mh=self.mapFrame:GetWidth(),self.mapFrame:GetHeight()
        local scale=math.min(mw/art.width,mh/art.height)
        local aw,ah=art.width*scale,art.height*scale
        local x0,y0=(mw-aw)/2,(mh-ah)/2
        for i,tile in ipairs(art.tiles) do
            local t=self.tiles[i]
            if not t then t=self.mapFrame:CreateTexture(nil,"ARTWORK");self.tiles[i]=t end
            t:SetTexture(tile.file)
            if t.SetTexCoord then t:SetTexCoord(0,tile.u or 1,0,tile.v or 1) end
            box(t,self.mapFrame,x0+tile.x*scale,y0+tile.y*scale,tile.w*scale,tile.h*scale);t:Show()
        end
        local markers={}
        if atlas.markerClusters then
            for _,c in ipairs(atlas.markerClusters) do
                local visible={}
                for _,m in ipairs(c.members or {}) do if self.filters[m.kind] then visible[#visible+1]=m end end
                if #visible==1 then markers[#markers+1]=visible[1]
                elseif #visible>1 then
                    local first=visible[1]
                    markers[#markers+1]={kind=first.kind,x=c.x,y=c.y,name="Shared map location",members=visible}
                end
            end
        else
            for _,m in ipairs(atlas.markers or {}) do markers[#markers+1]=m end
        end
        for _,m in ipairs(atlas.itemStartAreas or {}) do markers[#markers+1]=m end
        local n=0
        for _,m in ipairs(markers) do
            if self.filters[m.kind] and number(m.x) and m.x<=1 and number(m.y) and m.y<=1 then
                n=n+1
                local f=self.pins[n] or pin();self.pins[n]=f
                f.marker=m
                local size=m.kind=="item-area" and 14 or 18
                local x,y=x0+m.x*aw-size/2,y0+m.y*ah-size/2
                box(f,self.mapFrame,math.max(0,math.min(mw-size,x)),math.max(0,math.min(mh-size,y)),size,size)
                f.border:SetColorTexture(unpack(kindColor[m.kind] or gold))
                box(f.bg,f,1,1,size-2,size-2);box(f.icon,f,2,2,size-4,size-4);f.icon:SetTexture(kindIcon[m.kind])
                if f.icon.SetAlpha then f.icon:SetAlpha(m.kind=="quest" and m.status~="confirmed" and .68 or 1) end
                local c=m.members and #m.members or m.kind=="quest" and #(m.quests or {}) or 0
                box(f.count,f,size-10,size-10,10,10)
                f.count:SetText(c>1 and tostring(c) or "");f.count:SetShown(c>1)
                f:Show()
            end
        end
    end
    local order={"quest","flight","inn","item-area"}
    local shortKind={quest="Quests",flight="Flights",inn="Inns",["item-area"]="Items"}
    for _,k in ipairs(order) do
        local key=k
        local b=theme.button(d.mapPanel,kindTitle[k],88,20,0,0,function()
            if d:IsShown() and validContext(d.snapshot) then
                d.filters[key]=not d.filters[key];d:LayoutLegend();d:DrawMap()
            end
        end)
        b.ico=b:CreateTexture(nil,"ARTWORK");b.ico:SetTexture(kindIcon[k])
        b:SetScript("OnEnter",function(btn)
            if not (d:IsShown() and validContext(d.snapshot) and GameTooltip and d.atlas) then return end
            GameTooltip:SetOwner(btn,"ANCHOR_CURSOR");GameTooltip:SetText(kindTitle[key])
            local list=key=="item-area" and d.atlas.itemStartAreas or d.atlas.markers
            for _,m in ipairs(list or {}) do
                if m.kind==key then
                    GameTooltip:AddLine(("%s · %.1f, %.1f"):format(clean(m.name) or "Recorded location",m.x*100,m.y*100),.83,.88,.92,true)
                end
            end
            GameTooltip:AddLine(d.filters[key] and "Click to hide this marker type" or "Click to show this marker type",.95,.8,.48,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",tooltipHide);b:HookScript("OnHide",tooltipHide)
        d.legend[k]=b
    end
    function d:LayoutLegend()
        local width=self.mapPanel:GetWidth()
        local bw=math.floor((width-24)/4)
        for i,k in ipairs(order) do
            local b=self.legend[k]
            box(b,self.mapPanel,8+(i-1)*(bw+2),29,bw,24)
            box(b.ico,b,4,4,16,16)
            b.caption:ClearAllPoints();b.caption:SetPoint("LEFT",b,"LEFT",23,0);b.caption:SetWidth(math.max(1,bw-25))
            b.caption:SetText(shortKind[k]);b.caption:SetTextColor(unpack(self.filters[k] and kindColor[k] or muted))
            if b.bg and b.bg.SetColorTexture then b.bg:SetColorTexture(unpack(self.filters[k] and light or deep)) end
            b:Show()
        end
    end
    local function rewardTip(f)
        local r=f.reward
        if not (r and GameTooltip and validContext(d.snapshot)) then return end
        GameTooltip:SetOwner(f,"ANCHOR_CURSOR")
        -- Never call SetHyperlink for an unverified item link.
        if type(r.itemLink)=="string" and r.itemLink:find("|Hitem:",1,true) and GameTooltip.SetHyperlink then
            GameTooltip:SetHyperlink(r.itemLink)
        else GameTooltip:SetText(clean(r.itemName) or "Quest reward") end
        GameTooltip:AddLine(clean(r.questName) or ("Quest "..tostring(r.questID)),1,.83,.52,true)
        if clean(r.detail) then GameTooltip:AddLine(r.detail,.55,.9,.74,true) end
        if clean(r.sourceLabel) then GameTooltip:AddLine(r.sourceLabel,.73,.78,.82,true) end
        GameTooltip:Show()
    end
    function d:PaintRewards()
        local p=self.rewardPanel
        local rows=self.rewards or {}
        local coverage=self.rewardCoverageData or {}
        local count=math.max(1,math.floor((p:GetHeight()-100)/62))
        local pages=math.max(1,math.ceil(#rows/count))
        self.rewardPage=math.max(1,math.min(self.rewardPage,pages))
        for i=1,math.max(count,#self.rewardRows) do
            local f=self.rewardRows[i]
            if not f then
                f=CreateFrame("Frame",nil,p);f:EnableMouse(true)
                f.bg=fill(f,light);f.bg:SetAllPoints()
                f.edge=fill(f,mint,"ARTWORK")
                f.icon=f:CreateTexture(nil,"ARTWORK")
                f.name=text(f,ink,14);f.quest=text(f,gold,11);f.delta=text(f,mint,11);f.source=text(f,muted,10)
                f:SetScript("OnEnter",rewardTip);f:SetScript("OnLeave",tooltipHide);f:SetScript("OnHide",tooltipHide)
                self.rewardRows[i]=f
            end
            local e=i<=count and rows[(self.rewardPage-1)*count+i]
            f.reward=e
            if e then
                local width=p:GetWidth()-16
                box(f,p,8,48+(i-1)*62,width,58)
                box(f.edge,f,0,0,2,58)
                box(f.icon,f,7,8,35,35);f.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                lab(f.name,f,49,5,width-54,16,clean(e.itemName) or "Quest reward")
                lab(f.quest,f,49,21,width-54,14,clean(e.questName) or "Quest")
                lab(f.delta,f,49,35,width-54,13,clean(e.detail) or clean(e.description) or "Possible upgrade")
                lab(f.source,f,49,47,width-54,11,clean(e.sourceLabel) or "Review reward")
                f:Show()
            else f:Hide() end
        end
        local total=coverage.fullCount or #rows
        local analyzed=coverage.analyzedItems or 0
        local pending=coverage.pendingItems or 0
        local note=#rows>0 and ("%d possible upgrades · %d items checked"):format(total,analyzed)
            or pending>0 and "Item data loading; results refresh when available."
            or clean(coverage.status) or "No comparable upgrade shown. Unknown items are not scored."
        if (coverage.unknownQuests or 0)>0 then note=note.." · "..coverage.unknownQuests.." quest rewards unverified" end
        if (coverage.partialQuests or 0)>0 then note=note.." · "..coverage.partialQuests.." partial quests" end
        if (coverage.partialItems or 0)>0 then note=note.." · "..coverage.partialItems.." item effects unscored" end
        lab(self.rewardCoverage,p,8,p:GetHeight()-43,p:GetWidth()-16,31,note)
        self.prev:SetShown(self.rewardPage>1);self.next:SetShown(self.rewardPage<pages)
        self.rewardPageLabel:SetText(self.rewardPage.." / "..pages)
    end
    d.prev=theme.button(d.rewardPanel,"<",25,19,0,0,function()d.rewardPage=d.rewardPage-1;d:PaintRewards()end)
    d.next=theme.button(d.rewardPanel,">",25,19,0,0,function()d.rewardPage=d.rewardPage+1;d:PaintRewards()end)
    d.rewardPageLabel=text(d.rewardPanel,muted,11)
    function d:RefreshRewards()
        if not (self.area and validContext(self.snapshot)) then return end
        self.rewardDirty=nil
        local rows,coverage=safe(AT.GetLevelGuideRewardUpgradeRows,self.snapshot,self.area.map,1000)
        self.rewards,self.rewardCoverageData=type(rows)=="table" and rows or {},type(coverage)=="table" and coverage or {}
    end
    if d.RegisterEvent then
        for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED",
            "PLAYER_SPECIALIZATION_CHANGED","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT"}) do pcall(d.RegisterEvent,d,event) end
        d:SetScript("OnEvent",function(self)
            self.rewardDirty=true
            if self.rewardQueued or not self:IsShown() or not (C_Timer and C_Timer.After) then return end
            self.rewardQueued=true
            C_Timer.After(.25,function()
                self.rewardQueued=nil
                if self:IsShown() and validContext(self.snapshot) and self.area then
                    self:RefreshRewards()
                    self.rewardSubtitle:SetText(clean(self.rewardCoverageData.specLabel) or "Possible upgrades · Compare current gear")
                    self:PaintRewards()
                end
            end)
        end)
    end
    function d:Paint(a,s,z,rank,passive,width,height)
        if not (validContext(s) and a and z and z.total and width>=560 and height>=330) then self:Hide();return false end
        local changed=self.snapshot~=s or not self.area or self.area.id~=a.id
        if changed then self.rewardPage=1 end
        self.snapshot,self.area=s,a
        if changed or not self.atlas or not self.atlas.art then
            self.atlas=AT.BuildSuggestedLevelingAtlas and safe(AT.BuildSuggestedLevelingAtlas,a,s)
        end
        if changed or self.rewardDirty or not self.rewards then self:RefreshRewards() end
        box(self,parent,0,0,width,height)
        box(self.head,self,0,0,width,56);box(self.accent,self,0,0,3,56)
        lab(self.heading,self,13,5,width-146,28,clean(a.name) or "Suggested zone")
        lab(self.subtitle,self,13,34,width-146,16,(passive and "CATALOG OPPORTUNITY · No confirmed start" or "SUGGESTED LEVELING AREA")..
            "  ·  Level "..s.level..(rank and rank>0 and "  ·  #"..rank or ""))
        box(self.steps,self,width-126,16,112,25)
        local t=z.total
        local specs={{"TOTAL QUEST XP",shortXP(t),t.count.." quests"},
            {"REGULAR XP",shortXP(z.outdoor),z.outdoor.count.." quests"},
            {"DUNGEON XP",shortXP(z.dungeon),z.dungeon.count.." quests"},
            {"EST. TIME",time(t),t.modeled>0 and "Modeled estimate" or "Source estimate"},
            {"EST. XP / HOUR",t.xpHour and fmt(t.xpHour) or "Unknown",t.unknown>0 and "Partial XP coverage" or "Quest XP only"}}
        local cw=math.floor((width-24)/5)
        for i,f in ipairs(self.metrics) do
            local v=specs[i]
            box(f,self,4+(i-1)*(cw+4),61,cw,63)
            box(f.line,f,0,0,cw,2)
            lab(f.label,f,7,6,cw-14,14,v[1])
            lab(f.value,f,7,22,cw-14,24,v[2])
            lab(f.note,f,7,47,cw-14,13,v[3])
        end
        local available=height-135
        local lw=math.floor(width*.58)
        box(self.mapPanel,self,4,130,lw-6,available)
        box(self.rewardPanel,self,lw+3,130,width-lw-7,available)
        lab(self.mapTitle,self.mapPanel,8,8,lw-18,19,"Zone atlas")
        box(self.mapFrame,self.mapPanel,8,59,lw-22,available-106)
        self:LayoutLegend()
        local c=self.atlas and self.atlas.coverage or {}
        lab(self.mapSummary,self.mapPanel,8,available-41,lw-22,15,
            ("%d quest sites · %d flight · %d inns"):format(c.questStartLocations or 0,c.flightMasters or 0,c.innkeepers or 0))
        lab(self.mapNote,self.mapPanel,8,available-25,lw-22,24,
            (c.localCatalogWithoutStart or 0)>0 and (c.localCatalogWithoutStart.." catalog quests without exact local start coordinates.") or "Catalog markers are previews, not confirmed pickups.")
        self:DrawMap()
        local p=self.rewardPanel;local rw=p:GetWidth()
        lab(self.rewardTitle,p,8,7,rw-70,20,"Reward upgrades")
        lab(self.rewardSubtitle,p,8,29,rw-16,18,clean(self.rewardCoverageData.specLabel) or "Possible upgrades · Compare current gear")
        box(self.prev,p,rw-78,7,25,19);box(self.next,p,rw-27,7,25,19)
        lab(self.rewardPageLabel,p,rw-51,10,22,14,"")
        self:PaintRewards()
        self:Show();return true
    end
    return d
end

-- Passive reward reminder beside the STOCK visible quest dialog. The
-- reward helper independently verifies exact native pane, quest ID,
-- actor, current spec and gear. No selection, accept, or reward call.
function AT.CreateLevelGuideUpgradeReminder()
    if not CreateFrame or not UIParent then return end
    local events=CreateFrame("Frame",nil,UIParent)
    local reminder
    local queued,opened=false,false
    local function build()
        local f=CreateFrame("Frame",nil,UIParent)
        f:SetFrameStrata("DIALOG");f:SetFrameLevel(30)
        if f.SetClampedToScreen then f:SetClampedToScreen(true) end
        f:EnableMouse(false)
        f.bg=f:CreateTexture(nil,"BACKGROUND");f.bg:SetColorTexture(.055,.065,.077,.98);f.bg:SetAllPoints()
        f.rim=f:CreateTexture(nil,"BORDER");f.rim:SetColorTexture(.40,.83,.64,1)
        f.rim:SetPoint("TOPLEFT");f.rim:SetPoint("TOPRIGHT");f.rim:SetHeight(3)
        local function font(size,color)
            local q=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            local font,_,flags=safe(q.GetFont,q)
            if font and q.SetFont then q:SetFont(font,size,flags) end
            q:SetTextColor(unpack(color));q:SetWordWrap(false);q:SetJustifyH("LEFT")
            return q
        end
        f.title=font(15,mint);f.title:SetPoint("TOPLEFT",10,-9);f.title:SetText("Possible quest reward upgrades")
        f.summary=font(11,muted);f.summary:SetPoint("TOPLEFT",10,-28);f.summary:SetWidth(292)
        f.rows={}
        for i=1,4 do
            local r={}
            r.icon=f:CreateTexture(nil,"ARTWORK");r.icon:SetSize(31,31)
            r.name=font(13,ink);r.delta=font(11,mint)
            r.icon:SetPoint("TOPLEFT",10,-47-(i-1)*39)
            r.name:SetPoint("TOPLEFT",47,-47-(i-1)*39);r.name:SetWidth(248)
            r.delta:SetPoint("TOPLEFT",47,-63-(i-1)*39);r.delta:SetWidth(248)
            f.rows[i]=r
        end
        f:Hide();return f
    end
    local function hide() if reminder then reminder:Hide() end end
    local function update()
        queued=false
        local q=QuestFrame
        if not (opened and AT.db and AT.db.enabled~=false and q and safe(q.IsVisible,q)==true
            and safe(InCombatLockdown)==false and type(AT.GetLevelGuideOpenRewardReminder)=="function") then hide();return end
        local rows,coverage=safe(AT.GetLevelGuideOpenRewardReminder)
        if type(rows)~="table" or #rows==0 then hide();return end
        local first=rows[1]
        local current=safe(GetQuestID)
        if not (type(first)=="table" and number(current) and current>0 and first.questID==current) then hide();return end
        -- Refuse mismatched or unverified rows even if a delayed item
        -- notification arrives after closing or opening another dialog.
        local items={}
        for _,r in ipairs(rows) do
            if r.questID==current and r.source=="native" and clean(r.itemName) then items[#items+1]=r end
        end
        if #items==0 then hide();return end
        if not reminder then reminder=build() end
        local f=reminder
        f:ClearAllPoints()
        local right=safe(q.GetRight,q)
        local screen=safe(UIParent.GetWidth,UIParent)
        if number(right) and number(screen) and screen-right<310 then f:SetPoint("TOPRIGHT",q,"TOPLEFT",-8,-20)
        else f:SetPoint("TOPLEFT",q,"TOPRIGHT",8,-20) end
        f.summary:SetText((clean(coverage and coverage.specLabel) or "Current gear").." · "..#items.." possible upgrade"..(#items==1 and "" or "s"))
        for i,r in ipairs(f.rows) do
            local item=items[i]
            if item then
                r.name:SetText(item.itemName..(item.choice and " (choice)" or ""))
                r.delta:SetText(clean(item.detail) or "Compare stats before choosing")
                r.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                r.name:Show();r.delta:Show();r.icon:Show()
            else r.name:Hide();r.delta:Hide();r.icon:Hide() end
        end
        f:SetSize(310,51+math.min(4,#items)*39);f:Show()
    end
    events:SetScript("OnEvent",function(_,event)
        if event=="QUEST_FINISHED" or event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_ENTERING_WORLD" then opened=false;hide();return end
        if event=="QUEST_DETAIL" or event=="QUEST_COMPLETE" or event=="QUEST_PROGRESS" then opened=true;hide();update()
        elseif event=="GET_ITEM_INFO_RECEIVED" and opened and QuestFrame and safe(QuestFrame.IsVisible,QuestFrame)==true then
            if queued then return end
            if C_Timer and C_Timer.After then queued=true;C_Timer.After(.25,update) else update() end
        end
    end)
    for _,event in ipairs({"QUEST_DETAIL","QUEST_COMPLETE","QUEST_PROGRESS","QUEST_FINISHED","GET_ITEM_INFO_RECEIVED",
        "PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD"}) do pcall(events.RegisterEvent,events,event) end
    return events
end
AT.LevelGuideUpgradeReminderEvents=AT.CreateLevelGuideUpgradeReminder()
