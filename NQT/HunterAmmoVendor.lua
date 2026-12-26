local _, AT = ...
local frame, prompt, offer, accepted
local ensurePrompt, confirm, driverReady, driverRetryAt
local elapsed, seenItem, ignored, stock = 0, nil, {}, {}
local periodic, nextMerchantScan = 1, nil
local listenerState,listenerRetry={},{}
local stockListening,watching,scriptRetry=false,false,nil
local refresh,syncDriver
local stockEvents={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
    "BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED"}
local anchorElapsed, anchorX, anchorY = 0, nil, nil
local nearbyYards = 100
local maxMerchants, merchantOrder = 128, {}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok,a,b,c,d,e,f,g,h = pcall(fn,...)
    if ok and plain(a) and plain(b) and plain(c) and plain(d) and plain(e) and plain(f) and plain(g) and plain(h) then
        return a,b,c,d,e,f,g,h
    end
end
local function number(v, low, high)
    return plain(v) and type(v)=="number" and v==v and v>=low and v<=high
end
local function clean(v)
    return plain(v) and type(v)=="string" and v:gsub("|",""):gsub("[%c]",""):sub(1,120) or ""
end
local function creature(unit)
    local guid = call(UnitGUID,unit)
    return type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end
local function enabled()
    local _, class = call(UnitClass,"player")
    return class=="HUNTER" and AT.db and AT.db.enabled~=false and AT.db.hunterAmmoVendorEnabled==true
end
local function explicitOptOut()
    local db=AT.db
    return plain(db) and type(db)=="table" and
        (plain(db.enabled) and db.enabled==false
            or plain(db.hunterAmmoVendorEnabled) and db.hunterAmmoVendorEnabled==false)
end
local function nativeWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and plain(result) and result~=false
end
local function retryAt(prior,want)
    local now=call(GetTime)
    if prior and prior.want==want and (not number(now,0,1e12) or prior.at and now<prior.at) then return false end
    return true,number(now,0,1e12) and now+.5 or nil
end
local function syncEvent(event,want)
    local getter=frame.IsEventRegistered
    local actual
    if type(getter)=="function" then actual=call(getter,frame,event) end
    if type(actual)=="boolean" and actual==want
        or getter==nil and (listenerState[event]==true)==want then
        listenerState[event]=want or nil;listenerRetry[event]=nil;return
    end
    local can,when=retryAt(listenerRetry[event],want)
    if not can then return end
    local accepted=nativeWrite(want and frame.RegisterEvent or frame.UnregisterEvent,frame,event)
    if type(getter)=="function" then actual=call(getter,frame,event) end
    if actual==want or getter==nil and accepted then
        listenerState[event]=want or nil;listenerRetry[event]=nil
    else listenerRetry[event]={want=want,at=when} end
end
local function listenStock(wanted)
    stockListening=wanted
    for _,event in ipairs(stockEvents) do syncEvent(event,wanted) end
end
local function inactiveKnown()
    local _,class=call(UnitClass,"player")
    return explicitOptOut() or type(class)=="string" and class~="" and class~="HUNTER"
end
local function lowAmmo()
    if not enabled() then
        local _,class=call(UnitClass,"player")
        return nil,explicitOptOut() or type(class)=="string" and class~="" and class~="HUNTER"
    end
    local ammo = AT.HunterAmmo and call(AT.HunterAmmo.GetState)
    if type(ammo)~="table" or not number(ammo.count,0,1e9) or not number(ammo.itemID,1,1e9)
        or not plain(ammo.kind) or (ammo.kind~="arrow" and ammo.kind~="bullet") then return end
    local threshold = AT.db.hunterAmmoVendorThreshold
    if not number(threshold,0,1e9) then threshold=400 end
    if ammo.count<=threshold then return ammo end
    return nil,true -- an actual count above threshold retires the dismissal
end
local function itemKind(id)
    local reader = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local _,_,_,_,_,class,sub = call(reader,id)
    local projectiles=Enum and Enum.ItemClass and Enum.ItemClass.Projectile or 6
    if class==projectiles then
        if sub==2 then return "arrow" end
        if sub==3 then return "bullet" end
    end
    if class~=nil and class~=projectiles then return false end
