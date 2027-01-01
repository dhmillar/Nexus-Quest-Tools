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
-- Native After has a void success result. A false/opaque/throwing
-- registration cannot hold the coalesced reward-ticket latch forever.
-- If a provider invokes the callback synchronously, settle once after
-- the provider returns, never recursively inside its callback.
local function scheduleRewardSettle(callback)
    local armed,early
    local ok,result
    if C_Timer and type(C_Timer.After)=="function" then
        ok,result=pcall(C_Timer.After,.25,function()
            if armed==nil then early=true;return end
            if armed then callback() end
        end)
    end
    armed=ok and (not issecretvalue or not issecretvalue(result)) and result~=false and not early or false
    if not armed then callback() end
end
local function number(n) return type(n)=="number" and n==n and n>=0 and n<1e12 end
-- Subscribe to broadcast item data only while a reward surface owns it.
local function rewardEvents(frame,wanted)
    local method=frame.UnregisterEvent
    if wanted then method=frame.RegisterEvent end
    pcall(method,frame,"GET_ITEM_INFO_RECEIVED")
    pcall(method,frame,"ITEM_DATA_LOAD_RESULT")
end
local function itemEventRelevant(c,itemID,success)
    -- Older provider/fixture coverage without the interest contract remains
    -- compatible. New comparisons identify unresolved exact reward/gear IDs.
    if type(c)~="table" or type(c.itemEventIDs)~="table" then return true end
    if issecretvalue and (issecretvalue(itemID) or issecretvalue(success)) then return false end
    if not number(itemID) or itemID<=0 or itemID%1~=0 or success==false then return false end
    return c.itemEventUnknown==true or c.itemEventIDs[itemID]==true
end
local function outdoorWorkAllowed(fresh)
    return type(AT.IsLevelGuideOutdoorWorkAllowed)=="function" and safe(AT.IsLevelGuideOutdoorWorkAllowed,fresh)==true
end
local function rewardTicket()
    local t=safe(GetTime)
    return {deadline=number(t) and t+1 or nil}
end
local function ticketPending(ticket)
    if not ticket then return false end
    local t=safe(GetTime)
    return not ticket.deadline or not number(t) or t<ticket.deadline
