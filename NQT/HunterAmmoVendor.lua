local _, AT = ...
local frame, prompt, offer, accepted
local elapsed, seenItem, ignored, stock = 0, nil, {}, {}
local periodic, nextMerchantScan = 2, nil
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
local function lowAmmo()
    if not enabled() then return end
    local ammo = AT.HunterAmmo and call(AT.HunterAmmo.GetState)
    if type(ammo)~="table" or not number(ammo.count,0,1e9) or not number(ammo.itemID,1,1e9)
        or (ammo.kind~="arrow" and ammo.kind~="bullet") then return end
    local threshold = AT.db.hunterAmmoVendorThreshold
    if not number(threshold,0,1e9) then threshold=400 end
    if ammo.count<=threshold then return ammo end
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
local function stockMatch(r,ammo)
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
    local v=AT.NQTDB and AT.NQTDB.VerifiedVendorServices and AT.NQTDB.VerifiedVendorServices[r.id]
    local title=(clean(r.group).." "..clean(v and v[2])):lower()
    local bow=title:find("bowyer",1,true) or title:find("fletching goods",1,true)
    local gun=title:find("gunsmith",1,true)
    if ammo.kind=="arrow" and bow or ammo.kind=="bullet" and gun then return 1 end
    if bow or gun then return end -- only a contrary specialization is known
    if r.role=="ammunition" or title:find("ammunition",1,true) then return 0 end
end
local function key(r)
    return table.concat({r.id or 0,r.map,math.floor(r.x*100000+.5),math.floor(r.y*100000+.5)},":")
end
local function rowSafe(r)
    return type(r)=="table" and number(r.map,1,1e8) and number(r.x,0,1) and number(r.y,0,1)
        and number(r.distance,0,nearbyYards) and clean(r.name)~=""
end
local function candidates(ammo)
    local rows, visited = {}, {}
    for _, role in ipairs({"ammunition","vendor"}) do
        local list=call(AT.FindTownServices,role)
        if type(list)=="table" then
            for _,r in ipairs(list) do
                if rowSafe(r) then
                    local score=stockMatch(r,ammo)
                    local id=score and key(r)
                    if id and not visited[id] then
                        visited[id]=true
                        rows[#rows+1]={row=r,key=id,score=score,ammo=ammo}
                    end
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.row.distance~=b.row.distance then return a.row.distance<b.row.distance end
        return a.key<b.key
    end)
    return rows,visited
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
        for _,plate in ipairs(plates) do check(plate.namePlateUnitToken) end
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
    if prompt and call(InCombatLockdown)==false then prompt:Hide() end
end
local function refresh()
    local ammo=lowAmmo()
    if not ammo then
        seenItem,ignored=nil,{}
        hide()
        return
    end
    if seenItem~=ammo.itemID then ignored,seenItem={},ammo.itemID end
    if not canAct() then hide();return end
    -- Opening another gameplay panel shouldn't make a new yes/no obstruct it.
    if MerchantFrame and call(MerchantFrame.IsShown,MerchantFrame)==true then hide();return end
    local rows,visited=candidates(ammo)
    for id in pairs(ignored) do if not visited[id] then ignored[id]=nil end end
    local chosen
    for _,current in ipairs(rows) do
        if not ignored[current.key] then
            chosen=chosen or current
            -- Don't swap a prompt under the cursor just because walking changed the ranking.
            if offer and current.key==offer.key then chosen=current;break end
        end
    end
    if not chosen or not prompt then hide();return end
    offer=chosen
    prompt.icon:SetTexture(ammo.icon or 134400)
    prompt.title:SetText("Low ammunition")
    local ammoLabel=clean(ammo.name)
    if ammoLabel=="" then ammoLabel=ammo.kind=="bullet" and "Bullets" or "Arrows" end
    local stockText=chosen.score==3 and "Stocks your equipped ammunition."
        or chosen.score==2 and "Stocks your ammunition type."
        or chosen.score==1 and "Sells gear for your ammunition type; stock not verified."
        or "Ammunition vendor; exact stock not verified."
    prompt.body:SetText(("%d %s left\n%s  ·  %d yd\n%s"):format(ammo.count,ammoLabel,
        clean(chosen.row.name),math.floor(chosen.row.distance+.5),stockText))
    prompt:Show()
end

function AT.RefreshHunterAmmoVendor()
    if not frame then return end
    frame:SetScript("OnUpdate",enabled() and function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=periodic then elapsed=0;refresh() end
    end or nil)
    elapsed=0
    refresh()
end
function AT.InitHunterAmmoVendor()
    if frame or not CreateFrame then return end
    frame=CreateFrame("Frame")
    -- A secure parent can be hidden immediately on combat lockdown, without
    -- an insecure Show/Hide or stale protected attributes in combat.
    prompt=CreateFrame("Frame",nil,UIParent,"BackdropTemplate,SecureHandlerStateTemplate")
    prompt:SetSize(334,150)
    prompt:SetPoint("CENTER",UIParent,"CENTER",0,-160)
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
    local notNow=CreateFrame("Button",nil,prompt,"UIPanelButtonTemplate")
    yes:SetSize(103,24);yes:SetPoint("BOTTOMRIGHT",prompt,"BOTTOMRIGHT",-12,11);yes:SetText("Pin vendor")
    notNow:SetSize(92,24);notNow:SetPoint("RIGHT",yes,"LEFT",-8,0);notNow:SetText("Not now")
    yes:RegisterForClicks("LeftButtonUp")
    yes:SetAttribute("useOnKeyDown",false)
    if type(RegisterStateDriver)=="function" then
        prompt:SetFrameRef("confirm",yes)
        prompt:SetAttribute("_onstate-nqtammocombat",[[
            if newstate == "locked" then
                local confirm = self:GetFrameRef("confirm")
                confirm:SetAttribute("type1",nil)
                confirm:SetAttribute("macrotext1",nil)
                self:Hide()
            end
        ]])
        call(RegisterStateDriver,prompt,"nqtammocombat","[combat] locked; free")
    end
    yes:SetScript("PreClick",function(self,button,down)
        accepted=nil
        if call(InCombatLockdown)~=false then return end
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
        if call(InCombatLockdown)~=false then accepted=nil;return end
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
    for _, event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
        "BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED"}) do
        call(frame.RegisterEvent,frame,event)
    end
    frame:SetScript("OnEvent",function(_,event)
        if event=="MERCHANT_SHOW" or event=="MERCHANT_UPDATE" then
            local now=call(GetTime)
            if event=="MERCHANT_SHOW" or not nextMerchantScan or not now or now>=nextMerchantScan then
                nextMerchantScan=now and now+.25
                observeMerchant()
            end
            hide()
        elseif event=="PLAYER_ENTERING_WORLD" then
            AT.RefreshHunterAmmoVendor()
        else
            refresh()
        end
    end)
    AT.RefreshHunterAmmoVendor()
end

