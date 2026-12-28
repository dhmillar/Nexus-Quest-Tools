local _,AT=...
-- Pure presentation of a transit leg selected by the routing engine.
-- No map-pin ownership, taxi/vehicle selection, movement, or route search
-- is performed here. The producer owns proof, route identity and timing.
local popup,watch,ui,current,owner,settings
local highWater,clearedJob=-1,nil
local hiddenLegs,completedLegs={},{}
local routeKey,mode,notice,dragging,painted
local shownIntent=false
local width=340
local C={
    panel={.075,.052,.034,.97},edge={.68,.48,.22,1},header={.102,.071,.042,.98},
    tile={.16,.11,.067,.96},line={.45,.32,.16,1},
    ink={1,.98,.92,1},muted={.89,.80,.63,1},quiet={.79,.69,.52,1},
    gold={1,.82,.07,1},disabled={.55,.49,.40,1},
    focus={.34,.22,.09,1},focusHot={.50,.33,.15,1},skip={.19,.14,.09,1},skipHot={.32,.22,.12,1},
}
local K={
    flight={badge="FLIGHT PATH",action="Take flight path to ",accent={.41,.78,1,1},
        lines={{-15,-8,-10,-4},{-10,-4,-14,7},{-14,7,-5,3},{-5,3,0,13},{0,13,5,3},{5,3,14,7},
            {14,7,10,-4},{10,-4,15,-8},{15,-8,5,-6},{5,-6,0,-12},{0,-12,-5,-6},{-5,-6,-15,-8}}},
    boat={badge="BOAT",action="Board boat to ",accent={.32,.87,.79,1},
        lines={{-16,-3,16,-3},{16,-3,10,-9},{10,-9,-12,-9},{-12,-9,-16,-3},
            {0,-3,0,13},{0,13,-10,-1},{-10,-1,0,-1},{2,10,11,-1},{11,-1,2,-1},
            {-15,-13,-7,-14},{-7,-14,1,-13},{1,-13,9,-14},{9,-14,15,-13}}},
    skycutter={badge="SKYCUTTER",action="Board skycutter to ",accent={.70,.82,1,1},
        lines={{-16,-4,16,-4},{16,-4,10,-10},{10,-10,-10,-10},{-10,-10,-16,-4},
            {0,-4,0,14},{0,14,-12,-1},{-12,-1,0,-1},{3,10,13,-1},{13,-1,3,-1}}},
    portal={badge="PORTAL",action="Enter portal toward ",accent={.77,.63,1,1},
        lines={{-12,-12,-12,2},{-12,2,-8,9},{-8,9,0,14},{0,14,8,9},{8,9,12,2},{12,2,12,-12},
            {-7,-12,-7,3},{-7,3,-3,8},{-3,8,3,8},{3,8,7,3},{7,3,7,-12},{-5,-12,5,-12},{0,-14,0,-4},{-4,-8,0,-4},{0,-4,4,-8}}},
    lift={badge="LIFT",action="Take lift toward ",accent={.67,.82,1,1},
        lines={{-13,-10,13,-10},{-13,-10,-13,8},{13,-10,13,8},{-13,8,13,8},
            {-10,-14,10,-14},{0,8,0,16},{-4,12,0,16},{0,16,4,12},{-7,-4,7,-4},{-7,1,7,1}}},
    zeppelin={badge="ZEPPELIN",action="Board zeppelin to ",accent={1,.67,.31,1},
        lines={{-17,3,-12,10},{-12,10,9,10},{9,10,17,4},{17,4,17,0},{17,0,10,-5},
            {10,-5,-11,-5},{-11,-5,-17,0},{-17,0,-17,3},{-9,-5,-6,-10},{-6,-10,7,-10},
            {7,-10,10,-5},{-16,2,-19,8},{-13,3,-13,-2},{-5,-4,-5,9},{8,-4,8,9}}},
}
local function ordinary(v)
    if type(issecretvalue)~="function" then return true end
    local ok,s=pcall(issecretvalue,v)
    return ok and s==false
