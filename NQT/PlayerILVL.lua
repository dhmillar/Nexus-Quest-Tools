local _,AT=...
local frame,window,shortcut,scroll,body,summary,hooked
local active,ownRequest=false,false
local ordered,roster,cache,attempted,rows,retries={},{},{},{},{},{}
local pending,timer,hover,nextInspect,rangeUntil,busyTimer
local generation=0
local interval,timeout,ttl=2.25,4,120
local worker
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
local function now() return GetTime() end
local function current(r)
    if r.unit=="player" then local _,equipped=safe(GetAverageItemLevel);return level(equipped) end
    local old=cache[r.guid]
    if old and old.untilTime>now() then return old.value end
end
local function shown(f) return f and f:IsShown() end
local function combat() return safe(InCombatLockdown)==true end
local function canRead()
    return C_PaperDollInfo and type(C_PaperDollInfo.GetInspectItemLevel)=="function"
        and type(NotifyInspect)=="function" and type(CanInspect)=="function"
end
local function available(r)
    return r and id(r.unit)==r.guid and safe(UnitIsConnected,r.unit)~=false
        and safe(CanInspect,r.unit,false)==true
end
local function inspectVisible(f)
    if not f then return false end
    local visible=safe(f.IsVisible,f)
    if visible~=nil then return visible==true end
    return safe(f.IsShown,f)==true
end
local function inspectBusy()
    -- Blizzard leaves the selected paper-doll tab shown when its parent
    -- closes. Native Inspect owns the channel only while a view is visible.
    return inspectVisible(InspectFrame) or inspectVisible(InspectPaperDollFrame)
        or (inspectVisible(PlayerSpellsFrame) and safe(PlayerSpellsFrame.IsInspecting,PlayerSpellsFrame)==true)
end
local function schedule(delay)
    if not active or timer or not C_Timer or not C_Timer.NewTimer then return end
    local g=generation
    timer=C_Timer.NewTimer(delay or .05,function()
        if g~=generation then return end
        timer,busyTimer=nil,nil;worker()
    end)
end
local function clearTimer()
    if timer then timer:Cancel();timer=nil end
    busyTimer=nil