end
local function fmt(n)
    if not number(n) then return "Unknown" end
    return (tostring(math.floor(n+.5)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function shortXP(g)
    if not g or g.unavailable or g.known==0 and g.count>0 then return "Unknown" end
    return fmt(g.xp)..(g.unknown>0 and "+" or "")
end
local function time(g)
    if not g or g.unavailable or g.timed==0 then return "Unknown" end
    local m=math.ceil(g.minutes)
    return (m>=60 and ("%dh %02dm"):format(math.floor(m/60),m%60) or (m.."m"))..((g.count>g.timed or g.prerequisiteTimeUnknown) and "+" or "")
end
local function arrivalNote(o)
    if o.arrivalStatus=="approach" then
        local m=math.ceil(o.arrivalMinutes)
        return "+"..(m>=60 and ("%dh %02dm"):format(math.floor(m/60),m%60) or (m.."m")).." est. approach"
    end
    return o.arrivalStatus=="here" and "Already in this zone"
        or o.arrivalStatus=="transfer" and "Transfer unknown"
        or o.arrivalStatus=="unknown" and "Approach unknown"
end
local function clean(v)
    return type(v)=="string" and not v:find("[%z\1-\31|]") and v or nil
end
local kindIcon={quest="Interface\\GossipFrame\\AvailableQuestIcon",
    flight="Interface\\Minimap\\Tracking\\FlightMaster",inn="Interface\\Minimap\\Tracking\\Innkeeper",
    ["item-area"]="Interface\\AddOns\\NQT\\LevelGuideItemPouch.tga"}
local kindColor={quest=gold,flight=blue,inn=mint,["item-area"]={.95,.69,.91,1}}
local kindTitle={quest="Quest starts",flight="Flight masters",inn="Inns",["item-area"]="Item areas"}
local function sameCharacter(s)
    local t=s and s.levelingOfferIdentity
    return t and t.owner==AT.char and t.guid and t.guid==safe(UnitGUID,"player")
        and t.faction==safe(UnitFactionGroup,"player")
end
local function validContext(s)
    local t=s and s.levelingOfferIdentity
    return sameCharacter(s) and t.level==s.level and t.level==safe(UnitLevel,"player")
end
-- Group only visually overlapping points at the current rendered scale.
-- Every group is anchored to its first exact source point (never an
-- invented average). Distinct anchor icons cannot obscure each other.
function AT.ClusterSuggestedAtlasDisplay(atlas,filters,width,height)
    local out,grid={},{}
    if not (atlas and number(width) and width>0 and number(height) and height>0) then return out end
    local function bucket(x,y) return x..":"..y end
    local function add(m)
        if not (m and kindIcon[m.kind] and filters[m.kind] and number(m.x) and m.x<=1 and number(m.y) and m.y<=1) then return end
        local x,y=m.x*width,m.y*height
        local gx,gy=math.floor(x/20),math.floor(y/20)
        local best,dist
        for bx=gx-1,gx+1 do for by=gy-1,gy+1 do
            for _,g in ipairs(grid[bucket(bx,by)] or {}) do
                local dx,dy=math.abs(x-g.px),math.abs(y-g.py)
                if dx<20 and dy<20 then
                    local d=dx*dx+dy*dy
                    if not best or d<dist or d==dist and g.order<best.order then best,dist=g,d end
                end
            end
        end end
        if not best then
            best={px=x,py=y,order=#out+1,members={}}
            out[#out+1]=best
            local k=bucket(gx,gy);grid[k]=grid[k] or {};grid[k][#grid[k]+1]=best
        end
        best.members[#best.members+1]=m
    end
    for _,m in ipairs(atlas.markers or {}) do add(m) end
    for _,m in ipairs(atlas.itemStartAreas or {}) do add(m) end
    for i,g in ipairs(out) do
        local m=g.members[1]
        if #g.members==1 then out[i]=m
        else out[i]={kind=m.kind,x=m.x,y=m.y,name=#g.members.." nearby map locations",members=g.members,status=m.status} end
    end
    return out
end
-- Full, readable location list is independent of rendering and never
-- chooses a tracking target. Distinguish item-source centres from NPCs.
function AT.GetSuggestedAtlasLocationLines(marker)
    local lines={}
    if not marker then return lines end
    for _,m in ipairs(marker.members or {marker}) do
        if number(m.x) and number(m.y) then
            local pos=("%.1f, %.1f"):format(100*m.x,100*m.y)
            local kind=kindTitle[m.kind] or "Location"
            lines[#lines+1]={title=kind.." · "..(clean(m.name) or "Quest location"),detail=
                (m.kind=="item-area" and "Approx. area centre: " or "Location: ")..pos,
                kind=m.kind,x=m.x,y=m.y,source=clean(m.source)}
            for _,q in ipairs(m.quests or {}) do
                local status=q.status=="confirmed" and "Available" or q.status=="held" and "In log"
                    or q.status=="locked" and "Follow-up" or "Other quests"
                if clean(q.title) then lines[#lines+1]={title=q.title,detail=status.." · "..pos,kind="quest",quest=q.id,
                    x=m.x,y=m.y,source=clean(q.source or m.source)} end
            end
        end
    end
    return lines
end
local function markerSignature(marker)
    local parts={}
    for _,m in ipairs(marker.members or {marker}) do
        parts[#parts+1]=table.concat({m.kind or "",tostring(m.entityID or m.questID or ""),tostring(m.x),tostring(m.y),clean(m.name) or ""},":")
        for _,q in ipairs(m.quests or {}) do
            parts[#parts+1]=table.concat({tostring(q.id or ""),clean(q.title) or "",q.status or ""},":")
        end
    end
    return table.concat(parts,"\n")
end

-- Responsive map viewport with a bounded camera. The chart is never stretched
-- or projected beyond its own artwork; only the addon preview is zoomed.
function AT.GetLevelGuideAtlasView(art,w,h,camera)
    if not (art and number(art.width) and art.width>0 and number(art.height) and art.height>0
        and number(w) and w>0 and number(h) and h>0) then return end
    camera=camera or {zoom=1,x=.5,y=.5}
    local zoom=math.max(1,math.min(6,camera.zoom or 1))
    local scale=math.min(w/art.width,h/art.height)*zoom
    local aw,ah=art.width*scale,art.height*scale
    local function center(v,content,screen)
        if content<=screen then return .5 end
        local lo=screen/(2*content)
        return math.max(lo,math.min(1-lo,v or .5))
    end
    camera.x,camera.y=center(camera.x,aw,w),center(camera.y,ah,h)
    return {scale=scale,aw=aw,ah=ah,x0=w/2-camera.x*aw,y0=h/2-camera.y*ah,w=w,h=h}
end
function AT.AttachLevelGuideAtlasCamera(owner,canvas,theme,draw)
    owner.mapCamera={zoom=1,x=.5,y=.5}
    function owner:ResetAtlasCamera()
        self.mapCamera={zoom=1,x=.5,y=.5};self.mapDrag=nil
    end
    function owner:ZoomAtlas(delta)
        if type(delta)~="number" or delta~=delta or math.abs(delta)>20 or not self.atlas or not self.atlas.art then return end
        self.mapCamera.zoom=math.max(1,math.min(6,self.mapCamera.zoom*1.3^delta))
        if self.mapCamera.zoom==1 then self:ResetAtlasCamera() end
        draw(self)
    end
    theme.wheel(canvas,function(_,delta)owner:ZoomAtlas(delta)end)
    canvas:EnableMouse(true)
    canvas:SetScript("OnMouseDown",function(_,button)
        if button~="LeftButton" or owner.mapCamera.zoom<=1 then return end
        local x,y
        if GetCursorPosition then x,y=GetCursorPosition() end
        if number(x) and number(y) then owner.mapDrag={x=x,y=y} end
    end)
    canvas:SetScript("OnMouseUp",function()owner.mapDrag=nil end)
    canvas:SetScript("OnHide",function()owner.mapDrag=nil end)
    canvas:SetScript("OnUpdate",function()
        local drag,g=owner.mapDrag,owner.mapGeometry
        if not (drag and g) then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then owner.mapDrag=nil;return end
        local x,y
        if GetCursorPosition then x,y=GetCursorPosition() end
        if not (number(x) and number(y)) or x==drag.x and y==drag.y then return end
        local scale=canvas.GetEffectiveScale and canvas:GetEffectiveScale() or 1
        if not number(scale) or scale<=0 then return end
        owner.mapCamera.x=owner.mapCamera.x-(x-drag.x)/(g.aw*scale)
        owner.mapCamera.y=owner.mapCamera.y+(y-drag.y)/(g.ah*scale)
        drag.x,drag.y=x,y
        draw(owner)
    end)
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
    d.heading=text(d,ink,24);d.subtitle=text(d,muted,12);d.zoneSplit=text(d,muted,11);d.projectionLine=text(d,mint,11)
    d.splitRail=fill(d,{.16,.23,.27,1},"BORDER")
    d.splitRegular=fill(d,mint,"ARTWORK")
    d.splitDungeon=fill(d,blue,"ARTWORK")
    d.steps=theme.button(d,"Plan  >",112,24,0,0,function()
        if not (d:IsShown() and d.area and d.snapshot) then return end
        if not sameCharacter(d.snapshot) then
            d.subtitle:SetText("Character changed. Reopen Leveling to refresh.")
            return
        end
        local ok,notice=showSteps(d.area,d.snapshot)
        if ok~=true and notice and d:IsShown() then
            d.subtitle:SetText(notice)
            if d.steps.caption then d.steps.caption:SetText("Retry Plan") end
        end
    end)
    d.actionStrip=CreateFrame("Frame",nil,d);fill(d.actionStrip,panel):SetAllPoints()
    d.actionIcon=d.actionStrip:CreateTexture(nil,"ARTWORK")
    d.actionIcon:SetTexture([[Interface\GossipFrame\ActiveQuestIcon]])
    d.actionTitle=text(d.actionStrip,gold,15)
    d.actionSummary=text(d.actionStrip,ink,12,true)
    d.metrics={}
    for i=1,5 do
        local f=CreateFrame("Frame",nil,d)
        f.bg=fill(f,light);f.bg:SetAllPoints()
        f.line=fill(f,i==1 and gold or (i==2 and mint or i==3 and blue or gold),"ARTWORK")
        f.seal=f:CreateTexture(nil,"ARTWORK")
        f.seal:SetTexture("Interface\\AddOns\\NQT\\LevelGuideAtlas.tga")
        local k=({2,0,6,7,5})[i]
        local x,y=(k%4)*64,math.floor(k/4)*64
        f.seal:SetTexCoord((x+.5)/256,(x+63.5)/256,(y+.5)/256,(y+63.5)/256)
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
    AT.AttachLevelGuideAtlasCamera(d,d.mapFrame,theme,function(self)self:DrawMap()end)
    d.mapMinus=theme.button(d.mapPanel,"−",23,22,0,0,function()d:ZoomAtlas(-1)end)
    d.mapPlus=theme.button(d.mapPanel,"+",23,22,0,0,function()d:ZoomAtlas(1)end)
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
        local lines=AT.GetSuggestedAtlasLocationLines(m)
        for i=1,math.min(5,#lines) do
            local row=lines[i]
            GameTooltip:AddLine(row.title.." · "..row.detail,.84,.88,.92,true)
        end
        GameTooltip:AddLine(#lines>5 and ("Click for all "..#lines.." details") or "Click for full location details",1,.8,.48,true)
        GameTooltip:Show()
    end
    -- The detail sheet makes all overlapping markers and their exact
    -- individual coordinates reachable by click, not an oversized tooltip.
    local detail=CreateFrame("Frame",nil,d.mapFrame)
    detail:SetFrameLevel(d.mapFrame:GetFrameLevel()+12);detail:EnableMouse(true);detail:Hide()
    fill(detail,deep):SetAllPoints()
    detail.title=text(detail,ink,15);detail.pageText=text(detail,muted,11)
    detail.rows={}
    function d:CloseMarkerDetails()
        detail:Hide()
        detail.marker,detail.snapshot,detail.key,detail.page=nil,nil,nil,nil
    end
    local function detailAccess()
        return detail.marker and detail.snapshot==d.snapshot and validContext(d.snapshot)
    end
    function d:LayoutMarkerDetails()
        if not detailAccess() then self:CloseMarkerDetails();return end
        local w,h=self.mapFrame:GetWidth()-12,self.mapFrame:GetHeight()-12
        if w<130 or h<100 then self:CloseMarkerDetails();return end
        box(detail,self.mapFrame,6,6,w,h)
        lab(detail.title,detail,8,6,w-66,21,"Location details")
        box(detail.close,detail,w-57,5,51,20)
        local lines=AT.GetSuggestedAtlasLocationLines(detail.marker)
        local slots=math.max(1,math.floor((h-61)/32))
        local pages=math.max(1,math.ceil(#lines/slots))
        detail.page=math.max(1,math.min(detail.page or 1,pages))
        for i=1,math.max(slots,#detail.rows) do
            local r=detail.rows[i]
            if not r then
                r=CreateFrame("Frame",nil,detail);r:EnableMouse(true)
                r.bg=fill(r,light);r.bg:SetAllPoints()
                r.title=text(r,ink,11);r.description=text(r,muted,10)
                r:SetScript("OnEnter",function(row)
                    local line=row.line
                    if not (line and detailAccess() and GameTooltip) then return end
                    GameTooltip:SetOwner(row,"ANCHOR_CURSOR");GameTooltip:SetText(line.title)
                    GameTooltip:AddLine(line.detail,.84,.88,.92,true)
                    if line.source then GameTooltip:AddLine(line.source,.7,.76,.8,true) end
                    GameTooltip:Show()
                end)
                r:SetScript("OnLeave",tooltipHide);r:SetScript("OnHide",tooltipHide)
                detail.rows[i]=r
            end
            local line=i<=slots and lines[(detail.page-1)*slots+i]
            r.line=line
            if line then
                box(r,detail,7,29+(i-1)*32,w-14,30)
                lab(r.title,r,5,3,w-24,12,line.title)
                lab(r.description,r,5,16,w-24,12,line.detail);r:Show()
            else r:Hide() end
        end
        box(detail.prev,detail,7,h-24,26,19);box(detail.next,detail,w-33,h-24,26,19)
        lab(detail.pageText,detail,39,h-22,w-78,18,("%d / %d · %d details"):format(detail.page,pages,#lines))
        detail.prev:SetShown(detail.page>1);detail.next:SetShown(detail.page<pages)
        detail:Show()
    end
    detail.close=theme.button(detail,"Close",51,20,0,0,function()d:CloseMarkerDetails()end)
    detail.prev=theme.button(detail,"<",26,19,0,0,function()
        if detailAccess() and detail:IsShown() and detail.prev:IsShown() then detail.page=detail.page-1;d:LayoutMarkerDetails() end
    end)
    detail.next=theme.button(detail,">",26,19,0,0,function()
        if detailAccess() and detail:IsShown() and detail.next:IsShown() then detail.page=detail.page+1;d:LayoutMarkerDetails() end
    end)
    d.markerDetails=detail
    local function pin()
        local f=CreateFrame("Button",nil,d.mapFrame)
        f:SetFrameLevel(d.mapFrame:GetFrameLevel()+4)
        f.questCircle=f:CreateTexture(nil,"ARTWORK")
        f.questCircle:SetTexture("Interface\\AddOns\\NQT\\LevelGuideQuestCircle.tga")
        f.questCircle:SetAllPoints();f.questCircle:Hide()
        f.icon=f:CreateTexture(nil,"OVERLAY")
        box(f.icon,f,2,2,14,14)
        f.badge=f:CreateTexture(nil,"OVERLAY")
        f.badge:SetTexture("Interface\\AddOns\\NQT\\LevelGuideQuestCircle.tga")
        f.badge:Hide()
        f.count=text(f,ink,9);f.count:SetJustifyH("CENTER")
        if f.count.SetJustifyV then f.count:SetJustifyV("MIDDLE") end
        if f.count.SetShadowColor then f.count:SetShadowColor(0,0,0,1) end
        if f.count.SetShadowOffset then f.count:SetShadowOffset(1,-1) end
        f:SetScript("OnEnter",markerTooltip);f:SetScript("OnLeave",tooltipHide)
        f:SetScript("OnHide",tooltipHide)
        theme.wheel(f,function(_,delta)d:ZoomAtlas(delta)end)
        f:RegisterForClicks("LeftButtonUp")
        f:SetScript("OnClick",function(btn)
            if btn.marker and validContext(d.snapshot) and d:IsShown() and btn:IsShown() then
                tooltipHide(btn)
                detail.marker,detail.snapshot,detail.key,detail.page=btn.marker,d.snapshot,markerSignature(btn.marker),1
                d:LayoutMarkerDetails()
            end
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
            self.noMap:Show();self:CloseMarkerDetails();return
        end
        self.noMap:Hide()
        local mw,mh=self.mapFrame:GetWidth(),self.mapFrame:GetHeight()
        local g=AT.GetLevelGuideAtlasView(art,mw,mh,self.mapCamera)
        if not g then return end
        self.mapGeometry=g
        local scale,aw,ah,x0,y0=g.scale,g.aw,g.ah,g.x0,g.y0
        for i,tile in ipairs(art.tiles) do
            local t=self.tiles[i]
            if not t then t=self.mapFrame:CreateTexture(nil,"ARTWORK");self.tiles[i]=t end
            if t.SetDrawLayer then t:SetDrawLayer("ARTWORK",tile.sublevel or 0) end
            t:SetTexture(tile.file)
            if t.SetTexCoord then t:SetTexCoord(0,tile.u or 1,0,tile.v or 1) end
            box(t,self.mapFrame,x0+tile.x*scale,y0+tile.y*scale,tile.w*scale,tile.h*scale);t:Show()
        end
        local markers=AT.ClusterSuggestedAtlasDisplay(atlas,self.filters,aw,ah)
        local retained
        if detailAccess() then
            for _,m in ipairs(markers) do if markerSignature(m)==detail.key then retained=m;break end end
        end
        if retained then detail.marker=retained;self:LayoutMarkerDetails()
        else self:CloseMarkerDetails() end
        local n=0
        for _,m in ipairs(markers) do
            if self.filters[m.kind] and number(m.x) and m.x<=1 and number(m.y) and m.y<=1
                and x0+m.x*aw>=0 and x0+m.x*aw<=mw and y0+m.y*ah>=0 and y0+m.y*ah<=mh then
                n=n+1
                local f=self.pins[n] or pin();self.pins[n]=f
                f.marker=m
                local size=m.kind=="item-area" and 14 or 18
                local x,y=x0+m.x*aw-size/2,y0+m.y*ah-size/2
                box(f,self.mapFrame,math.max(0,math.min(mw-size,x)),math.max(0,math.min(mh-size,y)),size,size)
                f.questCircle:SetShown(m.kind=="quest")
                local inset=m.kind=="quest" and 3 or 0
                box(f.icon,f,inset,inset,size-2*inset,size-2*inset);f.icon:SetTexture(kindIcon[m.kind])
                if f.icon.SetAlpha then f.icon:SetAlpha(m.kind=="quest" and m.status~="confirmed" and .68 or 1) end
                local c=m.members and #m.members or m.kind=="quest" and #(m.quests or {}) or 0
                local badgeSize=c>=100 and 21 or c>=10 and 17 or 13
                box(f.badge,f,size-badgeSize+1,size-badgeSize+1,badgeSize,badgeSize)
                box(f.count,f,size-badgeSize+1,size-badgeSize+1,badgeSize,badgeSize)
                f.count:SetText(c>1 and tostring(c) or "");f.count:SetShown(c>1);f.badge:SetShown(c>1)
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
                d:CloseMarkerDetails();d.filters[key]=not d.filters[key];d:LayoutLegend();d:DrawMap()
            end
        end)
        b.ico=b:CreateTexture(nil,"ARTWORK");b.ico:SetTexture(kindIcon[k])
        b:SetScript("OnEnter",function(btn)
            if not (d:IsShown() and validContext(d.snapshot) and GameTooltip and d.atlas) then return end
            GameTooltip:SetOwner(btn,"ANCHOR_CURSOR");GameTooltip:SetText(kindTitle[key])
            local list=key=="item-area" and d.atlas.itemStartAreas or d.atlas.markers
            for _,m in ipairs(list or {}) do
                if m.kind==key then
                    GameTooltip:AddLine(("%s · %.1f, %.1f"):format(clean(m.name) or "Quest location",m.x*100,m.y*100),.83,.88,.92,true)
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
        if self.outdoorPaused and (pending>0 or (coverage.pendingGear or 0)>0) then
            note="Item data pending · outdoor comparison paused"
        end
        if (coverage.unknownQuests or 0)>0 then note=note.." · "..coverage.unknownQuests.." quest rewards unavailable" end
        if (coverage.partialQuests or 0)>0 then note=note.." · "..coverage.partialQuests.." partial quests" end
        if (coverage.partialItems or 0)>0 then note=note.." · "..coverage.partialItems.." item effects unscored" end
        lab(self.rewardCoverage,p,8,p:GetHeight()-43,p:GetWidth()-16,31,note)
        self.prev:SetShown(self.rewardPage>1);self.next:SetShown(self.rewardPage<pages)
        self.rewardPageLabel:SetText(self.rewardPage.." / "..pages)
    end
    d.prev=theme.button(d.rewardPanel,"<",25,19,0,0,function()d.rewardPage=d.rewardPage-1;d:PaintRewards()end)
    d.next=theme.button(d.rewardPanel,">",25,19,0,0,function()d.rewardPage=d.rewardPage+1;d:PaintRewards()end)
    d.rewardPageLabel=text(d.rewardPanel,muted,11)
    local function showRewardState(self)
        self.rewardSubtitle:SetText(clean(self.rewardCoverageData.specLabel) or "Possible upgrades · Compare current gear")
        self:PaintRewards()
    end
    function d:PauseOutdoorCalculations()
        if not self.outdoorPaused then
            self.outdoorPaused=true
            self.rewardQueued=nil
            self.rewardDirty=true
            rewardEvents(self,false)
            if self:IsVisible() and self.rewardSubtitle then
                self.rewardSubtitle:SetText("Outdoor reward comparison paused")
            end
            local c=self.rewardCoverageData
            if self:IsVisible() and self.rewardCoverage and c
                and ((c.pendingItems or 0)>0 or (c.pendingGear or 0)>0) then
                self.rewardCoverage:SetText("Item data pending · outdoor comparison paused")
            end
        end
    end
    function d:RefreshRewards()
        if self.outdoorPaused or not outdoorWorkAllowed(true) then self:PauseOutdoorCalculations();return false end
        self.rewardDirty=nil
        self.rewardQueued=nil
        if not (self.area and validContext(self.snapshot)) then
            self.rewards,self.rewardCoverageData={}, {status="Waiting for current character"}
            return true
        end
        local epoch=safe(AT.GetTerrainWorkEpoch)
        local rows,coverage=safe(AT.GetLevelGuideRewardUpgradeRows,self.snapshot,self.area.map,1000)
        if not outdoorWorkAllowed() or epoch~=safe(AT.GetTerrainWorkEpoch) then
            self:PauseOutdoorCalculations();return false
        end
        self.rewards,self.rewardCoverageData=type(rows)=="table" and rows or {},type(coverage)=="table" and coverage or {}
        return true
    end
    if d.RegisterEvent then
        for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED",
            "PLAYER_SPECIALIZATION_CHANGED",
            "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do pcall(d.RegisterEvent,d,event) end
        d:SetScript("OnHide",function(self)
            rewardEvents(self,false)
            self.rewardQueued=nil
            local c=self.rewardCoverageData
            if c and (type(c.itemEventIDs)~="table" or c.itemEventUnknown or next(c.itemEventIDs)) then
                self.rewardDirty=true
            end
        end)
        d:SetScript("OnShow",function(self)
            if self.outdoorPaused or not outdoorWorkAllowed() then self:PauseOutdoorCalculations();return end
            rewardEvents(self,true)
            if self.rewardDirty and self.area and self:RefreshRewards() then showRewardState(self) end
        end)
        d:SetScript("OnEvent",function(self,event,itemID,success)
            if self.outdoorPaused or not outdoorWorkAllowed() then self:PauseOutdoorCalculations();return end
            local itemEvent=event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT"
            if itemEvent and not itemEventRelevant(self.rewardCoverageData,itemID,success) then return end
            self.rewardDirty=true
            if event=="PLAYER_REGEN_DISABLED" then
                self.rewardQueued=nil
                self.rewards,self.rewardCoverageData={}, {status="Reward comparison pauses in combat"}
                if self:IsVisible() then showRewardState(self) end
                return
            end
            if not self:IsVisible() then return end
            if event~="GET_ITEM_INFO_RECEIVED" and event~="ITEM_DATA_LOAD_RESULT" then
                -- These events can invalidate an already displayed upgrade.
                -- Do not wait on an optional timer to remove stale advice.
                self.rewardQueued=nil
                if self:RefreshRewards() then showRewardState(self) end
                return
            end
            if ticketPending(self.rewardQueued) then return end
            local ticket=rewardTicket()
            self.rewardQueued=ticket
            local function settle()
                if self.rewardQueued~=ticket then return end
                self.rewardQueued=nil
                if self:IsVisible() and self:RefreshRewards() then showRewardState(self) end
            end
            scheduleRewardSettle(settle)
        end)
    end
    function d:DetachActionPane()
        local p=self.actionPane
        if p and self.actionPaneLevel and p.SetFrameLevel then p:SetFrameLevel(self.actionPaneLevel) end
        self.actionPane,self.actionPaneLevel=nil,nil
    end
    function d:RefreshXPProjection()
        if self.outdoorPaused or not outdoorWorkAllowed() then self:PauseOutdoorCalculations();return end
        local z,s=self.zoneTotals,self.snapshot
        if not (z and s and validContext(s) and AT.GetLevelingXPComparison and AT.ReadCurrentLevelingXPContext) then
            self.metrics[5].value:SetText("— / —")
            self.metrics[5].note:SetText("From current XP")
            self.projectionLine:SetText("XP forecast unavailable")
            return
        end
        local o=z.optimal or z.total
        self.metrics[4].value:SetText((o.arrivalRate or o.xpHour) and fmt(o.arrivalRate or o.xpHour) or "Unknown")
        self.metrics[4].note:SetText(arrivalNote(o) or (o.unknown>0 and "Partial XP coverage" or "Current solo-fit quests"))
        local forecast=AT.GetLevelingXPComparison(z.optimal or z.total,z.total,AT.ReadCurrentLevelingXPContext(s.level))
        self.metrics[5].value:SetText(forecast.now.gain.." / "..forecast.overall.gain)
        self.metrics[5].note:SetText("Now / overall estimate")
        self.projectionLine:SetText("Current "..forecast.start.."  ·  Now "..forecast.now.full.."  ·  Overall "..forecast.overall.full)
    end
    function d:Paint(a,s,z,rank,passive,width,height,actionPane,nextAction,summary,guide)
        if not outdoorWorkAllowed() then self:PauseOutdoorCalculations();return false end
        if not (validContext(s) and a and z and z.total and width>=560 and height>=330) then self:Hide();return false end
        self:DetachActionPane()
        if guide and (not actionPane or not actionPane:IsShown() or width<actionPane:GetWidth()+310
            or height<actionPane:GetHeight()+265) then self:Hide();return false end
        local changed=self.snapshot~=s or not self.area or self.area.id~=a.id
        if changed then
            self.rewardPage=1
            if not self.area or self.area.id~=a.id then self:ResetAtlasCamera() end
        end
        self.snapshot,self.area=s,a
        -- Only the normal fresh outdoor page owns resumption of its
        -- separately queued reward subscription and comparison.
        if self.outdoorPaused then self.outdoorPaused=nil;rewardEvents(self,true) end
        if changed or not self.atlas then
            self.atlas=AT.BuildSuggestedLevelingAtlas and safe(AT.BuildSuggestedLevelingAtlas,a,s)
        elseif AT.RefreshLevelGuideAtlasArtwork then
            safe(AT.RefreshLevelGuideAtlasArtwork,self.atlas)
        elseif not self.atlas.art then
            self.atlas=AT.BuildSuggestedLevelingAtlas and safe(AT.BuildSuggestedLevelingAtlas,a,s)
        end
        if changed or self.rewardDirty or not self.rewards then if not self:RefreshRewards() then return false end end
        box(self,parent,0,0,width,height)
        box(self.head,self,0,0,width,56);box(self.accent,self,0,0,3,56)
        lab(self.heading,self,13,5,width-146,28,(guide and "Guide · " or "")..(clean(a.name) or "Suggested zone"))
        lab(self.subtitle,self,13,34,width-146,16,(guide and (rank==1 and "CURRENT LEVELING PLAN" or "LIVE NEXT ACTION · Current location")
            or rank==1 and z.optimal and (z.optimal.arrivalStatus=="transfer" or z.optimal.arrivalStatus=="unknown")
                and "SUGGESTED AREA · Travel time unavailable"
            or rank==1 and "BEST LEVELING VALUE · XP rate and progress" or "SUGGESTED LEVELING AREA · Check available offers")..
            "  ·  Level "..s.level.."  ·  "..(clean(s.levelingOfferIdentity.faction) or "Faction unavailable")..(rank and rank>0 and "  ·  #"..rank or ""))
        box(self.steps,self,width-126,16,112,25)
        self.steps:SetShown(not guide)
        if self.steps.caption then self.steps.caption:SetText("Plan  >") end
        local t=z.total
        local o=z.optimal or t
        self.zoneTotals=z
        lab(self.zoneSplit,self,8,126,width-16,15,"Regular: "..shortXP(z.outdoor).."  ·  Dungeon: "..shortXP(z.dungeon).."  ·  Deferred: "..shortXP(z.deferred or t))
        local splitW=math.max(1,width-16)
        local outside,inside=z.outdoor,z.dungeon
        local splitKnown=outside and inside and outside.unknown==0 and inside.unknown==0 and number(outside.xp) and number(inside.xp) and outside.xp>=0 and inside.xp>=0 and outside.xp+inside.xp>0
        local greenW=splitKnown and math.floor(splitW*outside.xp/(outside.xp+inside.xp)+.5) or 0
        box(self.splitRail,self,8,141,splitW,7);self.splitRail:Show()
        box(self.splitRegular,self,8,141,math.max(1,greenW),7);self.splitRegular:SetShown(not not splitKnown and greenW>0)
        box(self.splitDungeon,self,8+greenW,141,math.max(1,splitW-greenW),7);self.splitDungeon:SetShown(not not splitKnown and greenW<splitW)
        local function count(g) return g.unavailable and "Total unavailable" or g.count.." quests" end
        local specs={{"XP NOW",shortXP(o),count(o)..((o.chainCount or 0)>0 and (" · "..o.chainCount.." follow-ups") or "")},
            {"ALL QUEST XP",shortXP(t),count(t)},
            {"EST. TIME",time(o),(o.prerequisiteCount or 0)>0 and "Includes prerequisite time" or "Estimated time"},
            {"XP / HOUR",(o.arrivalRate or o.xpHour) and fmt(o.arrivalRate or o.xpHour) or "Unknown",
                arrivalNote(o) or (o.unknown>0 and "Partial XP coverage" or "Current solo-fit quests")},
            {"LEVELS GAINED","—","From current XP"}}
        local cw=math.floor((width-24)/5)
        for i,f in ipairs(self.metrics) do
            local v=specs[i]
            box(f,self,4+(i-1)*(cw+4),61,cw,63)
            box(f.line,f,0,0,cw,3)
            box(f.seal,f,cw-24,4,21,21);f.seal:Show()
            lab(f.label,f,7,6,math.max(1,cw-32),14,v[1])
            lab(f.value,f,7,22,cw-14,24,v[2])
            lab(f.note,f,7,47,cw-14,13,v[3])
        end
        box(self.projectionLine,self,8,151,width-16,14)
        self:RefreshXPProjection()
        local top=166
        local actionTitle=clean(nextAction)
        self.actionStrip:SetShown(not guide and actionTitle~=nil)
        if not guide and actionTitle then
            box(self.actionStrip,self,4,166,width-8,58)
            box(self.actionIcon,self.actionStrip,10,10,32,32)
            lab(self.actionTitle,self.actionStrip,52,7,width-70,19,"CURRENT STEP · "..actionTitle)
            local caption=type(summary)=="string" and (not issecretvalue or not issecretvalue(summary))
                and clean((summary:gsub("[%c]"," "))) or nil
            lab(self.actionSummary,self.actionStrip,52,28,width-70,26,caption or "Open Guide for the current step.")
            top=230
        end
        local available=height-top-5
        local atlasArt=self.atlas and self.atlas.art
        local ratio=atlasArt and number(atlasArt.width) and number(atlasArt.height) and atlasArt.height>0
            and atlasArt.width/atlasArt.height or 1.5
        local lw=guide and (width-actionPane:GetWidth()-16)
            or math.max(math.floor(width*.46),math.min(width-250,math.floor(math.max(60,available-106)*ratio+22)))
        local artW=math.min(lw-22,math.max(1,available-106)*ratio)
        local artH=math.max(1,artW/ratio)
        local panelH=math.min(available,artH+106)
        box(self.mapPanel,self,4,top,lw-6,panelH)
        local rewardTop=top
        local rewardHeight=available
        if guide then
            local ph=actionPane:GetHeight()
            self.actionPane,self.actionPaneLevel=actionPane,actionPane:GetFrameLevel()
            actionPane:ClearAllPoints()
            actionPane:SetPoint("TOPLEFT",self,"TOPLEFT",lw+3,-top)
            actionPane:SetFrameLevel(self:GetFrameLevel()+3)
            rewardTop=top+ph+6
            rewardHeight=available-ph-6
        end
        box(self.rewardPanel,self,lw+3,rewardTop,width-lw-7,rewardHeight)
        lab(self.mapTitle,self.mapPanel,8,8,lw-76,19,"Zone map")
        box(self.mapMinus,self.mapPanel,lw-62,5,23,22);box(self.mapPlus,self.mapPanel,lw-34,5,23,22)
        box(self.mapFrame,self.mapPanel,8+(lw-22-artW)/2,59,artW,artH)
        self:LayoutLegend()
        local c=self.atlas and self.atlas.coverage or {}
        lab(self.mapSummary,self.mapPanel,8,panelH-41,lw-22,15,
            ("%d quest sites · %d flight · %d inns"):format(c.questStartLocations or 0,c.flightMasters or 0,c.innkeepers or 0))
        lab(self.mapNote,self.mapPanel,8,panelH-25,lw-22,24,
            (c.localCatalogWithoutStart or 0)>0 and (c.localCatalogWithoutStart.." quests without map locations.") or "Quest availability may vary.")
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
    local queued,opened=nil,false
    local lastCoverage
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
        queued=nil
        local q=QuestFrame
        if not (opened and AT.db and AT.db.enabled~=false and q and safe(q.IsVisible,q)==true
            and safe(InCombatLockdown)==false and type(AT.GetLevelGuideOpenRewardReminder)=="function") then lastCoverage=nil;hide();return end
        local rows,coverage=safe(AT.GetLevelGuideOpenRewardReminder)
        lastCoverage=coverage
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
    events:SetScript("OnEvent",function(_,event,itemID,success)
        if event=="QUEST_FINISHED" or event=="PLAYER_ENTERING_WORLD" then
            if opened then rewardEvents(events,false) end
            opened=false;queued=nil;lastCoverage=nil;hide();return
        end
        if event=="PLAYER_REGEN_DISABLED" then queued=nil;lastCoverage=nil;hide();return end
        if event=="QUEST_DETAIL" or event=="QUEST_COMPLETE" or event=="QUEST_PROGRESS" then
            rewardEvents(events,true)
            opened=true;queued=nil;hide();update()
        elseif opened and QuestFrame and safe(QuestFrame.IsVisible,QuestFrame)==true then
            if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
                if not itemEventRelevant(lastCoverage,itemID,success) then return end
                if ticketPending(queued) then return end
                local ticket=rewardTicket()
                queued=ticket
                local function settle()
                    if queued==ticket then update() end
                end
                scheduleRewardSettle(settle)
            else
                -- Exact currently visible native pane must be compared with
                -- the changed equipment/spec; never leave a stale toast.
                queued=nil;hide();update()
            end
        else queued=nil;hide() end
    end)
    for _,event in ipairs({"QUEST_DETAIL","QUEST_COMPLETE","QUEST_PROGRESS","QUEST_FINISHED",
        "PLAYER_EQUIPMENT_CHANGED","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED",
        "PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"}) do
        pcall(events.RegisterEvent,events,event)
    end
    return events
end
AT.LevelGuideUpgradeReminderEvents=AT.CreateLevelGuideUpgradeReminder()