end
local function observeMerchant()
    if not enabled() then return end
    local id = creature("npc")
    if not id or call(UnitCanAttack,"player","npc")~=false then return end
    local count = call(GetMerchantNumItems)
    if not number(count,1,500) then return end
    local found, complete = {}, true
    for i=1,count do
        local item = call(GetMerchantItemID,i)
        if not number(item,1,1e9) then
            local link=call(GetMerchantItemLink,i)
            item=type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil
        end
        local kind = item and itemKind(item)
        if kind==nil then complete=false end
        if kind=="arrow" or kind=="bullet" then found[item],found[kind]=true,true end
    end
    if not complete and not next(found) then return end
    if not stock[id] then
        if #merchantOrder>=maxMerchants then stock[table.remove(merchantOrder,1)]=nil end
        merchantOrder[#merchantOrder+1]=id
    end
    local prior=stock[id]
    if not complete and prior and prior.complete then return end
    if not complete and prior then for key in pairs(prior.items) do found[key]=true end end
    stock[id]={items=found,complete=complete}
end
local function vendorTitle(r)
    local v=AT.NQTDB and AT.NQTDB.VerifiedVendorServices and AT.NQTDB.VerifiedVendorServices[r.id]
    return (clean(r.group).." "..clean(v and v[2])):lower()
end
local function namedType(title)
    local bow=title:find("bowyer",1,true) or title:find("fletching",1,true) or title:find("fletcher",1,true)
        or title:find("%f[%a]arrows?%f[%A]") or title:find("%f[%a]bows?%f[%A]")
    local gun=title:find("gunsmith",1,true) or title:find("%f[%a]bullets?%f[%A]")
        or title:find("%f[%a]guns?%f[%A]")
    return bow or nil,gun or nil
end
local function namedAmmo(title)
    return title:find("%f[%a]ammo%f[%A]") or title:find("%f[%a]ammunition%f[%A]")
end
local function recordedStock()
    local version,raw=call(GetBuildInfo)
    local build=(type(raw)=="string" or type(raw)=="number") and tonumber(raw)
    if version=="1.60.1" and number(build,1,1e9) then
        local byBuild=AT.NQTDB and AT.NQTDB.HunterRecordedAmmunition
        return byBuild and byBuild[build]
    end
end
local function stockMatch(r,ammo,records)
    local observed=stock[r.id]
    local seeded=AT.HunterAmmoVendorStock and AT.HunterAmmoVendorStock[r.id]
    if observed then
        if observed.items[ammo.itemID] then return 3 end
        if observed.items[ammo.kind] then return 2 end
        if observed.complete then return end
    end
    if type(seeded)=="table" then
        if seeded[ammo.itemID]==true then return 3 end
        if seeded[ammo.kind]==true then return 2 end
        if seeded.complete==true then return end
    end
    local record=records and r.id and records[r.id]
    if record and r.map==record[1] and (r.x-record[2])^2+(r.y-record[3])^2<=.009^2 then
        local inv=record[4]
        local wanted=ammo.kind=="arrow" and 1 or 2
        if inv[ammo.itemID]==wanted then return 3,true end
        for _,kind in pairs(inv) do if kind==wanted then return 2,true end end
        -- Logged items prove sales, not that an unlogged item was unavailable.
    end
    local title=vendorTitle(r)
    local bow,gun=namedType(title)
    if ammo.kind=="arrow" and bow or ammo.kind=="bullet" and gun then return 1 end
    if bow or gun then return end -- only a contrary specialization is known
    if r.role=="ammunition" or namedAmmo(title) then return 0 end
end
local function key(r)
    return table.concat({r.id or 0,r.map,math.floor(r.x*100000+.5),math.floor(r.y*100000+.5)},":")
end
local function rowIdentitySafe(r)
    if not plain(r) or type(r)~="table" or getmetatable(r)~=nil then return false end
    local id=rawget(r,"id")
    local map=rawget(r,"map")
    local role=rawget(r,"role")
    -- Anonymous static shop locations have no NPC ID. Keep those existing
    -- coordinate-only suggestions, but never key or rank an opaque or
    -- structurally invalid identity.
    return plain(id) and (id==nil or number(id,0,1e9) and id%1==0)
        and number(map,1,1e8) and map%1==0
        and number(rawget(r,"x"),0,1) and number(rawget(r,"y"),0,1)
        and clean(rawget(r,"name"))~=""
        and plain(role) and (role==nil or type(role)=="string")
end
local function candidates(ammo,checkDismissals)
    local rows,visited,seenCandidates = {},{},{}
    local watching=checkDismissals and next(ignored)~=nil
    local unmeasured,positionUnverified
    local records=recordedStock()
    for _, role in ipairs({"ammunition","vendor"}) do
        local list,positionStatus=call(AT.FindTownServices,role,nil,watching==true)
        if watching and positionStatus=="position_unverified" then positionUnverified=true end
        if type(list)=="table" then
            local counted=0
            for _,r in ipairs(list) do
                counted=counted+1
                if counted>4096 then positionUnverified=true;break end
                if rowIdentitySafe(r) then
                    local id=key(r)
                    local distance=rawget(r,"distance")
                    if number(distance,0,nearbyYards) then
                        -- A physically nearby shop is still nearby when the
                        -- item has rotated out of its stock. Dismissal must
                        -- not be reset merely because it ceased qualifying.
                        visited[id]=true
                        local score,recorded=stockMatch(r,ammo,records)
                        if score~=nil and not seenCandidates[id] then
                            seenCandidates[id]=true
                            rows[#rows+1]={row=r,key=id,score=score,ammo=ammo,recorded=recorded}
                        end
                    elseif watching and ignored[id] and not number(distance,0,1e9) then
                        -- Actual measured >100 yd is a departure. Unreadable,
                        -- absent, negative or nonsensical geometry is not.
                        unmeasured=unmeasured or {}
                        unmeasured[id]=true
                    end
                elseif watching then
                    positionUnverified=true
                end
            end
            if watching then
                -- Own query normally returns a dense array. If a partial
                -- or malformed provider reply loses rows, absence isn't a
                -- receipt that the dismissed NPC departed.
                local keys=0
                for index in pairs(list) do
                    keys=keys+1
                    if keys>4096 or not number(index,1,4096) or index%1~=0 or index>counted then
                        positionUnverified=true;break
                    end
                end
                if keys~=counted then positionUnverified=true end
            end
        elseif watching then
            positionUnverified=true
        end
    end
    table.sort(rows,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if (a.recorded==true)~=(b.recorded==true) then return b.recorded==true end
        if a.row.distance~=b.row.distance then return a.row.distance<b.row.distance end
        return a.key<b.key
    end)
    return rows,visited,unmeasured,positionUnverified
end
local function canAct()
    return call(InCombatLockdown)==false and call(IsInInstance)~=true and call(UnitOnTaxi,"player")~=true
        and call(IsFlying)~=true
end
local function exactUnit(row)
    if not row.id then return end
    local found,guid,ambiguous
    local function check(token)
        if not plain(token) or type(token)~="string" or not(token=="target" or token:match("^nameplate%d+$")) then return end
        if creature(token)~=row.id or call(UnitCanAttack,"player",token)~=false
            or call(UnitIsDeadOrGhost,token)~=false or call(UnitIsPlayer,token)~=false
            or call(CheckInteractDistance,token,1)~=true then return end
        local identity=call(UnitGUID,token)
        if found and identity~=guid then ambiguous=true;return end
        found,guid=found or token,identity
    end
    check("target")
    local plates=call(C_NamePlate and C_NamePlate.GetNamePlates)
    if type(plates)=="table" then
        for _,plate in ipairs(plates) do
            if plain(plate) and type(plate)=="table" and call(plate.IsForbidden,plate)~=true then
                check(call(plate.GetUnit,plate) or plate.unitToken or plate.namePlateUnitToken)
            end
        end
    end
    if not ambiguous then return found end
end
local function actionFor(row)
    if row.distance>35 then return end -- plate and verified shop position must both be close
    local unit=exactUnit(row)
    if not unit then return end
    local check="[@"..unit..",exists,nodead,nocombat]"
    local accepted,target=call(SecureCmdOptionParse,check.." yes")
    if accepted~="yes" or target~=unit then return end
    local marker=call(AT.GetPrimaryMarker)
    if not number(marker,1,8) or marker%1~=0 then marker=8 end
    return "/tm "..check.." !"..marker.."\n/ping "..check.." Assist"
end
local function hide()
    offer=nil
    if prompt and call(InCombatLockdown)==false and call(prompt.IsShown,prompt)~=false then nativeWrite(prompt.Hide,prompt) end
end
-- Position the secure dialog in UIParent space, never on the protected
-- nameplate itself. When the personal plate is absent, stay above screen center.
local function position()
    if not prompt or call(InCombatLockdown)~=false or not UIParent then return end
    local w,h=call(UIParent.GetWidth,UIParent),call(UIParent.GetHeight,UIParent)
    if not number(w,1,1e6) or not number(h,1,1e6) then return end
    local x,y=w/2,h*.62
    local reader=C_NamePlate and C_NamePlate.GetNamePlateForUnit
    local plate=call(reader,"player") or call(reader,"nameplateplayer")
    if plate and call(plate.IsForbidden,plate)~=true and call(plate.IsVisible,plate)==true then
        local px,top=call(plate.GetCenter,plate),call(plate.GetTop,plate)
        local ps,us=call(plate.GetEffectiveScale,plate),call(UIParent.GetEffectiveScale,UIParent)
        if number(ps,.01,100) and number(us,.01,100) and number(px,0,1e6) and number(top,0,1e6) then
            local hx,hy=px*ps/us,top*ps/us
            if hx<=w and hy<=h then x,y=hx,hy+12 end
        end
    end
    local half=math.min(167,w/2)
    x=math.floor(math.max(half,math.min(w-half,x))+.5)
    y=math.floor(math.max(0,math.min(h-150,y))+.5)
    if x==anchorX and y==anchorY then return end
    anchorX,anchorY=x,y
    prompt:ClearAllPoints()
    prompt:SetPoint("BOTTOM",UIParent,"BOTTOMLEFT",x,y)
end
refresh=function()
    local ammo,settled=lowAmmo()
    if not ammo then
        -- Missing inventory metadata is not a refill or a new ammo type.
        -- Hide the stale prompt but retain the player's Not now decision.
        if settled then seenItem,ignored=nil,{} end
        hide()
        return
    end
    if seenItem~=ammo.itemID then ignored,seenItem={},ammo.itemID end
    if not canAct() then hide();return end
    -- Opening another gameplay panel shouldn't make a new yes/no obstruct it.
    if MerchantFrame and call(MerchantFrame.IsShown,MerchantFrame)==true then hide();return end
    local rows,visited,unmeasured,positionUnverified=candidates(ammo,true)
    -- Not now is not a departure receipt. Keep it until this existing
    -- query can distinguish no nearby shop from unreadable range.
    if not positionUnverified then
        for id in pairs(ignored) do
            if not visited[id] and not (unmeasured and unmeasured[id]) then ignored[id]=nil end
        end
    end
    local chosen
    for _,current in ipairs(rows) do
        if not ignored[current.key] then
            chosen=chosen or current
            -- Don't swap a prompt under the cursor just because walking changed the ranking.
            if offer and current.key==offer.key then chosen=current;break end
        end
    end
    if not chosen or not ensurePrompt() then hide();return end
    offer=chosen
    prompt.icon:SetTexture(ammo.icon or 134400)
    prompt.title:SetText("Low ammunition")
    local ammoLabel=clean(ammo.name)
    if ammoLabel=="" then ammoLabel=ammo.kind=="bullet" and "Bullets" or "Arrows" end
    local stockText=chosen.score==3 and "Stocks your equipped ammunition."
        or chosen.score==2 and "Stocks your ammunition type."
        or chosen.score==1 and "Sells gear for your ammunition type; stock not verified."
        or "Ammunition vendor; exact stock not verified."
    if chosen.recorded then
        stockText=chosen.score==3 and "Recorded selling your equipped ammunition; current stock may change."
            or "Recorded selling your ammunition type; current stock may change."
    end
    prompt.body:SetText(("%d %s left\n%s  ·  %d yd\n%s"):format(ammo.count,ammoLabel,
        clean(chosen.row.name),math.floor(chosen.row.distance+.5),stockText))
    position()
    prompt:Show()
end

local function tick(_,dt)
    if not enabled() then
        elapsed=elapsed+dt
        if elapsed>=.5 then elapsed=0;refresh();syncDriver() end
        return
    end
    elapsed=elapsed+dt
    if elapsed>=periodic then
        elapsed=0;refresh();syncDriver()
    end
    if offer then
        anchorElapsed=anchorElapsed+dt
        if anchorElapsed>=.1 then anchorElapsed=0;position() end
    end
end
syncDriver=function()
    if not frame then return end
    local active=enabled()==true
    local settled=not offer and not accepted and (not prompt or call(prompt.IsShown,prompt)==false)
    listenStock(not inactiveKnown() or not settled)
    syncEvent("NAME_PLATE_UNIT_ADDED",active)
    local expected=active and tick or nil
    local getter=frame.GetScript
    local function scriptRead()
        if type(getter)~="function" then return false end
        local ok,value=pcall(getter,frame,"OnUpdate")
        if ok and plain(value) and (type(value)=="function" or value==nil) then return true,value end
        return false
    end
    local readable,actual=scriptRead()
    if readable and actual==expected or getter==nil and watching==active then
        watching=active;scriptRetry=nil;return
    end
    local can,when=retryAt(scriptRetry,active)
    if not can then return end
    local accepted=nativeWrite(frame.SetScript,frame,"OnUpdate",expected)
    readable,actual=scriptRead()
    if accepted and (readable and actual==expected or getter==nil) then
        if watching~=active then elapsed,anchorElapsed=0,0 end
        watching=active;scriptRetry=nil
    else scriptRetry={want=active,at=when} end
end
function AT.RefreshHunterAmmoVendor()
    if not frame then return end
    refresh()
    syncDriver()
end
local function setupNative(fn,...)
    if call(InCombatLockdown)~=false or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and plain(result) and result~=false
end
local function installCombatDriver()
    if driverReady then return true end
    if not prompt or not confirm or call(InCombatLockdown)~=false then return false end
    local now=call(GetTime)
    if number(now,0,1e12) and driverRetryAt and now<driverRetryAt then return false end
    -- A rejected/opaque registration cannot own a combat-safe prompt. Keep
    -- the same hidden native controls and retry only on a later legal wake.
    driverReady=setupNative(confirm.SetAttribute,confirm,"useOnKeyDown",false)
        and setupNative(prompt.SetFrameRef,prompt,"confirm",confirm)
        and setupNative(prompt.SetAttribute,prompt,"_onstate-nqtammocombat",[[
            if newstate == "locked" then
                local confirm = self:GetFrameRef("confirm")
                confirm:SetAttribute("type1",nil)
                confirm:SetAttribute("macrotext1",nil)
                self:Hide()
            end
        ]])
        and setupNative(RegisterStateDriver,prompt,"nqtammocombat","[combat] locked; free")
    driverRetryAt=not driverReady and number(now,0,1e12) and now+.5 or nil
    return driverReady
end
ensurePrompt=function()
    if call(InCombatLockdown)~=false then return false end
    if prompt then return installCombatDriver() end
    -- A secure parent can be hidden immediately on combat lockdown, without
    -- an insecure Show/Hide or stale protected attributes in combat.
    prompt=CreateFrame("Frame",nil,UIParent,"BackdropTemplate,SecureHandlerStateTemplate")
    prompt:SetSize(334,150)
    prompt:SetPoint("BOTTOM",UIParent,"CENTER",0,80)
    prompt:SetFrameStrata("DIALOG")
    prompt:SetClampedToScreen(true)
    prompt:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=13})
    prompt:SetBackdropColor(.045,.055,.067,.97)
    prompt:SetBackdropBorderColor(.78,.61,.35,.95)
    prompt.icon=prompt:CreateTexture(nil,"ARTWORK")
    prompt.icon:SetSize(30,30)
    prompt.icon:SetPoint("TOPLEFT",prompt,"TOPLEFT",14,-12)
    prompt.title=prompt:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    prompt.title:SetPoint("LEFT",prompt.icon,"RIGHT",10,1)
    prompt.body=prompt:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    prompt.body:SetJustifyH("LEFT")
    prompt.body:SetPoint("TOPLEFT",prompt,"TOPLEFT",14,-49)
    prompt.body:SetWidth(306)
    prompt.body:SetWordWrap(true)
    prompt:Hide()
    local yes=CreateFrame("Button",nil,prompt,"UIPanelButtonTemplate,SecureActionButtonTemplate")
    confirm=yes
    local notNow=CreateFrame("Button",nil,prompt,"UIPanelButtonTemplate")
    yes:SetSize(103,24);yes:SetPoint("BOTTOMRIGHT",prompt,"BOTTOMRIGHT",-12,11);yes:SetText("Pin vendor")
    notNow:SetSize(92,24);notNow:SetPoint("RIGHT",yes,"LEFT",-8,0);notNow:SetText("Not now")
    yes:RegisterForClicks("LeftButtonUp")
    yes:SetScript("PreClick",function(self,button,down)
        accepted=nil
        if not driverReady or call(InCombatLockdown)~=false then return end
        self:SetAttribute("type1",nil);self:SetAttribute("macrotext1",nil)
        if button~="LeftButton" or down or not offer or not canAct() then return end
        local ammo=lowAmmo()
        if not ammo or ammo.itemID~=offer.ammo.itemID then return end
        for _,candidate in ipairs(candidates(ammo)) do
            if candidate.key==offer.key then
                accepted=candidate
                local command=actionFor(candidate.row)
                if command then self:SetAttribute("macrotext1",command); self:SetAttribute("type1","macro") end
                return
            end
        end
    end)
    yes:SetScript("PostClick",function(self)
        if not driverReady or call(InCombatLockdown)~=false then accepted=nil;return end
        self:SetAttribute("type1",nil);self:SetAttribute("macrotext1",nil)
        if accepted then
            if call(AT.TrackTownService,accepted.row)==true then
                ignored[accepted.key]=true
            else
                if AT.Say then AT.Say("That ammunition vendor could not be pinned here.") end
            end
            accepted=nil
        end
        hide()
    end)
    notNow:SetScript("OnClick",function()
        if offer then ignored[offer.key]=true end
        hide()
    end)
    return installCombatDriver()