end
local function add(unit)
    local guid=id(unit)
    if not guid or roster[guid] then return end
    local name=safe(GetUnitName,unit,true) or safe(UnitName,unit)
    if type(name)~="string" or name=="" or name==UNKNOWNOBJECT then return end
    local _,class=safe(UnitClass,unit)
    local row={guid=guid,unit=unit,name=name,class=class}
    roster[guid]=row;ordered[#ordered+1]=row
end
local function rebuild(reset)
    ordered,roster={},{}
    add("player")
    local n=safe(GetNumGroupMembers)
    n=finite(n) and math.max(0,math.min(40,math.floor(n))) or 0
    if safe(IsInRaid)==true then
        for i=1,n do add("raid"..i) end
    elseif n>1 then
        for i=1,math.min(n-1,4) do add("party"..i) end
    end
    for k in pairs(cache) do if reset or not roster[k] then cache[k]=nil end end
    for k in pairs(attempted) do if reset or not roster[k] then attempted[k]=nil end end
    for k in pairs(retries) do if reset or not roster[k] then retries[k]=nil end end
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
    handle:SetScript("OnDragStart",function(self)
        self.nqtDragged=true;f:StartMoving()
    end)
    handle:SetScript("OnDragStop",function(self)
        f:StopMovingOrSizing()
        local xx,yy=f:GetCenter()
        local cx,cy=UIParent:GetCenter()
        if AT.char and finite(xx) and finite(yy) and finite(cx) and finite(cy) then
            AT.char[key]={xx-cx,yy-cy}
        end
        if C_Timer and C_Timer.After then C_Timer.After(0,function() self.nqtDragged=nil end)
        else self.nqtDragged=nil end
    end)
end
local function tried(r) return attempted[r.guid] and attempted[r.guid]>now() end
local function status(r)
    if r.unit~="player" and safe(UnitIsConnected,r.unit)==false then return "Offline" end
    local value=levelText(current(r))
    if value then return value,true end
    if pending and pending.guid==r.guid then return "Inspecting..." end
    if r.unit=="player" or not canRead() then return "Unavailable" end
    if not available(r) then return "Out of range" end
    if combat() then return "After combat" end
    if inspectBusy() then return "Inspect in use" end
    if tried(r) then return "Unavailable" end
    if (retries[r.guid] or 0)>=2 then return "Unavailable" end
    return "Waiting..."
end
local function paint()
    if not shown(window) then return end
    body:SetHeight(math.max(1,#ordered*23))
    for i,r in ipairs(ordered) do
        local row=rows[i]
        if not row then
            row=CreateFrame("Frame",nil,body)
            row:SetHeight(23);row:SetPoint("TOPLEFT",body,"TOPLEFT",0,-(i-1)*23)
            row:SetPoint("TOPRIGHT",body,"TOPRIGHT",0,-(i-1)*23)
            local bg=row:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints()
            bg:SetColorTexture(.9,.77,.56,i%2==0 and .045 or .018)
            row.name=label(row,"GameFontHighlight");row.name:SetPoint("LEFT",8,0)
            row.name:SetWidth(208);row.name:SetJustifyH("LEFT");row.name:SetWordWrap(false)
            row.value=label(row,"GameFontHighlight");row.value:SetPoint("RIGHT",-8,0)
            rows[i]=row
        end
        local color=RAID_CLASS_COLORS and r.class and RAID_CLASS_COLORS[r.class]
        row.name:SetTextColor(color and color.r or .91,color and color.g or .87,color and color.b or .76)
        row.name:SetText(r.name)
        local value,known=status(r)
        row.value:SetTextColor(known and 1 or .68,known and .90 or .63,known and .71 or .56)
        row.value:SetText(value);row:Show()
    end
    for i=#ordered+1,#rows do rows[i]:Hide() end
    summary:SetText(#ordered>1 and ("%d players • equipped gear"):format(#ordered) or "Join a party or raid to see your group.")
end
local function tooltipUnit(t)
    local _,u=safe(t.GetUnit,t)
    return id(u)
end
local function tipString(r)
    local v=safe(UnitIsConnected,r.unit)~=false and levelText(current(r))
    return "Equipped item level: "..(v or "Unavailable")
end
local function paintHover()
    local h=hover
    if not h or not shown(GameTooltip) or tooltipUnit(GameTooltip)~=h.guid or not roster[h.guid] then return end
    local fs=h.index and _G["GameTooltipTextLeft"..h.index]
    if fs and safe(fs.GetText,fs)==h.text then
        h.text=tipString(roster[h.guid]);fs:SetText(h.text)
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
        if fs and safe(fs.GetText,fs)==h.text then paintHover();schedule();return end
    end
    local text=tipString(r)
    t:AddLine(text,.97,.81,.50)
    local index=safe(t.NumLines,t)
    hover={guid=guid,text=text,index=finite(index) and index or nil}
    schedule()
end
local function interest()
    return shown(window) or (hover and shown(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid])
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
    if pending then
        if t<pending.deadline then schedule(pending.deadline-t);return end
        pending=nil
    end
    if not canRead() or combat() then paint();return end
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
            and (retries[r.guid] or 0)<2 and available(r)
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
                    and (retries[p.guid] or 0)<2 then
                    local due=tried(p) and math.max(.1,attempted[p.guid]-t) or 4
                    future=future and math.min(future,due) or due
                end
            end
            if future then schedule(math.min(future,rangeUntil-t)) end
        end
        return
    end
    if t<(nextInspect or 0) then schedule(nextInspect-t);return end
    attempted[r.guid]=t+15
    retries[r.guid]=(retries[r.guid] or 0)+1
    pending={guid=r.guid,deadline=t+timeout}
    nextInspect=t+interval
    ownRequest=true;local ok=pcall(NotifyInspect,r.unit);ownRequest=false
    if not ok then pending=nil end
    paint()
    schedule(ok and timeout or interval)
end
local function event(_,e,guid)
    if not active then return end
    if e=="UNIT_IN_RANGE_UPDATE" then
        if shown(window) then rangeUntil=now()+60;schedule() end
        return
    end
    if e=="INSPECT_READY" then
        if not plain(guid) or not pending or guid~=pending.guid then return end
        local r=roster[guid]
        pending=nil;clearTimer()
        if r and id(r.unit)==guid and not inspectBusy() and not combat() then
            local value=level(safe(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel,r.unit))
            if value then cache[guid]={value=value,untilTime=now()+ttl};retries[guid]=nil end
        end
        paintHover();paint();schedule()
        return
    end
    if e=="GROUP_ROSTER_UPDATE" or e=="PLAYER_ENTERING_WORLD" or e=="UNIT_NAME_UPDATE" then
        rebuild(e=="PLAYER_ENTERING_WORLD")
        if pending and not roster[pending.guid] then pending=nil;clearTimer() end
    end
    if e=="PLAYER_REGEN_DISABLED" then pending=nil;clearTimer() end
    paint();paintHover()
    if interest() then schedule() end
end
local function makeWindow()
    window=CreateFrame("Frame","NQTPlayerILVLWindow",UIParent,"BackdropTemplate")
    window:SetSize(358,380);window:SetFrameStrata("DIALOG");fill(window,.075,.063,.048,.99)
    local header=CreateFrame("Frame",nil,window)
    header:SetPoint("TOPLEFT",6,-4);header:SetPoint("TOPRIGHT",-56,-4);header:SetHeight(43)
    movable(window,"playerILVLWindowPoint",0,0,header)
    local title=label(header,"GameFontNormalLarge");title:SetPoint("TOPLEFT",10,-8);title:SetText("Player ILVL")
    summary=label(window)
    summary:SetPoint("TOPLEFT",16,-39);summary:SetTextColor(.77,.69,.55)
    local close=button(window,nil,"×",29,26);close:SetPoint("TOPRIGHT",-9,-8)
    close:SetScript("OnClick",function() window:Hide() end)
    local refresh=button(window,nil,"Refresh",76,24);refresh:SetPoint("TOPRIGHT",-13,-39)
    refresh:SetScript("OnClick",function()
        -- Keep any in-flight request so a stale reply cannot satisfy a new one.
        rebuild(true)
        if pending and roster[pending.guid] then attempted[pending.guid]=now()+15;retries[pending.guid]=1 end
        rangeUntil=now()+60;paint();schedule()
    end)
    local name=label(window,"GameFontNormal");name:SetPoint("TOPLEFT",21,-68);name:SetText("Player")
    local column=label(window,"GameFontNormal");column:SetPoint("TOPRIGHT",-36,-68);column:SetText("Item level")
    scroll=CreateFrame("ScrollFrame","NQTPlayerILVLScroll",window,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",13,-92);scroll:SetPoint("BOTTOMRIGHT",-30,34)
    body=CreateFrame("Frame",nil,scroll);body:SetSize(314,1);scroll:SetScrollChild(body)
    local hint=label(window);hint:SetPoint("BOTTOMLEFT",16,12);hint:SetTextColor(.72,.65,.54)
    hint:SetText("Nearby group members only. Inspects pause in combat.")
    window:SetScript("OnHide",function()
        rangeUntil=nil
        if frame.UnregisterEvent then frame:UnregisterEvent("UNIT_IN_RANGE_UPDATE") end
        if not interest() then clearTimer() end
    end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="NQTPlayerILVLWindow" end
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
    rangeUntil=now()+60
    pcall(frame.RegisterEvent,frame,"UNIT_IN_RANGE_UPDATE")
    window:Show();paint();schedule()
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
        local function clear() if active then hover=nil end end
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
        active=false;generation=generation+1;clearTimer();pending=nil;hover=nil
        frame:UnregisterAllEvents()
        if window then window:Hide() end
        if shortcut then shortcut:Hide() end
        ordered,roster,cache,attempted,retries={},{},{},{},{}
        return
    end
    if not active then
        active=true
        if not frame then frame=CreateFrame("Frame");frame:SetScript("OnEvent",event) end
        for _,e in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE","INSPECT_READY",
            "PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
            pcall(frame.RegisterEvent,frame,e)
        end
        if not inspectHooked and type(NotifyInspect)=="function" and hooksecurefunc then
            inspectHooked=pcall(hooksecurefunc,"NotifyInspect",function()
                if active and not ownRequest then
                    pending=nil;nextInspect=now()+interval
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
