local _, AT = ...
-- Estimate only from completed, localized native kill-XP notifications that
-- can be paired with the player's visible, recently observed target type.
-- A named kill award can arrive after the target disappears. This
-- deliberately does not read the combat log, infer restricted target data,
-- automate input, or guess a monster's XP from a cross-expansion formula.
local min, max, floor, ceil = math.min, math.max, math.floor, math.ceil
local function plain(v)
    if issecretvalue and issecretvalue(v) then return false end
    return true
end
local function num(v)
    if plain(v) and type(v)=="number" and v==v and v~=math.huge and v~=-math.huge then return v end
end
local function str(v)
    if plain(v) and type(v)=="string" and v~="" and #v<=256 then return v end
end
local function read(fn,...)
    if type(fn)~="function" then return nil,false end
    local ok,v=pcall(fn,...)
    if not ok or not plain(v) then return nil,false end
    return v,true
end
local function now() return num(read(GetTime)) or 0 end
local function compact(n)
    if n>=1000000 then return ("%.1fM"):format(n/1000000) end
    if n>=10000 then return ("%.1fk"):format(n/1000) end
    return tostring(floor(n+.5))
end
local function clamp(v,low,high,default)
    v=num(v) or default
    return max(low,min(high,v))
end
local function literal(v) return (v:gsub("([%%%^%$%(%)%.%[%]%*%+%-%?])","%%%1")) end

