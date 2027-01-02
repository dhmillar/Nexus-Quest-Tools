local _, NQT = ...
-- Only load the learning/display logic on Forever. Stay idle outside a taxi request or ride.
local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if not ok then return end
    if type(issecretvalue) == "function" and issecretvalue(value) then return end
    return value
end

local interface = type(GetBuildInfo) == "function" and select(4, GetBuildInfo())
if not ((WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT)
        or (type(interface) == "number" and interface >= 16000 and interface < 16100)) then return end

local function id(n)
    if type(issecretvalue) == "function" and issecretvalue(n) then return false end
    return type(n) == "number" and n > 0 and n <= 10000000 and n == math.floor(n)
end
local function clock()
    local fn=GetTimePreciseSec
    local t = safe(fn)
    if type(t) == "number" and t >= 0 and t < math.huge then return t,fn end
    fn=GetTime;t = safe(fn)
    if type(t) == "number" and t >= 0 and t < math.huge then return t,fn end
end
local function onTaxi()
    return safe(UnitOnTaxi, "player")
end
local function faction()
    local v = safe(UnitFactionGroup, "player")
    if v == "Alliance" or v == "Horde" then return v end
end
local build = tostring(select(2, GetBuildInfo()))
-- Both exact current taxi topology builds use the bounded native board
-- receipt. 71619 topology and timer samples are separately witnessed in
-- ForeverTaxiMeasured.lua. No older build gets this current proof.
local currentBuild = (build == "71542" or build == "71619") and safe(GetBuildInfo) == "1.60.1"
local function speed()
    local legacy = type(Constants) == "table" and Constants.LegacyConsts
    local tree = type(legacy) == "table" and legacy.LEGACY_TREE_ADVENTURE_ID
    if not id(tree) or type(C_Traits) ~= "table" then return end
    local config = safe(C_Traits.GetConfigIDByTreeID, tree)
    if not id(config) then return end
    local node = safe(C_Traits.GetNodeInfo, config, 110300)
    local rank = type(node) == "table" and node.activeRank
    if type(issecretvalue) == "function" and issecretvalue(rank) then return end
    if rank == 0 then return 1, 0 end
    if rank == 1 then return 1 / 1.2, 1 end
end

-- The journey planner can use the same live, read-only speed witness.
function NQT.GetForeverTaxiSpeedFactor()
    if currentBuild then return speed() end
end

local frame = CreateFrame("Frame")
local status
local widgets = {}
local current, pending, trip, dormant, unidentifiedAt, resumeProbe
local statusColdBooking,statusBookingRevision=nil,0
local nativeSelection={generation=0}
local unidentifiedReader,unidentifiedTaxi
local lastHook, earlyHook, hookedMap
local getEarlyHook, earlyAttemptFn, earlyAttemptAt
local sameBookingOwner
local boardHookAttemptFn, boardHookAttemptAt
local bookingHookToken, landingHookToken, mapHookToken, mapHookMethod
local pinHookHost,pinHookMethod,pinHookToken,lastGlobalBooking
local hookFlightPins,pinGeneration,pinSeen,pinArmTicket=nil,0,nil,nil
local listening = false
local boardOpen, crossing, loadingRide
local tick,flightEvent
local updateWanted=false
local updateRetry,updateGeneration=nil,0
local scriptOwned,scriptRetry,eventOwned,eventRetry={},{},{},{}
local function enabled()
    local settings = NQT.db
    return settings and settings.enabled ~= false and settings.flightTimerEnabled ~= false
end
local progress = 0
local function textTime(n)
    n = math.max(0, math.ceil(n))
    return string.format("%d:%02d", math.floor(n / 60), n % 60)
end
local function taxiCompatibility(active)
    if type(NQT.UpdateTaxiTimerCompatibility) == "function" then
        pcall(NQT.UpdateTaxiTimerCompatibility, active)
    end
end