end
function AT.InitHunterAmmoVendor()
    if frame or not CreateFrame then return end
    frame=CreateFrame("Frame")
    -- Only the ordinary event observer may be allocated while combat state
    -- is locked or unreadable. A later real event can create the prompt.
    frame:SetScript("OnEvent",function(_,event,unit)
        if not stockListening and inactiveKnown() then syncDriver();return end
        if event=="UNIT_INVENTORY_CHANGED" and unit~="player" then return end
        if event=="NAME_PLATE_UNIT_ADDED" then
            if offer then position() end
            local id=creature(unit)
            local v=id and AT.NQTDB and AT.NQTDB.VerifiedVendorServices and AT.NQTDB.VerifiedVendorServices[id]
            local title=clean(v and v[2]):lower()
            local bow,gun=namedType(title)
            if namedAmmo(title) or bow or gun then
                if elapsed>=.3 and lowAmmo() then elapsed=0;refresh() end
            end
            if next(listenerRetry) or scriptRetry then syncDriver() end
            return
        end
        if event=="MERCHANT_SHOW" or event=="MERCHANT_UPDATE" then
            local now=call(GetTime)
            if event=="MERCHANT_SHOW" or not nextMerchantScan or not now or now>=nextMerchantScan then
                nextMerchantScan=now and now+.25
                observeMerchant()
            end
            hide()
            if next(listenerRetry) or scriptRetry then syncDriver() end
        elseif event=="PLAYER_ENTERING_WORLD" then
            AT.RefreshHunterAmmoVendor()
        else
            refresh()
            syncDriver()
        end
    end)
    AT.RefreshHunterAmmoVendor()
end