end
local function safe(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return nil end
    local ok,a,b=pcall(fn,...)
    if ok and ordinary(a) and ordinary(b) then return a,b end
end
local function field(t,k)
    if ordinary(t) and type(t)=="table" then
        local v=rawget(t,k)
        if ordinary(v) then return v end
    end
end
local function num(v)
    return ordinary(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function integer(v,lo,hi) return num(v) and v%1==0 and v>=lo and v<=hi end
local function key(v)
    return ordinary(v) and type(v)=="string" and #v>0 and #v<=512 and not v:find("[%c]")
end
local function title(v)
    return ordinary(v) and type(v)=="string" and #v>0 and #v<=180 and not v:find("[%c|]")
end
-- The route key starts with the navigation ID and source in TransitIntegration.
-- Never attach an unrelated log title to a waypoint or an obsolete job.
function AT.GetTransitDisplayTitle(route)
    local ok,id,source=pcall(AT.GetWalkingNavigationID)
    if not ok or not ordinary(id) or not ordinary(source) then return end
    if id==nil and source==nil and not route and safe(UnitOnTaxi,"player")==true and C_Map and C_SuperTrack
        and safe(C_Map.HasUserWaypoint)==false and safe(C_SuperTrack.IsSuperTrackingQuest)==true then
        id,source=safe(C_SuperTrack.GetSuperTrackedQuestID),"selected"
    end
    if not integer(id,1,10000000) or not key(source) or source=="waypoint" then return end
    if route then
        local prefix=tostring(id)..":"..source..":"
        if not key(route) or route:sub(1,#prefix)~=prefix then return end
    end
    local log=C_QuestLog
    if not ordinary(log) or type(log)~="table" or safe(log.IsOnQuest,id)~=true then return end
    local name=safe(log.GetTitleForQuestID,id)
    if not title(name) then
        local index=safe(log.GetLogIndexForQuestID,id)
        local row=integer(index,1,10000) and safe(log.GetInfo,index)
        if field(row,"questID")==id then name=field(row,"title") end
    end
    if title(name) then return name end
end
local function enabled()
    return type(AT.db)=="table" and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and AT.db.showQuestFlightAdvice~=false and type(AT.char)=="table"
end
local function outOfCombat() return safe(InCombatLockdown)==false end
local function onTaxi() return safe(UnitOnTaxi,"player")==true end
local function point(p)
    local map,x,y,name=field(p,"map"),field(p,"x"),field(p,"y"),field(p,"name")
    if not integer(map,1,10000000) or not num(x) or not num(y) or x<0 or x>1 or y<0 or y>1
        or x==0 and y==0 or not title(name) then return end
    return {map=map,x=x,y=y,name=name}
end
local function metric(v,max) if num(v) and v>=0 and v<=max then return v end end
local function decode(p)
    local r,j,l,k,s=field(p,"routeKey"),field(p,"jobID"),field(p,"legKey"),field(p,"kind"),field(p,"stage")
    if not key(r) or not integer(j,0,9007199254740991) or not key(l) or not K[k]
        or (s~="approach" and s~="boarding" and s~="aboard" and s~="complete") then return end
    local d={routeKey=r,jobID=j,legKey=l,kind=k,stage=s,approachOnly=field(p,"approachOnly")==true}
    if (k=="lift" or k=="portal") and not d.approachOnly then return end
    d.connectionOnly=d.approachOnly and k=="flight" and field(p,"connectionOnly")==true
    if s=="approach" or s=="boarding" then
        d.board,d.land=point(field(p,"board")),point(field(p,"land"))
        if not d.board or not d.land then return end
        d.distanceYards=metric(field(p,"distanceYards"),10000000)
        d.etaSeconds=metric(field(p,"etaSeconds"),86400)
        if d.approachOnly and s=="boarding" then d.distanceYards,d.etaSeconds=nil,nil end
    end
    local faction=field(p,"faction")
    if faction=="Alliance" or faction=="Horde" then d.faction=faction end
    return d
end
local function activeLeg()
    return current and (current.stage=="approach" or current.stage=="boarding" or current.riding)
        and enabled() and rawequal(owner,AT.char) and rawequal(settings,AT.db)
        and (current.riding or not completedLegs[current.legKey])
end
local function exact(p)
    return activeLeg() and rawequal(current,p) and not hiddenLegs[p.legKey]
end
local function setText(t,v)
    if t:GetText()~=v then t:SetText(v) end
end
local function rect(parent,layer,c)
    local t=parent:CreateTexture(nil,layer)
    t:SetColorTexture(unpack(c))
    return t
end
local function place(o,parent,x,y,w,h)
    o:ClearAllPoints();o:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    if w then o:SetWidth(w) end
    if h then o:SetHeight(h) end
end
local function label(parent,sz,shade,font,wrap)
    local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    local face=safe(t.GetFont,t)
    if type(face)=="string" and t.SetFont then t:SetFont(face,sz,"OUTLINE") end
    t:SetTextColor(unpack(shade));t:SetJustifyH("LEFT");t:SetJustifyV("TOP")
    t:SetWordWrap(wrap==true)
    if wrap and t.SetNonSpaceWrap then t:SetNonSpaceWrap(true) end
    return t
end
local function measured(t,w,min)
    t:SetWidth(w);t:SetHeight(0)
    local h=safe(t.GetStringHeight,t)
    if not num(h) or h<=0 or h>1024 then return min*math.max(1,math.ceil(#t:GetText()*8/w)) end
    return math.max(min,math.ceil(h)+2)
end
local function hideTip(self)
    if GameTooltip and safe(GameTooltip.IsOwned,GameTooltip,self)==true then safe(GameTooltip.Hide,GameTooltip) end
end
local function tooltip(self,heading,details)
    if not GameTooltip then return end
    safe(GameTooltip.SetOwner,GameTooltip,self,"ANCHOR_BOTTOM")
    safe(GameTooltip.SetText,GameTooltip,heading)
    if details then safe(GameTooltip.AddLine,GameTooltip,details,.82,.87,.91,true) end
    safe(GameTooltip.Show,GameTooltip)
end
local function button(parent,text,bg,hot,callback,tip)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(100,30);b:EnableMouse(true)
    b.surface=rect(b,"BACKGROUND",bg);b.surface:SetAllPoints()
    local edge=rect(b,"BORDER",C.line);edge:SetHeight(1)
    edge:SetPoint("BOTTOMLEFT");edge:SetPoint("BOTTOMRIGHT")
    local t=label(b,12,C.ink)
    t:SetPoint("CENTER");t:SetJustifyH("CENTER");t:SetText(text);b.caption=t
    b.tipTitle,b.tipText=text,tip
    b:SetScript("OnEnter",function(self)
        if self.available~=false then self.surface:SetColorTexture(unpack(hot)) end
        if self.tipText then tooltip(self,self.tipTitle,self.tipText) end
    end)
    b:SetScript("OnLeave",function(self)
        self.surface:SetColorTexture(unpack(bg));hideTip(self)
    end)
    b:SetScript("OnHide",hideTip)
    b:SetScript("OnClick",function(self) if self.available~=false then callback() end end)
    return b
end
local function available(b,yes)
    if b.available==yes then return end
    b.available=yes
    if b.SetEnabled then b:SetEnabled(yes) elseif yes and b.Enable then b:Enable() elseif not yes and b.Disable then b:Disable() end
    b.caption:SetTextColor(unpack(yes and C.ink or C.disabled))
end
local function icon(parent,spec)
    local f=CreateFrame("Frame",nil,parent);f:SetAllPoints();f:EnableMouse(false)
    if spec==K.flight or spec==K.portal then
        local texture=f:CreateTexture(nil,"ARTWORK")
        texture:SetAllPoints()
        texture:SetTexture(spec==K.flight and "Interface\\Icons\\INV_Feather_02" or "Interface\\Icons\\Spell_Arcane_PortalStormWind")
    elseif f.CreateLine then
        for _,p in ipairs(spec.lines) do
            local line=f:CreateLine(nil,"OVERLAY")
            line:SetStartPoint("CENTER",f,p[1]*.6,p[2]*.6);line:SetEndPoint("CENTER",f,p[3]*.6,p[4]*.6)
            line:SetThickness(2);line:SetColorTexture(unpack(spec.accent))
        end
    else
        -- Compatibility with older layout-only hosts: badge still names kind.
        local t=label(f,18,spec.accent,"GameFontNormalLarge");t:SetPoint("CENTER")
        t:SetText(spec.badge=="BOAT" and "B" or spec.badge=="ZEPPELIN" and "Z" or "F")
    end
    return f
end
function AT.CreateTransitGlyph(parent,kind)
    if parent and K[kind] then return icon(parent,K[kind]) end
end
local function distanceText(v)
    if not v then return "Unavailable" end
    if v<1000 then return ("%d yd"):format(math.floor(v+.5)) end
    local s=("%.1f"):format(v/1000)
    return s.."k yd"
end
local function etaText(v)
    if not v then return "Unavailable" end
    local s=math.floor(v+.5)
    if s<60 then return ("%ds est."):format(s) end
    if s<3600 then return ("%dm %02ds est."):format(math.floor(s/60),s%60) end
    return ("%dh %02dm est."):format(math.floor(s/3600),math.floor(s/60)%60)
end
local function parentBounds()
    local w,h=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    if not num(w) or w<=0 then w=1920 end
    if not num(h) or h<=0 then h=1080 end
    return w,h
end
local function clampPos(x,y)
    local w,h=parentBounds()
    local ph=safe(popup.GetHeight,popup)
    return math.max(0,math.min(math.max(0,w-width),x)),
        math.min(0,math.max(math.min(0,-h+(num(ph) and ph or 250)),y))
end
-- Center over the ordinary, visible NQT tracker without linking frame
-- hierarchies. Saved drag coordinates always win. Both use UIParent units.
function AT.GetTravelHeaderAnchor(w,h)
    if not num(w) or not num(h) or w<=0 or h<=0 then return end
    local p=field(AT.char,"transitPopupPosition")
    local a,b=field(p,"x"),field(p,"y")
    local pw,ph=parentBounds()
    if num(a) and num(b) then
        return math.max(0,math.min(math.max(0,pw-w),a)),math.min(0,math.max(math.min(0,-ph+h),b))
    end
    local ok,cx,top,span=pcall(AT.GetQuestHUDTravelBounds)
    if not ok or not num(cx) or not num(top) or not num(span) or span<=0 or top<=0 then return end
    local x,y=cx-w*.5,top-ph+h+4
    if x>=0 and x+w<=pw and y<=0 and y>=-ph+h then return x,y end
end
local function position()
    if dragging then return end
    local w=parentBounds()
    local x,y=AT.GetTravelHeaderAnchor(width,safe(popup.GetHeight,popup))
    if not x then x,y=clampPos((w-width)/2,-136) end
    if ui.x==x and ui.y==y then return end
    popup:ClearAllPoints();popup:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,y)
    ui.x,ui.y=x,y
end
local function savePosition()
    local l,t=safe(popup.GetLeft,popup),safe(popup.GetTop,popup)
    local pl,pt=safe(UIParent.GetLeft,UIParent),safe(UIParent.GetTop,UIParent)
    if not (num(l) and num(t) and num(pl) and num(pt) and rawequal(owner,AT.char)) then return end
    local x,y=clampPos(l-pl,t-pt)
    AT.char.transitPopupPosition={x=x,y=y};ui.x,ui.y=x,y
    popup:ClearAllPoints();popup:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,y)
end
local function updateControls()
    if not ui then return end
    local yes=shownIntent and activeLeg() and not current.riding and not hiddenLegs[current.legKey] and outOfCombat()
        and not onTaxi()
    available(ui.focus,not not (yes and type(AT.FocusTransitBoardingPoint)=="function"))
    available(ui.skip,not not (yes and type(AT.SkipTransitForRoute)=="function"))
end
local function fade(want,immediate)
    if not popup then return end
    if not immediate and shownIntent==want then updateControls();return end
    shownIntent=want
    popup:SetScript("OnUpdate",nil)
    updateControls()
    if immediate then
        popup:SetAlpha(want and 1 or 0)
        if want then popup:Show() else popup:Hide() end
        return
    end
    local alpha=safe(popup.GetAlpha,popup)
    if not num(alpha) then alpha=want and 0 or 1 end
    local target=want and 1 or 0
    if want then popup:Show() elseif not popup:IsShown() then popup:SetAlpha(0);return end
    if math.abs(target-alpha)<.001 then if not want then popup:Hide() end;return end
    local elapsed=0
    popup:SetScript("OnUpdate",function(self,dt)
        if not num(dt) or dt<0 then return end
        elapsed=math.min(.14,elapsed+dt)
        self:SetAlpha(alpha+(target-alpha)*(elapsed/.14))
        if elapsed>=.14 then self:SetScript("OnUpdate",nil);if target==0 then self:Hide() end end
    end)
end
local render
local function action(which)
    local p=current
    if not p or p.riding or not exact(p) or not shownIntent or mode=="minimized" or not outOfCombat() or onTaxi() then return end
    local accepted
    if which=="focus" then
        accepted=safe(AT.FocusTransitBoardingPoint,p.routeKey,p.jobID,p.legKey,p.board.map,p.board.x,p.board.y)
    elseif which=="skip" then
        accepted=safe(AT.SkipTransitForRoute,p.routeKey,p.jobID,p.legKey)
    end
    -- A callback can synchronously publish the next route. Never alter it
    -- using feedback or dismissal from the receipt that just became stale.
    if not rawequal(current,p) then return end
    if accepted==true and which=="skip" then hiddenLegs[p.legKey]=true;notice=nil;fade(false)
    elseif accepted==true then notice=nil;render()
    else notice=which=="focus" and "Boarding point is no longer current." or "Walking-only route is unavailable.";render() end
end
local function construct()
    if popup then return true end
    if type(CreateFrame)~="function" or not UIParent then return false end
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetSize(width,260);f:SetFrameStrata("MEDIUM");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(false)
    f:SetAlpha(0);f:Hide()
    popup=f;ui={}
    ui.head=CreateFrame("Frame",nil,f);ui.head:SetHeight(32);ui.head:SetPoint("TOPLEFT",1,-1);ui.head:SetPoint("TOPRIGHT",-1,-1)
    ui.heading=label(ui.head,12,C.muted,"GameFontNormalSmall")
    ui.heading:SetPoint("LEFT",12,0);ui.heading:SetJustifyV("MIDDLE")
    ui.drag=CreateFrame("Button",nil,ui.head);ui.drag:SetPoint("TOPLEFT");ui.drag:SetPoint("BOTTOMRIGHT",-70,0)
    ui.drag:EnableMouse(true);ui.drag:RegisterForDrag("LeftButton")
    ui.drag:SetScript("OnDragStart",function()
        if shownIntent and activeLeg() and outOfCombat() then dragging=true;popup:StartMoving() end
    end)
    ui.drag:SetScript("OnDragStop",function()
        if dragging then dragging=nil;popup:StopMovingOrSizing();savePosition() end
    end)
    ui.drag:SetScript("OnEnter",function(self) tooltip(self,"Transit guidance","Drag to reposition. No character movement is automated.") end)
    ui.drag:SetScript("OnLeave",hideTip);ui.drag:SetScript("OnHide",hideTip)
    ui.min=button(ui.head,"-",C.skip,C.skipHot,function()
        if not activeLeg() or hiddenLegs[current.legKey] or not shownIntent then return end
        if mode=="minimized" then mode=nil else mode="minimized" end;render()
    end,"Minimize or expand this transit leg.")
    ui.min:SetSize(28,22);ui.min:SetPoint("TOPRIGHT",-34,-5)
    ui.close=button(ui.head,"×",C.skip,C.skipHot,function()
        if current and activeLeg() then hiddenLegs[current.legKey]=true;mode=nil;notice=nil;fade(false) end
    end,"Dismiss this transit leg. New routes can show a new notice.")
    ui.close:SetSize(28,22);ui.close:SetPoint("TOPRIGHT",-4,-5)
    ui.body=CreateFrame("Frame",nil,f);ui.body:EnableMouse(false)
    ui.body:SetPoint("TOPLEFT",1,-33);ui.body:SetPoint("BOTTOMRIGHT",-1,1)
    ui.iconTile=CreateFrame("Frame",nil,ui.head);ui.iconTile:SetSize(24,24);ui.iconTile:SetPoint("TOP",0,-2)
    ui.iconTile:EnableMouse(false)
    ui.icons={}
    for k,spec in pairs(K)do ui.icons[k]=icon(ui.iconTile,spec);ui.icons[k]:Hide() end
    ui.title=label(ui.body,15,C.gold,"GameFontNormal",true)
    ui.action=label(ui.body,14,C.ink,"GameFontHighlight",true)
    ui.detail=label(ui.body,12,C.muted,"GameFontHighlightSmall",true)
    for _,t in ipairs({ui.title,ui.action,ui.detail}) do t:SetJustifyH("CENTER") end
    ui.focus=button(ui.body,"Focus map",C.focus,C.focusHot,function()action("focus")end,
        "Show the current boarding point without replacing the final destination.")
    ui.skip=button(ui.body,"Skip transit (walk instead)",C.skip,C.skipHot,function()action("skip")end,
        "Ask the routing engine for a walking-only route to the same destination.")
    ui.note=label(ui.body,11,C.gold,"GameFontHighlightSmall",true)
    ui.note:SetJustifyH("CENTER");ui.note:SetText("")
    position()
    return true
end
render=function()
    local p=current
    if not p or not activeLeg() or hiddenLegs[p.legKey] or onTaxi() then fade(false,true);return end
    if not construct() then return end
    if p.riding then
        local live=safe(AT.GetActiveTransitPopup)
        if field(live,"jobID")~=p.jobID or field(live,"routeKey")~=p.routeKey or field(live,"legKey")~=p.legKey
            or field(live,"stage")~="aboard" or field(live,"kind")~=p.kind then fade(false,true);return end
    end
    local spec=K[p.kind]
    local status=notice or (not outOfCombat() and (p.connectionOnly and "Flight connection. Controls available after combat."
        or p.approachOnly and "Final boarding path not mapped. Controls available after combat." or "Map and walking controls available after combat.")
        or p.connectionOnly and "Flight connection. Continue the route after landing."
        or p.kind=="portal" and p.approachOnly and "Enter the portal manually. Final access and exit paths are not mapped."
        or p.kind=="lift" and p.approachOnly and "Wait for the lift to reach your level. Board manually; final paths are not mapped."
        or p.approachOnly and "Final boarding and arrival paths are not mapped. Board manually." or "")
    -- Route refreshes may update distance/ETA frequently. Avoid relayout,
    -- font measurement, frame creation and point writes for stable content.
    local riding=p.riding
    local heading=AT.GetTransitDisplayTitle(p.routeKey) or spec.badge
    local detail=""
    if not riding then
        local info=p.stage=="approach" and p.land.name or "From "..p.board.name
        if p.distanceYards then info=info.."  ·  "..distanceText(p.distanceYards) end
        if p.etaSeconds then info=info.."  ·  "..etaText(p.etaSeconds)..(p.approachOnly and " to approach" or " to board") end
        detail=info
    else status="" end
    if painted and painted.kind==p.kind and painted.mode==mode and painted.title==heading
        and painted.detail==detail and painted.board==p.board.name and painted.land==p.land.name
        and painted.status==status and painted.approachOnly==p.approachOnly
        and painted.connectionOnly==p.connectionOnly and painted.stage==p.stage then position();fade(true);return end
    painted={kind=p.kind,mode=mode,title=heading,detail=detail,board=p.board.name,land=p.land.name,
        status=status,approachOnly=p.approachOnly,connectionOnly=p.connectionOnly,stage=p.stage}
    ui.iconTile:SetShown(mode~="minimized")
    if mode=="minimized" then
        setText(ui.heading,spec.badge..(riding and "  ·  IN TRANSIT" or p.connectionOnly and "  ·  CONNECTION" or p.approachOnly and "  ·  APPROACH ONLY" or "  ·  NEXT LEG"))
        setText(ui.min.caption,"+");ui.body:Hide();popup:SetHeight(34);position();fade(true);return
    end
    ui.body:Show();setText(ui.heading,"");setText(ui.min.caption,"-")
    ui.skip.tipTitle=p.connectionOnly and "Skip flight (walk instead)" or "Skip transit (walk instead)"
    ui.skip.tipText=p.connectionOnly and "Walk to the next transport connection instead of taking this flight."
        or "Ask the routing engine for a walking-only route to the same destination."
    setText(ui.skip.caption,ui.skip.tipTitle)
    for k,v in pairs(ui.icons)do v:SetShown(k==p.kind) end
    local caption
    if riding then
        caption=(p.kind=="boat" and "Sailing to " or "Traveling to ")..p.land.name
    elseif p.stage=="approach" then
        caption="Walk to "..p.board.name
        detail=spec.badge.."  ·  To "..detail
    elseif p.kind=="lift" then caption="Wait for the lift toward "..p.land.name
    elseif p.kind=="portal" then caption="Enter portal toward "..p.land.name
    else caption=spec.action..p.land.name end
    local inner,y=width-26,0
    local function row(t,text,h)
        t:SetShown(text~="")
        setText(t,text)
        if text=="" then return end
        local size=measured(t,inner,h)
        place(t,ui.body,12,y,inner,size);y=y+size+3
    end
    row(ui.title,heading,18)
    row(ui.action,caption,17)
    row(ui.detail,detail,15)
    ui.focus:SetShown(not riding);ui.skip:SetShown(not riding)
    if not riding then
        place(ui.focus,ui.body,12,y+2,106,25);place(ui.skip,ui.body,124,y+2,inner-112,25)
        y=y+32
    end
    row(ui.note,status,14)
    popup:SetHeight(34+y);position()
    fade(true)
end
local function resetOwner()
    if rawequal(owner,AT.char) and rawequal(settings,AT.db) then return end
    current=nil;owner=AT.char;settings=AT.db;highWater=-1;clearedJob=nil
    hiddenLegs,completedLegs={},{};routeKey,mode,notice,painted=nil,nil,nil,nil
    if dragging and popup then dragging=nil;safe(popup.StopMovingOrSizing,popup) end
    fade(false,true);if popup and type(AT.char)=="table" then position() end
end
local function retireDisabled()
    if current then clearedJob=highWater end
    current=nil;mode=nil;notice=nil;fade(false,true)
end
local zoning,awaitingVerifiedUpdate=false,false
local function installWatch()
    if watch or type(CreateFrame)~="function" then return end
    watch=CreateFrame("Frame")
    for _,e in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED",
        "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE","PLAYER_UPDATE_RESTING"})do
        safe(watch.RegisterEvent,watch,e)
    end
    watch:SetScript("OnEvent",function(_,event)
        resetOwner()
        if event=="PLAYER_LEAVING_WORLD" then
            -- A real boat/zeppelin journey crosses a loading screen. Hide
            -- the leg without making its entire multi-leg job terminal.
            zoning=true;awaitingVerifiedUpdate=true;fade(false,true);return
        end
        if event=="PLAYER_ENTERING_WORLD" then zoning=false;awaitingVerifiedUpdate=true;fade(false,true);return end
        if zoning or awaitingVerifiedUpdate then return end
        if not enabled() then retireDisabled();return end
        if activeLeg() and current.kind=="flight" and onTaxi() then
            completedLegs[current.legKey]=true;current.stage="aboard";mode=nil;notice=nil;fade(false,true);return
        end
        render();updateControls()
    end)
end
-- Return acceptance of a current/terminal receipt, not visibility. The old
-- floating advice should stay suppressed even when this leg is minimized,
-- dismissed or boarded. A nil payload with jobID is a terminal clear for
-- that job; only a newer job can publish another leg afterwards.
-- A temporarily unverified target/pose is not terminal cancellation.
-- Preserve the existing job and dismissal/boarding receipts but clear
-- visibility and actionable ownership until the exact job republishes.
local suspendedJob
function AT.SuspendTransitPopup(r,j,l)
    resetOwner()
    if not enabled() or not current or not ordinary(r) or not ordinary(j) or not ordinary(l)
        or current.routeKey~=r or current.jobID~=j or current.legKey~=l then return false end
    suspendedJob=j;awaitingVerifiedUpdate=true;fade(false,true)
    return true
end
function AT.UpdateTransitPopup(payload,jobID)
    resetOwner();if not enabled() then retireDisabled();return false end
    installWatch()
    if not ordinary(payload) then return false end
    if payload==nil then
        local j=jobID
        if not integer(j,0,9007199254740991) or j<highWater then return false end
        highWater=j;clearedJob=j;current=nil;notice=nil;mode=nil;suspendedJob=nil;fade(false)
        return true
    end
    local p=decode(payload)
    if not p or p.jobID<highWater or clearedJob and p.jobID<=clearedJob then return false end
    if p.stage=="aboard" and (p.kind=="boat" or p.kind=="zeppelin" or p.kind=="skycutter") and not p.approachOnly then
        -- Only the planner may confirm boarding. Never turn approach ETA into a sailing time.
        local live=safe(AT.GetActiveTransitPopup)
        if rawequal(live,payload) then
            p.board,p.land=point(field(payload,"board")),point(field(payload,"land"))
            p.riding=p.board and p.land and true or nil
        end
    end

    -- Equal job IDs cannot switch destination ownership, regress an
    -- approach/boarding phase, or publish a new active transit leg before
    -- the prior one was boarded/completed. A replan with a new job can
    -- choose differently. Validate before modifying any dismissal state.
    if current and p.jobID==highWater then
        if p.routeKey~=routeKey then return false end
        if p.legKey~=current.legKey then
            if not completedLegs[current.legKey] or p.stage=="aboard" or p.stage=="complete" then return false end
        else
            if p.kind~=current.kind or (p.stage=="approach" or p.stage=="boarding") and (p.approachOnly~=current.approachOnly or p.connectionOnly~=current.connectionOnly) then return false end
            if current.board and p.board then
                local a,b,c,d=current.board,p.board,current.land,p.land
                if a.map~=b.map or a.x~=b.x or a.y~=b.y or a.name~=b.name or c.map~=d.map
                    or c.x~=d.x or c.y~=d.y or c.name~=d.name then return false end
            end
            if current.stage=="boarding" and p.stage=="approach" then return false end
            if current.stage=="complete" and p.stage=="aboard" then return false end
        end
    end
    if p.routeKey==routeKey and completedLegs[p.legKey] and (p.stage=="approach" or p.stage=="boarding") then return false end
    if routeKey~=p.routeKey then
        routeKey=p.routeKey;hiddenLegs,completedLegs={},{};mode=nil;notice=nil
    elseif current and current.legKey~=p.legKey then
        mode=nil;notice=nil
    end
    highWater=p.jobID
    current=p;suspendedJob=nil
    if not zoning then awaitingVerifiedUpdate=false end
    if p.riding then completedLegs[p.legKey]=true;notice=nil end
    if p.stage=="complete" or p.stage=="aboard" and not p.riding or p.kind=="flight" and onTaxi() then
        completedLegs[p.legKey]=true;mode=nil;notice=nil;fade(false,true)
    elseif not zoning and not awaitingVerifiedUpdate then render() else fade(false,true) end
    return true
end
function AT.IsTransitPopupCurrent(r,j,l)
    resetOwner()
    if not enabled() then retireDisabled();return false end
    if not current or suspendedJob==current.jobID or not ordinary(r) or not ordinary(j) or not ordinary(l) then return false end
    return (r==nil or r==current.routeKey)
        and (j==nil or j==current.jobID)
        and (l==nil or l==current.legKey)
end
-- Intentionally no native map calls or automatic travel in this module.