local color = {
    panel={.075,.052,.034,.97}, tile={0.102,0.086,0.062,0.93},
    edge={.68,.48,.22,1}, gold={1,.82,.07,1},
    ink={1,.98,.92,1}, muted={0.77,0.71,0.62,1},
    track={0.150,0.126,0.093,1}, bar={.95,.72,.13,1},
}
-- Only cache presentation writes with an ordinary accepted native receipt.
local function writeUI(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    if not ok or (type(issecretvalue)=="function" and issecretvalue(result)) then return false end
    return result~=false
end
local function readUI(fn,...)
    if type(fn)~="function" then return true,nil end
    local ok,a,b=pcall(fn,...)
    if not ok then return false end
    if type(issecretvalue)=="function" and (issecretvalue(a) or issecretvalue(b)) then return false end
    return true,a,b
end
local function observerRead(method,...)
    if type(issecretvalue)=="function" and issecretvalue(method) then return nil,true,false end
    if type(method)~="function" then return nil,false end
    local ok,v=pcall(method,...)
    if ok and not (type(issecretvalue)=="function" and issecretvalue(v)) then return v,true,true end
    return nil,true,false
end
local function syncNativeScript(key,wanted)
    local value,has,known=observerRead(frame.GetScript,frame,key)
    if has and known and value==wanted or not has and scriptOwned[key]==wanted then
        scriptOwned[key]=wanted;scriptRetry[key]=nil;return true
    end
    local now=clock();local retry=scriptRetry[key]
    if retry and retry.want==wanted and (not now or not retry.at or now>=retry.started and now<retry.at) then return false end
    local ok=writeUI(frame.SetScript,frame,key,wanted)
    value,has,known=observerRead(frame.GetScript,frame,key)
    if has and known and value==wanted or not has and ok then
        scriptOwned[key]=wanted;scriptRetry[key]=nil;return true
    end
    scriptRetry[key]={want=wanted,started=now,at=now and now+(key=="OnUpdate" and .15 or .25)};return false
end
local function syncNativeEvent(event,wanted)
    wanted=wanted==true
    local value,has,known=observerRead(frame.IsEventRegistered,frame,event)
    if has and known and value==wanted or not has and (eventOwned[event]==true)==wanted then
        eventOwned[event]=wanted or nil;eventRetry[event]=nil;return true
    end
    local now=clock();local retry=eventRetry[event]
    if retry and retry.want==wanted and (not now or not retry.at or now>=retry.started and now<retry.at) then return end
    local method=wanted and frame.RegisterEvent or frame.UnregisterEvent
    local ok=writeUI(method,frame,event)
    value,has,known=observerRead(frame.IsEventRegistered,frame,event)
    if has and known and value==wanted or not has and ok then
        eventOwned[event]=wanted or nil;eventRetry[event]=nil;return true
    else eventRetry[event]={want=wanted,started=now,at=now and now+.5} end
    return false
end
local function syncUpdate(wanted,fromRetry)
    wanted=wanted==true
    if updateWanted~=wanted then
        updateWanted=wanted;updateGeneration=updateGeneration+1;updateRetry=nil
    end
    if syncNativeScript("OnUpdate",wanted and tick or nil) then
        if wanted and fromRetry then progress=.15 end
        updateRetry=nil;return true
    end
    -- Only a refused native script needs a bounded repair callback.
    -- Normal flights retain their single native OnUpdate, with no timers.
    local now=clock();local prior=updateRetry
    if prior and prior.queued and (not now or not prior.at or now>=prior.at and now-prior.at<1) then return false end
    local attempts=prior and prior.attempts or 0
    if attempts>=3 or not (C_Timer and type(C_Timer.After)=="function") then return false end
    local ticket={attempts=attempts+1,at=now,queued=true,generation=updateGeneration}
    updateRetry=ticket
    local arming=true
    local ok=writeUI(C_Timer.After,.18,function()
        if updateRetry~=ticket or ticket.generation~=updateGeneration then return end
        ticket.queued=false
        if not arming then syncUpdate(wanted,true) end
    end)
    arming=false
    if not ok then ticket.queued=false end
    return false
end
local function sizeUI(o,w,h)
    if not writeUI(o.SetSize,o,w,h) then return false end
    local ok,a,b=readUI(o.GetSize,o)
    if not ok then return false end
    if a==nil and b==nil then return true end -- older region hosts do not implement size readback
    return type(a)=="number" and type(b)=="number" and math.abs(a-w)<.01 and math.abs(b-h)<.01
end
local function at(o,host,x,y,w,h)
    return writeUI(o.ClearAllPoints,o) and
        writeUI(o.SetPoint,o,"TOPLEFT",host,"TOPLEFT",x,-y) and
        sizeUI(o,w,h)
end
-- Keep each allocated own region in a hidden draft immediately. A
-- temporary native construction refusal can retry on the existing ride
-- callback without allocating another frame or exposing a partial card.
local constructReady=false
local function ownRegion(key,fn,...)
    if not widgets[key] then
        local region=safe(fn,...)
        if type(region)~="table" and type(region)~="userdata" then return end
        widgets[key]=region
    end
    return widgets[key]
end
local function rect(key,parent,layer,shade)
    local t=ownRegion(key,parent.CreateTexture,parent,nil,layer)
    return t and writeUI(t.SetColorTexture,t,unpack(shade)) and t
end
local function label(key,parent,font,size,shade)
    local t=ownRegion(key,parent.CreateFontString,parent,nil,"OVERLAY",font)
    if not t then return end
    local face=type(t.GetFont)=="function" and safe(t.GetFont,t) or STANDARD_TEXT_FONT
    if type(face)=="string" and type(t.SetFont)=="function" and not writeUI(t.SetFont,t,face,size,"OUTLINE") then return end
    if not (writeUI(t.SetTextColor,t,unpack(shade)) and writeUI(t.SetJustifyH,t,"LEFT")
        and writeUI(t.SetJustifyV,t,"TOP") and writeUI(t.SetWordWrap,t,false)) then return end
    return t
end
local function setText(t,text)
    if safe(t.GetText,t)==text then return true end
    return writeUI(t.SetText,t,text) and safe(t.GetText,t)==text
end
local function hideTooltip(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
-- One bounded cleanup retry for our own frame only. Never hide a new trip.
local function hideEndedDisplay(owner)
    local own=status
    if not own or safe(own.IsShown,own)==false then return end
    writeUI(own.Hide,own)
    if safe(own.IsShown,own)==false then return end
    local after=C_Timer and C_Timer.After
    local now=clock();local old=own.hideRetry
    if type(old)=="table" and (old.owner~=owner or now and old.at and (now<old.at or now-old.at>=.6)) then own.hideRetry=nil end
    if type(after)=="function" and type(own.hideRetry)~="table" then
        local receipt={owner=owner,at=now}
        own.hideRetry=receipt
        if not writeUI(after,.2,function()
            if own.hideRetry~=receipt then return end
            own.hideRetry=nil
            if status==own and trip==owner and (not owner or owner.dismissed) then writeUI(own.Hide,own) end
        end) and own.hideRetry==receipt then own.hideRetry=nil end
    end
end
-- Independent character placement in UIParent units, relative to top center.
-- The ground transport panel keeps its own drag position and tracker anchor.
local function metric(v) return type(v)=="number" and v==v and math.abs(v)<100000 end
local function anchor(width,height)
    if status.dragOwner then return true end
    local pos=type(NQT.char)=="table" and NQT.char.flightTimerPosition
    local x,y=0,-32
    if type(pos)=="table" and metric(pos.x) and metric(pos.y) then x,y=pos.x,pos.y end
    local w,h=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    -- Clamp even at equality: scale roundoff must not bypass the bounds
    -- and restore a saved offset outside the newly resized viewport.
    if metric(w) and w>0 then
        local margin=math.max(0,(w-width)/2)
        x=math.max(-margin,math.min(margin,x))
    end
    if metric(h) and h>0 then y=math.max(math.min(0,height-h),math.min(0,y)) end
    if status.slotX==x and status.slotY==y and status.placed then return true end
    if not writeUI(status.ClearAllPoints,status)
        or not writeUI(status.SetPoint,status,"TOP",UIParent,"TOP",x,y) then return false end
    status.slotX,status.slotY,status.placed=x,y,true
    return true
end
local function stopDrag(self,save)
    local owner=self.dragOwner
    if not owner then return end
    self.dragOwner,self.placed=nil,nil
    local stopped=writeUI(self.StopMovingOrSizing,self)
    if stopped and save and owner==NQT.char and trip and not trip.dismissed and safe(self.IsShown,self)==true then
        local x,top=safe(self.GetCenter,self),safe(self.GetTop,self)
        local cx,edge=safe(UIParent.GetCenter,UIParent),safe(UIParent.GetTop,UIParent)
        if metric(x) and metric(top) and metric(cx) and metric(edge) and owner==NQT.char then
            owner.flightTimerPosition={x=x-cx,y=top-edge}
        end
    end
    if save and self.layoutWidth then anchor(self.layoutWidth,self.layoutHeight) end
end
local function construct()
    if constructReady then return true end
    if not status then
        local created=safe(CreateFrame,"Button","NQTFlightCountdown",UIParent)
        if type(created)~="table" and type(created)~="userdata" then return false end
        status=created
    end
    -- Never expose a draft hitbox or its partial labels.
    if not writeUI(status.EnableMouse,status,false) or not writeUI(status.Hide,status)
        or safe(status.IsShown,status)~=false then return false end
    if not (writeUI(status.ClearAllPoints,status) and writeUI(status.SetPoint,status,"TOP",UIParent,"TOP",0,-32)
        and writeUI(status.SetFrameStrata,status,"HIGH") and writeUI(status.RegisterForClicks,status,"RightButtonUp")) then return false end
    if status.SetClampedToScreen then writeUI(status.SetClampedToScreen,status,true) end
    local pass=safe(InCombatLockdown)==false and type(status.SetPassThroughButtons)=="function"
        and writeUI(status.SetPassThroughButtons,status,"MiddleButton","Button4","Button5")
    status.passReady=pass and true or nil
    -- Scale the entire artwork together. The movable hitbox stays in
    -- UIParent units so saved top-center offsets need no migration.
    local art=ownRegion("flightArt",CreateFrame,"Frame",nil,status)
    if not art or not writeUI(art.EnableMouse,art,false)
        or not writeUI(art.ClearAllPoints,art)
        or not writeUI(art.SetPoint,art,"TOPLEFT",status,"TOPLEFT",0,0) then return false end
    if not rect("readout",art,"BORDER",{.035,.018,.007,1}) then return false end
    local bar=ownRegion("bar",CreateFrame,"StatusBar",nil,art)
    if not (bar
        and label("header",art,"GameFontNormal",15,color.gold)
        and label("to",art,"GameFontHighlight",14,color.ink)
        and label("time",bar,"GameFontHighlightSmall",11,{1,1,1,1})
        and rect("track",art,"ARTWORK",color.track)) then return false end
    for _,t in ipairs({widgets.header,widgets.to,widgets.time}) do
        if not writeUI(t.SetJustifyH,t,"CENTER") or not writeUI(t.SetJustifyV,t,"MIDDLE") then return false end
        if t~=widgets.time and (not writeUI(t.SetWordWrap,t,true)
            or t.SetNonSpaceWrap and not writeUI(t.SetNonSpaceWrap,t,true)) then return false end
    end

    if not bar or not (writeUI(bar.SetStatusBarTexture,bar,"Interface\\TargetingFrame\\UI-StatusBar")
        and writeUI(bar.SetStatusBarColor,bar,unpack(color.bar))
        and writeUI(bar.SetMinMaxValues,bar,0,1)
        and writeUI(bar.EnableMouse,bar,false)) then return false end
    if writeUI(status.SetMovable,status,true) and writeUI(status.RegisterForDrag,status,"LeftButton")
        and writeUI(status.SetScript,status,"OnDragStop",function(self)stopDrag(self,true)end) then
        writeUI(status.SetScript,status,"OnDragStart",function(self,button)
            if button~="LeftButton" or safe(IsControlKeyDown)~=true or not trip or trip.dismissed
                or self.dragOwner or type(NQT.char)~="table" or safe(self.IsShown,self)~=true then return end
            self.dragOwner=NQT.char
            if not writeUI(self.StartMoving,self) then self.dragOwner=nil end
        end)
    end
    if not writeUI(status.SetScript,status,"OnClick",function(self,button)
        if button~="RightButton" or safe(self.IsShown,self)~=true or not trip then return end
        if safe(IsControlKeyDown)==true and type(NQT.char)=="table" and self.layoutWidth then
            stopDrag(self,false)
            NQT.char.flightTimerPosition=nil
            anchor(self.layoutWidth,self.layoutHeight)
            return
        end
        trip.dismissed=true
        hideTooltip(self)
        hideEndedDisplay(trip)
        taxiCompatibility(false)
    end) then return false end
    if not writeUI(status.SetScript,status,"OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(status.unit or "Flight timer")
        if status.note then GameTooltip:AddLine(status.note,1,.81,.42,true) end
        GameTooltip:AddLine(status.departure or "",.84,.80,.72,true)
        local destination=status.destination or ""
        if trip and trip.early and trip.toName then destination="Originally booked: "..destination end
        GameTooltip:AddLine(destination,.96,.93,.85,true)
        local sample=trip and trip.observedETA
        if sample and not trip.early then
            local rides=sample.rides==1 and "One community ride (limited sample)" or (sample.rides.." community rides")
            GameTooltip:AddLine(rides,.96,.79,.47,true)
            local range=sample.low~=sample.high and (textTime(sample.low).."–"..textTime(sample.high)) or textTime(sample.low)
            GameTooltip:AddLine("Observed: "..range..". Estimate, not a live ETA.",.82,.76,.68,true)
            if trip.timingKind=="compatible" then
                GameTooltip:AddLine("Previous Forever build 1.60.1."..sample.sourceBuild.."; same flight route.",.82,.76,.68,true)
            end
            if sample.pooled then
                GameTooltip:AddLine("Rider speed perks were not reported.",.82,.76,.68,true)
            end
        elseif trip and not trip.early and trip.timingKind=="supplied" then
            GameTooltip:AddLine("Base flight time from your supplied route table.",.82,.76,.68,true)
            if trip.suppliedKind=="legs" then
                GameTooltip:AddLine("Sum of the selected native legs.",.82,.76,.68,true)
            elseif not trip.direct then
                GameTooltip:AddLine("Endpoint estimate; intermediate stops may vary.",.82,.76,.68,true)
            end
            if not trip.factor then
                GameTooltip:AddLine("Normal speed shown; your speed perk could not be read.",.82,.76,.68,true)
            end
        elseif trip and trip.legEstimate and not trip.early and trip.timingKind=="legs" then
            GameTooltip:AddLine("Estimate from the flight master's selected legs.",.82,.76,.68,true)
            if not trip.factor then
                GameTooltip:AddLine("Normal speed shown; your speed perk could not be read.",.82,.76,.68,true)
            end
        end
        GameTooltip:AddLine("Ctrl + left-drag to move. Ctrl + right-click to reset.",.77,.71,.62,true)
        GameTooltip:AddLine("Right-click to dismiss for this flight.",.77,.71,.62,true)
        GameTooltip:Show()
    end) then return false end
    if not (writeUI(status.SetScript,status,"OnLeave",hideTooltip)
        and writeUI(status.SetScript,status,"OnHide",function(self)stopDrag(self,false);hideTooltip(self)end)
        and safe(status.IsShown,status)==false
        and writeUI(status.EnableMouse,status,not not pass)) then return false end
    constructReady=true
    return true
end
local function fitRoute(t,name,width)
    if not (writeUI(t.SetWidth,t,width) and writeUI(t.SetHeight,t,0) and setText(t,name)) then return end
    local h=safe(t.GetStringHeight,t)
    if type(h)~="number" or not (h>0 and h<=1024) then
        h=math.max(1,math.ceil(#name*8/width))*17
    end
    return math.max(17,math.ceil(h)+1)
end
local function fitDisplay(width,height,viewport)
    local available=safe(UIParent.GetHeight,UIParent)
    local scale=2
    if metric(viewport) and viewport>0 then scale=math.min(scale,math.max(1,viewport-24)/width) end
    if metric(available) and available>0 then scale=math.min(scale,math.max(1,available-1)/height) end
    local w,h=width*scale,height*scale
    if w~=status.layoutWidth or h~=status.layoutHeight then
        local art=widgets.flightArt
        if not sizeUI(art,width,height) or not writeUI(art.SetScale,art,scale)
            or not sizeUI(status,w,h) then return false end
        status.layoutWidth,status.layoutHeight=w,h
    end
    return anchor(w,h)
end
local function layout(t,unit,note,countdown)
    local reanchor=false
    local viewport=safe(UIParent and UIParent.GetWidth,UIParent)
    local width=340
    local art=widgets.flightArt
    local rawFrom,rawTo,early=trip.fromName,trip.toName,trip.early==true
    -- Only the taxi receipt describes this flight. A quest can change
    -- independently, and an early landing can supersede the booking.
    if not status.layoutAt or t<status.layoutAt or t-status.layoutAt>=1 then
        status.layoutAt=t
        reanchor=true
    end
    local to=rawTo and rawTo:gsub("|","||") or "Destination unavailable"
    local heading=rawTo and not early and "Flying to "..to or "Flight Path"
    if status.layoutWidth and status.artHeight and status.rawFrom==rawFrom and status.rawTo==rawTo and status.earlyRequest==early
        and status.title==heading and status.unit==unit and status.note==note and status.countdown==countdown then
        return not reanchor or fitDisplay(width,status.artHeight,viewport)
    end
    local from=rawFrom and rawFrom:gsub("|","||") or "Departure unavailable"
    local caption
    if early then caption="Landing early"
    elseif not rawTo then
        caption=countdown and "Destination unavailable" or "Destination unavailable · Duration unavailable"
    elseif not countdown and trip.duration then
        caption="Estimate elapsed · still in flight"
    elseif not countdown then
        caption=trip.suppliedBase==false and (trip.key and trip.departureObserved==true and not trip.earlyHookChanged and landingHookToken and TaxiRequestEarlyLanding==earlyHook and "TBD · recording flight" or "TBD · duration unknown") or "Duration unavailable"
    elseif trip.timingKind=="supplied-endpoint" then caption="Estimated endpoint time remaining"
    else caption=unit=="EST. TIME LEFT" and "Estimated time remaining" or "Time remaining" end
    local inner=width-20
    local th=fitRoute(widgets.header,heading,inner)
    local dh=fitRoute(widgets.to,caption,inner)
    if not th or not dh then return false end
    local y=2
    if not at(widgets.header,art,10,y,inner,th) then return false end
    y=y+th+3
    local w=math.min(126,inner)
    local x=(width-w)/2
    if not at(widgets.readout,art,x-1,y-1,w+2,12)
        or not at(widgets.track,art,x,y,w,10)
        or not at(widgets.bar,art,x,y,w,10)
        or not at(widgets.time,widgets.bar,0,-3,w,16)
        or not writeUI(widgets.bar.SetStatusBarColor,widgets.bar,unpack(countdown and color.bar or color.track)) then return false end
    y=y+13
    if not at(widgets.to,art,10,y,inner,dh) then return false end
    local height=y+dh+1
    if not fitDisplay(width,height,viewport) then return false end
    status.artHeight=height
    status.rawFrom,status.rawTo,status.earlyRequest=rawFrom,rawTo,early
    status.title,status.unit,status.note,status.countdown=heading,unit,note,countdown
    status.departure,status.destination=from,to
    return true
end
local function unavailableDisplay()
    if status then
        if safe(status.IsShown,status)~=false then writeUI(status.Hide,status) end
        status.layoutWidth=nil
    end
    if trip and trip.ownsDisplay then taxiCompatibility(false);trip.ownsDisplay=nil end
end
local function draw(t)
    if not trip or trip.dismissed then return end
    if not construct() then unavailableDisplay();return end
    if status.passReady~=true and safe(InCombatLockdown)==false and type(status.SetPassThroughButtons)=="function" then
        local last=status.passAttempt
        if type(last)~="number" or t<last or t-last>=1 then
            status.passAttempt=t
            if writeUI(status.SetPassThroughButtons,status,"MiddleButton","Button4","Button5")
                and writeUI(status.EnableMouse,status,true) then status.passReady=true end
        end
    end
    local elapsed=math.max(0,t-trip.since)
    local value,seconds=0,elapsed
    local unit=trip.crossing and "SINCE LOAD" or trip.partial and not trip.resumed and "SINCE RELOAD" or "ELAPSED"
    local note
    local hasCountdown=trip.duration and elapsed<trip.duration and not trip.early
    local exceeded=trip.duration and elapsed>=trip.duration and not trip.early
    if trip.early then
        note="Early landing requested"
    elseif hasCountdown then
        seconds=trip.duration-elapsed
        value=1-elapsed/trip.duration
        unit=(trip.observedETA or trip.community or trip.departureObserved==false or trip.speedVerifiedLate) and "EST. TIME LEFT" or "TIME LEFT"
        if trip.restoredReload then
            note="Flight countdown restored after reload"
        elseif trip.timingKind=="compatible" then
            note=trip.departureObserved==false and "Prior build; departure estimated"
                or "Prior-build route estimate"
        elseif trip.departureObserved==false then
            note="Departure timing uncertain"
        elseif trip.speedVerifiedLate then
            note="Speed verified after boarding"
        elseif trip.timingKind=="supplied" then
            note=trip.factor and "Supplied route estimate" or "Supplied base time"
        elseif trip.timingKind=="mixed" then
            note="Supplied and archived leg estimate"
        elseif trip.timingKind=="supplied-endpoint" then
            note="Endpoint estimate · some leg times unknown"
        elseif trip.timingKind=="speed-normalized" then
            note="Previous ride, speed adjusted"
        elseif trip.timingKind=="measured" then
            note="Recorded route"
        elseif trip.timingKind=="endpoint" then
            note="Recorded endpoint estimate"
        elseif trip.timingKind=="legs" and not trip.factor then
            note="Normal-speed estimate"
        elseif trip.community or trip.timingKind=="estimated" then
            note="Route estimate"
        else
            note="Previous rides"
        end
    elseif exceeded then
        -- Show the overrun relative to the known estimate, not a misleading
        -- fresh elapsed-only timer. Native arrival still owns termination.
        seconds=elapsed-trip.duration
        unit="OVER ESTIMATE"
        note="Still in flight"
    elseif trip.crossing then
        note="Flight continued after loading"
    elseif trip.unidentified then
        note="Flight route not identified"
    elseif trip.partial then
        note="Departure not observed"
    elseif trip.suppliedBase==false and trip.confirmed and trip.departureObserved==true and trip.key
        and not trip.earlyHookChanged and landingHookToken and TaxiRequestEarlyLanding==earlyHook then
        note="TBD · recording this flight"
    elseif trip.confirmed and trip.departureObserved==false then
        note="Departure time not observed"
    elseif trip.confirmed and trip.key and not trip.cancelled then
        note="Recording this flight"
    else
        note="Duration unavailable"
    end
    if not layout(t,unit,note,not not hasCountdown) then unavailableDisplay();return end
    local bar=widgets.bar
    local ok,observed=readUI(bar.GetValue,bar)
    if not ok or (observed~=nil and type(observed)~="number") then unavailableDisplay();return end
    if status.barValue~=value or (type(observed)=="number" and math.abs(observed-value)>1e-6) then
        if not writeUI(bar.SetValue,bar,value) then unavailableDisplay();return end
        local readOK,after=readUI(bar.GetValue,bar)
        if not readOK or (after~=nil and type(after)~="number") then unavailableDisplay();return end
        if (type(observed)=="number" or type(after)=="number") and
            (type(after)~="number" or math.abs(after-value)>1e-6) then unavailableDisplay();return end
        status.barValue=value
    end
    local whole=math.max(0,hasCountdown and math.ceil(seconds) or math.floor(seconds))
    local prefix=hasCountdown and (unit=="EST. TIME LEFT" and "~" or "")
        or (exceeded and "Over +" or unit=="SINCE LOAD" and "Since load " or unit=="SINCE RELOAD" and "Since reload " or "Elapsed ")
    if not setText(widgets.time,prefix..textTime(whole)) then
        unavailableDisplay();return
    end
    if safe(status.IsShown,status)~=true then
        if not writeUI(status.Show,status) or safe(status.IsShown,status)~=true then unavailableDisplay();return end
    end
    -- An elapsed-only fallback must not take over another timer with a real ETA.
    if hasCountdown and trip.timingKind~="legs" and trip.timingKind~="compatible" then
        taxiCompatibility(true); trip.ownsDisplay=true
    elseif trip.ownsDisplay then
        taxiCompatibility(false); trip.ownsDisplay=nil
    end
end

local function db(create)
    local root = AutoTrackDB
    if type(root) ~= "table" then return end
    local rows = root.foreverTaxiTimes
    if type(rows) ~= "table" and create then
        rows = { index = 0, byRoute = {} }
        root.foreverTaxiTimes = rows
    end
    if type(rows) == "table" and type(rows.byRoute) == "table" then return rows end
end

local function minutes(v)
    return type(v) == "number" and v >= 5 and v <= 5400
end
local function learnedValue(item)
    if type(item) == "table" then
        local v = {}
        if minutes(item.a) then v[#v+1] = item.a end
        if minutes(item.b) then v[#v+1] = item.b end
        if minutes(item.c) then v[#v+1] = item.c end
        if #v > 0 then
            table.sort(v)
            return #v == 2 and (v[1] + v[2]) / 2 or v[math.ceil(#v / 2)]
        end
    end
end
-- One durable directed-route database. Numeric endpoint-only records
-- remain distinct from fully witnessed chains. During a cold native board
-- a unique compatible previous complete ride is useful as an explicitly
-- labelled endpoint estimate, never as evidence of a new exact path.
function nativeSelection.databaseChain(signature)
    if type(signature)~="string" then return end
    local order,seen={},{}
    for token in signature:gmatch("[^>]+") do
        local node=tonumber(token)
        if not id(node) or tostring(node)~=token or seen[node] or #order>=33 then return end
        seen[node]=true;order[#order+1]=node
    end
    if #order>=2 and table.concat(order,">")==signature then return order end
end
function nativeSelection.databaseEndpoint(signature)
    local a,b=signature:match("^endpoint:(%d+)>(%d+)$")
    if a then return tonumber(a),tonumber(b),nil,0 end
    local pattern
    pattern,a,b=signature:match("^endpoint%-([%d>_]+):(%d+)>(%d+)$")
    if not pattern then return end
    local order,weight={},0
    for token in pattern:gmatch("[^>]+") do
        if #order>=33 then return end
        if token=="_" then order[#order+1]=token
        else
            local node=tonumber(token)
            if not id(node) or tostring(node)~=token then return end
            order[#order+1]=node;weight=weight+1
        end
    end
    if #order>=2 and table.concat(order,">")==pattern and order[1]==tonumber(a)
        and order[#order]==tonumber(b) then return tonumber(a),tonumber(b),order,weight end
end
function nativeSelection.databaseCompatible(pattern,chain)
    if not pattern then return true end
    if #pattern~=#chain then return false end
    for i,node in ipairs(pattern) do if node~="_" and node~=chain[i] then return false end end
    return true
end
function nativeSelection.lookupEndpointRide(tr,rows)
    if not rows or not tr.key or not id(tr.from) or not id(tr.to) then return end
    local B,F,P,signature=tr.key:match("^(%d+):([^:]+):([01]):(.+)$")
    if B~=build or F~=tr.side or tonumber(P)~=tr.boost then return end
    local chain=nativeSelection.databaseChain(signature)
    local a,b,pattern=nativeSelection.databaseEndpoint(signature)
    if not chain and (a~=tr.from or b~=tr.to) then return end
    local selected,rank,ambiguous,otherExact=nil,-1,false,false
    for key,item in pairs(rows.byRoute) do
        if type(key)=="string" and key~=tr.key then
            local bld,side,boost,part=key:match("^(%d+):([^:]+):([01]):(.+)$")
            if bld==B and side==F and boost==P then
                local duration=learnedValue(item)
                local known=duration and nativeSelection.databaseChain(part)
                if known and known[1]==tr.from and known[#known]==tr.to then
                    if chain then otherExact=true
                    elseif nativeSelection.databaseCompatible(pattern,known) then
                        if selected then ambiguous=true else selected=duration;rank=0 end
                    end
                elseif chain and duration then
                    local from,to,observed,weight=nativeSelection.databaseEndpoint(part)
                    if from==tr.from and to==tr.to and nativeSelection.databaseCompatible(observed,chain) then
                        if weight>rank then selected,rank,ambiguous=duration,weight,false
                        elseif weight==rank then ambiguous=true end
                    end
                end
            end
        end
    end
    -- Without a discriminating route receipt do not choose among actual
    -- competing observed itineraries. Endpoint samples are never promoted
    -- into the exact chain key; the next full flight can measure that key.
    if not ambiguous and not otherExact then return selected end
end
local function lookup(tr)
    local rows = tr.key and db(false)
    -- The user's known base times supersede older community/model values.
    -- Normalise only with an ordinary known speed factor. An unreadable
    -- speed leaves a labelled nominal estimate, never a recording key.
    if minutes(tr.suppliedBase) then
        local kind=tr.suppliedKind=="mixed" and "mixed" or (tr.suppliedKind=="endpoint-fallback" or tr.suppliedEndpointOnly) and "supplied-endpoint" or "supplied"
        return tr.suppliedBase*(tr.factor or 1),true,nil,kind
    end
    local direct = learnedValue(rows and rows.byRoute[tr.key])
    if direct then return direct,tr.endpointOnly and true or nil,nil,tr.endpointOnly and "endpoint" or nil end
    -- Explicit TBD is genuinely unmeasured until a complete, exact
    -- itinerary has been flown and recorded in the existing database.
    if tr.suppliedBase~=false and tr.observed and minutes(tr.observed.seconds) then
        return tr.observed.seconds, true, tr.observed
    end
    -- Learning remains keyed by actual same-build / faction / exact
    -- ordered itinerary / speed mode. A ride at the other positively
    -- read perk is a useful normalized estimate, not a recorded ride
    -- at the present speed. Never pool unknown rates or directions.
    if currentBuild and rows and (tr.boost==0 or tr.boost==1) and tr.factor then
        local B,F,P,C=tr.key:match("^(%d+):([^:]+):([01]):(.+)$")
        if B==build and F==tr.side and tonumber(P)==tr.boost and C
            and (C:match("^%d[%d>]+$") or C:match("^endpoint:%d+>%d+$")
                or C:match("^endpoint%-%d[%d>_]+:%d+>%d+$")) then
            local other=1-tr.boost
            local alternate=learnedValue(rows.byRoute[table.concat({B,F,other,C},":")])
            local converted=alternate and alternate*(tr.boost==1 and 1/1.2 or 1.2)
            if minutes(converted) then return converted,true,nil,"speed-normalized" end
        end
    end
    local endpoint=nativeSelection.lookupEndpointRide(tr,rows)
    if minutes(endpoint) then return endpoint,true,nil,"endpoint" end
    if tr.suppliedBase==false then return end
    if tr.pooled and minutes(tr.pooled.seconds) then
        -- Current pooled samples do not report rider speed. A player
        -- with a positively read boosted speed gets the independently
        -- selected nominal legs at that speed instead of pretending the
        -- sample was a normal-speed ride and scaling it.
        if currentBuild and tr.boost==1 and tr.factor and minutes(tr.legEstimate) then
            return tr.legEstimate*tr.factor,true,nil,"legs"
        end
        return tr.pooled.seconds, true, tr.pooled
    end
    -- A separately attributed prior-build compatible itinerary remains an
    -- estimate, not current measurement or own learned history. Rider
    -- speed was unreported: never rescale it or use it for a known boost.
    local compatible=tr.compatible
    if currentBuild and build=="71619" and compatible and compatible.sourceBuild=="71542"
        and compatible.side==tr.side and faction()==tr.side and compatible.pooled==true
        and minutes(compatible.seconds) and tr.boost~=1 then
        return compatible.seconds,true,compatible,"compatible"
    end
    local side = NQT.ForeverTaxiMeasured and NQT.ForeverTaxiMeasured[tr.side]
    local group = side and side[tr.from]
    local observed = group and group[tr.to]
    -- Endpoint-only measurements cannot identify the selected itinerary.
    -- On 71542 retain that fallback only for a corroborated direct leg.
    if tr.key and minutes(observed) and (not currentBuild or tr.direct and tr.legEstimate==observed) then
        return observed * tr.factor, true
    end
    if minutes(tr.legEstimate) then return tr.legEstimate * (tr.factor or 1), true, nil, "legs" end
end

local function store(tr, elapsed)
    if not (tr.key and tr.confirmed and not tr.cancelled and not tr.earlyHookChanged
        and not tr.lateUnverified and minutes(elapsed))
        or minutes(tr.suppliedBase) then return end
    -- A positive taxi sample establishes a ride, not its precise start.
    -- A missed control-loss/boarding receipt must never shorten a learned
    -- route or replace an earlier verified duration with a partial one.
    if currentBuild and (type(TaxiRequestEarlyLanding)~="function" or TaxiRequestEarlyLanding~=earlyHook
        or not landingHookToken or tr.departureObserved~=true or tr.taxiReader~=UnitOnTaxi or tr.clockInvalid) then return end
    -- Never pool trips interrupted by loading, early landing, death or a speed-mode change.
    local _, boost = speed()
    if boost ~= tr.boost or faction() ~= tr.side or safe(UnitIsDeadOrGhost, "player") ~= false then return end
    local rows = db(true)
    if not rows then return end
    local previous = rows.byRoute[tr.key]
    local index = type(rows.index) == "number" and rows.index or 0
    index = index + 1
    rows.index = index
    rows.byRoute[tr.key] = {
        a = math.floor(elapsed * 10 + 0.5) / 10,
        b = type(previous) == "table" and previous.a or nil,
        c = type(previous) == "table" and previous.b or nil,
        used = index,
    }
    if not previous then
        local size, oldestKey, oldest = 0, nil, index
        for k, entry in pairs(rows.byRoute) do
            size = size + 1
            local visit = type(entry) == "table" and tonumber(entry.used) or 0
            if k ~= tr.key and visit < oldest then oldestKey, oldest = k, visit end
        end
        if size > 640 and oldestKey then rows.byRoute[oldestKey] = nil end
    end
end

-- Save only positively observed, same-character display data. The saved
-- receipt carries no native action, frame pointer or recording key.
function nativeSelection.clearActiveRide()
    nativeSelection.savedAtLeave,nativeSelection.savedAtLogout=nil,nil
    if type(NQT.char)=="table" then NQT.char.foreverTaxiActiveRide=nil end
end
function nativeSelection.activeName(v)
    return not (type(issecretvalue)=="function" and issecretvalue(v))
        and type(v)=="string" and #v>0 and #v<=160 and v~="INVALID"
end
function nativeSelection.activeTime(v)
    return not (type(issecretvalue)=="function" and issecretvalue(v))
        and type(v)=="number" and v==v and v>=0 and v<math.huge
end
function nativeSelection.clockKind(reader)
    if reader==GetTimePreciseSec then return "precise" end
    if reader==GetTime then return "ordinary" end
end
function nativeSelection.saveActiveRide(ride,t,reader,force)
    local char=NQT.char
    if not (currentBuild and build=="71619" and enabled() and type(char)=="table"
        and ride and ride.confirmed and not ride.cancelled and not ride.early and not ride.dismissed
        and not ride.absent and not ride.ownerGap and not ride.arrivalUnknown and not ride.gainedAt
        and not ride.clockInvalid and ride.booking and onTaxi()==true
        and nativeSelection.activeName(ride.fromName) and nativeSelection.activeName(ride.toName)
        and nativeSelection.activeTime(ride.since) and nativeSelection.activeTime(t)
        and t>=ride.since and t-ride.since<=5500 and ride.clockReader==reader) then return false end
    local guid,side,wall=safe(UnitGUID,"player"),faction(),safe(GetServerTime)
    if not (type(guid)=="string" and guid~="" and side and nativeSelection.activeTime(wall)
        and ride.booking.guid==guid and ride.booking.side==side and rawequal(ride.booking.character,char)
        and rawequal(ride.booking.settings,NQT.db)) then return false end
    local kind=nativeSelection.clockKind(reader)
    if not kind then return false end
    local old=char.foreverTaxiActiveRide
    if not force and type(old)=="table" and old.guid==guid and old.side==side and old.since==ride.since
        and old.fromName==ride.fromName and old.toName==ride.toName and old.duration==ride.duration
        and old.timingKind==ride.timingKind and old.factor==ride.factor and old.tbd==(ride.suppliedBase==false)
        and nativeSelection.activeTime(old.seen) and t>=old.seen and t-old.seen<5 then return true end
    char.foreverTaxiActiveRide={version=1,build=build,guid=guid,side=side,clock=kind,
        since=ride.since,seen=t,wall=wall,fromName=ride.fromName,toName=ride.toName,
        duration=nativeSelection.activeTime(ride.duration) and ride.duration>0 and ride.duration<=5400 and ride.duration or nil,
        timingKind=type(ride.timingKind)=="string" and ride.timingKind or nil,
        factor=(ride.factor==1 or ride.factor==1/1.2) and ride.factor or nil,tbd=ride.suppliedBase==false}
    return true
end
function nativeSelection.reloadRide(t,reader,taxiReader)
    local char=NQT.char
    local r=type(char)=="table" and char.foreverTaxiActiveRide
    local guid,side,wall=safe(UnitGUID,"player"),faction(),safe(GetServerTime)
    local clockKind=nativeSelection.clockKind(reader)
    if not (currentBuild and build=="71619" and enabled() and type(r)=="table" and r.version==1
        and r.build==build and type(guid)=="string" and guid~="" and r.guid==guid and side==r.side
        and (side=="Alliance" or side=="Horde") and clockKind and r.clock==clockKind
        and nativeSelection.activeName(r.fromName) and nativeSelection.activeName(r.toName)
        and nativeSelection.activeTime(r.since) and nativeSelection.activeTime(r.seen) and nativeSelection.activeTime(r.wall)
        and nativeSelection.activeTime(wall) and nativeSelection.activeTime(t) and r.since<=r.seen and r.seen<=t
        and t-r.since<=5500 and t-r.seen<=180 and wall>=r.wall
        and math.abs((t-r.seen)-(wall-r.wall))<=4
        and (r.duration==nil or nativeSelection.activeTime(r.duration) and r.duration>0 and r.duration<=5400)
        and (r.factor==nil or r.factor==1 or r.factor==1/1.2)
        and type(r.tbd)=="boolean") then return end
    local kinds={supplied=true,["supplied-endpoint"]=true,mixed=true,legs=true,compatible=true,
        ["speed-normalized"]=true,endpoint=true,measured=true,estimated=true}
    if safe(taxiReader,"player")~=true then return end
    local restored={since=r.since,confirmed=true,restoredReload=true,departureObserved=false,
        fromName=r.fromName,toName=r.toName,side=side,duration=r.duration,
        timingKind=kinds[r.timingKind] and r.timingKind or nil,community=true,
        factor=r.factor,booking={guid=guid,side=side,character=char,settings=NQT.db},
        clockReader=reader,taxiReader=taxiReader,lastClock=t,ownerAt=t,
        guidReader=UnitGUID,sideReader=UnitFactionGroup}
    if r.tbd then restored.suppliedBase=false end
    return restored
end
local function endTrip(preserveActive)
    if not preserveActive then nativeSelection.clearActiveRide() end
    trip, pending, dormant, unidentifiedAt, resumeProbe, unidentifiedReader,unidentifiedTaxi = nil, nil, nil, nil, nil,nil,nil
    hideEndedDisplay(nil)
    taxiCompatibility(false)
    syncUpdate(false)
end

local function ordinaryRead(fn,...)
    if type(fn)~="function" then return nil,false end
    local ok,v=pcall(fn,...)
    if not ok or type(issecretvalue)=="function" and issecretvalue(v) then return nil,false end
    return v,true
end
tick=function(_, elapsed, departing)
    -- A refused removal can leave the native callback installed. It may
    -- repair only its own script, without repeatedly ending/hiding rides
    -- or touching another timer's compatibility state.
    if not updateWanted then syncUpdate(false);return end
    if type(issecretvalue)=="function" and issecretvalue(elapsed) or type(elapsed)~="number" or elapsed~=elapsed or elapsed<0 or elapsed>=math.huge then return end
    progress = progress + elapsed
    if progress < 0.15 then return end
    progress = 0
    local t,source = clock()
    if not t or not enabled() then endTrip(); return end
    local taxiReader=UnitOnTaxi
    local taxi = safe(taxiReader,"player")
    if resumeProbe and resumeProbe.reloadReceipt then
        -- Initial UI-reload state may briefly report ordinary ground before
        -- the taxi state settles. Never paint until a fresh positive sample;
        -- no user booking or control-return event may inherit this receipt.
        if taxi==false then
            if t-resumeProbe.at>1.5 then endTrip() end
            return
        end
        if taxi==true then
            local restored=nativeSelection.reloadRide(t,source,taxiReader)
            if restored then
                trip, resumeProbe, pending, dormant, unidentifiedAt=restored,nil,nil,nil,nil
            else
                nativeSelection.clearActiveRide()
                resumeProbe.reloadReceipt=nil
            end
        end
    end
    if not trip and pending and (pending.requestClock and pending.requestClock~=source or pending.requestTaxi and pending.requestTaxi~=taxiReader) then
        -- The selected route remains a historical request, but its age
        -- and any departure timestamp now belong to another clock.
        -- Wait only for fresh native boarding; never learn that request.
        resumeProbe={at=t,wait=true,resumed=true,unknown=true}
        pending,dormant,unidentifiedAt,unidentifiedReader,unidentifiedTaxi=nil,nil,nil,nil,nil
    end
    if not trip and unidentifiedAt and (unidentifiedReader and unidentifiedReader~=source or unidentifiedTaxi and unidentifiedTaxi~=taxiReader) then
        if taxi==true then
            trip={since=t,partial=true,resumed=true,unidentified=true,cancelled=true}
            unidentifiedAt,unidentifiedReader,unidentifiedTaxi=nil,nil,nil
        else unidentifiedAt,unidentifiedReader,unidentifiedTaxi=nil,nil,nil end
    end
    if not trip and pending and t < pending.at then
        -- A backwards clock invalidates the pending request's time window.
        -- Still show elapsed time when native taxi status proves boarding.
        pending, dormant, unidentifiedAt,unidentifiedReader,unidentifiedTaxi = nil, nil, t,source,taxiReader
    end
    -- A control change can narrowly precede the booking timeout while
    -- UnitOnTaxi is still cold. Expire the itinerary on time, but keep
    -- the same bounded elapsed-only probe used for a later control event.
    if not trip and pending and pending.awaitingAt and not pending.lostAt
        and taxi~=true and t-pending.at>6 then
        resumeProbe={at=pending.awaitingAt,wait=true,resumed=true,unknown=true}
        pending,dormant,unidentifiedAt=nil,nil,nil
    end
    if not trip and not pending and resumeProbe then
        local probe = resumeProbe
        if probe.nativeDormant and not rawequal(dormant,probe.nativeDormant) then endTrip();return end
        if (taxi == false and not probe.wait) or t < probe.at or t - probe.at > 6 then endTrip(); return end
        local owner=probe.nativeOwner
        if owner and (not rawequal(owner.character,NQT.char) or not rawequal(owner.settings,NQT.db)
            or safe(UnitGUID,"player")~=owner.guid or faction()~=owner.side) then
            endTrip(); return
        end
        if taxi ~= true then return end
        -- Start elapsed only on positive native proof, not the first
        -- opaque frame on login. This trip is never a learned duration.
        -- Positive taxi after a dormant request without a matching
        -- departure event proves a ride, never its old selected route.
        if probe.nativeDormant then dormant=nil end
        trip = { since=t, cancelled=true, partial=true, resumed=probe.resumed,
                unidentified=probe.unknown, crossing=probe.crossing, dismissed=probe.dismissed }
        resumeProbe = nil
    end
    if not trip and not pending then
        if not unidentifiedAt or t-unidentifiedAt>6 or taxi==false then endTrip(); return end
        if taxi~=true then return end
        trip={since=unidentifiedAt,partial=true,resumed=true,unidentified=true,cancelled=true}
        unidentifiedAt=nil
    end
    if not trip and pending and pending.closing then
        local c=pending.closing
        if t<c.at or t-c.at>.75 or not sameBookingOwner(c.proof) then
            -- The native close was not observed. This remains a normal
            -- elapsed-only probe on positive taxi status, never a known ETA.
            pending.from,pending.fromName,pending.to,pending.toName=nil,nil,nil,nil
            pending.profiles,pending.chain,pending.pooled,pending.compatible,pending.legEstimate=nil,nil,nil,nil,nil
            pending.cancelled,pending.closing=true,nil
        else return end
    end
    -- A frame stall can straddle the pending window. Never turn
    -- positive taxi evidence into a sleeping request, or backdate a
    -- departure to the click when no control-loss witness arrived.
    if not trip and t-pending.at>6 and taxi==true and (not pending.lostAt or t-pending.lostAt>6) then
        trip={since=t,partial=true,resumed=true,unidentified=true,cancelled=true}
        pending=nil
    end
    if not trip then
        if t - pending.at > 6 and not (taxi==true and pending.lostAt) then
            -- A third-party confirmation may defer boarding. Stop polling and retain
            -- only a short event-bound receipt, never display or write for a no-op.
            dormant, pending = pending, nil
            syncUpdate(false)
            return
        end
        if taxi ~= true then return end
        -- The clock is monotonic. Confirmation comes only from a true taxi state.
        -- One optional exact same-booking native route disclosure can
        -- arrive just after the secure request/control-loss boundary.
        if pending.lateModern then
            local request=pending
            nativeSelection.departureModern(request,t,source,taxiReader)
            if pending~=request or trip then return end
        end
        trip = pending
        unidentifiedAt=nil
        local lostAt = trip.lostAt
        if lostAt and (lostAt < trip.at or lostAt > t or currentBuild and trip.lostClock~=source) then lostAt = nil end
        trip.since = lostAt or t
        trip.confirmed = true
        trip.taxiReader,trip.clockReader,trip.lastClock=taxiReader,source,t
        -- Current native board receipt can still supply a nominal ETA when
        -- the control event was missed; its start is estimated, not learned.
        if currentBuild then trip.departureObserved=lostAt~=nil end
        if not trip.cancelled then
            -- Click and confirmed boarding can be separated by an addon
            -- prompt. Bind the duration and recording key to departure.
            local factor, boost = speed()
            if trip.side and faction() == trip.side then
                trip.factor, trip.boost = factor, boost
                local chain = trip.chain
                trip.direct = chain and chain == trip.from..">"..trip.to
                if build=="71619" and trip.booking and sameBookingOwner(trip.booking)
                    and id(trip.from) and id(trip.to) and trip.from~=trip.to
                    and (chain or not trip.namedLegs) and type(NQT.GetSuppliedTaxiEstimate)=="function" then
                    local base,kind,row=NQT.GetSuppliedTaxiEstimate(
                        trip.side,trip.from,trip.to,chain,trip.suppliedEndpoints==true)
                    if base~=nil then
                        trip.suppliedBase,trip.suppliedKind,trip.suppliedRow=base,kind,row
                        trip.suppliedEndpointOnly=chain==nil and kind=="endpoint"
                    end
                end
                trip.key = not trip.lateUnverified and trip.side and factor and chain and id(tonumber(build))
                    and table.concat({build, trip.side, boost, chain}, ":") or nil
                if not trip.key and not trip.lateUnverified and build=="71619" and trip.suppliedEndpoints==true and trip.booking
                    and sameBookingOwner(trip.booking) and (not trip.modernDisplayOnly or trip.endpointKeyPart) and factor and id(trip.from) and id(trip.to)
                    and trip.from~=trip.to and not chain then
                    trip.endpointOnly=true
                    trip.key=table.concat({build,trip.side,boost,trip.endpointKeyPart or "endpoint",trip.from..">"..trip.to},":")
                end
                local profile = trip.key and trip.profiles and trip.profiles[boost]
                trip.observed = profile and profile.chain == chain and profile or nil
                -- Native talent/speed data can settle after the booking.
                -- Retain only an exact current-build witnessed itinerary
                -- for a small display-only recovery window. It can never
                -- create a recording key without known departure speed.
                local guid=not factor and currentBuild and chain and safe(UnitGUID,"player")
                if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") and type(NQT.char)=="table" then
                    trip.speedReceipt={chain=chain,profiles=trip.profiles,at=t,next=t+.5,attempt=0,
                        guid=guid,character=NQT.char,settings=NQT.db,side=trip.side}
                end
            else
                trip.key, trip.observed, trip.pooled, trip.compatible, trip.legEstimate = nil, nil, nil, nil, nil
                trip.factor, trip.boost = nil, nil
            end
            trip.profiles, trip.chain = nil, nil
        end
        if not trip.cancelled then
            trip.duration, trip.community, trip.observedETA, trip.timingKind = lookup(trip)
            -- Exact selected numeric endpoints or a complete native path
            -- with no known database duration are an actual unknown ride,
            -- not a generic unidentified elapsed-only flight.
            if not trip.duration and trip.suppliedBase==nil and (trip.key or trip.suppliedEndpoints
                and trip.booking and sameBookingOwner(trip.booking) and id(trip.from) and id(trip.to)) then
                trip.suppliedBase=false
            end
        end
        pending = nil
    end
    if trip.booking then
        local proof=trip.booking
        local guid,readGuid=ordinaryRead(UnitGUID,"player")
        local side,readSide=ordinaryRead(UnitFactionGroup,"player")
        if not readGuid or not readSide or not rawequal(proof.character,NQT.char)
            or not rawequal(proof.settings,NQT.db) or guid~=nil and guid~=proof.guid
            or side~=nil and side~=proof.side then endTrip();return end
        if guid==nil or side==nil or trip.ownerGap then
            -- Only bridge an ordinary nil on a previously confirmed, still
            -- positive ride. Never show or record through uncertain ownership.
            if not currentBuild or build~="71619" or not trip.confirmed or not trip.ownerAt
                or guid==nil and side==nil or taxi~=true or trip.absent or trip.arrivalUnknown
                or trip.gainedAt or trip.dismissed or trip.early or trip.cancelled
                or UnitGUID~=trip.guidReader or UnitFactionGroup~=trip.sideReader
                or taxiReader~=trip.taxiReader or source~=trip.clockReader
                or t<trip.ownerAt or t-trip.ownerAt>1 or (trip.ownerGap or 0)>=7 then endTrip();return end
            trip.key,trip.speedReceipt,trip.displayKey=nil,nil,nil
            if guid==nil or side==nil then
                trip.ownerGap=(trip.ownerGap or 0)+1
                unavailableDisplay()
                return
            end
            trip.ownerGap=nil
        end
        if taxi==true and currentBuild and build=="71619" then
            trip.ownerAt,trip.guidReader,trip.sideReader=t,UnitGUID,UnitFactionGroup
        end
    end
    if departing then return end -- boarding proof only, never paint during unload
    if type(trip.since) ~= "number" then endTrip(); return end
    -- The elapsed clock and taxi-reader receipt are per actual ride.
    -- A replaced provider or backwards clock cannot shorten a recorded
    -- flight, preserve a stale route key or claim an ETA for the new
    -- observation. Only positive taxi state restarts elapsed-only display.
    if trip.lastClock and (t<trip.lastClock or source~=trip.clockReader or taxiReader~=trip.taxiReader) then
        local dismissed=trip.dismissed
        if trip.ownsDisplay then taxiCompatibility(false) end
        if taxi~=true then endTrip();return end
        trip={since=t,partial=true,resumed=true,unidentified=true,cancelled=true,clockInvalid=true,
            dismissed=dismissed,taxiReader=taxiReader,clockReader=source,lastClock=t}
    end
    -- Compare age only after retiring a changed clock domain. An
    -- unrelated native epoch must not look like a 90-minute flight.
    if t-trip.since>5500 then endTrip();return end
    trip.taxiReader,trip.clockReader,trip.lastClock=taxiReader,source,t
    if taxi == true then
        -- Positive native ride evidence starts a fresh arrival window.
        trip.absent,trip.arrivalUnknown = nil,nil
        local receipt=trip.speedReceipt
        if receipt then
            if trip.cancelled or trip.partial or trip.early or trip.dismissed or t<receipt.at or t-receipt.at>5
                or not rawequal(receipt.character,NQT.char) or not rawequal(receipt.settings,NQT.db)
                or receipt.guid~=safe(UnitGUID,"player") or receipt.side~=faction() then
                trip.speedReceipt=nil
            elseif t>=receipt.next then
                receipt.attempt=receipt.attempt+1
                receipt.next=t+1
                local factor,boost=speed()
                if factor and (boost==0 or boost==1) then
                    trip.speedReceipt=nil
                    trip.factor,trip.boost,trip.speedVerifiedLate=factor,boost,true
                    local chain=receipt.chain
                    local profile=receipt.profiles and receipt.profiles[boost]
                    trip.observed=profile and profile.chain==chain and profile or nil
                    -- A prior learned sample may inform the display, but
                    -- never be overwritten using this late speed witness.
                    trip.key=table.concat({build,receipt.side,boost,chain},":")
                    trip.duration,trip.community,trip.observedETA,trip.timingKind=lookup(trip)
                    trip.displayKey=trip.duration and trip.key or nil
                    trip.key=nil
                elseif receipt.attempt>=4 then trip.speedReceipt=nil end
            end
        end
        -- A delayed addon may replace the ordinary public early-landing
        -- function without ADDON_LOADED. Rebind only while the native taxi
        -- state is positive, with a bounded retry after a failed hook.
        if currentBuild and trip.confirmed and TaxiRequestEarlyLanding~=earlyHook then trip.earlyHookChanged=true end
        if currentBuild and trip.confirmed and type(TaxiRequestEarlyLanding)=="function"
            and TaxiRequestEarlyLanding~=earlyHook and getEarlyHook
            and (earlyAttemptFn~=TaxiRequestEarlyLanding or not earlyAttemptAt or t-earlyAttemptAt>=3) then
            getEarlyHook(t)
        end
        -- A small display-only receipt, updated only when changed or five
        -- seconds have passed. No learned sample is valid through a reload.
        nativeSelection.saveActiveRide(trip,t,source,false)
        -- The first drawable frame may follow a stall. since already
        -- holds the departure witness; sample the display at frame time.
        draw(t)
    elseif taxi == false then
        trip.speedReceipt,trip.displayKey=nil,nil
        if not trip.absent then trip.absent = t end
        if t - trip.absent >= 0.45 then
            if not trip.arrivalUnknown and trip.gainedAt and math.abs(trip.gainedAt - trip.absent) < 1.25 then
                store(trip, trip.absent - trip.since)
            end
            endTrip()
        end
    else
        -- A missing/opaque taxi state cannot be treated as uninterrupted
        -- ground time. Keep the current timer alive, restart the grounded
        -- debounce on the next readable sample, and do not learn a
        -- duration unless native ride evidence first recovers.
        trip.speedReceipt,trip.displayKey=nil,nil
        trip.absent,trip.arrivalUnknown=nil,true
    end
end

local function armTicks(deferFirstDraw)
    progress = deferFirstDraw and 0.15 or 0
    syncUpdate(true)
    if not deferFirstDraw then tick(frame, 0.15) end
end

local function observedProfiles(side, from, to)
    if safe(GetBuildInfo) ~= "1.60.1" then return end
    local pack = NQT.ForeverTaxiObserved and NQT.ForeverTaxiObserved[build]
    local routes = pack and pack[side]
    local fromRows = routes and routes[from]
    if not fromRows or not to then return fromRows end
    return fromRows[to]
end

-- Called only for a direction with attributed same-build observations, in
-- the existing open-map snapshot. Both endpoint slots of each leg must be
-- readable and connect in order. Neither display names nor a guessed hop
-- (including an inferred final destination) can qualify this source.
-- The native modern FlightMap draws its route from numbered numeric
-- C_TaxiMap rows. Classic slot names/count are supplementary, not the
-- authority for that surface. A populated conflicting legacy read
-- invalidates this path; ordinary missing data does not.
function nativeSelection.modernRow(slots,index)
    local row=slots[index]
    if not row or not row.ordinary or (row.state~=0 and row.state~=1 and row.state~=2) then return false end
    local name,nr=ordinaryRead(TaxiNodeName,index)
    local kind,kr=ordinaryRead(TaxiNodeGetType,index)
    if not nr or not kr then return false end
    if name~=nil and name~="" and name~="INVALID" and
        (type(name)~="string" or name~=row.name and row.name:match("^[^,]+")~=name) then return false end
    if kind~=nil and kind~="NONE" then
        if row.state==0 and kind~="CURRENT" or row.state==1 and kind~="REACHABLE"
            or row.state==2 and kind~="DISTANT" and kind~="UNREACHABLE" then return false end
    end
    return true
end
local function exactObservedChain(slots, originSlot, lastSlot, legs, legRows, modern)
    if modern then
        -- Modern CURRENT/REACHABLE numeric rows independently fix the two
        -- selected endpoints. Native route ordinals disclose the internal
        -- nodes twice; bind either ordinary redundant read, and reject any
        -- positive disagreement, error, opaque, repeated or missing node.
        local order={[1]=originSlot,[legs+1]=lastSlot}
        local function bind(index,slot,read)
            if not read then return false end
            if slot==nil or slot==0 then return true end
            if not id(slot) or not nativeSelection.modernRow(slots,slot)
                or order[index] and order[index]~=slot
                or index>1 and index<=legs and slots[slot].state==0 then return false end
            order[index]=slot
            return true
        end
        for i=1,legs do
            if not bind(i,ordinaryRead(TaxiGetNodeSlot,lastSlot,i,true))
                or not bind(i+1,ordinaryRead(TaxiGetNodeSlot,lastSlot,i,false)) then return end
        end
        local chain,seen,missing={}, {},false
        local total=legRows and 0
        for i=1,legs+1 do
            local slot=order[i]
            if not slot then missing=true
            else
                local node=slots[slot].id
                if seen[node] then return end
                seen[node]=true;chain[i]=node
                if i>1 and total then
                    local from=legRows[chain[i-1]]
                    local seconds=from and from[node]
                    total=minutes(seconds) and total+seconds or nil
                end
            end
        end
        if missing then return nil,nil,order end
        return table.concat(chain,">"),total and minutes(total) and total or nil
    end
    local count = safe(NumTaxiNodes)
    if not id(count) or count > 512 or originSlot > count or lastSlot > count
        or legs > count - 1 or slots[originSlot].state ~= 0 or slots[lastSlot].state ~= 1
        or not slots[originSlot].ordinary or safe(TaxiNodeGetType, originSlot) ~= "CURRENT"
        or slots[lastSlot].ordinary~=true or safe(TaxiNodeGetType,lastSlot)~="REACHABLE" then return end
    -- The exact native selected board binds start and destination.
    -- InFlight and Flight Timer Classic independently use the source
    -- slots of internal hops; some clients expose only one end of
    -- a native leg. A successful unavailable redundant read is not
    -- a contradiction. Read both ends when available and reject any
    -- positive disagreement, error, opaque value, or missing interior.
    local function slot(leg,source)
        if type(TaxiGetNodeSlot)~="function" then return nil,false end
        local ok,v=pcall(TaxiGetNodeSlot,lastSlot,leg,source)
        if not ok or type(issecretvalue)=="function" and issecretvalue(v) then return nil,false end
        if v==nil then return nil,true end
        if not id(v) or v>count or not slots[v] or not slots[v].ordinary then return nil,false end
        return v,true
    end
    local order={[1]=originSlot,[legs+1]=lastSlot}
    local function bind(index,v)
        if v==nil then return true end
        if order[index] and order[index]~=v then return false end
        order[index]=v;return true
    end
    for leg=1,legs do
        local from,fromOK=slot(leg,true)
        local to,toOK=slot(leg,false)
        if not fromOK or not toOK or not bind(leg,from) or not bind(leg+1,to) then return end
    end
    for i=2,legs do
        if not order[i] then return nil,nil,order end
    end
    local chain,seen={},{}
    local total=legRows and 0
    for i=1,legs+1 do
        local at=order[i]
        local row=at and slots[at]
        if not row or not row.ordinary or seen[row.id] then return end
        if i>1 and i<=legs then
            local kind=safe(TaxiNodeGetType,at)
            if not (kind=="REACHABLE" and row.state==1 or kind=="DISTANT" and row.state==2) then return end
        end
        if i>1 and total then
            local legsFrom=legRows[chain[i-1]]
            local seconds=legsFrom and legsFrom[row.id]
            total=minutes(seconds) and (total+seconds) or nil
        end
        chain[i],seen[row.id]=row.id,true
    end
    return table.concat(chain, ">"), total and minutes(total) and total or nil
end

-- Stock FlightMap OnShow starts from GetTaxiMapID. A hidden previously
-- loaded FlightMap may retain a different chart while the native classic
-- TaxiFrame is active, and the opening event may precede its OnShow.
-- Use the native starting chart in those positively known states.
local function boardChart(opening)
    local host=FlightMapFrame
    local reader=host and host.GetMapID
    local view=safe(reader,host)
    if not currentBuild then
        if id(view) then return view,"view",reader end
        return safe(GetTaxiMapID),"native",reader
    end
    local native=safe(GetTaxiMapID)
    if opening and id(native) then return native,"native",reader end
    local visible=safe(host and host.IsShown,host)
    if visible==true and id(view) then return view,"view",reader end
    if id(native) and (visible==false or not id(view) or view==native) then
        return native,"native",reader
    end
end
local function bookedChart(proof)
    if proof.chartSource=="native" then return safe(proof.fallbackReader) end
    local value=safe(proof.mapReader,proof.flightFrame)
    if id(value) then return value end
    return safe(proof.fallbackReader)
end
local coldBoard
local function rememberOpening(map,origin,slot,name)
    coldBoard={map=map,api=C_TaxiMap,reader=C_TaxiMap.GetAllTaxiNodes,character=NQT.char,
        side=faction(),at=clock(),view=TaxiFrame,settings=NQT.db,guid=safe(UnitGUID,"player"),
        flightView=FlightMapFrame,mapReader=FlightMapFrame and FlightMapFrame.GetMapID,fallbackReader=GetTaxiMapID,
        nodeType=TaxiNodeGetType,nodeName=TaxiNodeName,nodeCount=NumTaxiNodes,
        routeCount=GetNumRoutes,nodeSlot=TaxiGetNodeSlot,
        master=origin,masterSlot=slot,masterName=name}
end
-- A native status notification can precede the actual destination list.
-- Keep only the exact opening receipt across another cold read of the
-- same board; never renew its deadline or retain previously drawn slots.
local function retainColdOpening(c,map,origin,slot,name)
    local t=clock()
    if not (c and currentBuild and boardOpen and c.side and faction()==c.side
        and c.map==map and t and c.at and t>=c.at and t-c.at<=1.5
        and rawequal(c.character,NQT.char) and rawequal(c.settings,NQT.db)
        and c.guid==safe(UnitGUID,"player") and rawequal(c.view,TaxiFrame) and rawequal(c.api,C_TaxiMap)
        and rawequal(c.reader,C_TaxiMap.GetAllTaxiNodes)
        and (not origin or not c.master or origin==c.master and slot==c.masterSlot and name==c.masterName)) then return end
    if origin and not c.master then c.master,c.masterSlot,c.masterName=origin,slot,name end
    coldBoard=c
end
-- Forever exposes both classic taxi slots and the public map-node
-- registry. When the ordinary current-master node array is temporarily
-- empty, join the native CURRENT/REACHABLE slot labels to uniquely named
-- node IDs on that same map. No name-only guesses, no unavailable/secret
-- slot data, no route inferred from an arbitrary map or player position.
local function classicBoardRows(map)
    local count,ok=ordinaryRead(NumTaxiNodes)
    local reader=C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap
    local side=faction()
    if not (ok and id(count) and count<=512 and side and type(reader)=="function") then return end
    local rows,readable=ordinaryRead(reader,map)
    if not readable or type(rows)~="table" or #rows>512 then return end
    local rawCount=0
    for k in pairs(rows) do
        rawCount=rawCount+1
        if rawCount>#rows or not id(k) or k>#rows then return end
    end
    if rawCount~=#rows then return end
    local exact,short={},{}
    local nodeIDs={}
    local function key(bank,name,node)
        if bank[name]~=nil then bank[name]=false else bank[name]=node end
    end
    for _,r in ipairs(rows) do
        if type(issecretvalue)=="function" and issecretvalue(r) or type(r)~="table" then return end
        local n,name,f=r.nodeID,r.name,r.faction
        if type(issecretvalue)=="function" and (issecretvalue(name) or issecretvalue(f)) then return end
        if id(n) and type(name)=="string" and #name>0 and #name<=160
            and (f==0 or f==(side=="Horde" and 1 or 2)) then
            if nodeIDs[n] then return end
            nodeIDs[n]=true
            key(exact,name,n)
            local prefix=name:match("^([^,]+),")
            if prefix then key(short,prefix,n) end
        end
    end
    local result,seen,master,reachable={},{},false,0
    for slot=1,count do
        local name,no=ordinaryRead(TaxiNodeName,slot)
        local state,so=ordinaryRead(TaxiNodeGetType,slot)
        if not no or not so then return end
        if state=="CURRENT" or state=="REACHABLE" or state=="DISTANT" then
            if type(name)~="string" or #name==0 or #name>160 or name=="INVALID" then return end
            local n=exact[name]
            if n==nil then n=short[name] end
            if id(n) then
                if seen[n] then return end
                seen[n]=true
                if state=="CURRENT" then if master then return end;master=true end
                if state=="REACHABLE" then reachable=reachable+1 end
                result[#result+1]={nodeID=n,slotIndex=slot,name=name,
                    state=state=="CURRENT" and 0 or state=="REACHABLE" and 1 or 2,isMapLayerTransition=false}
            elseif state=="CURRENT" then return end
        end
    end
    if master and reachable>0 then return result,reader end
end
-- Destination presentation does not require a complete itinerary. The
-- stock TaxiButtonTemplate calls TakeTaxiNode(self:GetID()) and native
-- flight pins pass their slotIndex. Independently remember the ordinary
-- CURRENT and REACHABLE slot labels of that actual displayed taxi board.
-- A route-map failure must not erase an otherwise exact selected label.
-- No guessed world positions, secret values, clicks or booking calls.
-- The native taxi board's ordinary leg slots are independently observable
-- even if the richer C_TaxiMap row list is incomplete. Preserve the exact
-- ordered slot receipt before booking clears the board; never route-plan.
function nativeSelection.routeOrder(names, master, destination, count, allowSingle)
    local n,ok=ordinaryRead(GetNumRoutes,destination)
    if not ok then return end
    if not id(n) then return nil,false,n==nil or n==0 end
    if n==1 then
        if not allowSingle then return end
        -- This weaker chart only earns a name-bound display estimate if
        -- both ends of the actual native single hop were positively read.
        local a,ar=ordinaryRead(TaxiGetNodeSlot,destination,1,true)
        local d,dr=ordinaryRead(TaxiGetNodeSlot,destination,1,false)
        if ar and dr and a==master and d==destination then return {master,destination},true end
        -- Ordinary missing values, not contradictory or secret slots,
        -- may support a display-only *endpoint* time from the workbook.
        return nil,true,ar and dr and (a==nil or a==0 or a==master)
            and (d==nil or d==0 or d==destination)
    end
    if n>32 or n>=count then return nil,true end
    local order={[1]=master,[n+1]=destination}
    local function bind(i,v,read)
        if not read then return false end
        if v==nil or v==0 then return true end
        if not id(v) or v>count or not names[v] or order[i] and order[i]~=v then return false end
        order[i]=v;return true
    end
    for j=1,n do
        if not bind(j,ordinaryRead(TaxiGetNodeSlot,destination,j,true))
            or not bind(j+1,ordinaryRead(TaxiGetNodeSlot,destination,j,false)) then return nil,true end
    end
    local seen={}
    for j=1,n+1 do
        local slot=order[j];local r=slot and names[slot]
        if not r or seen[slot] or j>1 and j<=n and r.type~="REACHABLE" and r.type~="DISTANT" then return nil,true end
        seen[slot]=true
    end
    return order,true
end
-- Revalidate any ordinary surviving hop reads after the booking. A closed
-- native board may report nil/zero but a contradictory positive slot,
-- opaque read or wrong count invalidates timing (not the chosen label).
function nativeSelection.confirmRoute(b,slot)
    local order=b.routes and b.routes[slot]
    if not order or b.booking.routeCount~=GetNumRoutes or b.booking.nodeSlot~=TaxiGetNodeSlot then return end
    local n,read=ordinaryRead(GetNumRoutes,slot)
    if not read or n~=nil and n~=0 and n~=#order-1 then return end
    if n==#order-1 then
        for j=1,n do
            local a,ar=ordinaryRead(TaxiGetNodeSlot,slot,j,true)
            local d,dr=ordinaryRead(TaxiGetNodeSlot,slot,j,false)
            if not ar or not dr or a~=nil and a~=0 and a~=order[j]
                or d~=nil and d~=0 and d~=order[j+1] then return end
        end
    end
    for _,i in ipairs(order) do
        local name,read=ordinaryRead(TaxiNodeName,i)
        if not read or name~=nil and (type(name)~="string" or name~="" and name~="INVALID" and name~=b.slots[i].name) then return end
    end
    return order
end
function nativeSelection.capture(opening, selectedSlot)
    if not (currentBuild and build=="71619" and boardOpen==true and enabled() and onTaxi()~=true) then return end
    local t,source=clock()
    local side,guid=faction(),safe(UnitGUID,"player")
    if not (t and side and type(guid)=="string" and guid~="" and type(NQT.char)=="table") then return end
    local chart,chartSource,mapReader=boardChart(opening)
    mapReader=FlightMapFrame and FlightMapFrame.GetMapID or mapReader
    local old=nativeSelection.board
    if old and old.booking and id(chart) and id(old.booking.map) and chart~=old.booking.map then nativeSelection.board=nil;old=nil end
    local count,readable=ordinaryRead(NumTaxiNodes)
    if not readable then nativeSelection.board=nil;return end
    -- Empty native list during the actual booking is not a replacement.
    if not id(count) or count>512 then return end
    local names,master={},nil
    for i=1,count do
        local typ,ok=ordinaryRead(TaxiNodeGetType,i)
        if not ok then nativeSelection.board=nil;return end
        if typ=="CURRENT" or typ=="REACHABLE" then
            local name,no=ordinaryRead(TaxiNodeName,i)
            if not (no and type(name)=="string" and #name>0 and #name<=160 and name~="INVALID") then
                nativeSelection.board=nil;return
            end
            names[i]={name=name,type=typ}
            if typ=="CURRENT" then
                if master then nativeSelection.board=nil;return end
                master=i
            end
        elseif typ=="DISTANT" then
            -- Distant interior stations may be shown only while hovering.
            -- An unavailable unrelated distant name does not erase endpoints.
            local name,no=ordinaryRead(TaxiNodeName,i)
            if no and type(name)=="string" and #name>0 and #name<=160 and name~="INVALID" then
                names[i]={name=name,type=typ}
            end
        elseif typ~="UNREACHABLE" and typ~="NONE" then
            nativeSelection.board=nil;return
        end
    end
    if not master then nativeSelection.board=nil;return end
    -- ID is independent optional evidence. Partial map rows can bind an
    -- exact ordinary slot without requiring every other node/hop to load.
    -- If no ID is proven, the label is still valid, but never learn an ETA.
    local proofRows,projection,emptyChart
    local ordinaryChart=true
    local api=C_TaxiMap
    if id(chart) and type(api)=="table" then
        local rows,ok=ordinaryRead(api.GetAllTaxiNodes,chart)
        if ok and (rows==nil or type(rows)=="table" and #rows<=512) then
            if rows and next(rows)~=nil then proofRows=rows
            else
                proofRows,projection=classicBoardRows(chart)
                if not proofRows then
                    local registry,read=ordinaryRead(api.GetTaxiNodesForMap,chart)
                    -- Explicitly empty ordinary numeric providers do not
                    -- contradict the visible native CURRENT/REACHABLE labels.
                    -- An unreadable or positive rejected registry is NOT empty.
                    emptyChart=read and (registry==nil or type(registry)=="table" and next(registry)==nil)
                end
            end
        else ordinaryChart=false end
    end
    -- Complete, ordinary rows on a sparse chart can witness that a
    -- station ID is absent, as opposed to rejected/opaque/contradictory.
    -- No extrapolation from duplicate, malformed or ambiguous registries.
    local coherent=proofRows~=nil and projection==nil and #proofRows>0
    if proofRows then
        local found,duplicates={},{}
        local rawCount=0
        for k in pairs(proofRows) do
            rawCount=rawCount+1
            if not id(k) or k>#proofRows then coherent=false end
        end
        if rawCount~=#proofRows then coherent=false end
        for _,r in ipairs(proofRows) do
            if not (type(issecretvalue)=="function" and issecretvalue(r)) and type(r)=="table" then
                local slot,node,name,state,layer=r.slotIndex,r.nodeID,r.name,r.state,r.isMapLayerTransition
                if id(slot) and slot<=count and id(node)
                    and not (type(issecretvalue)=="function" and (issecretvalue(name) or issecretvalue(state) or issecretvalue(layer)))
                    and layer==false and names[slot] and ((state==0 and names[slot].type=="CURRENT") or (state==1 and names[slot].type=="REACHABLE") or (state==2 and names[slot].type=="DISTANT"))
                    and type(name)=="string" and (name==names[slot].name or name:match("^[^,]+")==names[slot].name) then
                    if found[slot]~=nil or duplicates[node] then
                        coherent=false
                        if duplicates[node] then
                            found[duplicates[node]]=false
                            names[duplicates[node]].idConflict=true
                        end
                        found[slot]=false;names[slot].idConflict=true
                    else found[slot]=node;duplicates[node]=slot end
                elseif type(issecretvalue)=="function" and issecretvalue(layer) or layer~=true then coherent=false end
            else coherent=false end
        end
        for slot,node in pairs(found) do if id(node) then names[slot].id=node end end
    end
    local b={map=chart,chartSource=chartSource,masterSlot=master,clockReader=source,
        character=NQT.char,settings=NQT.db,side=side,guid=guid,taxiFrame=TaxiFrame,flightFrame=FlightMapFrame,
        mapReader=mapReader,fallbackReader=GetTaxiMapID,api=api,reader=api and api.GetAllTaxiNodes,classicProjection=projection,
        nodeType=TaxiNodeGetType,nodeName=TaxiNodeName,nodeCount=NumTaxiNodes,routeCount=GetNumRoutes,nodeSlot=TaxiGetNodeSlot}
    local routes,multi,partialSingle,nominalEndpoint={},{},{},{}
    if ordinaryChart then
        for slot,r in pairs(names) do
            if r.type=="REACHABLE" and (not selectedSlot or slot==selectedSlot) then
                local allowSingle=(coherent or emptyChart) and (not id(names[master].id) or not id(r.id))
                local order,known,missing=nativeSelection.routeOrder(names,master,slot,count,allowSingle)
                routes[slot]=order;multi[slot]=known
                partialSingle[slot]=allowSingle and order and #order==2 or nil
                nominalEndpoint[slot]=(coherent or emptyChart) and missing==true or nil
            end
        end
    end
    nativeSelection.board={booking=b,count=count,slots=names,routes=routes,multi=multi,partialSingle=partialSingle,
        nominalEndpoint=nominalEndpoint,at=t,generation=nativeSelection.generation}
    if nativeSelection.hookLegacyButtons then nativeSelection.hookLegacyButtons(names) end
end
function nativeSelection.selected(slot,t,source)
    local b=nativeSelection.board
    if not (currentBuild and build=="71619" and b and b.generation==nativeSelection.generation
        and b.at<=t and b.booking.clockReader==source and sameBookingOwner(b.booking)
        and (boardOpen==true and not b.closed or boardOpen==false and b.closed and t>=b.closed and t-b.closed<=1.5)) then return end
    local map=boardChart(false)
    if id(map) and id(b.booking.map) and map~=b.booking.map then return end
    local a,d=b.slots[b.booking.masterSlot],b.slots[slot]
    if not (a and d and d.type=="REACHABLE" and slot~=b.booking.masterSlot) then return end
    -- An ordinary positive contradictory live slot is not the selected
    -- board, even if a close is still pending. Cold nil/zero is allowed.
    if boardOpen==true then
        local name,ok=ordinaryRead(TaxiNodeName,slot)
        if not ok or type(name)=="string" and name~="INVALID" and name~="" and name~=d.name then return end
    end
    local order=nativeSelection.confirmRoute(b,slot)
    local nominal=b.nominalEndpoint and b.nominalEndpoint[slot]==true
    if nominal then
        local function unchanged(i,row,strict)
            local name,read=ordinaryRead(TaxiNodeName,i)
            local kind,readKind=ordinaryRead(TaxiNodeGetType,i)
            if strict then return read and readKind and name==row.name and kind==row.type end
            return read and readKind and (name==nil or name=="" or name=="INVALID" or name==row.name)
                and (kind==nil or kind=="NONE" or kind==row.type)
        end
        local n,read=ordinaryRead(GetNumRoutes,slot)
        -- A single hop can finish loading between opening the board and
        -- the close-before-posthook. Require the same chart, both live
        -- labels/types and both exact leg slots for this late display-only
        -- estimate. Never promote these names to a route key or sample.
        local late=read and n==1 and boardOpen==false
        nominal=unchanged(b.booking.masterSlot,a,late) and unchanged(slot,d,late) and read
            and (n==nil or n==0 or n==1 and (boardOpen==true or late and id(map) and map==b.booking.map
                and ordinaryRead(NumTaxiNodes)==b.count))
        if nominal and n==1 then
            local x,xr=ordinaryRead(TaxiGetNodeSlot,slot,1,true)
            local y,yr=ordinaryRead(TaxiGetNodeSlot,slot,1,false)
            nominal=xr and yr and (x==b.booking.masterSlot or not late and (x==nil or x==0))
                and (y==slot or not late and (y==nil or y==0))
        end
    end
    return a,d,b.booking,b.slots,order,b.multi and b.multi[slot]==true,order and b.partialSingle and b.partialSingle[slot]==true,nominal
end
-- A classic board can legitimately expose only native names. If there is
-- no chart identity at all, compare the two actual ordinary labels to the
-- user's explicit directed spreadsheet names. Only a unique match per
-- visible board station and faction earns a labelled nominal estimate.
-- No lookups from a rejected/ambiguous chart and no learned ID/key.
function nativeSelection.nameLabel(name,side)
    local label=name:match("^[^,]+")
    -- Exact station-name aliases from the already verified 71619
    -- directed-leg registry and supplied workbook, scoped by faction.
    -- Nighthaven remains separate from the ordinary Moonglade node.
    if side=="Alliance" then
        if label=="Theramore" then return "Theramore Isle" end
        if label=="Feathermoon" then return "Feathermoon Stronghold" end
    elseif side=="Horde" then
        if label=="Crossroads" then return "The Crossroads" end
        if label=="Grom'gol" then return "Grom'gol Base Camp" end
    end
    if label=="Moonglade" and (side=="Alliance" or side=="Horde") then return "Lake Elune'ara" end
    return label
end
function nativeSelection.uniqueName(row,slots,side)
    local label=nativeSelection.nameLabel(row.name,side)
    if not label then return end
    local count=0
    for _,r in pairs(slots) do if nativeSelection.nameLabel(r.name,side)==label then count=count+1 end end
    if count==1 then return label end
end
function nativeSelection.nameEstimate(a,d,slots,side,directOnly)
    if safe(GetLocale)~="enUS" or type(NQT.ForeverSuppliedTaxiRows)~="table" then return end
    local from,to=nativeSelection.uniqueName(a,slots,side),nativeSelection.uniqueName(d,slots,side)
    if not from or not to or from==to or a.idConflict or d.idConflict then return end
    if type(NQT.GetSuppliedTaxiNameNode)=="function" then
        local aID,dID=NQT.GetSuppliedTaxiNameNode(side,from),NQT.GetSuppliedTaxiNameNode(side,to)
        if id(a.id) and id(aID) and a.id~=aID or id(d.id) and id(dID) and d.id~=dID then return end
    end
    local value,priority,matched,leg=nil,0,false,false
    for _,r in ipairs(NQT.ForeverSuppliedTaxiRows) do
        if (r[2]==side or r[2]=="Neutral") and (r[3]==a.name or r[3]==from)
            and (r[4]==d.name or r[4]==to) and (r[5]==false or minutes(r[5])) then
            local p=r[2]==side and 2 or 1
            local direct=not directOnly or r[5]==false or type(NQT.IsSuppliedTaxiDirectRow)=="function" and NQT.IsSuppliedTaxiDirectRow(side,r[1])
            if p>priority then value,priority,matched,leg=r[5],p,true,direct
            elseif p==priority and (value~=r[5] or leg~=direct) then matched=false end
        end
    end
    if matched and leg then return value end
    -- Named new native stations can resolve a supplied TBD label without
    -- conflating the two separate Nordrassil IDs. This provides only a
    -- display receipt and never allocates a saved numeric identity.
    if priority==0 and not directOnly and type(NQT.GetSuppliedTaxiNameNode)=="function"
        and type(NQT.GetSuppliedTaxiEstimate)=="function" then
        local fromID,toID=NQT.GetSuppliedTaxiNameNode(side,from),NQT.GetSuppliedTaxiNameNode(side,to)
        if id(fromID) and id(toID) and fromID~=toID then
            return NQT.GetSuppliedTaxiEstimate(side,fromID,toID,nil,true)
        end
    end
end
-- Preserve native numeric identity where every leg is present; a names-
-- only route can provide a nominal estimate, but cannot record a ride.
function nativeSelection.routeEstimate(order,slots,side)
    if not order then return end
    local ids,seen={},{}
    local exact=true
    for i,slot in ipairs(order) do
        if slots[slot].idConflict then return end
        local v=slots[slot].id
        if not id(v) then exact=false
        elseif seen[v] then return
        else ids[i],seen[v]=v,true end
    end
    if exact then
        local chain=table.concat(ids,">")
        local total=0
        local rows=NQT.ForeverTaxiLegEstimates and NQT.ForeverTaxiLegEstimates[build]
        for i=2,#ids do
            local seconds=rows and rows[ids[i-1]] and rows[ids[i-1]][ids[i]]
            if not minutes(seconds) then total=nil;break end
            total=total+seconds
        end
        return chain,total and minutes(total) and total or nil,nil
    end
    -- A unique workbook label-to-node lookup can fill the nominal time
    -- of an archived leg absent from the workbook. It must never become
    -- a native ID, exact-route key, or saved sample.
    if safe(GetLocale)=="enUS" and type(NQT.GetSuppliedTaxiNameNode)=="function" and type(NQT.GetSuppliedTaxiEstimate)=="function" then
        local nominal,used={},{}
        for i,slot in ipairs(order) do
            local row=slots[slot];local label=nativeSelection.uniqueName(row,slots,side)
            local node=label and NQT.GetSuppliedTaxiNameNode(side,label)
            if id(node) and id(row.id) and row.id~=node then return end
            if not id(node) or used[node] then nominal=nil;break end
            nominal[i],used[node]=node,true
        end
        if nominal then
            local estimate,kind=NQT.GetSuppliedTaxiEstimate(side,nominal[1],nominal[#nominal],table.concat(nominal,">"),false)
            if estimate~=nil then return nil,nil,estimate,kind end
        end
    end
    local total=0
    for i=2,#order do
        local value=nativeSelection.nameEstimate(slots[order[i-1]],slots[order[i]],slots,side,true)
        if value==false then return nil,nil,false end
        if not minutes(value) then return end
        total=total+value
    end
    if minutes(total) then return nil,nil,total end
end
local recoverSlots
local function snapshot(opening,expected)
    local retry=expected and expected.retry
    -- Any unrelated board read retires the separate booking-only status
    -- receipt. Only its own native status handler may preserve it.
    local priorCold=not opening and not expected and coldBoard
    local previous=not opening and not expected and current
    if not retry then statusColdBooking,coldBoard=nil,nil end
    -- An incomplete refresh cannot prove a slot belongs to the old board.
    -- A real TAXIMAP_CLOSED receipt is handled separately by take().
    if not retry then current=nil end
    local map,chartSource,getMap=boardChart(opening)
    if not id(map) or type(C_TaxiMap) ~= "table" then
        local b=previous and previous.booking
        if currentBuild and b and boardOpen==true and sameBookingOwner(b) then
            local native,nok=ordinaryRead(b.fallbackReader)
            local view,vok=ordinaryRead(b.mapReader,b.flightFrame)
            if not b.mapReader then view,vok=nil,true end
            local list,lok=ordinaryRead(b.reader,b.map)
            if nok and vok and lok and (native==nil or native==0) and (view==nil or view==0 or view==b.map)
                and (list==nil or type(list)=="table" and next(list)==nil) then return nil,"cold",b.map end
        end
        return
    end
    if expected and expected.map~=map then return end
    -- Distinguish a readable missing/empty board from a rejected,
    -- errored or opaque API result: only the former can explain a board
    -- that disappears inside the native booking call.
    local list,readable
    local reader=C_TaxiMap.GetAllTaxiNodes
    if type(reader)=="function" then
        local ok,value=pcall(reader,map)
        if ok and not (type(issecretvalue)=="function" and issecretvalue(value)) then
            list,readable=value,true
        end
    end
    local classicProjection
    if currentBuild and build=="71619" and readable and (list==nil or type(list)=="table" and next(list)==nil) then
        local joined,joinedReader=classicBoardRows(map)
        if joined then list,classicProjection=joined,joinedReader end
    end
    if currentBuild and (list==nil or type(list)=="table" and next(list)==nil) then
        if readable then
            if opening and NQT.char then rememberOpening(map)
            elseif priorCold then retainColdOpening(priorCold,map) end
        end
        return nil,readable and "cold" or nil,map
    end
    if type(list) ~= "table" then return end
    local slots, origin, originName, originSlot, seen = {}, nil, nil, nil, {}
    local nodesSeen, duplicateNode = {}, false
    local ordinaryRows=0
    local size=#list
    if size > 512 then return end
    if currentBuild then
        -- Native GetAllTaxiNodes is a bounded array. ipairs alone can
        -- silently hide a contradictory duplicate after a sparse gap.
        local count=0
        for k in pairs(list) do
            count=count+1
            if count>size or not id(k) or k>size then return end
        end
        if count~=size then return end
    end
    for _, raw in ipairs(list) do
        -- An ordinary outer table may contain unreadable native entries.
        -- Never index a secret nested row; do not treat it as a cold board
        -- or reuse earlier itinerary evidence on its behalf.
        if type(issecretvalue)=="function" and issecretvalue(raw) then return end
        local layer=type(raw)=="table" and raw.isMapLayerTransition
        if currentBuild and not (type(issecretvalue)=="function" and issecretvalue(layer)) and layer==true then
            -- Stock flight provider excludes map-layer-only pins from the
            -- starting chart; they are never eligible TakeTaxiNode targets.
            -- Do not let a positively identified transition slot collide
            -- with a real current-board slot or supply any route leg.
        elseif type(raw) == "table" and id(raw.slotIndex) and raw.slotIndex <= 512 and id(raw.nodeID)
            and type(raw.name) == "string"
            and not (type(issecretvalue) == "function" and issecretvalue(raw.name))
            and #raw.name > 0 and #raw.name <= 160 then
            local slot = raw.slotIndex
            ordinaryRows=ordinaryRows+1
            if seen[slot] then return end
            seen[slot] = true
            if nodesSeen[raw.nodeID] then duplicateNode = true end
            nodesSeen[raw.nodeID] = true
            local state = raw.state
            if type(issecretvalue) == "function" and issecretvalue(state) then state = nil end
            local layer = raw.isMapLayerTransition
            local ordinary = not (type(issecretvalue) == "function" and issecretvalue(layer))
                and (layer == false or not currentBuild and layer == nil)
            local classicName, classicReadable = ordinaryRead(TaxiNodeName,slot)
            if not classicReadable or type(classicName)~="string" or classicName=="" or classicName=="INVALID" then classicName=nil end
            slots[slot] = { id = raw.nodeID, name = raw.name, state = state, ordinary = ordinary, classicName=classicName }
            if state == 0 or safe(TaxiNodeGetType, slot) == "CURRENT" then
                if origin then return end
                origin, originName, originSlot = raw.nodeID, raw.name, slot
            end
        elseif currentBuild then return end
    end
    if not origin then return end
    if currentBuild and ordinaryRows==1
        and slots[originSlot].ordinary and slots[originSlot].state==0
        and safe(TaxiNodeGetType,originSlot)=="CURRENT" and safe(TaxiNodeName,originSlot)==originName then
        if opening and NQT.char then rememberOpening(map,origin,originSlot,originName)
        elseif priorCold then retainColdOpening(priorCold,map,origin,originSlot,originName) end
        return nil,"cold",map,origin,originSlot,originName
    end
    if expected and expected.masterSlot and (originSlot~=expected.masterSlot or originName~=expected.masterName) then return end
    local boardSide=faction()
    local exactProfiles = not duplicateNode and observedProfiles(boardSide, origin)
    local pooledBuild = safe(GetBuildInfo)=="1.60.1" and NQT.ForeverTaxiPooled
        and NQT.ForeverTaxiPooled[build]
    local pooledRows = not duplicateNode and pooledBuild and pooledBuild[origin]
    local legRows = not duplicateNode and safe(GetBuildInfo)=="1.60.1"
        and NQT.ForeverTaxiLegEstimates and NQT.ForeverTaxiLegEstimates[build]
    if not (legRows and legRows[origin]) then legRows = nil end
    local incomplete
    local nativeCount=safe(NumTaxiNodes)
    local modernCount,modernCountRead=ordinaryRead(NumTaxiNodes)
    local modernMap=build=="71619" and currentBuild and not classicProjection
        and not duplicateNode and FlightMapFrame
        and safe(FlightMapFrame.IsShown,FlightMapFrame)==true and safe(getMap,FlightMapFrame)==map
        and modernCountRead and (modernCount==nil or modernCount==0 or id(modernCount) and modernCount<=512)
        and slots[originSlot].state==0 and nativeSelection.modernRow(slots,originSlot)
    for slot, dst in pairs(slots) do
        if (not expected or slot==expected.slot or retry and retry[slot]) and dst.id ~= origin
            and (dst.state == 1 or safe(TaxiNodeGetType, slot) == "REACHABLE") then
            local n,readable=ordinaryRead(GetNumRoutes,slot)
            local partial
            local modern=modernMap and dst.state==1 and nativeSelection.modernRow(slots,slot)
                and (not id(modernCount) or originSlot<=modernCount and slot<=modernCount)
            if modern and readable and (n==nil or n==0) then
                -- Ordinary cold modern route count: exact faction/direction
                -- endpoint row may supply a clearly labeled nominal ETA,
                -- never a recording key for undisclosed legs.
                dst.suppliedEndpoints,dst.modernDisplayOnly=true,true
            end
            if build=="71619" and currentBuild and not duplicateNode and dst.ordinary and dst.state==1
                and slots[originSlot].ordinary and slots[originSlot].state==0
                and safe(TaxiNodeGetType,originSlot)=="CURRENT" and slots[originSlot].classicName
                and safe(TaxiNodeGetType,slot)=="REACHABLE" and dst.classicName
                and id(nativeCount) and originSlot<=nativeCount and slot<=nativeCount
                then dst.suppliedEndpoints,dst.modernDisplayOnly=true,nil end
            if id(n) and n <= 32 then
                if currentBuild then
                    -- A partial slot sequence cannot key a previous ride,
                    -- legacy estimate, new sample or same-build duration.
                    if not duplicateNode then
                        dst.observedChain, dst.legEstimate, partial = exactObservedChain(slots, originSlot, slot, n, legRows)
                        if not dst.observedChain and modern then
                            dst.observedChain,dst.legEstimate,partial=exactObservedChain(slots,originSlot,slot,n,legRows,true)
                            if dst.observedChain then dst.suppliedEndpoints=true;partial=nil
                            elseif partial then
                                -- Native endpoints and ordinary partial route
                                -- are valid; the missing interior is not a
                                -- route. Retain a distinct endpoint estimate
                                -- identity, including the observed ordinals.
                                dst.suppliedEndpoints,dst.modernDisplayOnly=true,true
                                dst.modernRouteOrder,dst.modernRouteCount=partial,n
                            end
                        end
                        dst.chain = dst.observedChain
                        local pooled = pooledRows and pooledRows[dst.id]
                        if pooled and dst.chain==pooled.chain then dst.pooled=pooled end
                        -- Additional pooled observations are timer-only. The
                        -- board must also prove every directed leg.
                        if not dst.pooled and dst.chain and dst.legEstimate then
                            local samples=NQT.ForeverTaxiTimerSamples and NQT.ForeverTaxiTimerSamples[build]
                            dst.pooled=samples and samples[dst.chain]
                        end
                        -- Keep compatibility-only evidence separate from
                        -- the current pooled receipt used by late-board and
                        -- journey integration. Exact current legs/faction
                        -- are required before a timer can use it.
                        if build=="71619" and not dst.pooled and dst.chain and dst.legEstimate then
                            local samples=NQT.ForeverTaxiCompatibleTimerSamples
                            local row=samples and samples[build] and samples[build][dst.chain]
                            if row and row.chain==dst.chain and row.side==boardSide and row.sourceBuild=="71542"
                                and row.pooled==true and minutes(row.seconds) then dst.compatible=row end
                        end
                    end
                else
                    local ids = { origin }
                    local ok = true
                    for k = 2, n do
                        local hop = safe(TaxiGetNodeSlot, slot, k, true)
                        local node = slots[hop]
                        if not node or node.id == ids[#ids] or node.id == dst.id then ok = false; break end
                        ids[#ids+1] = node.id
                    end
                    if ok then
                        ids[#ids+1] = dst.id
                        dst.chain = table.concat(ids, ">")
                    end
                    local profile=exactProfiles and exactProfiles[dst.id]
                    local pooled=pooledRows and pooledRows[dst.id]
                    if profile or pooled or legRows then
                        dst.observedChain, dst.legEstimate = exactObservedChain(slots, originSlot, slot, n, legRows)
                        if pooled and dst.observedChain==pooled.chain then dst.pooled=pooled end
                    end
                end
            end
            if build=="71619" and currentBuild and not duplicateNode and readable
                and dst.ordinary and dst.state==1 and (n==0 or n==nil or partial) then
                incomplete=incomplete or {}
                incomplete[slot]=partial or true
            end
            dst.reachable = true
        end
    end
    local observedAt,observedClock=clock()
    local observed = { origin = origin, originName = originName, slots = slots, at = observedAt,
        generation=nativeSelection.generation }
    -- The stock FlightMap is loaded on demand. Its normal pins book
    -- through TakeTaxiNode even when the legacy TaxiFrame is absent.
    local shownMap=FlightMapFrame and safe(FlightMapFrame.IsShown,FlightMapFrame)==true
        and safe(getMap,FlightMapFrame)==map
    if currentBuild and type(NQT.char)=="table" and (TaxiFrame or shownMap) then
        local side=faction()
        if side then
            observed.booking={map=map,chartSource=chartSource,nativeCount=nativeCount,clockReader=observedClock,character=NQT.char,settings=NQT.db,side=side,taxiFrame=TaxiFrame,
                flightFrame=FlightMapFrame,mapReader=getMap,fallbackReader=GetTaxiMapID,api=C_TaxiMap,reader=reader,classicProjection=classicProjection,
                nodeType=TaxiNodeGetType,nodeName=TaxiNodeName,nodeCount=NumTaxiNodes,
                routeCount=GetNumRoutes,nodeSlot=TaxiGetNodeSlot,masterSlot=originSlot,guid=safe(UnitGUID,"player")}
        end
    end
    observed.incomplete=incomplete
    if expected then return observed end
    current=observed
    if incomplete and observed.booking then recoverSlots(observed) end
    if opening and hookFlightPins then hookFlightPins(observed) end
end

-- A stock board can become readable without a status event or a route
-- guidance pin. Capture its exact native itinerary before the secure
-- posthook closes the board. Three bounded reads share the original
-- opening receipt; settled, closed, moved, replaced or expired boards
-- cannot renew either the schedule or the route identity.
local function probeColdFlightBoard()
    local c=coldBoard
    local timer=C_Timer and C_Timer.After
    if not (currentBuild and c and type(timer)=="function"
        and type(c.guid)=="string" and c.guid~="" and c.view and c.side and c.character and c.settings) then return end
    local function sameSurface()
        return rawequal(c.flightView,FlightMapFrame)
            and rawequal(c.mapReader,FlightMapFrame and FlightMapFrame.GetMapID)
            and rawequal(c.fallbackReader,GetTaxiMapID)
            and rawequal(c.nodeType,TaxiNodeGetType) and rawequal(c.nodeName,TaxiNodeName)
            and rawequal(c.nodeCount,NumTaxiNodes) and rawequal(c.routeCount,GetNumRoutes)
            and rawequal(c.nodeSlot,TaxiGetNodeSlot)
    end
    local function valid()
        local t=clock()
        return rawequal(coldBoard,c) and not current and boardOpen==true and listening and enabled()
            and not (pending or trip or dormant or unidentifiedAt)
            and onTaxi()==false and t and c.at and t>=c.at and t-c.at<=1.5
            and safe(UnitGUID,"player")==c.guid and faction()==c.side
            and rawequal(c.character,NQT.char) and rawequal(c.settings,NQT.db)
            and rawequal(c.view,TaxiFrame) and rawequal(c.api,C_TaxiMap)
            and rawequal(c.reader,C_TaxiMap.GetAllTaxiNodes) and sameSurface()
    end
    for _,delay in ipairs({.15,.50,1.00}) do
        safe(timer,delay,function()
            if not valid() then
                if rawequal(coldBoard,c) then coldBoard=nil end
                return
            end
            local map=boardChart(false)
            if map~=c.map or not valid() then coldBoard=nil;return end
            snapshot()
            if current then
                local b=current.booking
                if not (b and b.map==c.map and b.guid==c.guid and b.side==c.side
                    and rawequal(b.character,c.character) and rawequal(b.settings,c.settings)
                    and rawequal(b.taxiFrame,c.view) and rawequal(b.api,c.api)
                    and rawequal(b.reader,c.reader)
                    and (not c.master or current.origin==c.master and b.masterSlot==c.masterSlot
                        and current.originName==c.masterName)
                    and boardOpen==true and listening and enabled() and onTaxi()==false
                    and safe(UnitGUID,"player")==c.guid and faction()==c.side
                    and rawequal(NQT.char,c.character) and rawequal(NQT.db,c.settings)
                    and rawequal(TaxiFrame,c.view) and rawequal(C_TaxiMap,c.api)
                    and rawequal(C_TaxiMap.GetAllTaxiNodes,c.reader) and sameSurface()) then current=nil end
            end
        end)
    end
end

-- The secure post-hook may run after the taxi map has closed. Only a
-- board opened without destinations may take this extra read, while open.
-- The countdown independently reconstructs the actual directed itinerary.
local function sameLateBoard(c,p)
    return currentBuild and c.side and faction()==c.side and c.map==p.map
        and c.masterSlot==p.masterSlot and c.masterName==p.masterName and (not c.master or c.master==p.from)
        and rawequal(c.character,NQT.char) and rawequal(c.api,C_TaxiMap)
        and rawequal(c.reader,C_TaxiMap.GetAllTaxiNodes) and rawequal(c.view,TaxiFrame)
        and rawequal(c.settings,NQT.db) and safe(p.valid)==true
        and p.sample.pooled==true and p.sample.chain==p.chain and minutes(p.sample.seconds)
end
function NQT.SettleLateFlightBoard(p)
    local c,t=coldBoard,clock()
    if not c or not boardOpen or current or not listening or not enabled() or pending or trip or dormant
        or not t or not c.at or t<c.at or t-c.at>1.5 or not sameLateBoard(c,p) then return end
    local observed=snapshot(false,p)
    local dst=observed and observed.slots[p.slot]
    if not (dst and dst.reachable and dst.id==p.to and observed.origin==p.from and dst.chain==p.chain
        and rawequal(dst.pooled,p.sample) and boardOpen and not current and sameLateBoard(c,p)) then return end
    observed.slots={[p.slot]=dst}
    observed.opening,observed.proof=c,p
    current=observed
end
local function freshLateFlight(map)
    local p,t=map.proof,safe(GetTime)
    return type(t)=="number" and type(p.seen)=="number" and t>=p.seen and t-p.seen<=1.5
        and sameLateBoard(map.opening,p)
end

-- Only an explicit request with missing board evidence or an observed
-- taxi entering a load boundary can wait through a false first sample.
-- No route identity, estimated time or learning crosses that boundary.
local function waitForRide(t, afterLoad)
    if not t or trip or pending or unidentifiedAt or (resumeProbe and resumeProbe.wait) then return end
    resumeProbe={at=t,wait=true,resumed=true,unknown=not afterLoad,crossing=afterLoad,
        dismissed=afterLoad=="dismissed"}
    armTicks(true)
end

-- A missing/delayed secure booking hook must not suppress the timer for
-- an entire ride. Only a recently closed, uniquely identified ordinary
-- native board can authorize waiting through an initial false taxi state.
-- The receipt is consumed for probing once, not for a destination or ETA.
local function closedBoardDeparture(t)
    local b=current
    local p=b and b.booking
    if not (currentBuild and b and p and boardOpen==false and not b.departureProbe
        and not resumeProbe and type(b.closed)=="number" and t>=b.closed and t-b.closed<=1.5
        and type(b.at)=="number" and b.at<=b.closed and t-b.at<=6
        and type(p.guid)=="string" and p.guid~="" and safe(UnitGUID,"player")==p.guid
        and faction()==p.side and rawequal(p.character,NQT.char) and rawequal(p.settings,NQT.db)
        and rawequal(p.taxiFrame,TaxiFrame) and rawequal(p.flightFrame,FlightMapFrame)
        and rawequal(p.api,C_TaxiMap) and rawequal(p.reader,C_TaxiMap and C_TaxiMap.GetAllTaxiNodes)) then return end
    local master=b.slots[p.masterSlot]
    if not (master and master.ordinary and master.state==0 and master.id==b.origin) then return end
    b.departureProbe=true
    waitForRide(t)
    if resumeProbe then
        resumeProbe.nativeBoard=b
        resumeProbe.nativeOwner=p
    end
end

-- A second board can open before the landing debounce finishes.
-- Treat it as a separate booking only after control returns and the
-- player is off the taxi. Never learn the interrupted sample or pass
-- its clock, dismissal or route to the next request.
local function separateBoard(request)
    if not (currentBuild and trip and trip.boardAt) then return end
    local t = clock()
    if not t or t < trip.boardAt or trip.boardAt < trip.since or t - trip.boardAt > 1.5 then return end
    local gained = trip.gainedAt
    if gained and gained >= trip.since and t >= gained and t - gained < 1.25 and onTaxi() == false then
        endTrip()
    elseif request then
        -- The second request overlaps ambiguous control/ground state.
        -- Separate the clocks without attributing either journey.
        endTrip()
        current, coldBoard = nil, nil
        waitForRide(t)
        return true
    end
end

-- The secure post-hook can run after native boarding and before the
-- delayed TAXIMAP_CLOSED event. Only an exact, recently read same-board
-- itinerary plus a same-call positive control-loss taxi witness may
-- bridge the readable nil/empty destination list in that interval.
-- This does not preserve a board across a conflicting or opaque read.
sameBookingOwner=function(proof)
    return proof and type(proof.guid)=="string" and proof.guid~=""
        and safe(UnitGUID,"player")==proof.guid and faction()==proof.side
        and rawequal(proof.character,NQT.char) and rawequal(proof.settings,NQT.db)
        and rawequal(proof.taxiFrame,TaxiFrame) and rawequal(proof.flightFrame,FlightMapFrame)
        and rawequal(proof.mapReader,FlightMapFrame and FlightMapFrame.GetMapID)
        and rawequal(proof.fallbackReader,GetTaxiMapID) and rawequal(proof.api,C_TaxiMap)
        and rawequal(proof.reader,C_TaxiMap and C_TaxiMap.GetAllTaxiNodes)
        and (not proof.classicProjection or rawequal(proof.classicProjection,C_TaxiMap.GetTaxiNodesForMap))
        and rawequal(proof.nodeType,TaxiNodeGetType)
        and rawequal(proof.nodeName,TaxiNodeName) and rawequal(proof.nodeCount,NumTaxiNodes)
        and rawequal(proof.routeCount,GetNumRoutes) and rawequal(proof.nodeSlot,TaxiGetNodeSlot)
end

-- Node identity may precede the selected route data. Retry only ordinary
-- missing counts/interior slots on the still-open board. A second snapshot
-- is read-only and may promote only a complete, unchanged directed chain.
recoverSlots=function(board)
    local b,revision=board.booking,statusBookingRevision
    local function valid()
        local t,reader=clock()
        return board.incomplete and t and board.at and t>=board.at and t-board.at<=1.5
            and reader==b.clockReader and sameBookingOwner(b) and bookedChart(b)==b.map
            and onTaxi()==false and enabled() and listening and not (pending or trip or dormant)
            and boardOpen and current==board and revision==statusBookingRevision
    end
    local function retry()
        if not board.incomplete or board~=current or not boardOpen then return end
        if not valid() then board.incomplete=nil;return end
        local request=board.incomplete
        local fresh=snapshot(false,{map=b.map,retry=request})
        local proof=fresh and fresh.booking
        if not proof or not valid() or request~=board.incomplete or proof.guid~=b.guid or proof.side~=b.side
            or proof.chartSource~=b.chartSource and not (
                b.chartSource=="native" and proof.chartSource=="view" and proof.map==b.map
                and safe(b.fallbackReader)==b.map and safe(b.mapReader,b.flightFrame)==b.map
                and b.flightFrame and safe(b.flightFrame.IsShown,b.flightFrame)==true)
            then board.incomplete=nil;return end
        -- A positively different board also invalidates the cached names.
        -- Never discard a successor installed by a synchronous native event.
        local function changed()
            board.incomplete=nil
            if current==board then current=nil end
        end
        if proof.nativeCount~=b.nativeCount or proof.masterSlot~=b.masterSlot then return changed() end
        local index={}
        for slot,row in pairs(fresh.slots) do
            local old=board.slots[slot]
            if not old or old.id~=row.id or old.name~=row.name or old.state~=row.state
                or not old.ordinary or not row.ordinary or index[row.id] then return changed() end
            index[row.id]=slot
        end
        for slot in pairs(board.slots) do if not fresh.slots[slot] then return changed() end end
        for slot,partial in pairs(request) do
            local dst=fresh.slots[slot]
            if dst.chain then
                local agree=true
                if partial~=true then
                    local n=0
                    for node in dst.chain:gmatch("%d+") do
                        n=n+1
                        if partial[n] and partial[n]~=index[tonumber(node)] then agree=false end
                    end
                    if partial[n]~=slot then agree=false end
                end
                if agree then board.slots[slot]=dst end
                request[slot]=nil
            else
                -- A once-cold modern endpoint must not outlive a newly
                -- disclosed but inconsistent/missing itinerary witness.
                if board.slots[slot].modernDisplayOnly and not dst.modernDisplayOnly then
                    board.slots[slot]=dst
                end
                local nextProof=fresh.incomplete and fresh.incomplete[slot]
                if partial==true then
                    -- First ordinary positive partial ordinals replace a
                    -- cold endpoint-only signature; never lose their scope.
                    if dst.modernDisplayOnly and dst.modernRouteCount then board.slots[slot]=dst end
                    request[slot]=nextProof
                elseif type(nextProof)~="table" then request[slot]=nil
                else
                    local consistent,complete=true,true
                    for index,value in pairs(partial) do
                        if nextProof[index] and nextProof[index]~=value then consistent=false;break end
                        if not nextProof[index] then complete=false end
                    end
                    if not consistent then
                        -- Positively inconsistent ordinals revoke both the
                        -- old and new partial timing, not the selected label.
                        dst.suppliedEndpoints,dst.modernDisplayOnly,dst.modernRouteOrder,dst.modernRouteCount=nil,nil,nil,nil
                        board.slots[slot]=dst
                        request[slot]=nil
                    elseif complete then
                        if dst.modernDisplayOnly and dst.modernRouteCount then board.slots[slot]=dst end
                        request[slot]=nextProof
                    else
                        request[slot]=partial
                    end
                end
            end
        end
        if not next(request) then board.incomplete=nil end
    end
    if build=="71619" then board.retryOnClose=retry end
    local after=C_Timer and C_Timer.After
    if type(after)=="function" then safe(after,.10,retry);safe(after,.80,retry) end
end

-- A synchronous native status event can temporarily empty the same
-- board before a secure booking callback. The receipt is never a board
-- or a route by itself: it needs every selected native route slot again.
local function statusBookingCurrent(r,t,closed,atClose)
    local b=r and r.board
    local proof=b and b.booking
    if not (currentBuild and proof and r.generation==pinGeneration and r.revision==statusBookingRevision
        and type(t)=="number" and type(r.at)=="number" and t>=r.at and t-r.at<=1.5
        and type(b.at)=="number" and t>=b.at
        and (closed and boardOpen==false and type(r.closed)=="number"
            and t>=r.closed and t-r.closed<=1.5 or not closed and boardOpen==true and not r.closed)
        and sameBookingOwner(proof)) then return false end
    local now,reader=clock()
    if not now or reader~=proof.clockReader or now<t or now-r.at>1.5 then return false end
    local native,ok=ordinaryRead(proof.fallbackReader)
    local chart,seen=ordinaryRead(proof.mapReader,proof.flightFrame)
    if proof.mapReader==nil and proof.chartSource=="native" then chart,seen=nil,true end
    if not (ok and seen) or native~=nil and native~=0 and (not id(native) or native~=proof.map)
        or chart~=nil and chart~=0 and (not id(chart) or chart~=proof.map) then return false end
    local missing=(native==nil or native==0) and (chart==nil or chart==0)
    if missing then
        local rows,readable=ordinaryRead(proof.reader,proof.map)
        missing=readable and (rows==nil or type(rows)=="table" and next(rows)==nil)
    end
    return (closed or atClose or native==proof.map or chart==proof.map or missing)
        and r.generation==pinGeneration and r.revision==statusBookingRevision and sameBookingOwner(proof)
        and (closed and boardOpen==false or not closed and boardOpen==true)
end

-- A failed or opaque native read is not a readable disappearing
-- board. Keep availability separate from the value (including nil).
-- A player may examine a stock taxi board for more than six seconds.
-- Old missing/opaque data is never renewed. Explicit ordinary route
-- conflicts and denied/opaque reads invalidate even a recent receipt.
-- Only a fully repeated native itinerary can corroborate a longer-open
-- board when its ordinary ID list disappears during the booking.
local function repeatOpenItinerary(prior,proof,slot,dst,t,long,status)
    local byID,sequence,n={},{},0
    for index,row in pairs(prior.slots) do byID[row.id]=index end
    for raw in dst.chain:gmatch("%d+") do
        local index=byID[tonumber(raw)]
        if not index then return false end
        n=n+1;sequence[n]=index
    end
    if n<2 or n>33 or sequence[1]~=proof.masterSlot or sequence[n]~=slot then return false end
    local complete=true
    local function matchRead(reader,expected,...)
        local value,ok=ordinaryRead(reader,...)
        if not ok then return false end
        if value==nil or value==0 then complete=false;return true end
        return id(value) and value==expected
    end
    if not matchRead(proof.nodeCount,proof.nativeCount) then return false end
    local legs,legsOK=ordinaryRead(proof.routeCount,slot)
    if not legsOK then return false end
    if legs==nil or legs==0 then complete=false
    elseif not id(legs) or legs~=n-1 then return false
    else
        for i=1,n-1 do
            if not matchRead(proof.nodeSlot,sequence[i],slot,i,true)
                or not matchRead(proof.nodeSlot,sequence[i+1],slot,i,false) then return false end
        end
    end
    local seenName={}
    for i,index in ipairs(sequence) do
        local row=prior.slots[index]
        local name,nameOK=ordinaryRead(proof.nodeName,index)
        local kind,kindOK=ordinaryRead(proof.nodeType,index)
        if not nameOK or not kindOK then return false end
        if name==nil or name=="" or name=="INVALID" then complete=false
        elseif type(name)~="string" or name~=(row.classicName or row.name) or long and seenName[name] then return false
        else seenName[name]=true end
        local expected=row.state==0 and "CURRENT" or row.state==1 and "REACHABLE" or row.state==2 and "DISTANT"
        if kind==nil or kind=="NONE" then complete=false
        elseif not expected or kind~=expected then return false end
    end
    local now,source=clock()
    return (not long or complete) and now and source==proof.clockReader and now>=t
        and now-prior.at<=120 and sameBookingOwner(proof)
        and (status and statusBookingCurrent(status,now,status.closed~=nil)
            or not status and boardOpen==true and bookedChart(proof)==proof.map)
end
local function posthookBooking(prior,map,slot,t,status)
    local proof=prior and prior.booking
    local dst=prior and prior.slots[slot]
    if not (currentBuild and proof and dst and dst.reachable
        and type(dst.chain)=="string" and dst.id~=prior.origin and not prior.closed
        and type(prior.at)=="number" and t>=prior.at and t-prior.at<=120
        and proof.map==map and boardOpen==true and sameBookingOwner(proof)) then return end
    -- The raw board may already be gone but the stock master or the
    -- destination name still readable. Any positive conflict rejects
    -- this old proof; "NONE" or nil is an unavailable slot, not a name.
    local masterName,mn=ordinaryRead(proof.nodeName,proof.masterSlot)
    local masterType,mt=ordinaryRead(proof.nodeType,proof.masterSlot)
    local destinationName,dn=ordinaryRead(proof.nodeName,slot)
    local destinationType,dt=ordinaryRead(proof.nodeType,slot)
    if not (mn and mt and dn and dt) then return end
    if masterName~=nil and type(masterName)~="string" or destinationName~=nil and type(destinationName)~="string"
        or masterType~=nil and masterType~="NONE" and masterType~="CURRENT"
        or destinationType~=nil and destinationType~="NONE" and destinationType~="REACHABLE" then return end
    if type(masterName)=="string" and masterName~="" and masterName~="INVALID" and masterName~=(prior.slots[proof.masterSlot].classicName or prior.originName)
        or masterType=="REACHABLE" or masterType=="DISTANT"
        or type(destinationName)=="string" and destinationName~="" and destinationName~="INVALID" and destinationName~=(dst.classicName or dst.name)
        or destinationType=="CURRENT" or destinationType=="DISTANT" then return end
    if not repeatOpenItinerary(prior,proof,slot,dst,t,status~=nil or t-prior.at>6,status) then return end
    local chart=bookedChart(proof)
    local checked=clock()
    if not (chart==map and boardOpen==true and sameBookingOwner(proof) and checked and checked>=t) then return end
    if onTaxi()==true and type(unidentifiedAt)=="number" and unidentifiedAt>=prior.at
        and t>=unidentifiedAt and checked-unidentifiedAt<=.25 then return "confirmed" end
    -- A secure booking can hide the raw list before the server sets
    -- UnitOnTaxi or fires TAXIMAP_CLOSED. Retain its exact recent board
    -- receipt provisionally, but don't publish/learn a route until its
    -- own close event confirms the same actor, API objects and chart.
    if onTaxi()==false or onTaxi()==true then return "closing" end

end

-- The booking callback is a post-hook: the game can remove the native
-- taxi list and all route queries *inside* TakeTaxiNode, even on a board
-- that remained open for minutes.  The already read ordinary board and
-- selected slot are the evidence, not a second read of a closed map.
-- This fallback is limited to the same native board (or its close/status
-- receipt), a positive selected slot, and strictly noncontradicting
-- ordinary native reads.  It never fabricates a route from a blind ride.
-- A cold or partially disclosed modern itinerary can select the numeric
-- endpoint database, not an exact path. Recheck all ordinary surviving
-- route ordinals together; a contradiction must retire timing even when
-- the selected label remains readable.
function nativeSelection.confirmModernEndpoint(board,slot,dst,earlier)
    local proof=board.booking
    local generation,revision=nativeSelection.generation,statusBookingRevision
    if not proof or board.generation~=generation
        or earlier and (earlier.generation~=generation or earlier.revision~=revision
            or earlier.proof~=proof or earlier.slot~=slot)
        or not sameBookingOwner(proof)
        or not nativeSelection.modernRow(board.slots,proof.masterSlot)
        or not nativeSelection.modernRow(board.slots,slot) then return false end
    local chart,ok=ordinaryRead(proof.fallbackReader)
    if not ok or chart~=nil and chart~=0 and chart~=proof.map then return false end
    if proof.flightFrame and safe(proof.flightFrame.IsShown,proof.flightFrame)==true then
        local shown,read=ordinaryRead(proof.mapReader,proof.flightFrame)
        if not read or shown~=nil and shown~=0 and shown~=proof.map then return false end
    end
    local n,read=ordinaryRead(proof.routeCount,slot)
    if not read then return false end
    if n==nil or n==0 then
        -- Closing a native board can withdraw route ordinals while a
        -- positively readable old slot still contradicts its cached
        -- node label/state. Missing ordinals alone do not erase the
        -- ordinary prior proof; a contradiction on ANY retained row does.
        local old=earlier and earlier.order or dst.modernRouteOrder
        for _,v in pairs(old or {}) do
            if not id(v) or not nativeSelection.modernRow(board.slots,v) then return false end
        end
        if generation~=nativeSelection.generation or revision~=statusBookingRevision or not sameBookingOwner(proof) then return false end
        return true,earlier
    end
    local expected=earlier and earlier.count or dst.modernRouteCount
    if not id(n) or n>32 or expected and n~=expected then return false end
    -- The initial native modern board may disclose no route count until
    -- the actual booking, or may disclose only some interior slots. A
    -- new positive count is not a contradiction to earlier nil/zero.
    -- Its known native endpoint slots are still immutable facts.
    local old=earlier and earlier.order or dst.modernRouteOrder
    if expected and not old then return false end
    local order={[1]=proof.masterSlot,[n+1]=slot}
    for i,v in pairs(old or {}) do
        if not id(i) or i>n+1 or order[i] and order[i]~=v then return false end
        order[i]=v
    end
    local function bind(i,v,ok)
        if not ok then return false end
        if v==nil or v==0 then return true end
        local row=id(v) and board.slots[v]
        if not row or not nativeSelection.modernRow(board.slots,v) or order[i] and order[i]~=v
            or i>1 and i<=n and row.state==0 then return false end
        order[i]=v
        return true
    end
    for i=1,n do
        if not bind(i,ordinaryRead(proof.nodeSlot,slot,i,true))
            or not bind(i+1,ordinaryRead(proof.nodeSlot,slot,i,false)) then return false end
    end
    local seen,complete={},true
    for i=1,n+1 do
        local v=order[i]
        if not v then complete=false
        else
            local row=board.slots[v]
            if not row or not id(row.id) or seen[row.id] or not nativeSelection.modernRow(board.slots,v) then return false end
            seen[row.id]=true
        end
    end
    local checked,read=ordinaryRead(proof.routeCount,slot)
    if not read or checked~=nil and checked~=0 and checked~=n or generation~=nativeSelection.generation
        or revision~=statusBookingRevision or not sameBookingOwner(proof) then return false end
    local chain,estimate
    if complete then chain,estimate=nativeSelection.routeEstimate(order,board.slots,proof.side) end
    if complete and not chain then return false end
    -- This receipt belongs only to this actual selected-slot posthook.
    -- Do not modify the prior open-board snapshot or infer a missing leg.
    return true,{count=n,order=order,chain=chain,estimate=estimate,
        generation=generation,revision=revision,proof=proof,slot=slot,confirmedCount=checked}
end
local function selectedBoard(prior,slot,t,source,status)
    local proof=prior and prior.booking
    local dst=prior and prior.slots[slot]
    local master=proof and prior.slots[proof.masterSlot]
    if not (currentBuild and build=="71619" and proof and master and dst and dst.suppliedEndpoints
        and master.ordinary and master.state==0 and master.id==prior.origin
        and dst.ordinary and dst.reachable and dst.state==1 and dst.id~=master.id
        and proof.clockReader==source and sameBookingOwner(proof) and type(prior.at)=="number"
        and t>=prior.at) then return end
    if status then
        if status.board~=prior or status.generation~=pinGeneration or status.revision~=statusBookingRevision
            or type(status.at)~="number" or t<status.at or t-status.at>1.5
            or not (boardOpen==true and not status.closed or boardOpen==false and status.closed
                and t>=status.closed and t-status.closed<=1.5) then return end
    elseif boardOpen~=true or prior.closed then return end
    -- A hidden FlightMap may retain an irrelevant chart. A readable
    -- native map (or a visible map view) must not disagree with the board.
    local map,ok=ordinaryRead(proof.fallbackReader)
    if not ok or map~=nil and map~=0 and map~=proof.map then return end
    if proof.flightFrame and safe(proof.flightFrame.IsShown,proof.flightFrame)==true then
        local view,seen=ordinaryRead(proof.mapReader,proof.flightFrame)
        if not seen or view~=nil and view~=0 and view~=proof.map then return end
    end
    local rows,readable=ordinaryRead(proof.reader,proof.map)
    if not readable or rows~=nil and type(rows)~="table" then return end
    if type(rows)=="table" and next(rows) then
        -- Do not salvage a rejected populated board. A single exact
        -- CURRENT row is the one native cold-board shape we recognize.
        local only=rows[1]
        if #rows~=1 or type(only)~="table" or next(rows,1)~=nil
            or type(issecretvalue)=="function" and issecretvalue(only)
            or type(issecretvalue)=="function" and (issecretvalue(only.slotIndex) or issecretvalue(only.state)
                or issecretvalue(only.isMapLayerTransition) or issecretvalue(only.name))
            or not id(only.nodeID) or only.nodeID~=master.id or only.slotIndex~=proof.masterSlot
            or only.state~=0 or only.isMapLayerTransition~=false or only.name~=master.name then return end
    end
    local count,cn=ordinaryRead(proof.nodeCount)
    if not cn or count~=nil and count~=0 and (not id(count) or count~=proof.nativeCount) then return end
    local function endpoint(index,row,kind)
        local name,nok=ordinaryRead(proof.nodeName,index)
        local state,sok=ordinaryRead(proof.nodeType,index)
        return nok and sok and (name==nil or name=="" or name=="INVALID" or name==(row.classicName or row.name)
            or dst.modernDisplayOnly and row.name:match("^[^,]+")==name)
            and (state==nil or state=="NONE" or state==kind)
    end
    if not endpoint(proof.masterSlot,master,"CURRENT") or not endpoint(slot,dst,"REACHABLE") then return end
    -- A cached exact itinerary remains useful through unavailable leg
    -- queries, but any positively contradictory hop retires the receipt.
    local lateEndpoint
    if dst.modernDisplayOnly then
        local valid
        valid,lateEndpoint=nativeSelection.confirmModernEndpoint(prior,slot,dst)
        if not valid then return end
    end
    if dst.chain then
        local byID,seq={},{}
        for index,row in pairs(prior.slots) do byID[row.id]=index end
        for node in dst.chain:gmatch("%d+") do local index=byID[tonumber(node)];if not index then return end;seq[#seq+1]=index end
        if #seq<2 or seq[1]~=proof.masterSlot or seq[#seq]~=slot then return end
        local n,nok=ordinaryRead(proof.routeCount,slot)
        if not nok or n~=nil and n~=0 and n~=#seq-1 then return end
        if n==#seq-1 then
            for i=1,n do
                local a,ao=ordinaryRead(proof.nodeSlot,slot,i,true)
                local b,bo=ordinaryRead(proof.nodeSlot,slot,i,false)
                if not ao or not bo or a~=nil and a~=0 and a~=seq[i]
                    or b~=nil and b~=0 and b~=seq[i+1] then return end
            end
        end
    end
    local checked,clockReader=clock()
    if not checked or checked<t or clockReader~=source or not sameBookingOwner(proof) then return end
    if status and boardOpen==false then prior.closed=status.closed;return prior,nil,nil,lateEndpoint end
    if onTaxi()==true and unidentifiedAt and unidentifiedAt>=prior.at and checked-unidentifiedAt<=.25
        and unidentifiedReader==source and unidentifiedTaxi==UnitOnTaxi then return prior,unidentifiedAt,nil,lateEndpoint end
    -- Native close must corroborate this request before any timer is
    -- displayed. A manual close alone never creates a selected route.
    return prior,nil,{at=t,proof=proof,chart=proof.map},lateEndpoint
end

function nativeSelection.endpointKeyPart(dst,slots)
    if not dst.modernDisplayOnly then return nil end
    local n=dst.modernRouteCount
    if not n then return "endpoint" end
    local order=dst.modernRouteOrder
    if not order then return end
    local parts={}
    for i=1,n+1 do
        local row=order[i] and slots[order[i]]
        parts[i]=row and id(row.id) and tostring(row.id) or "_"
    end
    return "endpoint-"..table.concat(parts,">")
end

function nativeSelection.bindSuppliedAtSelection(tr)
    if not (build=="71619" and tr and tr.booking and sameBookingOwner(tr.booking)
        and tr.side==faction() and id(tr.from) and id(tr.to) and tr.from~=tr.to
        and (tr.chain or not tr.namedLegs) and type(NQT.GetSuppliedTaxiEstimate)=="function") then return end
    local base,kind,row=NQT.GetSuppliedTaxiEstimate(tr.side,tr.from,tr.to,tr.chain,tr.suppliedEndpoints==true)
    if base~=nil then
        tr.suppliedBase,tr.suppliedKind,tr.suppliedRow=base,kind,row
        tr.suppliedEndpointOnly=tr.chain==nil and kind=="endpoint"
    end
end
-- Do not poll after boarding. Only the first ordinary positive native
-- taxi sample may consume this exact just-closed selected-board receipt.
-- No old frame/slot is consulted across a different board, owner, clock,
-- provider, or loading boundary. Partial/no new disclosure remains unknown.
function nativeSelection.departureModern(request,t,reader,taxiReader)
    local late=request.lateModern
    request.lateModern=nil
    local map,proof,dst=late.board,late.proof,late.dst
    if not (currentBuild and build=="71619" and pending==request and not request.cancelled and not request.early
        and not request.controlReturned and boardOpen==false and map.booking==proof and request.booking==proof
        and map.generation==late.generation and nativeSelection.generation==late.generation
        and statusBookingRevision==late.revision and type(map.closed)=="number" and t>=map.closed
        and t-map.closed<=.250001 and t>=late.at and t-late.at<=.250001
        and reader==late.clock and request.requestClock==reader and taxiReader==late.taxi
        and request.requestTaxi==taxiReader and safe(taxiReader,"player")==true
        and request.from==map.origin and request.to==dst.id and sameBookingOwner(proof)) then return end
    local count,ordinaryCount=ordinaryRead(proof.routeCount,late.slot)
    if not ordinaryCount then request.lateUnverified=true;return end
    local missing=count==nil or count==0
    if not missing and (not id(count) or count>32 or dst.modernRouteCount and dst.modernRouteCount~=count) then
        request.lateUnverified=true;return
    end
    -- Even an ordinarily withdrawn count cannot conceal a positive
    -- endpoint or retained interior row contradiction at first boarding.
    local valid,receipt=nativeSelection.confirmModernEndpoint(map,late.slot,dst)
    if not (valid and pending==request and nativeSelection.generation==late.generation
        and statusBookingRevision==late.revision and sameBookingOwner(proof)
        and safe(taxiReader,"player")==true) then request.lateUnverified=true;return end
    if missing and not receipt then return end
    if not (receipt and (missing or receipt.count==count) and receipt.confirmedCount==receipt.count) then
        -- A positive late count that is withdrawn or conflicts before
        -- confirmation must not leave any prior generic/partial write key.
        request.lateUnverified=true;return
    end
    if not receipt.chain then
        -- Preserve the exact positive partial ordinal receipt, including
        -- its observed count. The underscore is an unknown native hop,
        -- never a guessed node or the generic original endpoint identity.
        local key=nativeSelection.endpointKeyPart({
            modernDisplayOnly=true,modernRouteCount=receipt.count,modernRouteOrder=receipt.order,
        },map.slots)
        if not key then request.lateUnverified=true;return end
        request.endpointKeyPart=key
        return
    end
    request.chain,request.legEstimate=receipt.chain,receipt.estimate
    request.profiles=observedProfiles(request.side,request.from,request.to)
    request.modernDisplayOnly,request.endpointKeyPart,request.endpointOnly=nil,nil,nil
    request.suppliedBase,request.suppliedKind,request.suppliedRow,request.suppliedEndpointOnly,request.namedLegs=nil,nil,nil,nil,nil
    nativeSelection.bindSuppliedAtSelection(request)
end
local function take(slot)
    loadingRide=nil
    local status=statusColdBooking
    statusColdBooking=nil
    if not enabled() then return end
    if trip and id(slot) and separateBoard(true) then return end
    if trip then return end
    local t,source
    local receipt = pending
    if not receipt and dormant then
        t,source = clock()
        if t and t >= dormant.at and t - dormant.at <= 40 then receipt = dormant end
    end
    if receipt then
        -- TakeTaxiNode is a request, not a boarding receipt. A second call
        -- may have used a different board, even when its numeric slot matches.
        receipt.from, receipt.fromName, receipt.to, receipt.toName = nil, nil, nil, nil
        receipt.key, receipt.observed, receipt.pooled, receipt.compatible, receipt.legEstimate, receipt.cancelled = nil, nil, nil, nil, nil, true
        receipt.suppliedEndpoints=nil
        return
    end
    if not id(slot) then return end
    if not t then t,source=clock() end
    if not t then return end
    local fallbackFrom,fallbackTo,fallbackProof,fallbackSlots,fallbackOrder,fallbackMulti,fallbackSingle,fallbackEndpoint=nativeSelection.selected(slot,t,source)
    local fullBefore=current or status and status.board
    local function partialSingleUsable()
        if not (fallbackSingle or fallbackEndpoint) then return false end
        if not fullBefore then return true end
        -- A previous richer snapshot may have been complete for another
        -- destination, but not this selected slot. Do not override a
        -- rejected positive row or conflicting origin/board evidence.
        local b=fullBefore.booking
        return b and sameBookingOwner(b) and b.map==fallbackProof.map
            and b.masterSlot==fallbackProof.masterSlot
            and fullBefore.slots and not fullBefore.slots[slot]
            and (not id(fallbackFrom.id) or fullBefore.origin==fallbackFrom.id)
            and (fullBefore.originName==fallbackFrom.name
                or type(fullBefore.originName)=="string" and fullBefore.originName:match("^[^,]+")==fallbackFrom.name)
    end
    local function fallback()
        if not (fallbackFrom and fallbackTo and fallbackProof
            and sameBookingOwner(fallbackProof)) then return waitForRide(t) end
        local from,to=fallbackFrom.id,fallbackTo.id
        -- A previously complete itinerary rejected by the existing
        -- path may have conflicting hops or a revoked map witness.
        -- Keep the ordinary selected label, but not its rejected timing.
        local exact=not fullBefore and (not fallbackMulti or fallbackOrder) and id(from) and id(to) and from~=to
        local lost=onTaxi()==true and t or nil
        if lost and unidentifiedAt and unidentifiedReader==source and unidentifiedTaxi==UnitOnTaxi
            and t>=unidentifiedAt and t-unidentifiedAt<=.25 then lost=unidentifiedAt end
        pending={at=lost or t,from=exact and from or nil,to=exact and to or nil,
            fromName=fallbackFrom.name,toName=fallbackTo.name,side=fallbackProof.side,
            requestClock=source,requestTaxi=UnitOnTaxi,lostAt=lost,lostClock=lost and source or nil,
            booking=fallbackProof,suppliedEndpoints=exact==true}
        if (not fullBefore or partialSingleUsable()) and fallbackOrder then
            local chain,estimate,named,kind=nativeSelection.routeEstimate(fallbackOrder,fallbackSlots,fallbackProof.side)
            if exact and chain then
                pending.chain,pending.legEstimate=chain,estimate
            elseif named~=nil then
                pending.suppliedBase,pending.namedLegs,pending.suppliedKind=named,true,kind
                if fallbackSingle then pending.suppliedEndpointOnly=true end
            end
        elseif not exact and (fallbackEndpoint and (not fullBefore or partialSingleUsable())
            or not fallbackMulti and not fullBefore and not id(fallbackProof.map)) then
            pending.suppliedBase=nativeSelection.nameEstimate(fallbackFrom,fallbackTo,fallbackSlots,fallbackProof.side)
            pending.suppliedEndpointOnly=pending.suppliedBase~=nil
        end
        nativeSelection.bindSuppliedAtSelection(pending)
        current,dormant,resumeProbe=nil,nil,nil
        nativeSelection.board=nil
        -- Actual boarding still requires native UnitOnTaxi true. The
        -- optional ID pair can use the supplied endpoint table; witnessed
        -- ordinary hop labels can supply a nominal sum, never a guessed route.
        armTicks()
    end
    -- Prefer a still-open taxi read. The stock call may have closed the map before
    -- this secure post-hook; the most recent verified open/close snapshot then wins.
    local prior,phase,boardMap,boardMaster,boardMasterSlot,boardMasterName
    local statusUsed
    if boardOpen~=false and (not current or not current.closed) then
        prior=current
        if not prior and statusBookingCurrent(status,t,false) then prior=status.board;statusUsed=status end
        local _
        _,phase,boardMap,boardMaster,boardMasterSlot,boardMasterName=snapshot()
    end
    local map = current
    local boardingAt,closing,lateEndpoint
    if not map and phase=="cold"
        and (not boardMaster or prior and prior.booking and prior.origin==boardMaster
            and prior.booking.masterSlot==boardMasterSlot and prior.originName==boardMasterName) then
        local kind=safe(posthookBooking,prior,boardMap,slot,t,statusUsed)
        if kind=="confirmed" then map,boardingAt=prior,unidentifiedAt
        elseif kind=="closing" then map,closing=prior,{at=t,proof=prior.booking,chart=boardMap} end
    end
    if not map and statusBookingCurrent(status,t,true) then
        local old=status.board
        local proof=old.booking
        local dst=old.slots[slot]
        if dst and dst.reachable and dst.id~=old.origin and type(dst.chain)=="string"
            and repeatOpenItinerary(old,proof,slot,dst,t,true,status) then
            old.closed=status.closed
            map,statusUsed=old,status
            if onTaxi()==true and type(unidentifiedAt)=="number" and unidentifiedAt>=old.at
                and t>=unidentifiedAt and t-unidentifiedAt<=.25
                and unidentifiedReader==source and unidentifiedTaxi==UnitOnTaxi then boardingAt=unidentifiedAt end
        end
    end
    if not map and prior and (phase=="cold" or phase==nil) then
        map,boardingAt,closing,lateEndpoint=selectedBoard(prior,slot,t,source,statusUsed)
        if map then statusUsed=nil end
    end
    if not map and status and boardOpen==false then
        map,boardingAt,closing,lateEndpoint=selectedBoard(status.board,slot,t,source,status)
        if map then statusUsed=nil end
    end
    if not map or not map.at or t < map.at or (map.closed and (t < map.closed or t - map.closed > 1.5)) then return fallback() end
    if currentBuild and map.booking and not sameBookingOwner(map.booking) then return waitForRide(t) end
    if map.proof and safe(freshLateFlight,map)~=true then return waitForRide(t) end
    local dst = map.slots[slot]
    if not (dst and dst.reachable and dst.id ~= map.origin) then
        if not dst and partialSingleUsable() then return fallback() end
        return waitForRide(t)
    end
    if dst.modernDisplayOnly then
        local valid,receipt=nativeSelection.confirmModernEndpoint(map,slot,dst,lateEndpoint)
        if not valid then
            fallbackOrder=nil
            -- A conflicting later ordinary/opaque route cannot inherit timing
            -- from a partial board, but its actual selected station still is
            -- the destination. This detached row carries no learned identity.
            dst={id=dst.id,name=dst.name,reachable=true}
        elseif receipt then
            local resolved={}
            for k,v in pairs(dst) do resolved[k]=v end
            resolved.modernRouteCount,resolved.modernRouteOrder=receipt.count,receipt.order
            if receipt.chain then
                resolved.chain,resolved.observedChain,resolved.legEstimate=receipt.chain,receipt.chain,receipt.estimate
                resolved.modernDisplayOnly=nil
            end
            dst=resolved
        end
    end
    local side = faction()
    local profiles = observedProfiles(side, map.origin, dst.id)
    local chain = dst.chain
    if profiles then chain = dst.observedChain end
    local taxiReader=UnitOnTaxi
    if boardingAt and (unidentifiedReader~=source or unidentifiedTaxi~=taxiReader) then
        current,dormant,unidentifiedAt,unidentifiedReader,unidentifiedTaxi=nil,nil,nil,nil,nil
        return waitForRide(t)
    end
    local lost=boardingAt or (not statusUsed and safe(taxiReader,"player")==true and t or nil)
    -- Preserve the earlier positive observation across a native close,
    -- never across a board refresh, player change or clock replacement.
    if not boardingAt and lost and currentBuild and map.closed and map.booking
        and unidentifiedAt and map.boardingWitness==unidentifiedAt
        and unidentifiedReader==source and unidentifiedTaxi==taxiReader
        and unidentifiedAt>=map.at and t>=unidentifiedAt then
        -- A long gap is ambiguous. Keep the estimate but do not learn
        -- the shorter interval from the return of the booking call.
        lost=t-unidentifiedAt<=.25 and unidentifiedAt or nil
    end
    if statusUsed then
        local checked=clock()
        if not statusBookingCurrent(statusUsed,checked,statusUsed.closed~=nil) then return waitForRide(t) end
    end
    pending = { at=lost or t, from=map.origin, fromName=map.originName, to=dst.id, toName=dst.name,
        side=side, profiles=profiles, chain=chain, pooled=dst.pooled, compatible=dst.compatible, legEstimate=dst.legEstimate,
        requestClock=source,requestTaxi=taxiReader,lostAt=lost,lostClock=lost and source or nil,closing=closing,booking=map.booking,
        suppliedEndpoints=dst.suppliedEndpoints==true,modernDisplayOnly=dst.modernDisplayOnly==true,
        endpointKeyPart=nativeSelection.endpointKeyPart(dst,map.slots) }
    -- The rich snapshot can have valid endpoints but lack one ordinary
    -- interior row. If the same actual board's independently witnessed
    -- native itinerary is intact, use it without reopening a rejected map.
    if not chain and fallbackOrder and map.booking and fallbackProof
        and sameBookingOwner(fallbackProof) and fallbackProof.map==map.booking.map
        and fallbackFrom.id==map.origin and fallbackTo.id==dst.id then
        local recovered,estimate,named,kind=nativeSelection.routeEstimate(fallbackOrder,fallbackSlots,side)
        if recovered then pending.chain,pending.legEstimate=recovered,estimate
        elseif named~=nil then pending.suppliedBase,pending.namedLegs,pending.suppliedKind=named,true,kind end
    end
    nativeSelection.bindSuppliedAtSelection(pending)
    if build=="71619" and pending.modernDisplayOnly and pending.suppliedEndpoints and not pending.chain
        and not minutes(pending.suppliedBase) and map.booking and boardOpen==false
        and type(map.closed)=="number" and t>=map.closed and t-map.closed<=.250001
        and map.generation==nativeSelection.generation and sameBookingOwner(map.booking) then
        pending.lateModern={board=map,dst=dst,proof=map.booking,slot=slot,at=t,
            generation=nativeSelection.generation,revision=statusBookingRevision,clock=source,taxi=taxiReader}
    end
    current, dormant, resumeProbe = nil, nil, nil
    nativeSelection.board=nil
    armTicks()
end

-- The normal selected TaxiButton has native PreClick and PostClick
-- hooks. Read the exact displayed slot before the stock XML OnClick can
-- remove its list, then observe the actual click afterward. This is a
-- redundant read-only receipt when an addon replaced TakeTaxiNode's
-- posthook; it never calls the booking function itself.
nativeSelection.legacyHooks=setmetatable({},{__mode="k"})
function nativeSelection.legacySlot(button)
    if not (TaxiFrame and TaxiRouteMap and type(button)=="table"
        and not (type(issecretvalue)=="function" and issecretvalue(button))
        and safe(button.GetParent,button)==TaxiRouteMap and safe(TaxiRouteMap.GetParent,TaxiRouteMap)==TaxiFrame) then return end
    local slot=safe(button.GetID,button)
    if id(slot) and slot<=512 and rawequal(button,_G["TaxiButton"..slot]) then return slot end
end
function nativeSelection.hookLegacyButtons(names)
    if not (TaxiFrame and TaxiRouteMap and safe(TaxiFrame.IsShown,TaxiFrame)==true) then return end
    for slot,r in pairs(names) do
        local button=r.type=="REACHABLE" and _G["TaxiButton"..slot]
        if button and nativeSelection.legacySlot(button)==slot and type(button.HookScript)=="function" then
            local h=nativeSelection.legacyHooks[button]
            if not h then h={};nativeSelection.legacyHooks[button]=h end
            if not h.pre and h.preAttempt~=nativeSelection.generation then
                h.preAttempt=nativeSelection.generation
                local ok,result=pcall(button.HookScript,button,"PreClick",function(b,mouse)
                    h.receipt=nil
                    if not enabled() or boardOpen~=true or (type(issecretvalue)=="function" and issecretvalue(mouse)) or mouse~="LeftButton"
                        or nativeSelection.legacySlot(b)~=slot or safe(b.IsVisible,b)~=true
                        or safe(TaxiNodeGetType,slot)~="REACHABLE" or onTaxi()~=false then return end
                    -- The click has not yet reached the native booking.
                    nativeSelection.capture(false,slot)
                    local board=nativeSelection.board
                    if board and board.generation==nativeSelection.generation and board.slots[slot]
                        and board.slots[slot].type=="REACHABLE" then
                        local t,reader=clock()
                        if t then h.receipt={slot=slot,at=t,reader=reader,gen=board.generation} end
                    end
                end)
                h.pre=ok and not (type(issecretvalue)=="function" and issecretvalue(result)) and result~=false
            end
            if not h.post and h.postAttempt~=nativeSelection.generation then
                h.postAttempt=nativeSelection.generation
                local ok,result=pcall(button.HookScript,button,"PostClick",function(b,mouse)
                    local r=h.receipt;h.receipt=nil
                    if not r or (type(issecretvalue)=="function" and issecretvalue(mouse)) or mouse~="LeftButton" or not enabled() or r.gen~=nativeSelection.generation
                        or nativeSelection.legacySlot(b)~=r.slot then return end
                    local t,reader=clock()
                    if not (t and reader==r.reader and t>=r.at and t-r.at<=1.5) then return end
                    local global=lastGlobalBooking
                    if global and global.slot==r.slot and global.reader==reader and global.at>=r.at and t-global.at<=1.5 then return end
                    if pending or trip or dormant then return end
                    take(r.slot)
                end)
                h.post=ok and not (type(issecretvalue)=="function" and issecretvalue(result)) and result~=false
            end
        end
    end
end

-- Native hooksecurefunc normally returns no value. A refused or opaque
-- compatibility wrapper must not promote an uninstalled callback to
-- the active generation. In particular, losing the early-landing hook
-- must never authorize recording a truncated flight.
local function acceptedHook(...)
    local ok,receipt=pcall(hooksecurefunc,...)
    if not ok or (type(issecretvalue)=="function" and issecretvalue(receipt)) then return false end
    return receipt==nil or receipt==true
end

local hookAttempts={}
local function hookAttempt(kind,host,method,t)
    local old=hookAttempts[kind]
    local same=old and old.host==host and old.method==method and old.provider==hooksecurefunc
    if same and (old.attempts>=4 or not t or not old.retryAt or t>=old.at and t<old.retryAt) then return end
    local count=same and old.attempts+1 or 1
    local r={host=host,method=method,provider=hooksecurefunc,attempts=count,at=t,
        retryAt=t and t+(count==1 and 0 or 2^(count-1))}
    hookAttempts[kind]=r
    return r
end
local function hookFailed(r,installed)
    -- A rejected wrapper may have changed the callable anyway. Keep
    -- that identity on the same bounded refusal, not a fresh attempt.
    if type(installed)=="function" then r.method=installed end
end
local function pinIdentity(pin)
    if type(issecretvalue)=="function" and issecretvalue(pin) or type(pin)~="table" then return end
    local ok,data,owner,transition=pcall(function()return pin.taxiNodeData,pin.owner,pin.isMapLayerTransition end)
    if not ok or type(issecretvalue)=="function" and (issecretvalue(data) or issecretvalue(owner) or issecretvalue(transition))
        or type(data)~="table" or type(owner)~="table" or transition~=false then return end
    local good,slot,node,name,state,layer=pcall(function()return data.slotIndex,data.nodeID,data.name,data.state,data.isMapLayerTransition end)
    if not good or not id(slot) or not id(node) or type(name)~="string"
        or type(issecretvalue)=="function" and (issecretvalue(name) or issecretvalue(state) or issecretvalue(layer))
        or state~=1 or layer~=false then return end
    local exact,mapped,getMap=pcall(function()return owner.slotIndexToPin and owner.slotIndexToPin[slot],owner.GetMap end)
    if not exact or type(issecretvalue)=="function" and issecretvalue(mapped) or not rawequal(mapped,pin)
        or safe(getMap,owner)~=FlightMapFrame then return end
    return slot,node,name
end
-- 71619's native FlightPointPin_OnMouseEnter calls the data provider's
-- HighlightRouteToPin, which reads the actual native ordered route.
-- A route may only settle when that tooltip/preview is built. Observe
-- that positively matched pin AFTER the ordinary native hover, before
-- TakeTaxiNode can clear the map. Never generate a click or invoke a
-- protected booking function.
function nativeSelection.observePinHover(pin)
    if type(pin)~="table" or type(issecretvalue)=="function" and issecretvalue(pin) then return end
    if not (currentBuild and build=="71619" and enabled() and boardOpen==true
        and onTaxi()==false and safe(pin and pin.IsVisible,pin)==true) then return end
    local slot,node,name=pinIdentity(pin)
    if not slot then return end
    local kind,read=ordinaryRead(TaxiNodeGetType,slot)
    if read and (kind==nil or kind=="NONE") then
        -- Modern pins are positively identified by their native owner,
        -- slot and numeric data, not by the classic tooltip label. The
        -- stock hover may be the first disclosure of the actual hops.
        local b=current
        local dst=b and b.slots[slot]
        if b and b.booking and sameBookingOwner(b.booking)
            and dst and dst.id==node and dst.name==name and dst.state==1
            and nativeSelection.modernRow(b.slots,slot) then snapshot() end
        return
    end
    if not read or kind~="REACHABLE" then return end
    local label=safe(TaxiNodeName,slot)
    if type(label)~="string" or (label~=name and name:match("^[^,]+")~=label) then return end
    local t,reader=clock()
    if not t then return end
    local last=nativeSelection.pinHoverSeen
    if last and last.generation==nativeSelection.generation and rawequal(last.pin,pin)
        and last.slot==slot and last.reader==reader and t>=last.at and t-last.at<=.01 then return end
    nativeSelection.pinHoverSeen={generation=nativeSelection.generation,pin=pin,slot=slot,reader=reader,at=t}
    nativeSelection.capture(false,slot)
    local b=nativeSelection.board
    local row=b and b.slots[slot]
    if not (b and b.generation==nativeSelection.generation and row and (not row.id or row.id==node)
        and (row.name==name or name:match("^[^,]+")==row.name) and b.routes[slot]) then return end
    local chain=nativeSelection.routeEstimate(b.routes[slot],b.slots,b.booking.side)
    local prior=current and current.slots[slot]
    if not (prior and chain and prior.chain==chain and prior.id==node) then snapshot() end
end
local function pinBooking(pin,button)
    -- Forever's stock FlightMap pin calls TakeTaxiNode(slotIndex).
    -- This read-only secure posthook is redundant evidence only when the
    -- global observation was lost. Never click or call the native taxi API.
    if not enabled() or not currentBuild or type(issecretvalue)=="function" and issecretvalue(button) or button~="LeftButton" then return end
    local slot,node,name=pinIdentity(pin)
    if not slot then return end
    local t,reader=clock()
    if not t then return end
    -- A pooled pin can have both a newly hooked instance and an inherited
    -- wrapper. Deduplicate their same-call posthooks, not later requests.
    local seen=pinSeen
    if seen and rawequal(seen.pin,pin) and seen.slot==slot and seen.reader==reader and t>=seen.at and t-seen.at<=.01 then return end
    pinSeen={pin=pin,slot=slot,reader=reader,at=t}
    local receipt=lastGlobalBooking
    lastGlobalBooking=nil
    if receipt and receipt.slot==slot and receipt.reader==reader and t>=receipt.at and t-receipt.at<=.25 then return end
    local r=statusColdBooking
    local b=current
    if not b and statusBookingCurrent(r,t,boardOpen==false) then b=r.board end
    local dst=b and b.slots and b.slots[slot]
    if not (b and b.booking and sameBookingOwner(b.booking) and dst and dst.ordinary and dst.reachable
        and dst.id==node and dst.name==name and type(b.at)=="number" and t>=b.at
        and ((boardOpen==true and not b.closed)
            or (boardOpen==false and b.closed and t>=b.closed and t-b.closed<=1.5)
            or r and b==r.board and statusBookingCurrent(r,t,boardOpen==false))) then
        local a,d,proof=nativeSelection.selected(slot,t,reader)
        if not (a and d and proof and (d.name==name or name:match("^[^,]+")==d.name)
            and (not d.id or d.id==node)) then return end
    end
    take(slot)
end
-- MapCanvas 71619 dispatches pin:OnClick on the actual pooled pin, and
-- existing pins may predate the mixin hook. Observe only the exact live,
-- reachable pins from the current ordinary native board. A weak receipt
-- keeps one successful secure hook per actual callable across pool reuse.
local flightPinHooks=setmetatable({},{__mode="k"})
nativeSelection.flightPinHoverHooks=setmetatable({},{__mode="k"})
hookFlightPins=function(b)
    local host=FlightMapFrame
    if not (currentBuild and enabled() and boardOpen==true and onTaxi()~=true and b and b.booking
        and sameBookingOwner(b.booking) and host and type(host.EnumeratePinsByTemplate)=="function") then return end
    local expected=0
    for _,dst in pairs(b.slots) do if dst.ordinary and dst.reachable then expected=expected+1 end end
    if expected==0 then return end
    local covered,visited=0,0
    local ok,iter,state,key=pcall(host.EnumeratePinsByTemplate,host,"FlightMap_FlightPointPinTemplate")
    if ok and type(iter)=="function" and not (type(issecretvalue)=="function" and (issecretvalue(iter) or issecretvalue(state) or issecretvalue(key))) then
        pcall(function()
            for pin in iter,state,key do
                visited=visited+1
                if visited>512 then break end
                local slot,node,name=pinIdentity(pin)
                local dst=slot and b.slots[slot]
                if dst and dst.ordinary and dst.reachable and dst.id==node and dst.name==name then
                    local hover=pin.OnMouseEnter
                    if type(hover)=="function" and not (type(issecretvalue)=="function" and issecretvalue(hover))
                        and hover~=nativeSelection.pinHoverMethod then
                        local old=nativeSelection.flightPinHoverHooks[pin]
                        if not old or old.method~=hover or not old.token and old.generation~=pinGeneration
                            or not old.token and old.attempts<2 then
                            local token={}
                            local n=old and old.method==hover and old.generation==pinGeneration and old.attempts+1 or 1
                            local installed=acceptedHook(pin,"OnMouseEnter",function(self)
                                if type(issecretvalue)=="function" and issecretvalue(self) or type(self)~="table" then return end
                                local r=nativeSelection.flightPinHoverHooks[self]
                                if r and r.token==token and self.OnMouseEnter==r.method then nativeSelection.observePinHover(self) end
                            end)
                            nativeSelection.flightPinHoverHooks[pin]={method=pin.OnMouseEnter,token=installed and token or nil,generation=pinGeneration,attempts=n}
                        end
                    end
                    local method=pin.OnClick
                    if type(method)=="function" and not (type(issecretvalue)=="function" and issecretvalue(method)) then
                        local old=flightPinHooks[pin]
                        if method==pinHookMethod or old and old.token and old.method==method then
                            covered=covered+1
                        elseif not old or old.method~=method or old.generation~=pinGeneration or old.attempts<2 then
                            local token={}
                            local n=old and old.method==method and old.generation==pinGeneration and old.attempts+1 or 1
                            local installed=acceptedHook(pin,"OnClick",function(self,button)
                                if type(issecretvalue)=="function" and issecretvalue(self) or type(self)~="table" then return end
                                local r=flightPinHooks[self]
                                if r and r.token==token and self.OnClick==r.method then pinBooking(self,button) end
                            end)
                            flightPinHooks[pin]={method=pin.OnClick,token=installed and token or nil,generation=pinGeneration,attempts=n}
                            if installed then covered=covered+1 end
                        end
                    end
                end
            end
        end)
    end
    if covered>=expected then pinArmTicket=nil;return end
    -- Native board creation can follow the event in the same frame.
    -- At most two short enumeration retries per board, no idle polling.
    local ticket=pinArmTicket
    if not ticket or ticket.generation~=pinGeneration then
        ticket={generation=pinGeneration,tries=0};pinArmTicket=ticket
    end
    if ticket.queued or ticket.tries>=2 or not (C_Timer and type(C_Timer.After)=="function") then return end
    ticket.tries=ticket.tries+1;ticket.queued=true
    local armed,premature
    local scheduled=writeUI(C_Timer.After,ticket.tries==1 and .05 or .15,function()
        if armed==nil then premature=true;return end
        if not armed or pinArmTicket~=ticket or ticket.generation~=pinGeneration then return end
        ticket.queued=false
        if enabled() and boardOpen==true then hookFlightPins(current) end
    end)
    armed=scheduled and not premature
    if not armed then ticket.queued=false end
end
-- The stock legacy button reads its legs on enter, before TakeTaxiNode
-- can close the board. A cold opening may have settled after all retries.
-- Hover never selects a flight. Only the subsequent matching native slot
-- can consume this one short-lived, fully repeated itinerary.
local hoverHook,hoverToken
local function observeTaxiButton(button)
    if enabled() and boardOpen==true and nativeSelection.legacySlot(button)
        and safe(button.IsVisible,button)==true and onTaxi()==false then nativeSelection.capture(false,nativeSelection.legacySlot(button)) end
    local c=coldBoard
    if not (c and c.legacy and boardOpen and not current) then return end
    c.hover=nil
    if not (listening and enabled() and not (trip or pending or dormant or unidentifiedAt)
        and onTaxi()==false and safe(InCombatLockdown)==false and TaxiFrame and TaxiRouteMap
        and not (type(issecretvalue)=="function" and issecretvalue(button)) and type(button)=="table"
        and safe(button.IsForbidden,button)==false and safe(button.IsProtected,button)==false
        and safe(button.IsVisible,button)==true and safe(button.GetParent,button)==TaxiRouteMap
        and safe(TaxiRouteMap.GetParent,TaxiRouteMap)==TaxiFrame and safe(TaxiFrame.IsVisible,TaxiFrame)==true) then return end
    local slot=safe(button.GetID,button)
    local t,reader=clock()
    if not (id(slot) and slot<=512 and rawequal(button,_G["TaxiButton"..slot])
        and t and c.at and t>=c.at and t-c.at<=120 and reader==c.legacy
        and sameBookingOwner(c) and safe(GetTaxiMapID)==c.map
        and safe(TaxiNodeGetType,slot)=="REACHABLE") then return end
    local revision=statusBookingRevision
    local b=snapshot(false,{map=c.map,slot=slot,retry={},masterSlot=c.masterSlot,masterName=c.masterName})
    local dst=b and b.slots[slot]
    if b and b.booking and b.booking.chartSource=="native" and b.booking.guid==c.guid
        and (not c.master or b.origin==c.master) and dst and dst.ordinary and dst.reachable
        and dst.chain and repeatOpenItinerary(b,b.booking,slot,dst,t,true)
        and coldBoard==c and revision==statusBookingRevision and not current and boardOpen
        and sameBookingOwner(c) and onTaxi()==false and safe(button.GetID,button)==slot
        and safe(button.IsVisible,button)==true and safe(InCombatLockdown)==false then
        b.hoverRevision=revision
        c.hover=b
    end
end
local function observeLegacyBoard()
    if type(hooksecurefunc)=="function" and type(TaxiNodeOnButtonEnter)=="function" and TaxiNodeOnButtonEnter~=hoverHook then
        local token={}
        if acceptedHook("TaxiNodeOnButtonEnter",function(button)
            if hoverToken==token and hoverHook==TaxiNodeOnButtonEnter then safe(observeTaxiButton,button) end
        end) then hoverHook,hoverToken=TaxiNodeOnButtonEnter,token end
    end
end
local function getHooks(freshBoard)
    if type(hooksecurefunc) ~= "function" then return end
    -- A new actual board is a fresh native booking opportunity. A
    -- bounded refusal on an earlier board must not disable future rides.
    if freshBoard then
        hookAttempts.booking,hookAttempts.map,hookAttempts.pin,hookAttempts.landing,hookAttempts.pinHover=nil,nil,nil,nil,nil
        pinGeneration=pinGeneration+1;pinArmTicket,pinSeen,lastGlobalBooking=nil,nil,nil
    end
    -- A later flight addon may wrap the already-hooked native global.
    -- The retired callback then runs inside the newer callback for the
    -- same physical request. Only the successfully installed current
    -- generation can own a receipt; two real calls still reach it twice.
    if type(TakeTaxiNode) == "function" and TakeTaxiNode ~= lastHook then
        local attempt=hookAttempt("booking",_G,TakeTaxiNode,clock())
        if attempt then
            local token = {}
            local ok = acceptedHook("TakeTaxiNode", function(slot)
                if bookingHookToken==token and TakeTaxiNode==lastHook then
                    local t,reader=clock()
                    lastGlobalBooking=id(slot) and t and {slot=slot,at=t,reader=reader} or nil
                    take(slot)
                end
            end)
            if ok then lastHook,bookingHookToken=TakeTaxiNode,token;hookAttempts.booking=nil
            else hookFailed(attempt,TakeTaxiNode) end
        end
    end
    local host = FlightMapFrame
    if host and type(host.SetMapID) == "function"
        and (hookedMap ~= host or mapHookMethod ~= host.SetMapID) then
        local attempt=hookAttempt("map",host,host.SetMapID,clock())
        if attempt then
            local token = {}
            local ok = acceptedHook(host, "SetMapID", function()
                if mapHookToken==token and hookedMap==host and FlightMapFrame==host
                    and host.SetMapID==mapHookMethod and enabled() and boardOpen then
                    statusBookingRevision=statusBookingRevision+1;nativeSelection.capture(false);snapshot()
                end
            end)
            if ok then hookedMap,mapHookMethod,mapHookToken=host,host.SetMapID,token;hookAttempts.map=nil
            else hookFailed(attempt,host.SetMapID) end
        end
    end
    local pinHost=FlightMap_FlightPointPinMixin
    if currentBuild and type(pinHost)=="table" and not (type(issecretvalue)=="function" and issecretvalue(pinHost))
        and type(pinHost.OnClick)=="function" and (pinHookHost~=pinHost or pinHookMethod~=pinHost.OnClick) then
        local attempt=hookAttempt("pin",pinHost,pinHost.OnClick,clock())
        if attempt then
            local token={}
            local ok=acceptedHook(pinHost,"OnClick",function(pin,button)
                if pinHookToken==token and pinHookHost==pinHost and FlightMap_FlightPointPinMixin==pinHost
                    and pinHost.OnClick==pinHookMethod then pinBooking(pin,button) end
            end)
            if ok then pinHookHost,pinHookMethod,pinHookToken=pinHost,pinHost.OnClick,token;hookAttempts.pin=nil
            else hookFailed(attempt,pinHost.OnClick) end
        end
    end
    if currentBuild and type(pinHost)=="table" and not (type(issecretvalue)=="function" and issecretvalue(pinHost))
        and type(pinHost.OnMouseEnter)=="function"
        and (nativeSelection.pinHoverHost~=pinHost or nativeSelection.pinHoverMethod~=pinHost.OnMouseEnter) then
        local attempt=hookAttempt("pinHover",pinHost,pinHost.OnMouseEnter,clock())
        if attempt then
            local token={}
            local ok=acceptedHook(pinHost,"OnMouseEnter",function(pin)
                if nativeSelection.pinHoverToken==token and nativeSelection.pinHoverHost==pinHost
                    and FlightMap_FlightPointPinMixin==pinHost and pinHost.OnMouseEnter==nativeSelection.pinHoverMethod then
                    nativeSelection.observePinHover(pin)
                end
            end)
            if ok then
                nativeSelection.pinHoverHost,nativeSelection.pinHoverMethod,nativeSelection.pinHoverToken=pinHost,pinHost.OnMouseEnter,token
                hookAttempts.pinHover=nil
            else hookFailed(attempt,pinHost.OnMouseEnter) end
        end
    end
    getEarlyHook(clock())
end

getEarlyHook=function(t)
    if type(hooksecurefunc)~="function" or type(TaxiRequestEarlyLanding)~="function"
        or TaxiRequestEarlyLanding==earlyHook then return end
    -- The unhooked interval might have contained an early landing click.
    -- Keep a previously grounded ETA visible, but never learn a duration
    -- from the uncertain ride; an observed early request clears the ETA.
    if currentBuild and trip and trip.confirmed then trip.earlyHookChanged=true end
    local attempt=hookAttempt("landing",_G,TaxiRequestEarlyLanding,t)
    if not attempt then return end
    earlyAttemptFn,earlyAttemptAt=TaxiRequestEarlyLanding,t
    local token={}
    local ok=acceptedHook("TaxiRequestEarlyLanding",function()
        if landingHookToken~=token or TaxiRequestEarlyLanding~=earlyHook then return end
        loadingRide=nil
        nativeSelection.clearActiveRide()
        if trip then trip.cancelled,trip.early,trip.duration=true,true,nil end
        if pending then pending.cancelled,pending.early=true,true end
        if dormant then dormant.cancelled,dormant.early=true,true end
    end)
    if ok then earlyHook,landingHookToken=TaxiRequestEarlyLanding,token;hookAttempts.landing=nil
    else hookFailed(attempt,TaxiRequestEarlyLanding);earlyAttemptFn=TaxiRequestEarlyLanding end
end

-- A dormant request can authorize delayed boarding only within its
-- original clock/provider window. Retire expired evidence on existing
-- recovery events rather than making an idle request poll the taxi API.
local function retireDormant()
    if not dormant then return end
    local t,source=clock()
    if t and (t<dormant.at or t-dormant.at>40
        or dormant.requestClock and dormant.requestClock~=source
        or dormant.requestTaxi and not rawequal(dormant.requestTaxi,UnitOnTaxi)) then
        -- Expiring the historical request must not cancel an already
        -- witnessed positive ride before its first drawable frame.
        -- Detach only this exact request; retain the probe's board origin
        -- flag so a separate native board still retires it.
        if resumeProbe and rawequal(resumeProbe.nativeDormant,dormant) then resumeProbe.nativeDormant=nil end
        dormant=nil
    end
end

local function resumePartial(resumed)
    retireDormant()
    if trip or pending or unidentifiedAt then return end
    local taxi = onTaxi()
    if dormant then
        if taxi==true and not resumeProbe then
            local t=clock()
            local guid,side=safe(UnitGUID,"player"),faction()
            local character,settings=NQT.char,NQT.db
            if t and type(guid)=="string" and guid:match("^Player%-%d+%-%x+$")
                and side and type(character)=="table" and type(settings)=="table" then
                -- A late positive native taxi read may be the first
                -- evidence since the request slept. Use one deferred
                -- frame so a same-call control-loss event can still bind
                -- the existing exact request. Otherwise show elapsed only
                -- for this ordinary current character/settings owner.
                resumeProbe={at=t,resumed=resumed,unknown=true,nativeDormant=dormant,dormantRecovery=true,
                    nativeOwner={guid=guid,side=side,character=character,settings=settings}}
                armTicks(true)
            end
        end
        return
    end
    if taxi == false then return end
    -- Reloading or enabling mid-flight cannot recover a proven departure.
    local t = clock()
    if not t then return end
    if taxi == true then
        trip = { since=t, cancelled=true, partial=true, resumed=resumed }
        resumeProbe = nil
        armTicks()
    elseif not resumeProbe and type(UnitOnTaxi) == "function" then
        resumeProbe = { at=t, resumed=resumed }
        armTicks(true)
    end
end

-- Only bridge a short same-session loading screen on a ride that was
-- positively boarded. Never infer an itinerary from UnitOnTaxi alone.
local function continuing(ride)
    local t,reader=clock()
    if not (ride and ride.confirmed and ride.booking and (ride.key or ride.displayKey) and ride.toName
        and currentBuild and build=="71619" and not ride.early and not ride.dismissed and not ride.cancelled
        and not ride.absent and not ride.ownerGap and not ride.gainedAt and not ride.arrivalUnknown
        and t and reader==ride.clockReader and ride.lastClock and t>=ride.lastClock and t-ride.lastClock<=8
        and UnitOnTaxi==ride.taxiReader and UnitGUID==ride.guidReader and UnitFactionGroup==ride.sideReader
        and sameBookingOwner(ride.booking) and onTaxi()==true) then return false end
    -- A late speed witness or prior loading screen ends permission to
    -- learn, but an exact itinerary can still support the same estimate.
    -- Require the same ordinary speed and early landing observer on
    -- each side of a display-only transfer. Never restore the write key.
    if not ride.key then
        if ride.earlyHookChanged or not landingHookToken or TaxiRequestEarlyLanding~=earlyHook then return false end
        local factor,boost=speed()
        if not factor or factor~=ride.factor or boost~=ride.boost then return false end
    end
    return ride.duration and ride.since and t-ride.since<ride.duration
end
flightEvent=function(_, event, initialLogin, reloading)
    if loadingRide and event~="PLAYER_ENTERING_WORLD" and event~="ADDON_LOADED" then loadingRide=nil end
    if not listening or not enabled() then return end
    if not trip or trip.dismissed then hideEndedDisplay(trip) end
    if updateWanted then syncUpdate(true) end
    for name,retry in pairs(eventRetry) do syncNativeEvent(name,retry.want) end
    if event == "ADDON_LOADED" then
        getHooks()
    elseif event == "TAXIMAP_OPENED" then
        statusBookingRevision=statusBookingRevision+1
        statusColdBooking=nil
        if onTaxi()==false then nativeSelection.clearActiveRide() end
        getHooks(boardOpen~=true)
        if currentBuild and trip then
            local ground = onTaxi()
            trip.boardAt = (ground == false or ground == nil and trip.absent) and clock() or nil
            separateBoard()
        end
        if resumeProbe and (resumeProbe.nativeBoard or resumeProbe.boardClose or resumeProbe.dormantRecovery or resumeProbe.reloadReceipt) then endTrip() end
        current, dormant, boardOpen = nil, nil, true
        nativeSelection.generation=nativeSelection.generation+1
        nativeSelection.board=nil
        if pending then
            pending.cancelled=true
            pending.from,pending.to,pending.fromName,pending.toName=nil,nil,nil,nil
        end
        if enabled() then
            nativeSelection.capture(true)
            if C_Timer and type(C_Timer.After)=="function" then
                local generation=nativeSelection.generation
                for _,delay in ipairs({.08,.25}) do
                    safe(C_Timer.After,delay,function()
                        if generation==nativeSelection.generation and boardOpen==true and not pending and not trip then
                            nativeSelection.capture(false)
                        end
                    end)
                end
            end
            snapshot(true)
            if currentBuild and build=="71619" and id(initialLogin)
                and Enum and Enum.UIMapSystem and initialLogin==Enum.UIMapSystem.Taxi then
                if coldBoard then
                    local _,reader=clock()
                    coldBoard.legacy=reader
                    coldBoard.taxiFrame,coldBoard.flightFrame=coldBoard.view,coldBoard.flightView
                end
                observeLegacyBoard()
            end
            probeColdFlightBoard()
        end
    elseif event == "TAXI_NODE_STATUS_CHANGED" then
        if enabled() and boardOpen then
            nativeSelection.capture(false)
            -- Delayed addon wrappers can replace the booking global after
            -- TAXIMAP_OPENED. Rebind its secure hook on this native board
            -- event before reading the fresh exact itinerary.
            if currentBuild and type(TakeTaxiNode)=="function" and TakeTaxiNode~=lastHook then
                local t=clock()
                if t and (boardHookAttemptFn~=TakeTaxiNode or not boardHookAttemptAt or t-boardHookAttemptAt>=3) then
                    boardHookAttemptFn,boardHookAttemptAt=TakeTaxiNode,t
                    getHooks()
                end
            end
            local previous=current
            local r=statusColdBooking
            local generation=pinGeneration
            statusBookingRevision=statusBookingRevision+1
            local revision=statusBookingRevision
            local _,phase,map,master,masterSlot,masterName=snapshot()
            local t=clock()
            if currentBuild and not current and phase=="cold" and t
                and generation==pinGeneration and revision==statusBookingRevision then
                if previous and previous.booking then
                    r={board=previous,at=t,generation=generation,revision=revision}
                elseif r and r.generation==generation and r.revision==revision-1 then r.revision=revision
                else r=nil end
                local b=r and r.board
                if b and b.booking and map==b.booking.map
                    and (not master or master==b.origin and masterSlot==b.booking.masterSlot and masterName==b.originName)
                    and statusBookingCurrent(r,t,false) then statusColdBooking=r end
            end
            if hookFlightPins then hookFlightPins(current) end
        end
    elseif event == "TAXIMAP_CLOSED" then
        if pending and pending.closing then
            local c=pending.closing;local t=clock()
            local chart=bookedChart(c.proof)
            if t and t>=c.at and t-c.at<=.75 and boardOpen==true and sameBookingOwner(c.proof)
                and (not id(chart) or chart==c.chart) then pending.closing=nil
            else
                pending.closing,pending.cancelled=nil,true
                pending.from,pending.fromName,pending.to,pending.toName=nil,nil,nil,nil
                pending.profiles,pending.chain,pending.pooled,pending.compatible,pending.legEstimate=nil,nil,nil,nil,nil
            end
        end
        -- The synchronous close can precede the TakeTaxiNode posthook.
        -- Finish only unresolved ordinary legs on the same readable board
        -- within its original retry window. A close never selects a slot.
        local board=current
        if boardOpen and board and board.retryOnClose and not board.closed then
            local retry=board.retryOnClose
            board.retryOnClose=nil
            if board.incomplete then
                local revision=statusBookingRevision
                safe(retry)
                if revision~=statusBookingRevision or not boardOpen then return end
            end
        end
        local wasOpen=boardOpen==true
        if wasOpen and nativeSelection.board then nativeSelection.board.closed=clock() end
        local r=statusColdBooking
        local statusAt=clock()
        if not (wasOpen and statusBookingCurrent(r,statusAt,false,true)) then r=nil end
        statusBookingRevision=statusBookingRevision+1
        if r then r.closed,r.revision=statusAt,statusBookingRevision end
        statusColdBooking=r
        local hover=coldBoard and coldBoard.hover
        if wasOpen and hover and not current and not r and statusAt and hover.at
            and hover.hoverRevision==statusBookingRevision-1 and statusAt>=hover.at and statusAt-hover.at<=1.5
            and sameBookingOwner(hover.booking) then
            local native,ok=ordinaryRead(GetTaxiMapID)
            if ok and (native==nil or native==hover.booking.map) then current=hover end
        end
        boardOpen,coldBoard=false,nil;pinArmTicket=nil
        if current and not current.closed then
            local closed = clock()
            if closed then
                current.closed=closed
                local lost=current.preCloseLoss
                current.preCloseLoss=nil
                if not trip and not pending and not dormant and not unidentifiedAt
                    and type(lost)=="number" and closed>=lost and closed-lost<=.25 then
                    closedBoardDeparture(closed)
                end
            else current=nil end
        end
        -- The actual native board close gives one short opportunity to
        -- witness boarding even if the booking hook/control event was
        -- missed. Manual dismissal stays completely silent: only a
        -- positive taxi observation can create an elapsed-only display.
        if wasOpen and not trip and not pending and not dormant and not unidentifiedAt and not resumeProbe then
            local t=clock()
            if t then
                closedBoardDeparture(t)
                if not resumeProbe then waitForRide(t) end
                if resumeProbe then resumeProbe.boardClose=true end
            end
        end
    elseif event == "PLAYER_CONTROL_LOST" then
        local eventTaxiReader=UnitOnTaxi
        if safe(eventTaxiReader,"player") ~= true then
            -- A deferred booking may already be asleep when the control
            -- event precedes taxi state. Wake once without its old ETA.
            local request=pending or dormant
            if request and not trip and not request.lostAt then
                local at=clock()
                if currentBuild and request==pending and not request.cancelled and at
                    and at>=request.at and at-request.at<=6 then
                    request.awaitingAt=request.awaitingAt or at
                elseif at and at-request.at>6 and at-request.at<=40 then
                    pending,dormant=nil,nil
                    waitForRide(at)
                end
            elseif not request and not trip and not unidentifiedAt then
                local at=clock()
                if at then
                    if boardOpen==true and current and currentBuild and not current.preCloseLoss
                        and not current.closed and type(current.at)=="number" and at>=current.at and at-current.at<=6 then
                        current.preCloseLoss=at
                    else
                        closedBoardDeparture(at)
                    end
                end
            end
            return
        end
        local t,source = clock()
        if not t then return end
        local taxiReader=eventTaxiReader
        local function replaced(request)
            return request and (request.requestClock and source~=request.requestClock
                or request.requestTaxi and taxiReader~=request.requestTaxi)
        end
        if replaced(pending) or replaced(dormant) then
            pending,dormant,unidentifiedAt,unidentifiedReader,unidentifiedTaxi=nil,nil,nil,nil,nil
            waitForRide(t)
            return
        end
        if dormant and resumeProbe and rawequal(resumeProbe.nativeDormant,dormant)
            and resumeProbe.zoneBooking and safe(sameBookingOwner,resumeProbe.zoneBooking)~=true then
            -- A zone-first probe is only elapsed evidence once the old
            -- exact board owner has changed. Never promote its endpoints.
            dormant=nil
            resumeProbe.nativeDormant,resumeProbe.zoneBooking=nil,nil
            return
        end
        -- Use the same event window whether the last frame has already
        -- put the request to sleep or has not run yet.
        if pending and t-pending.at>6 and not pending.lostAt then
            dormant,pending=pending,nil
        end
        if not pending and dormant and t >= dormant.at and t - dormant.at <= 40 then
            pending, dormant = dormant, nil
            if resumeProbe and rawequal(resumeProbe.nativeDormant,pending) then resumeProbe=nil end
            pending.at,pending.requestClock,pending.requestTaxi = t,source,taxiReader
            pending.lostAt,pending.lostClock = t,source
            armTicks(true)
        elseif pending and t >= pending.at then
            -- Keep the first proven boarding. Repeated control-loss events
            -- must not reset the clock or shrink saved flight durations.
            if t >= pending.at and (not pending.lostAt or t < pending.lostAt) then
                pending.lostAt,pending.lostClock = t,source
            end
            -- The secure post-hook can still report a competing request
            -- within this same native call. Let the armed first frame draw it.
            progress = 0.15
        elseif not trip and not unidentifiedAt then
            pending = nil
            -- A post-hook from the same native boarding call wins if it
            -- identifies the route before the first scheduled frame.
            unidentifiedAt,unidentifiedReader,unidentifiedTaxi=t,source,taxiReader
            -- A positive control loss can run inside TakeTaxiNode, before
            -- its secure post-hook. Bind it only to this exact board.
            if currentBuild and current and current.booking and sameBookingOwner(current.booking) then
                current.boardingWitness=t
            end
            dormant,resumeProbe=nil,nil
            armTicks(true)
        end
    elseif event == "PLAYER_CONTROL_GAINED" then
        if pending then pending.controlReturned=true end
        if current then current.preCloseLoss=nil end
        if trip then
            trip.gainedAt = clock()
            separateBoard()
            if trip then tick(frame, 0.15) end
        elseif pending and pending.awaitingAt and onTaxi()~=true then
            pending.awaitingAt=nil
        elseif (unidentifiedAt or resumeProbe and resumeProbe.wait
            and (resumeProbe.nativeBoard and onTaxi()~=true
                or not resumeProbe.nativeBoard and onTaxi()==false)) and not pending then
            endTrip()
        end
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        retireDormant()
        -- The departure hook can be absent during a loading transition.
        -- A zone name alone proves nothing. Only a current native ride
        -- can resume elapsed display, with no inherited route or duration.
        if not trip and not pending and not unidentifiedAt and not resumeProbe then
            if currentBuild and build=="71619" then
                -- A zone notification can reach us just before the native
                -- positive control-loss event on the same boarding call.
                -- Reuse the already bounded dormant departure receipt only
                -- for the exact currently ordinary board and owner.
                local request=dormant
                if request and onTaxi()==true then
                    local proof=request.booking
                    if request.cancelled or not proof or type(proof.guid)~="string"
                        or not proof.guid:match("^Player%-%d+%-%x+$")
                        or type(NQT.char)~="table" or type(NQT.db)~="table"
                        or safe(sameBookingOwner,proof)~=true then dormant=nil end
                end
                -- False stays idle and unreadable without a request uses
                -- the existing startup probe; only native true can paint.
                resumePartial(true)
                if request and resumeProbe and rawequal(resumeProbe.nativeDormant,request) then
                    resumeProbe.zoneBooking=request.booking
                    -- Without the positive control witness keep the same
                    -- ordinary elapsed-only zone note as before.
                    resumeProbe.unknown=nil
                end
            elseif onTaxi()==true then
                dormant=nil
                resumePartial(true)
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        nativeSelection.board=nil;nativeSelection.generation=nativeSelection.generation+1
        local riding=loadingRide
        loadingRide=nil
        if riding and (type(issecretvalue)=="function" and (issecretvalue(initialLogin) or issecretvalue(reloading))
            or initialLogin~=false or reloading~=false) then riding=nil end
        local lifecycleOrdinary=not (type(issecretvalue)=="function" and (issecretvalue(initialLogin) or issecretvalue(reloading)))
        local reload=lifecycleOrdinary and initialLogin==false and reloading==true
        local t,reader=clock()
        local taxiReader=UnitOnTaxi
        local taxi=safe(taxiReader,"player")
        nativeSelection.savedAtLeave,nativeSelection.savedAtLogout=nil,nil
        if reload and t and (not trip or trip.partial) and not pending then
            local restored=nativeSelection.reloadRide(t,reader,taxiReader)
            if restored then
                trip,pending,dormant,unidentifiedAt,resumeProbe,crossing=restored,nil,nil,nil,nil,nil
                armTicks()
                return
            elseif (taxi==nil or taxi==false) and currentBuild and build=="71619" and type(NQT.char)=="table"
                and type(NQT.char.foreverTaxiActiveRide)=="table" then
                trip,pending,dormant,unidentifiedAt,crossing=nil,nil,nil,nil,nil
                resumeProbe={at=t,wait=true,resumed=true,reloadReceipt=true}
                armTicks(true);return
            else nativeSelection.clearActiveRide() end
        elseif lifecycleOrdinary and initialLogin==true then nativeSelection.clearActiveRide() end
        if crossing and not trip and not pending and continuing(riding) then
            crossing=nil
            riding.displayKey=riding.key or riding.displayKey
            riding.key,riding.speedReceipt,riding.ownsDisplay=nil,nil,nil
            riding.departureObserved=false
            trip=riding
            armTicks()
        elseif crossing then
            waitForRide(clock(),crossing)
            crossing=nil
        else resumePartial() end
    elseif event == "PLAYER_LOGOUT" then
        local t,reader=clock()
        if trip then
            nativeSelection.savedAtLogout=nativeSelection.saveActiveRide(trip,t,reader,true)
            if not nativeSelection.savedAtLogout and not nativeSelection.savedAtLeave then nativeSelection.clearActiveRide() end
        elseif not nativeSelection.savedAtLeave and onTaxi()~=true then nativeSelection.clearActiveRide() end
    elseif event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_DEAD" then
        if event=="PLAYER_LEAVING_WORLD" then
            -- A positive control-loss event arms the next update. A loading
            -- screen may start before that update runs. Settle the same
            -- witnessed booking without drawing or learning across the load.
            local request=pending
            if currentBuild and build=="71619" and request and not trip and not dormant
                and not request.controlReturned and not request.cancelled and not request.early
                and not request.closing and request.booking and request.chain and request.lostAt
                and request.requestTaxi==UnitOnTaxi and request.lostClock==request.requestClock
                and request.lostAt>=request.at and sameBookingOwner(request.booking) and onTaxi()==true then
                local now,reader=clock()
                if now and reader==request.lostClock and now>=request.lostAt and now-request.lostAt<=.25
                    and pending==request and not trip then tick(frame,.15,true) end
            end
            if (not request or trip==request) and continuing(trip) then loadingRide=trip end
        end
        crossing=event=="PLAYER_LEAVING_WORLD" and trip and onTaxi()==true
            and (trip.dismissed and "dismissed" or "active")
        local preserve=false
        if event=="PLAYER_LEAVING_WORLD" then
            local t,reader=clock()
            preserve=nativeSelection.saveActiveRide(trip,t,reader,true) or nativeSelection.savedAtLogout==true
            nativeSelection.savedAtLeave=preserve
        end
        current, boardOpen, coldBoard = nil, nil, nil
        endTrip(preserve)
    end
end
syncNativeScript("OnEvent",flightEvent)
local events = {"ADDON_LOADED","TAXIMAP_OPENED","TAXIMAP_CLOSED",
    "TAXI_NODE_STATUS_CHANGED","ZONE_CHANGED_NEW_AREA","PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED",
    "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_DEAD","PLAYER_LOGOUT"}

local observerTicket,observerTries
local function repairObservers(wanted,ready)
    if not wanted or ready then observerTicket,observerTries=nil,nil;return end
    if (observerTries or 0)>=3 or not (C_Timer and type(C_Timer.After)=="function") then return end
    local now,reader=clock()
    -- A submitted asynchronous retry may never call back. Only an existing
    -- ordinary refresh can retire its exact overdue receipt, preserving the
    -- original finite three-attempt budget and never adding a poller.
    if observerTicket and now then
        local old=observerTicket
        if not old.at or old.reader~=reader or now<old.at then
            old.at,old.reader=now,reader
        elseif now-old.at>=old.delay+.5 then observerTicket=nil end
    end
    if observerTicket then return end
    observerTries=(observerTries or 0)+1
    local token={at=now,reader=reader,delay=.55*observerTries};observerTicket=token
    local armed,premature
    local ok=writeUI(C_Timer.After,token.delay,function()
        if armed==nil then premature=true;return end
        if not armed or observerTicket~=token then return end
        observerTicket=nil
        if enabled() then NQT.RefreshFlightTimer(true) end
    end)
    armed=ok and not premature
    if not armed and observerTicket==token then observerTicket=nil end
end
function NQT.RefreshFlightTimer(resumed)
    local want = not not enabled()
    local changed=want~=listening
    listening=want
    local ready=syncNativeScript("OnEvent",flightEvent)
    for _,event in ipairs(events) do
        if not syncNativeEvent(event,want) then ready=false end
    end
    if changed then observerTicket,observerTries=nil,nil end
    repairObservers(want,ready)
    if not want then
        statusColdBooking=nil
        statusBookingRevision=statusBookingRevision+1
        if changed or trip or pending or dormant or resumeProbe or unidentifiedAt then
            current, boardOpen, crossing, coldBoard, loadingRide = nil, nil, nil, nil, nil
            endTrip()
        else
            syncUpdate(false)
            hideEndedDisplay(nil)
        end
        return
    end
    getHooks()
    if updateWanted then syncUpdate(true) end
    retireDormant()
    if changed or not (trip or pending or resumeProbe or unidentifiedAt) and onTaxi()==true then
        resumePartial(resumed or not changed)
    end
end