-- Match the client's native format strings, including positional localized
-- placeholders. Arg #1 is the creature name, arg #2 the awarded total.
-- Unnamed/generic quest, exploration, reward and zero-XP text are excluded.
local formatKeys={
    {"COMBATLOG_XPGAIN_EXHAUSTION1_GROUP",true,"party"},
    {"COMBATLOG_XPGAIN_EXHAUSTION1_RAID",true,"raid"},
    {"COMBATLOG_XPGAIN_EXHAUSTION1",true},
    {"COMBATLOG_XPGAIN_EXHAUSTION2_GROUP",true,"party"},
    {"COMBATLOG_XPGAIN_EXHAUSTION2_RAID",true,"raid"},
    {"COMBATLOG_XPGAIN_EXHAUSTION2",true},
    {"COMBATLOG_XPGAIN_FIRSTPERSON_GROUP",false,"party"},
    {"COMBATLOG_XPGAIN_FIRSTPERSON_RAID",false,"raid"},
    {"COMBATLOG_XPGAIN_FIRSTPERSON",false},
}
local function compileFormat(fmt)
    if type(fmt)~="string" or fmt=="" or #fmt>512 then return end
    local parts, slots, nextArg, i, seen={"^"},{},1,1,{}
    while i<=#fmt do
        local p=fmt:find("%",i,true)
        if not p then parts[#parts+1]=literal(fmt:sub(i));break end
        parts[#parts+1]=literal(fmt:sub(i,p-1))
        local tail=fmt:sub(p)
        if tail:sub(1,2)=="%%" then parts[#parts+1]="%%";i=p+2
        else
            local pos,kind,rest=tail:match("^%%(%d+)%$([sd])()")
            local idx
            if pos then idx=tonumber(pos) else
                kind,rest=tail:match("^%%([sd])()")
                if not kind then return end
                idx=nextArg;nextArg=nextArg+1
            end
            if not idx or idx<1 or idx>12 or seen[idx] then return end
            seen[idx]=kind
            slots[#slots+1]=idx
            parts[#parts+1]=kind=="d" and "(%d+)" or "(.-)"
            i=p+rest-1
        end
    end
    if seen[1]~="s" or seen[2]~="d" then return end
    parts[#parts+1]="$"
    return table.concat(parts),slots
end
local patterns
local function buildPatterns()
    patterns={}
    for _,spec in ipairs(formatKeys) do
        local fmt=_G[spec[1]]
        if plain(fmt) then
            local pat,slots=compileFormat(fmt)
            if pat then patterns[#patterns+1]={pat=pat,slots=slots,rested=spec[2],group=spec[3]} end
        end
    end
end
local function displayName(value)
    -- Use only the visible name of a readable native unit hyperlink.
    -- Ignore the hyperlink payload; never recover identities from it.
    local name=str(value)
    if not name then return end
    local stripped=name:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local shown=stripped:match("^|Hunit:[^|]+|h%[([^|]+)%]|h$")
    if shown then stripped=shown end
    if stripped:find("|",1,true) then return end
    return str(stripped)
end
local function parseXP(message)
    if not str(message) and not (plain(message) and type(message)=="string" and #message>0 and #message<=1024) then return end
    if not patterns then buildPatterns() end
    for _,p in ipairs(patterns) do
        local caps={message:match(p.pat)}
        if #caps==#p.slots then
            local a={}
            for i,idx in ipairs(p.slots) do a[idx]=caps[i] end
            local name,xp=displayName(a[1]),tonumber(a[2])
            if name and num(xp) and xp>0 and xp<=100000000 and xp==floor(xp) then return name,xp,p.rested,p.group end
        end
    end
end

local samples,order={},{}
local target,lastDead,lastLive,lastEstimate,serial,epoch=nil,nil,nil,nil,0,0
local retired,claimed,seenLines={},{},{}
local context
local function clearObservations()
    samples,order={},{}
    retired,claimed,seenLines={},{},{}
    target,lastDead,lastLive,lastEstimate=nil,nil,nil,nil
    serial=serial+1
    epoch=epoch+1
end
local function playerContext()
    local level=num(read(UnitLevel,"player"))
    local size,known=read(GetNumGroupMembers)
    if not known then return end
    size=num(size)
    local raid,raidKnown=read(IsInRaid)
    if size and size>0 and not raidKnown then return end
    local amount,restKnown=read(GetXPExhaustion)
    local rest=restKnown and (amount==nil or num(amount)~=nil) and ((num(amount) or 0)>0 and "rested" or "normal") or "unknown"
    if not level or level<=0 or not size or size<0 or rest=="unknown" then return end
    return tostring(level)..":"..tostring(size)..":"..(raid==true and "raid" or (size>0 and "party" or "solo"))..":"..rest,rest,size,raid==true
end
local function ensureContext()
    local key,rest,size,raid=playerContext()
    -- A temporarily unavailable ordinary API is not proof the context
    -- changed. Retain the previous observations, but do not consume or
    -- display them until the current context is positively readable.
    if not key then return end
    if key~=context then clearObservations();context=key end
    return key,rest,size,raid
end
local function readTarget()
    local exists=read(UnitExists,"target")
    if exists~=true then return end
    local isPlayer,known=read(UnitIsPlayer,"target")
    if not known or isPlayer~=false then return end
    local name=str(read(UnitName,"target"))
    local level=num(read(UnitLevel,"target"))
    if not name or not level or level<=0 or level~=floor(level) then return end
    local guid=str(read(UnitGUID,"target"))
    -- Optional accessible creature identity; never require/read hidden IDs.
    local classification=str(read(UnitClassification,"target")) or "unknown"
    local dead,deathKnown=read(UnitIsDeadOrGhost,"target")
    if not deathKnown then dead,deathKnown=read(UnitIsDead,"target") end
    local attack=read(UnitCanAttack,"player","target")
    local same=target and target.serial==serial and target.name==name and target.level==level and (not target.guid or not guid or target.guid==guid)
    if classification=="unknown" and same and dead==true then classification=target.classification or classification end
    if attack~=true and not (deathKnown and dead==true and same) then return end
    return {name=name,level=level,guid=guid,classification=classification,key=name..":"..tostring(level)..":"..classification,dead=deathKnown and dead==true,serial=serial}
end
local function retireObserved()
    local r=lastLive
    if not r or r.epoch~=epoch or now()-r.at>60 or r.serial~=serial or claimed[r.serial] then return end
    if retired[#retired] and retired[#retired].serial==r.serial then return end
    local copy={name=r.name,key=r.key,serial=r.serial,epoch=epoch,at=now()}
    retired[#retired+1]=copy
    while #retired>8 do table.remove(retired,1) end
end
local function observe()
    if not ensureContext() then return end
    local live=readTarget()
    if live and not live.dead then
        lastLive={name=live.name,key=live.key,serial=live.serial,epoch=epoch,at=now()}
    elseif live==nil and read(UnitExists,"target")==false then
        retireObserved()
    end
    if live and live.dead and target and not target.dead and target.serial==live.serial and target.name==live.name and target.level==live.level and (not target.guid or not live.guid or target.guid==live.guid) then
        if not lastDead or lastDead.serial~=live.serial or lastDead.key~=live.key or (lastDead.guid and live.guid and lastDead.guid~=live.guid) then
            lastDead={name=live.name,key=live.key,level=live.level,guid=live.guid,serial=live.serial,at=now(),epoch=epoch}
        end
    end
    target=live
    return live
end
local function remember(key,xp)
    local row=samples[key]
    if not row then
        if #order>=128 then samples[table.remove(order,1)]=nil end
        row={};samples[key]=row;order[#order+1]=key
    end
    if row.at and now()-row.at>1200 then for i=#row,1,-1 do row[i]=nil end;row.estimated=nil end
    row[#row+1]=xp
    while #row>3 do table.remove(row,1) end
    row.at=now()
end
local function accept(name,xp,rested,group,atEpoch,atSerial)
    local key,rest,size,raid=ensureContext()
    if not key or atEpoch~=epoch then return false end
    -- A change in the active rested/group context invalidates the sample.
    if rest=="unknown" or (rest=="rested")~=rested then return false end
    if group=="party" and (size==0 or raid) or group=="raid" and not raid then return false end
    local receipt
    if lastDead and lastDead.epoch==epoch and lastDead.serial<=atSerial and lastDead.name==name and now()-lastDead.at<=2 then
        if claimed[lastDead.serial] then return false end
        receipt=lastDead
    else
        -- The client's readable NAMED kill-XP message supplies kill evidence.
        -- A recently retired visible target supplies a type estimate, not
        -- proof of a particular dead GUID. Reject ambiguous known types.
        local key
        for i=#retired,1,-1 do
            local r=retired[i]
            if r.epoch==epoch and r.serial<=atSerial and now()-r.at<=2 and r.name==name then
                if key and key~=r.key then return false end
                key=r.key
                if not claimed[r.serial] and not receipt then receipt=r end
            end
        end
        if receipt and target and target.name==name and target.key~=receipt.key then return false end
        if receipt and lastLive and lastLive.name==name and lastLive.key~=receipt.key and now()-lastLive.at<=2 then return false end
    end
    if not receipt or claimed[receipt.serial] then return false end
    claimed[receipt.serial]=now()
    -- Bound duplicate tracking to the lifetime of possible receipts.
    for key,at in pairs(claimed) do if now()-at>4 then claimed[key]=nil end end
    remember(receipt.key,xp)
    if receipt~=lastDead then samples[receipt.key].estimated=true end
    lastEstimate={key=receipt.key,name=receipt.name}
    return true
end
local function xpState()
    if read(IsPlayerAtEffectiveMaxLevel)==true then return end
    local xp,maximum=num(read(UnitXP,"player")),num(read(UnitXPMax,"player"))
    if not xp or not maximum or maximum<=0 or xp<0 or xp>maximum then return end
    return xp,maximum
end

local widget,grip
local events=CreateFrame("Frame")
local listening=false
local wantedEvents={"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","PLAYER_MAX_LEVEL_UPDATE",
    "CHAT_MSG_COMBAT_XP_GAIN","UNIT_HEALTH","GROUP_ROSTER_UPDATE","ZONE_CHANGED_NEW_AREA","UPDATE_EXHAUSTION"}
local registered={}
local function enabled()return AT.db and AT.db.enabled~=false and AT.db.killToLevelEnabled==true end
local function savePosition()
    if not widget or not AT.db then return end
    local x,y=widget:GetCenter()
    local px,py=UIParent:GetCenter()
    if num(x) and num(y) and num(px) and num(py) then
        AT.db.killToLevelX=clamp(x-px,-10000,10000,230)
        AT.db.killToLevelY=clamp(y-py,-10000,10000,-150)
    end
    AT.db.killToLevelWidth=clamp(widget:GetWidth(),170,420,238)
    AT.db.killToLevelHeight=clamp(widget:GetHeight(),92,220,116)
end
local function fontSize(fs,size)
    local font=fs.GetFont and fs:GetFont()
    if str(font) then fs:SetFont(font,size,"OUTLINE") end
end
local function reflow()
    if not widget then return end
    local w,h=clamp(widget:GetWidth(),170,420,238),clamp(widget:GetHeight(),92,220,116)
    local scale=max(.78,min(1.55,w/238,h/116))
    fontSize(widget.title,floor(11*scale+.5))
    fontSize(widget.targetText,floor(11*scale+.5))
    fontSize(widget.count,floor(29*scale+.5))
    fontSize(widget.subtitle,floor(11*scale+.5))
    widget.count:ClearAllPoints();widget.count:SetPoint("TOPLEFT",widget,"TOPLEFT",12,-floor(23*scale+.5))
    widget.targetText:SetWidth(max(66,w*.53))
    widget.subtitle:SetWidth(w-22)
    widget.progress:SetHeight(max(4,floor(6*scale+.5)))
end
local function makeWidget()
    if widget then return end
    local f=CreateFrame("Frame","NQTKillToLevelWidget",UIParent,"BackdropTemplate")
    widget=f
    f:SetSize(clamp(AT.db.killToLevelWidth,170,420,238),clamp(AT.db.killToLevelHeight,92,220,116))
    f:SetPoint("CENTER",UIParent,"CENTER",clamp(AT.db.killToLevelX,-10000,10000,230),clamp(AT.db.killToLevelY,-10000,10000,-150))
    f:SetMovable(true);f:SetResizable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
    if f.SetResizeBounds then f:SetResizeBounds(170,92,420,220)
    else if f.SetMinResize then f:SetMinResize(170,92) end;if f.SetMaxResize then f:SetMaxResize(420,220) end end
    f:SetFrameStrata("MEDIUM")
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    f:SetBackdropColor(.055,.07,.10,.96);f:SetBackdropBorderColor(.32,.39,.48,.95)
    local accent=f:CreateTexture(nil,"ARTWORK");accent:SetColorTexture(.16,.81,.70,1);accent:SetHeight(2)
    accent:SetPoint("TOPLEFT",1,-1);accent:SetPoint("TOPRIGHT",-1,-1)
    local function label(template)
        local x=f:CreateFontString(nil,"OVERLAY",template)
        x:SetJustifyH("LEFT");return x
    end
    f.title=label("GameFontNormalSmall");f.title:SetPoint("TOPLEFT",12,-8);f.title:SetText("KILL TO LEVEL");f.title:SetTextColor(.36,.88,.78)
    f.targetText=label("GameFontHighlightSmall");f.targetText:SetPoint("TOPRIGHT",-10,-8);f.targetText:SetJustifyH("RIGHT");f.targetText:SetTextColor(.74,.79,.86)
    if f.targetText.SetWordWrap then f.targetText:SetWordWrap(false) end
    f.count=label("GameFontNormalHuge");f.count:SetTextColor(1,.86,.48)
    f.subtitle=label("GameFontHighlightSmall");f.subtitle:SetPoint("BOTTOMLEFT",12,19);f.subtitle:SetTextColor(.78,.82,.87)
    if f.subtitle.SetWordWrap then f.subtitle:SetWordWrap(false) end
    f.progress=CreateFrame("StatusBar",nil,f)
    f.progress:SetPoint("BOTTOMLEFT",12,9);f.progress:SetPoint("BOTTOMRIGHT",-15,9)
    f.progress:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8");f.progress:SetStatusBarColor(.16,.81,.70,.9)
    f.progress:SetMinMaxValues(0,1)
    local track=f.progress:CreateTexture(nil,"BACKGROUND");track:SetAllPoints(f.progress);track:SetColorTexture(.18,.23,.30,1)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)self:StartMoving()end)
    f:SetScript("OnDragStop",function(self)self:StopMovingOrSizing();savePosition()end)
    grip=CreateFrame("Button",nil,f);grip:SetPoint("BOTTOMRIGHT",0,0);grip:SetSize(18,18)
    local g=grip:CreateTexture(nil,"ARTWORK");g:SetAllPoints();g:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function(_,button)if button=="LeftButton" then f:StartSizing("BOTTOMRIGHT")end end)
    grip:SetScript("OnMouseUp",function()f:StopMovingOrSizing();savePosition();reflow()end)
    f:SetScript("OnSizeChanged",reflow)
    f:SetScript("OnHide",function(self)self:StopMovingOrSizing();if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    f:SetScript("OnEnter",function(self)
        if GameTooltip and GameTooltip.SetOwner then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Kill-to-Level Counter",.36,.88,.78)
            GameTooltip:AddLine("Drag the widget to move it. Drag its bottom-right corner to resize.",1,1,1,true)
            GameTooltip:AddLine("Uses up to three recent named kill XP awards matched to the same observed target type and level. Estimates change with rested XP, group and other bonuses.",.75,.8,.86,true)
            GameTooltip:Show()
        end
    end)
    f:SetScript("OnLeave",function()if GameTooltip then GameTooltip:Hide()end end)
    reflow();f:Hide()
end
local function render()
    if not enabled() then return end
    makeWidget()
    local xp,maximum=xpState()
    local live=observe()
    local absent=read(UnitExists,"target")==false
    local last=absent and playerContext()~=nil and lastEstimate
    if last and (not samples[last.key] or now()-(samples[last.key].at or 0)>1200) then last=nil end
    local shown=live or last
    widget.targetText:SetText(live and live.name or shown and ("Last: "..shown.name) or "No enemy target")
    if not xp or not maximum then
        widget.count:SetText("—");widget.subtitle:SetText("XP unavailable / max level");widget.progress:SetValue(0)
    else
        local remaining=max(0,maximum-xp)
        widget.progress:SetValue(xp/maximum)
        local row=shown and samples[shown.key]
        if row and row.at and now()-row.at<=1200 and #row>0 then
            local sum=0;for _,n in ipairs(row)do sum=sum+n end
            local average=sum/#row
            local count=average>0 and ceil(remaining/average) or nil
            widget.count:SetText(count and (count>99999 and "99k+" or tostring(count)).." kills" or "—")
            widget.subtitle:SetText(compact(average)..(row.estimated and " est. XP/kill  •  " or " XP/kill  •  ")..compact(remaining).." XP to go")
        elseif live then
            widget.count:SetText("— kills")
            widget.subtitle:SetText("Kill target to calibrate XP")
        else
            widget.count:SetText("— kills")
            widget.subtitle:SetText(compact(remaining).." XP to next level")
        end
    end
    widget:Show()
end
function AT.RefreshKillToLevel()
    local on=enabled()
    if on~=listening then
        listening=on
        if on then
            buildPatterns();context=nil;clearObservations()
            for _,e in ipairs(wantedEvents)do
                local ok,value=pcall(events.RegisterEvent,events,e)
                if ok and value~=false then registered[#registered+1]=e end
            end
        else
            for _,e in ipairs(registered)do events:UnregisterEvent(e)end
            registered={};context=nil;clearObservations()
        end
    end
    if on then render() elseif widget then widget:Hide() end
end
events:SetScript("OnEvent",function(_,event,payload,...)
    if not enabled() then AT.RefreshKillToLevel();return end
    if event=="PLAYER_TARGET_CHANGED" then
        retireObserved();serial=serial+1;target,lastLive=nil,nil
    elseif event=="PLAYER_LEVEL_UP" or event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="GROUP_ROSTER_UPDATE" then
        context=nil;clearObservations()
    elseif event=="PLAYER_XP_UPDATE" and (not plain(payload) or (payload~=nil and payload~="player")) then return
    elseif event=="UNIT_HEALTH" and (not plain(payload) or payload~="target") then return
    end
    observe()
    if event=="CHAT_MSG_COMBAT_XP_GAIN" then
        local name,xp,rested,group=parseXP(payload)
        if name and xp then
            -- The native chat line ID is optional; match only positive,
            -- readable IDs and expire in a bounded time window.
            local line=num(select(10,...))
            if line and line>0 and line==floor(line) then
                if seenLines[line] then render();return end
                seenLines[line]=now()
                local count=0
                for k,at in pairs(seenLines)do
                    if now()-at>4 then seenLines[k]=nil else count=count+1 end
                end
                if count>64 then seenLines={[line]=now()} end
            end
            local ticket,atSerial,accepted=epoch,serial,false
            accepted=accept(name,xp,rested,group,ticket,atSerial)
            if not accepted and C_Timer and C_Timer.After then
                -- Health/death and target-change updates may precede OR
                -- follow the XP chat message; allow a finite settlement.
                for _,delay in ipairs({.20,.55,1.0}) do
                    C_Timer.After(delay,function()
                        if accepted or not enabled() or ticket~=epoch then return end
                        observe()
                        if accept(name,xp,rested,group,ticket,atSerial) then accepted=true;render() end
                    end)
                end
            end
        end
    end
    render()
end)
