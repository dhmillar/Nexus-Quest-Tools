local _,AT=...
local frame,window,shortcut,scroll,body,summary,hooked
local active,ownRequest=false,false
local ordered,roster,cache,attempted,rows,retries={},{},{},{},{},{}
local pending,timer,hover,nextInspect,rangeUntil,busyTimer,groupInspectLease
local generation=0
local interval,timeout,ttl=2.25,4,120
local worker,paint,refreshExpiry
local expiryTimer,expiryAt
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end
        if not plain(b) then b=nil end
        return a,b
    end
end
local function finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local function id(unit)
    if type(unit)~="string" or safe(UnitIsPlayer,unit)~=true then return end
    local guid=safe(UnitGUID,unit)
    if type(guid)=="string" and guid:match("^Player%-") then return guid end
end
local function level(v)
    if finite(v) and v>0 then return math.floor(v*10+.5)/10 end
end
local function levelText(v) return v and (v%1==0 and ("%d"):format(v) or ("%.1f"):format(v)) or nil end
local function now() local t=safe(GetTime);if finite(t) and t>=0 then return t end end
local function current(r)
    if r.unit=="player" then local _,equipped=safe(GetAverageItemLevel);return level(equipped) end
    local old=cache[r.guid]
    local t=now()
    if old and t and t>=old.at and old.untilTime>t then return old.value end
end
local function shown(f) return f and safe(f.IsShown,f)==true end
local function combat() return safe(InCombatLockdown)==true end
local function outOfCombat() return safe(InCombatLockdown)==false end
local function canRead()
    return C_PaperDollInfo and type(C_PaperDollInfo.GetInspectItemLevel)=="function"
        and type(NotifyInspect)=="function" and type(CanInspect)=="function"
end
local function available(r)
    return r and id(r.unit)==r.guid and safe(UnitIsConnected,r.unit)==true
        and safe(CanInspect,r.unit,false)==true
end
local function inspectVisible(f)
    if not f then return false end
    local ok,method=pcall(function()return f.IsVisible end)
    if not ok or not plain(method) then return end
    if method~=nil then
        if type(method)~="function" then return end
        local visible=safe(method,f)
        if type(visible)=="boolean" then return visible end
        return -- current native visibility unavailable: never use stale shown flag
    end
    local shown=safe(f.IsShown,f)
    if type(shown)=="boolean" then return shown end
end
local function inspectBusy()
    -- Known closed stock windows only. Unknown current native visibility
    -- cannot authorize replacing a player's ordinary manual inspection.
    if InspectFrame and inspectVisible(InspectFrame)~=false or InspectPaperDollFrame and inspectVisible(InspectPaperDollFrame)~=false then return true end
    if PlayerSpellsFrame then
        local visible=inspectVisible(PlayerSpellsFrame)
        if visible==nil or visible==true and safe(PlayerSpellsFrame.IsInspecting,PlayerSpellsFrame)~=false then return true end
    end
    return false
end
-- Only an accepted native asynchronous timer owns a worker/expiry
-- callback; a rejected, cancelled or premature closure is never a reason
-- to inspect or read another player's cached result.
local function armTimer(delay,run)
    if not C_Timer then return end
    local function try(fn,needsCancel)
        if type(fn)~="function" then return end
        local ticket={armed=false,started=now(),delay=delay}
        local ok,handle=pcall(fn,delay,function()
            if not ticket.armed then ticket.premature=true;return end
            run(ticket)
        end)
        if not ok or not plain(handle) or handle==false then return end
        if needsCancel then
            local valid,canCancel=pcall(function()return handle and type(handle.Cancel)=="function" end)
            if not valid or not canCancel then return end
            if ticket.premature then safe(handle.Cancel,handle);return end
            ticket.handle=handle
        elseif ticket.premature then return end
        ticket.armed=true
        return ticket
    end
    return try(C_Timer.NewTimer,true) or try(C_Timer.After,false)
end
local function cancelTicket(ticket)
    if not ticket then return end
    ticket.armed=false
    if ticket.handle then safe(ticket.handle.Cancel,ticket.handle) end
end
local lastClock
local function clockEpoch(t)
    if not t then return false end
    if lastClock and t<lastClock then
        -- A native clock domain reset cannot retain future-dated cache,
        -- cooldown or reply receipts. Preserve the native cadence on restart.
        pending=nil;cache,attempted,retries={},{},{}
        nextInspect=t+interval;rangeUntil=shown(window) and t+60 or nil
        local old=timer;timer,busyTimer=nil,nil;cancelTicket(old)
        old=expiryTimer;expiryTimer,expiryAt=nil,nil;cancelTicket(old)
        if groupInspectLease then groupInspectLease.canceled=nil end
    end
    lastClock=t;return true
end
local function schedule(delay)
    if not active then return end
    local t=now();if not clockEpoch(t) then return end
    if timer then
        local old=timer
        if old.started and (t<old.started or t>=old.started+old.delay+.5) then
            timer,busyTimer=nil,nil;cancelTicket(old)
        else
            if not old.started then old.started=t end
            return
        end
    end
    local g=generation
    timer=armTimer(delay or .05,function(ticket)
        if g~=generation or timer~=ticket then return end
        timer,busyTimer=nil,nil;worker()
    end)
end
local function clearTimer()
    local old=timer
    timer,busyTimer=nil,nil
    cancelTicket(old)
end
local function add(unit,nameProof)
    local guid=id(unit)
    if not guid then return end
    if roster[guid] then return guid end
    local name=safe(GetUnitName,unit,true) or safe(UnitName,unit)
    if type(name)~="string" or name=="" or name==UNKNOWNOBJECT then return end
    local _,class=safe(UnitClass,unit)
    local row={guid=guid,unit=unit,name=name,class=class}
    roster[guid]=row;ordered[#ordered+1]=row
    if nameProof and not nameProof.refused then
        local i=#ordered
        if not nameProof.insert and not nameProof.roster[guid] then
            nameProof.insert=i
        else
            local before=nameProof.order[i-(nameProof.insert and 1 or 0)]
            if not before or before.guid~=guid then nameProof.refused=true end
        end
    end
    return guid
end
local function rebuild(reset,proveHoverRoster,proveNameInsert)
    local nameProof=proveNameInsert and {order=ordered,roster=roster}
    ordered,roster={},{}
    if groupInspectLease then groupInspectLease.canceled=nil end
    local self=add("player",nameProof)
    local count=safe(GetNumGroupMembers)
    local n=finite(count) and math.max(0,math.min(40,math.floor(count))) or 0
    local raid=safe(IsInRaid)
    local raidSelf
    if raid==true then
        for i=1,n do
            local guid=add("raid"..i,nameProof)
            if proveHoverRoster and guid and guid==self then raidSelf=true end
        end
    elseif n>1 then
        for i=1,math.min(n-1,4) do add("party"..i,nameProof) end
    end
    for k in pairs(cache) do if reset or not roster[k] then cache[k]=nil end end
    for k in pairs(attempted) do if reset or not roster[k] then attempted[k]=nil end end
    for k in pairs(retries) do if reset or not roster[k] then retries[k]=nil end end
    -- The old normalization is fine for drawing a partial list, but cannot
    -- prove a nearby hover actor is no longer in the group.
    if proveHoverRoster and count==n then
        if n==0 then return raid==false and #ordered==1 end
        return n>=2 and ((raid==true and raidSelf) or (raid==false and n<=5)) and #ordered==n
    end
    -- A name notice can qualify only the sole new displayed group row.
    -- Check against the previous paint without reading any unit a second time.
    local i=nameProof and not nameProof.refused and nameProof.insert
    if i and #ordered==#nameProof.order+1 and ordered[i].unit~="player" then
        local old,painted=nameProof.order[i],rows[i]
        if old and painted and painted.owner==old.guid then return nil,painted.nqtY,ordered[i].unit end
    end
end
local function fill(f,r,g,b,a)
    local art="Interface/Buttons/WHITE8X8"
    f:SetBackdrop({bgFile=art,edgeFile=art,edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
    f:SetBackdropColor(r,g,b,a or 1);f:SetBackdropBorderColor(.43,.33,.20,1)
end
local function label(parent,template)
    return parent:CreateFontString(nil,"OVERLAY",template or "GameFontHighlightSmall")
end
local function button(parent,name,text,w,h)
    local b=CreateFrame("Button",name,parent,"BackdropTemplate")
    b:SetSize(w,h);fill(b,.14,.109,.077)
    local l=label(b)
    l:SetPoint("CENTER");l:SetTextColor(.98,.85,.60);l:SetText(text)
    b.caption=l
    return b
end
local function floatingShortcut()
    local b=CreateFrame("Button","NQTPlayerILVLShortcut",UIParent,"BackdropTemplate")
    b:SetSize(49,31);fill(b,.14,.109,.077)
    local crest=b:CreateTexture(nil,"ARTWORK")
    crest:SetPoint("CENTER",b,"CENTER",0,0);crest:SetSize(29,29)
    crest:SetTexture("Interface\\AddOns\\NQT\\MinimapAT.tga")
    -- Keep the NQT crest square and make the mixed-case label legible over
    -- its bright flames. These regions add no input or change the hitbox.
    local badge=b:CreateTexture(nil,"OVERLAY",nil,1)
    badge:SetPoint("BOTTOM",b,"BOTTOM",0,1);badge:SetSize(29,13)
    badge:SetColorTexture(.025,.020,.016,.95)
    local text=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall",2)
    text:SetPoint("CENTER",badge,"CENTER",0,0)
    local face=safe(text.GetFont,text)
    if type(face)=="string" and text.SetFont then text:SetFont(face,11,"OUTLINE") end
    text:SetTextColor(1,.98,.89)
    text:SetText("iLvL")
    return b
end
local function movable(f,key,x,y,handle)
    f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
    local pos=AT.char and AT.char[key]
    local px,py=type(pos)=="table" and pos[1],type(pos)=="table" and pos[2]
    f:SetPoint("CENTER",UIParent,"CENTER",finite(px) and px or x,finite(py) and py or y)
    handle=handle or f
    handle:EnableMouse(true);handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnMouseDown",function(self,mouse)
        if mouse=="LeftButton" and self.nqtReleased==self.nqtDragged then self.nqtDragged,self.nqtReleased=nil,nil end
    end)
    handle:SetScript("OnDragStart",function(self)
        local receipt={owner=AT.char,guid=id("player")}
        self.nqtDragged,self.nqtReleased=receipt,nil
        local ok,result=pcall(f.StartMoving,f)
        if not ok or not plain(result) or result==false then self.nqtDragged=nil end
    end)
    handle:SetScript("OnDragStop",function(self)
        local receipt=self.nqtDragged
        if not receipt or self.nqtReleased==receipt then return end
        self.nqtReleased=receipt -- suppress this actual hardware release only
        local stopped,result=pcall(f.StopMovingOrSizing,f)
        local xx,yy=safe(f.GetCenter,f)
        local cx,cy=safe(UIParent.GetCenter,UIParent)
        if stopped and plain(result) and result~=false and AT.char and AT.char==receipt.owner and receipt.guid
            and id("player")==receipt.guid and finite(xx) and finite(yy) and finite(cx) and finite(cy) then
            AT.char[key]={xx-cx,yy-cy}
        end
        if C_Timer and type(C_Timer.After)=="function" then
            local armed,premature
            local ok,value=pcall(C_Timer.After,0,function()
                if armed==nil then premature=true;return end
                if armed and self.nqtDragged==receipt and self.nqtReleased==receipt then self.nqtDragged,self.nqtReleased=nil,nil end
            end)
            armed=ok and plain(value) and value~=false and not premature
        end
    end)
end
local function tried(r) local t=now();return not t or attempted[r.guid] and attempted[r.guid]>t end
local function spareFor(r)
    local lease=groupInspectLease
    if (retries[r.guid] or 0)==2 and lease and not lease.used and lease.canceled and lease.canceled[r.guid]==r
        and roster[r.guid]==r and lease.window==window and lease.character==AT.char and lease.settings==AT.db
        and AT.db and AT.db.enabled==true and AT.db.playerILVLEnabled==true then return lease end
end
local function attemptable(r) return (retries[r.guid] or 0)<2 or spareFor(r)~=nil end
local function status(r)
    if r.unit~="player" and safe(UnitIsConnected,r.unit)==false then return "Offline" end
    local value=levelText(current(r))
    if value then return value,true end
    if pending and pending.guid==r.guid then return "Inspecting..." end
    if r.unit=="player" or not canRead() then return "Unavailable" end
    if not available(r) then return "Out of range" end
    if not outOfCombat() then return combat() and "After combat" or "Unavailable" end
    if inspectBusy() then return "Inspect in use" end
    if tried(r) then return "Unavailable" end
    if not attemptable(r) then return "Unavailable" end
    return "Waiting..."
end
local bottomInset=20
local textMin,textMax,textStep=85,160,5
local textPrefs={pct=100,tableTop=92}
local function textKeyOwner(scope)
    return scope and AT.db==scope.db and AT.char==scope.char and AT.db.enabled==true
        and AT.db.playerILVLEnabled==true and scope.window==window and scope.drawer==textPrefs.drawer
        and scope.slider==textPrefs.slider and safe(scope.window.IsVisible,scope.window)==true
        and safe(scope.drawer.IsVisible,scope.drawer)==true and safe(scope.slider.IsVisible,scope.slider)==true
end
local function textPercent(n)
    if not finite(n) then return 100 end
    return math.max(textMin,math.min(textMax,math.floor(n/textStep+.5)*textStep))
end
local function sizedText(f,cap)
    if not f then return end
    if not f.nqtBaseFont then
        local ok,face,size,flags=pcall(f.GetFont,f)
        if ok and plain(face) and plain(size) and plain(flags) and type(face)=="string" and finite(size) and size>0 then
            f.nqtBaseFont={face,size,flags}
        end
    end
    local base=f.nqtBaseFont
    if not base then return end
    local px=math.max(8,math.floor(base[2]*math.min(textPrefs.pct,cap or textMax)/100+.5))
    if px~=f.nqtFontSize then
        if safe(f.SetFont,f,base[1],px,base[3])~=false then f.nqtFontSize=px end
    end
end
local function textWidth(f)
    local w=safe(f.GetUnboundedStringWidth,f) or safe(f.GetStringWidth,f)
    if finite(w) then return math.max(0,w) end
    local s=safe(f.GetText,f) or ""
    return #s*(f.nqtFontSize or 12)*.57
end
local function textHeight(f,width)
    local native=safe(f.GetStringHeight,f)
    local leading=math.ceil((f.nqtFontSize or 12)*1.16)
    if finite(native) and native>0 then return math.ceil(math.max(leading,native)) end
    return leading*math.max(1,math.ceil(textWidth(f)/math.max(1,width)))
end
local function atText(f,x,y,width)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",x,-y);f:SetWidth(math.max(1,width))
    f:SetWordWrap(true)
    if f.SetNonSpaceWrap then f:SetNonSpaceWrap(true) end
end
local function limits()
    local sw,sh=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    local w=finite(sw) and sw>0 and math.min(780,math.max(1,math.floor(sw)-12)) or 780
    local h=finite(sh) and sh>0 and math.min(760,math.max(1,math.floor(sh)-12)) or 760
    return math.min(306,w),math.min(240,h),w,h
end
local function clampSize(w,h)
    local minW,minH,maxW,maxH=limits()
    return math.max(minW,math.min(maxW,w)),math.max(minH,math.min(maxH,h))
end
local function finishResize()
    if not window or not window.resizing then return end
    window.resizing=nil;window:StopMovingOrSizing()
    local w,h=clampSize(window:GetWidth(),window:GetHeight())
    window:SetSize(w,h)
    if AT.char then
        AT.char.playerILVLWindowSize={math.floor(w+.5),math.floor(h+.5)}
        local x,y=window:GetCenter()
        local px,py=UIParent:GetCenter()
        if finite(x) and finite(y) and finite(px) and finite(py) then AT.char.playerILVLWindowPoint={x-px,y-py} end
    end
end
local function fitWindow()
    local minW,minH,maxW,maxH=limits()
    if window.SetResizeBounds then window:SetResizeBounds(minW,minH,maxW,maxH)
    elseif window.SetMinResize and window.SetMaxResize then
        window:SetMinResize(minW,minH);window:SetMaxResize(maxW,maxH)
    end
    local size=AT.char and AT.char.playerILVLWindowSize
    local w=type(size)=="table" and size[1]
    local h=type(size)=="table" and size[2]
    if not finite(w) or w<=0 then w=358 end
    if not finite(h) or h<=0 then h=380 end
    window:SetSize(clampSize(w,h))
end
local function layoutWindow()
    local width=window:GetWidth()
    local offset=shown(textPrefs.drawer) and 66 or 0
    local grouped=#ordered>1
    textPrefs.tableTop=(grouped and 92 or 70)+offset
    sizedText(window.title,125);sizedText(summary,120)
    sizedText(window.playerColumn,135);sizedText(window.levelColumn,135)
    body:SetWidth(math.max(1,width-44))
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",13,-textPrefs.tableTop);scroll:SetPoint("BOTTOMRIGHT",-30,bottomInset)
    local labelsTop=(grouped and 68 or 46)+offset
    window.playerColumn:ClearAllPoints()
    window.playerColumn:SetPoint("TOPLEFT",21,-labelsTop)
    window.levelColumn:ClearAllPoints()
    window.levelColumn:SetPoint("TOPRIGHT",-36,-labelsTop)
    summary:ClearAllPoints();summary:SetPoint("TOPLEFT",16,-39-offset)
    summary:SetWidth(math.max(1,width-38))
    if textPrefs.value then textPrefs.value:SetText(textPrefs.pct.."%") end
end
local function rowTextLayout(row,width)
    local inner=math.max(1,width-16)
    local valueWidth=math.min(math.max(39,textWidth(row.value)+3),math.max(1,math.floor(inner*.45)))
    local nameWidth=math.max(1,inner-valueWidth-8)
    atText(row.name,8,4,nameWidth)
    atText(row.value,width-8-valueWidth,4,valueWidth)
    return math.max(23,8+math.max(textHeight(row.name,nameWidth),textHeight(row.value,valueWidth)))
end
paint=function(geometryOnly, rosterAnchor, nameY, nameUnit, eventUnit)
    if not shown(window) then return end
    local oldOffset=safe(scroll.GetVerticalScroll,scroll)
    local preserveRoster=(rosterAnchor==true or nameY~=nil) and not geometryOnly and finite(oldOffset) and oldOffset>0
        and (rosterAnchor==true or (nameY and nameY<=oldOffset and plain(eventUnit) and eventUnit==nameUnit))
        and safe(window.IsVisible,window)==true
    local anchor,inside
    if (geometryOnly or preserveRoster) and finite(oldOffset) and oldOffset>0 then
        for _,r in ipairs(rows) do
            if r:IsShown() and r.nqtY and r.nqtY<=oldOffset and r.nqtY+r:GetHeight()>oldOffset then
                anchor,inside=r.owner,oldOffset-r.nqtY;break
            end
        end
    end
    if preserveRoster and (type(anchor)~="string" or not roster[anchor]) then anchor,inside=nil,nil end
    local pos,targetOffset=0,nil
    for i,r in ipairs(ordered) do
        local row=rows[i]
        if not row then
            row=CreateFrame("Frame",nil,body)
            local bg=row:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints()
            bg:SetColorTexture(.9,.77,.56,i%2==0 and .045 or .018)
            row.name=label(row,"GameFontHighlight")
            row.name:SetJustifyH("LEFT")
            row.value=label(row,"GameFontHighlight");row.value:SetJustifyH("RIGHT")
            rows[i]=row
        end
        row.width=body:GetWidth()
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT",body,"TOPLEFT",0,-pos)
        row:SetPoint("TOPRIGHT",body,"TOPRIGHT",0,-pos)
        sizedText(row.name);sizedText(row.value)
        if not geometryOnly or row.owner~=r.guid then
            local changedOwner=row.owner~=r.guid
            row.owner=r.guid
            local color=RAID_CLASS_COLORS and r.class and RAID_CLASS_COLORS[r.class]
            local red,green,blue=color and color.r or .91,color and color.g or .87,color and color.b or .76
            if changedOwner or row.nameR~=red or row.nameG~=green or row.nameB~=blue then
                row.name:SetTextColor(red,green,blue)
                row.nameR,row.nameG,row.nameB=red,green,blue
            end
            if changedOwner or row.displayName~=r.name then
                row.name:SetText(r.name);row.displayName=r.name
            end
            local value,known=status(r)
            known=known==true
            if changedOwner or row.levelKnown~=known then
                row.value:SetTextColor(known and 1 or .68,known and .90 or .63,known and .71 or .56)
                row.levelKnown=known
            end
            if changedOwner or row.displayLevel~=value then
                row.value:SetText(value);row.displayLevel=value
            end
        end
        local height=rowTextLayout(row,row.width)
        row.nqtY=pos;row:SetHeight(height)
        if row.owner==anchor and finite(inside) then targetOffset=pos+math.min(inside,height-1) end
        pos=pos+height;row:Show()
    end
    for i=#ordered+1,#rows do rows[i]:Hide() end
    body:SetHeight(math.max(1,pos))
    summary:SetText(#ordered>1 and ("%d players • equipped gear"):format(#ordered) or "")
    if #ordered>1 and textWidth(summary)>summary:GetWidth() then summary:SetText(("%d players"):format(#ordered)) end
    summary:SetShown(#ordered>1)
    local maxOffset=math.max(0,pos-math.max(1,window:GetHeight()-textPrefs.tableTop-bottomInset))
    if finite(oldOffset) then
        local adjusted=math.min(targetOffset or oldOffset,maxOffset)
        if adjusted~=oldOffset then
            local fallback=math.min(oldOffset,maxOffset)
            if preserveRoster and adjusted~=fallback then
                if safe(InCombatLockdown)==false then safe(scroll.SetVerticalScroll,scroll,adjusted)
                elseif fallback~=oldOffset then scroll:SetVerticalScroll(fallback) end
            else scroll:SetVerticalScroll(adjusted) end
        end
    end
end
local function tooltipUnit(t)
    local _,u=safe(t.GetUnit,t)
    return id(u)
end
local function tipString(r)
    local v=safe(UnitIsConnected,r.unit)~=false and levelText(current(r))
    return "Equipped item level: "..(v or "Unavailable")
end
local function paintHover(completeRoster)
    local h=hover
    if not h or not shown(GameTooltip) or tooltipUnit(GameTooltip)~=h.guid then return end
    local r=roster[h.guid]
    local remove=completeRoster and (not r or (r.unit=="player" and #ordered<2))
    if not r and not remove then return end
    local fs=h.index and _G["GameTooltipTextLeft"..h.index]
    if remove then
        if fs and safe(fs.GetText,fs)==h.text then fs:SetText("") end
        hover=nil
    elseif fs and safe(fs.GetText,fs)==h.text then
        h.text=tipString(r);fs:SetText(h.text)
    end
end
local function tooltip(t)
    if not active or t~=GameTooltip then return end
    local guid=tooltipUnit(t)
    local r=guid and roster[guid]
    if not r or id(r.unit)~=guid or (#ordered<2 and r.unit=="player") then return end
    local h=hover
    if h and h.guid==guid then
        local fs=h.index and _G["GameTooltipTextLeft"..h.index]
        if fs and safe(fs.GetText,fs)==h.text then paintHover();refreshExpiry();schedule();return end
    end
    local text=tipString(r)
    t:AddLine(text,.97,.81,.50)
    local index=safe(t.NumLines,t)
    hover={guid=guid,text=text,index=finite(index) and index or nil}
    refreshExpiry();schedule()
end
local function interest()
    return shown(window) or (hover and shown(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid])
end
-- The worker intentionally stops once a visible group/hover has positive
-- results. A result still has a finite lifetime; without a separate deadline
-- the painted value could outlive its cache forever when no native event fires.
-- One timer tracks only the earliest visible positive result. It never issues
-- an inspection directly; the ordinary worker retains cadence and ownership.
local function clearExpiry()
    local old=expiryTimer
    expiryTimer,expiryAt=nil,nil
    cancelTicket(old)
end
refreshExpiry=function()
    local due
    local t=now()
    if not clockEpoch(t) then clearExpiry();return end
    local function consider(r)
        local v=r and r.unit~="player" and cache[r.guid]
        if v and t>=v.at and v.untilTime>t and (not due or v.untilTime<due) then due=v.untilTime end
    end
    if active and AT.db and AT.db.enabled==true and AT.db.playerILVLEnabled==true then
        if inspectVisible(window) then for _,r in ipairs(ordered) do consider(r) end end
        if hover and inspectVisible(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid then consider(roster[hover.guid]) end
    end
    if due==expiryAt and expiryTimer then return end
    clearExpiry()
    if not due or not C_Timer then return end
    local g,db,char=generation,AT.db,AT.char
    expiryAt=due
    expiryTimer=armTimer(math.max(.01,due-t),function(ticket)
        if expiryTimer~=ticket then return end
        expiryTimer,expiryAt=nil,nil
        if not active or generation~=g or db~=AT.db or char~=AT.char
            or db.enabled~=true or db.playerILVLEnabled~=true then return end
        local visible=inspectVisible(window)
        local hovered=hover and inspectVisible(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid]
        if not (visible or hovered) then return end
        -- Redraw without changing the group's order or grabbing inspect
        -- ownership; an already active request remains governed by its timer.
        if visible then paint(nil,true) end
        if hovered then paintHover() end
        refreshExpiry()
        schedule()
    end)
    if not expiryTimer then expiryAt=nil end
end
local hookedInspectFrames=setmetatable({},{__mode="k"})
local function inspectClosed()
    if not active or not interest() or inspectBusy() then return end
    -- Only replace the busy retry, never an owned reply or cadence timer.
    if busyTimer and timer==busyTimer then clearTimer() end
    schedule()
end
local function hookInspectClose(f)
    if f and not hookedInspectFrames[f] and type(f.HookScript)=="function" then
        hookedInspectFrames[f]=pcall(f.HookScript,f,"OnHide",inspectClosed) or nil
    end
end
worker=function()
    if not active or not interest() then return end
    local t=now()
    if not clockEpoch(t) then pending=nil;paint();paintHover();clearExpiry();return end
    if pending then
        if t>=pending.started and t<pending.deadline then schedule(pending.deadline-t);return end
        pending=nil
    end
    if not canRead() or not outOfCombat() then paint();return end
    if inspectBusy() then
        hookInspectClose(InspectFrame)
        hookInspectClose(InspectPaperDollFrame)
        hookInspectClose(PlayerSpellsFrame)
        paint()
        if shown(window) and t<(rangeUntil or 0) then schedule(4);busyTimer=timer end
        return
    end
    local function eligible(r)
        return r and r.unit~="player" and not current(r) and not tried(r)
            and attemptable(r) and available(r)
    end
    local r=hover and shown(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid]
    if not eligible(r) then
        r=nil
        if shown(window) then for _,p in ipairs(ordered) do if eligible(p) then r=p;break end end end
    end
    if not r then
        paint()
        -- Range updates only hint that eligibility may have changed;
        -- independently recheck briefly while the list is actually visible.
        if shown(window) and t<(rangeUntil or 0) then
            local future
            for _,p in ipairs(ordered) do
                if p.unit~="player" and not current(p) and safe(UnitIsConnected,p.unit)~=false
                    and attemptable(p) then
                    local due=tried(p) and math.max(.1,attempted[p.guid]-t) or 4
                    future=future and math.min(future,due) or due
                end
            end
            if future then schedule(math.min(future,rangeUntil-t)) end
        end
        return
    end
    if t<(nextInspect or 0) then schedule(nextInspect-t);return end
    local tries=retries[r.guid] or 0
    local lease=shown(window) and safe(window.IsVisible,window)==true and groupInspectLease or nil
    if tries>=2 then
        if not lease or spareFor(r)~=lease then return end
        -- Spending is attached to the actual call, including a native refusal.
        lease.used=true
        lease.canceled=nil
    end
    attempted[r.guid]=t+15
    retries[r.guid]=tries+1
    local request={guid=r.guid,unit=r.unit,deadline=t+timeout,started=t,
        groupLease=lease,groupRoster=lease and roster or nil}
    pending=request
    nextInspect=t+interval
    ownRequest=true;local ok,result=pcall(NotifyInspect,r.unit);ownRequest=false
    local accepted=ok and plain(result) and (result==nil or result==true)
    if pending==request then
        if accepted then request.issued=true else pending=nil end
    end
    paint()
    schedule(accepted and timeout or interval)
end
local function preserveCombatRetry()
    local request=pending
    local lease=request and request.groupLease
    if not (request and request.issued and lease and lease==groupInspectLease and not lease.used
        and lease.character==AT.char and lease.settings==AT.db and lease.window==window
        and AT.db and AT.db.enabled==true and AT.db.playerILVLEnabled==true
        and request.groupRoster==roster and shown(window)
        and not (lease.canceled and lease.canceled[request.guid])) then return end
    local row=roster[request.guid]
    local tries=retries[request.guid]
    if not (row and row.unit==request.unit and tries and tries>0 and tries<=2
        and safe(window.IsVisible,window)==true and combat() and not inspectBusy()) then return end
    local t=now()
    if not (finite(t) and t>=request.started and t<request.deadline and id(row.unit)==request.guid
        and pending==request and groupInspectLease==lease and not lease.used
        and request.groupRoster==roster and roster[request.guid]==row
        and lease.character==AT.char and lease.settings==AT.db and retries[request.guid]==tries) then return end
    -- Remember eligibility, not a shared spend. Ordinary successes still win.
    lease.canceled=lease.canceled or {}
    lease.canceled[request.guid]=row
end
-- UNIT_NAME_UPDATE also fires for newly visible creatures. Only discard
-- positively identified ordinary non-player aliases, never a direct group
-- token or an unreadable/recycled/possibly relevant player name update.
local function unrelatedCreatureName(unit)
    if not plain(unit) or type(unit)~="string" then return false end
    if not (unit:match("^nameplate[1-9]%d*$") or unit=="target" or unit=="mouseover"
        or unit=="focus" or unit=="pet" or unit=="targettarget" or unit=="focustarget"
        or unit=="mouseovertarget" or unit=="pettarget") then return false end
    if safe(UnitIsPlayer,unit)~=false then return false end
    local guid=safe(UnitGUID,unit)
    return type(guid)=="string" and (guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")~=nil
        or guid:match("^Pet%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")~=nil or guid:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")~=nil)
end
local function event(_,e,guid)
    if not active then return end
    if e=="UNIT_NAME_UPDATE" and unrelatedCreatureName(guid) then return end
    if e=="DISPLAY_SIZE_CHANGED" or e=="UI_SCALE_CHANGED" then
        if window then finishResize();fitWindow();layoutWindow();paint(true) end
        return
    end
    if e=="UNIT_IN_RANGE_UPDATE" then
        if shown(window) then local t=now();rangeUntil=t and t+60 or nil;schedule() end
        return
    end
    if e=="INSPECT_READY" then
        if not plain(guid) or not pending or not pending.issued or guid~=pending.guid then return end
        local request,r=pending,roster[guid]
        local t=now();local readable=clockEpoch(t)
        local exact=readable and pending==request and t>=request.started and t<request.deadline
        pending=nil;clearTimer()
        if exact and r and id(r.unit)==guid and not inspectBusy() and outOfCombat() then
            local value=level(safe(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel,r.unit))
            if value then
                cache[guid]={value=value,at=t,untilTime=t+ttl}
                retries[guid]=nil
                local proof=groupInspectLease and groupInspectLease.canceled
                if proof then proof[guid]=nil end
            end
        end
        paintHover();paint();refreshExpiry();schedule()
        return
    end
    local hoverRoster,nameY,nameUnit
    local lease=groupInspectLease
    if e=="GROUP_ROSTER_UPDATE" or e=="PLAYER_ENTERING_WORLD" or e=="UNIT_NAME_UPDATE" then
        hoverRoster,nameY,nameUnit=rebuild(e=="PLAYER_ENTERING_WORLD",e=="GROUP_ROSTER_UPDATE" and hover~=nil,
            e=="UNIT_NAME_UPDATE" and type(guid)=="string" and lease and lease.window==window
                and lease.character==AT.char and lease.settings==AT.db)
        if shown(window) then layoutWindow() end
        if pending and not roster[pending.guid] then pending=nil;clearTimer() end
    end
    if e=="PLAYER_REGEN_DISABLED" then
        preserveCombatRetry()
        pending=nil;clearTimer()
        local scope=textPrefs.keyboardOwner
        textPrefs.keyboardOwner=nil
        local s=textPrefs.slider
        if shown(textPrefs.drawer) and s and type(s.EnableKeyboard)=="function" then
            local prior=textPrefs.resumeKeyboard
            local owned=textKeyOwner(scope)
            local arming=owned or textKeyOwner(prior)
            local was=arming and safe(s.IsKeyboardEnabled,s)
            local off=pcall(s.EnableKeyboard,s,false)
            if owned and was==true and off then textPrefs.resumeKeyboard=scope
            elseif not off or not prior or not arming or was~=false then textPrefs.resumeKeyboard=nil end
        else textPrefs.resumeKeyboard=nil end
    elseif e=="PLAYER_REGEN_ENABLED" then
        local scope=textPrefs.resumeKeyboard
        textPrefs.resumeKeyboard=nil
        if textKeyOwner(scope) and safe(InCombatLockdown)==false then
            local s=scope.slider
            if safe(s.IsKeyboardEnabled,s)==false and type(s.EnableKeyboard)=="function"
                and pcall(s.EnableKeyboard,s,true) then textPrefs.keyboardOwner=scope end
        end
    end
    paint(nil,e=="GROUP_ROSTER_UPDATE",nameY,nameUnit,guid);paintHover(hoverRoster)
    refreshExpiry()
    if interest() then schedule() end
end
local function makeWindow()
    window=CreateFrame("Frame","NQTPlayerILVLWindow",UIParent,"BackdropTemplate")
    window:SetResizable(true);window:SetFrameStrata("DIALOG");fill(window,.075,.063,.048,.99)
    local header=CreateFrame("Frame",nil,window)
    header:SetPoint("TOPLEFT",6,-4);header:SetPoint("TOPRIGHT",-105,-4);header:SetHeight(33)
    movable(window,"playerILVLWindowPoint",0,0,header)
    local title=label(header,"GameFontNormalLarge");title:SetPoint("TOPLEFT",10,-8);title:SetText("Player ILVL")
    window.title=title
    summary=label(window)
    summary:SetPoint("TOPLEFT",16,-39);summary:SetTextColor(.77,.69,.55)
    local function input(b)
        -- All header controls must win over the mouse-enabled title strip.
        if b.SetFrameLevel and header.GetFrameLevel then b:SetFrameLevel(header:GetFrameLevel()+2) end
        b:EnableMouse(true)
        if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
        if b.Enable then b:Enable() end
        return b
    end
    local close=input(button(window,"NQTPlayerILVLClose","×",29,26));close:SetPoint("TOPRIGHT",-9,-8)
    close:SetScript("OnClick",function() window:Hide() end)
    local gear=input(button(window,"NQTPlayerILVLSettings","",26,26))
    gear:SetPoint("RIGHT",close,"LEFT",-4,0)
    local refresh=input(button(window,"NQTPlayerILVLRefresh","",26,26))
    refresh:SetPoint("RIGHT",gear,"LEFT",-4,0)
    local arrow=refresh:CreateTexture(nil,"ARTWORK")
    arrow:SetSize(18,18);arrow:SetPoint("CENTER")
    arrow:SetTexture("Interface\\AddOns\\NQT\\ResumeAuto.tga")
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(refresh,"Refresh group","Other group members' item levels come from their last successful inspection. Click to refresh. Nearby inspections resume after combat.")
    end
    refresh:SetScript("OnClick",function()
        -- Keep any in-flight request so a stale reply cannot satisfy a new one.
        if shown(window) then groupInspectLease={window=window,character=AT.char,settings=AT.db} end
        rebuild(true)
        local t=now();clockEpoch(t)
        if t and pending and roster[pending.guid] then attempted[pending.guid]=t+15;retries[pending.guid]=1 end
        rangeUntil=t and t+60 or nil
        paint();refreshExpiry();schedule()
    end)
    window.playerColumn=label(window,"GameFontNormal");window.playerColumn:SetText("Player")
    window.levelColumn=label(window,"GameFontNormal");window.levelColumn:SetText("Item level")
    scroll=CreateFrame("ScrollFrame","NQTPlayerILVLScroll",window,"UIPanelScrollFrameTemplate")
    body=CreateFrame("Frame",nil,scroll);body:SetHeight(1);scroll:SetScrollChild(body)
    -- Draw the same rounded outline and tooth proportions used by the
    -- Character gear control with native textures (no font glyph needed).
    local paintCog={}
    for i=1,8 do
        local angle=(i-1)*math.pi/4
        for part=1,2 do
            local t=gear:CreateTexture(nil,"ARTWORK")
            local radius=part==1 and 7 or 4.8
            t:SetPoint("CENTER",gear,"CENTER",math.cos(angle)*radius,math.sin(angle)*radius)
            t:SetSize(part==1 and 3.7 or 5.1,part==1 and 3.2 or 2.3)
            if t.SetRotation then t:SetRotation(part==1 and angle or angle+math.pi/2) end
            paintCog[#paintCog+1]=t
        end
    end
    local drawer=CreateFrame("Frame","NQTPlayerILVLTextSettings",window,"BackdropTemplate")
    textPrefs.drawer=drawer
    drawer:SetPoint("TOPLEFT",9,-36);drawer:SetPoint("TOPRIGHT",-9,-36);drawer:SetHeight(61)
    if drawer.SetFrameLevel and gear.GetFrameLevel then drawer:SetFrameLevel(gear:GetFrameLevel()+2) end
    drawer:EnableMouse(true);fill(drawer,.103,.083,.060,.99)
    local heading=label(drawer,"GameFontNormal");heading:SetPoint("TOPLEFT",12,-8);heading:SetText("Text size")
    local percent=label(drawer,"GameFontHighlight")
    percent:SetPoint("TOPRIGHT",-12,-8);textPrefs.value=percent
    local slider=CreateFrame("Slider","NQTPlayerILVLTextSize",drawer,"BackdropTemplate")
    textPrefs.slider=slider
    slider:SetPoint("TOPLEFT",46,-37);slider:SetPoint("TOPRIGHT",-46,-37);slider:SetHeight(13)
    slider:SetOrientation("HORIZONTAL");slider:EnableMouse(true);fill(slider,.072,.056,.039)
    slider:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Horizontal")
    slider:SetMinMaxValues(textMin,textMax);slider:SetValueStep(textStep)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValue(textPrefs.pct)
    local less=button(drawer,"NQTPlayerILVLTextLess","−",25,21);less:SetPoint("TOPLEFT",12,-32)
    local more=button(drawer,"NQTPlayerILVLTextMore","+",25,21);more:SetPoint("TOPRIGHT",-12,-32)
    local function setControlKey(on)
        textPrefs.keyboardOwner,textPrefs.resumeKeyboard=nil,nil
        if type(slider.EnableKeyboard)=="function" then
            local want=on and safe(InCombatLockdown)==false
            if pcall(slider.EnableKeyboard,slider,not not want) and want and type(AT.char)=="table" and AT.db then
                textPrefs.keyboardOwner={db=AT.db,char=AT.char,window=window,drawer=drawer,slider=slider}
            end
        end
        safe(slider.SetPropagateKeyboardInput,slider,true)
    end
    local function showTextDrawer(on)
        drawer:SetShown(on)
        setControlKey(on)
        for _,t in ipairs(paintCog) do
            if on then t:SetColorTexture(1,.79,.41,1) else t:SetColorTexture(.91,.83,.68,1) end
        end
        if shown(window) and window:GetWidth()>1 then layoutWindow();paint(true) end
    end
    local function apply(n)
        if not shown(drawer) or not shown(window) then return end
        n=textPercent(n)
        if n==textPrefs.pct then return end
        textPrefs.pct=n
        if AT.char then AT.char.playerILVLTextScale=n end
        layoutWindow();paint(true)
    end
    slider:SetScript("OnValueChanged",function(_,v) apply(v) end)
    if slider.HookScript then slider:HookScript("OnMouseDown",function() setControlKey(true) end) end
    slider:SetScript("OnKeyDown",function(self,key)
        if not shown(drawer) or not shown(window) then return end
        local k=key=="LEFT" and textPrefs.pct-textStep or key=="RIGHT" and textPrefs.pct+textStep
            or key=="HOME" and textMin or key=="END" and textMax
        safe(self.SetPropagateKeyboardInput,self,not k and key~="ESCAPE")
        if k then self:SetValue(textPercent(k))
        elseif key=="ESCAPE" then
            showTextDrawer(false)
            -- Stop this key before the default window-close handler sees it.
            safe(self.SetPropagateKeyboardInput,self,false)
        end
    end)
    if slider.EnableMouseWheel then
        slider:EnableMouseWheel(true)
        slider:SetScript("OnMouseWheel",function(self,d)
            if shown(drawer) and finite(d) and d~=0 then self:SetValue(textPercent(textPrefs.pct+(d>0 and textStep or -textStep))) end
        end)
    end
    less:SetScript("OnClick",function() if shown(drawer) then slider:SetValue(textPercent(textPrefs.pct-textStep)) end end)
    more:SetScript("OnClick",function() if shown(drawer) then slider:SetValue(textPercent(textPrefs.pct+textStep)) end end)
    gear:SetScript("OnClick",function() if shown(window) then showTextDrawer(not shown(drawer)) end end)
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(gear,"Player ILVL settings","Adjust the text size without changing the window size.")
        AT.AttachSettingsTooltip(slider,"Text size","Drag the slider, use the plus/minus buttons, or press Left and Right. Home and End jump to either limit.")
    end
    showTextDrawer(false)
    window:SetScript("OnHide",function()
        groupInspectLease=nil
        showTextDrawer(false)
        rangeUntil=nil;finishResize()
        if frame.UnregisterEvent then frame:UnregisterEvent("UNIT_IN_RANGE_UPDATE") end
        refreshExpiry()
        if not interest() then clearTimer() end
    end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="NQTPlayerILVLWindow" end
    local grip=CreateFrame("Button","NQTPlayerILVLResizeGrip",window)
    grip:SetSize(18,18);grip:SetPoint("BOTTOMRIGHT",-3,3)
    local handle=grip:CreateTexture(nil,"ARTWORK");handle:SetAllPoints()
    handle:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" and shown(window) and not window.resizing then
            window.resizing=true;window:StartSizing("BOTTOMRIGHT")
        end
    end)
    grip:SetScript("OnMouseUp",function(_,mouse)
        if mouse=="LeftButton" then finishResize() end
    end)
    window:SetScript("OnSizeChanged",function()
        if not shown(window) then return end
        layoutWindow();paint(true)
    end)
    fitWindow();layoutWindow()
    window:Hide()
end
function AT.TogglePlayerILVL()
    if not active then return end
    if not window then makeWindow() end
    if shown(window) then window:Hide();return end
    rebuild(false)
    for k in pairs(attempted) do
        if not pending or pending.guid~=k then attempted[k]=nil;retries[k]=nil end
    end
    local t=now();clockEpoch(t);rangeUntil=t and t+60 or nil
    pcall(frame.RegisterEvent,frame,"UNIT_IN_RANGE_UPDATE")
    groupInspectLease={window=window,character=AT.char,settings=AT.db}
    window:Show()
    textPrefs.pct=textPercent(AT.char and AT.char.playerILVLTextScale)
    textPrefs.slider:SetValue(textPrefs.pct)
    fitWindow();layoutWindow()
    paint();refreshExpiry();schedule()
end
local function hook()
    if hooked or not GameTooltip then return end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        hooked=pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Unit,tooltip)
    elseif GameTooltip.HookScript then
        hooked=pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipSetUnit",tooltip)
    end
    if not hooked then return end
    if GameTooltip.HookScript then
        local function clear() if active then hover=nil;refreshExpiry() end end
        pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipCleared",clear)
        pcall(GameTooltip.HookScript,GameTooltip,"OnHide",clear)
    end
end
local inspectHooked
function AT.RefreshPlayerILVL()
    local d=AT.db
    local wanted=d and d.enabled==true and d.playerILVLEnabled==true
    if not wanted then
        if not active then return end
        local h=hover
        local fs=h and h.index and _G["GameTooltipTextLeft"..h.index]
        if fs and shown(GameTooltip) and tooltipUnit(GameTooltip)==h.guid and safe(fs.GetText,fs)==h.text then
            fs:SetText("")
        end
        active=false;generation=generation+1;clearTimer();clearExpiry();pending=nil;hover=nil;groupInspectLease=nil
        frame:UnregisterAllEvents()
        if window then window:Hide() end
        if shortcut then shortcut:Hide() end
        ordered,roster,cache,attempted,retries={},{},{},{},{};lastClock=nil;nextInspect=nil;rangeUntil=nil
        return
    end
    if not active then
        active=true
        if not frame then frame=CreateFrame("Frame");frame:SetScript("OnEvent",event) end
        for _,e in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE","INSPECT_READY",
            "PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
            pcall(frame.RegisterEvent,frame,e)
        end
        if not inspectHooked and type(NotifyInspect)=="function" and hooksecurefunc then
            inspectHooked=pcall(hooksecurefunc,"NotifyInspect",function(unit)
                if active and not ownRequest then
                    local t=now();clockEpoch(t)
                    local request=pending
                    local row=request and roster[request.guid]
                    if t and shown(window) and row and row.unit==request.unit and t>=request.started and t<request.deadline
                        and (retries[request.guid] or 0)>0 and plain(unit) and type(unit)=="string" then
                        local incoming=safe(UnitGUID,unit)
                        -- A known different inspectee supersedes this request. Keep
                        -- the original cooldown, but don't count it as a failure.
                        if type(incoming)=="string" and incoming:match("^Player%-") and incoming~=request.guid
                            and safe(UnitGUID,request.unit)==request.guid then
                            retries[request.guid]=retries[request.guid]-1
                        end
                    end
                    pending=nil;nextInspect=t and t+interval or nextInspect
                    clearTimer()
                    if interest() then schedule(interval) end
                end
            end)
        end
        hook();rebuild(true)
    end
    if d.playerILVLFloating and not shortcut then
        shortcut=floatingShortcut()
        shortcut:SetFrameStrata("MEDIUM")
        movable(shortcut,"playerILVLShortcutPoint",215,-100)
        shortcut:SetScript("OnClick",function(self) if not self.nqtDragged then AT.TogglePlayerILVL() end end)
        if AT.AttachSettingsTooltip then AT.AttachSettingsTooltip(shortcut,"Player ILVL","Click to view your group's equipped item levels. Drag to move.") end
    end
    if shortcut then shortcut:SetShown(d.playerILVLFloating==true) end
    paint()
end
