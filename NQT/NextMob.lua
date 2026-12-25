local _, AT = ...
local MAX_NATIVE_PLATES = 2048
local DISPLAY_SECONDS = 4.0
local ui, active, remaining, accumulator
local background,label,hintReady,hiddenAlpha
local request, inWorld = 0, true

local function usable(value, kind)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == kind
end

local function numeric(value)
    return usable(value, "number") and value == value and value > -math.huge and value < math.huge
end

local function known(value, expected)
    return usable(value, "boolean") and value == expected
end

local function readableUnit(unit, name, guid)
    if not known(UnitExists(unit),true) then return end
    -- In a large visible census only a matching name can be a candidate;
    -- unrelated plates do not need attack/tap/death/GUID reads.
    local candidateName=UnitName(unit)
    if not usable(candidateName,"string") or candidateName~=name then return end
    local hostile, player, dead, blocked =
        UnitCanAttack("player", unit), UnitIsPlayer(unit), UnitIsDeadOrGhost(unit), UnitIsTapDenied(unit)
    if not (known(hostile,true) and known(player,false)
        and known(dead,false) and known(blocked,false)) then return end
    local candidateGUID=UnitGUID(unit)
    if not usable(candidateGUID,"string") or candidateGUID=="" or candidateGUID==guid then return end
    return candidateGUID
end

local function ordinaryField(frame,key)
    if not usable(frame,"table") then return false end
    local ok,value=pcall(function()return frame[key]end)
    if ok and (not issecretvalue or not issecretvalue(value)) then return true,value end
    return false
end

local function accessible(frame)
    local ok,forbidden=ordinaryField(frame,"IsForbidden")
    if not ok or type(forbidden)~="function" then return false end
    local read,value=pcall(forbidden,frame)
    if not read or not known(value,false) then return false end
    local contextOK,context=ordinaryField(frame,"CanBeAccessedInContext")
    if not contextOK then return false end
    if context==nil then return true end -- ordinary older native frame
    if type(context)~="function" then return false end
    local readable,allowed=pcall(context,frame)
    return readable and known(allowed,true)
end

local function ownRead(object,key,...)
    local readable,fn=ordinaryField(object,key)
    if not readable or type(fn)~="function" then return end
    local ok,result=pcall(fn,object,...)
    if ok and (not issecretvalue or not issecretvalue(result)) then return result end
end
local function ownMutable(object)
    if not accessible(object) then return false end
    local known,fn=ordinaryField(object,"IsProtected")
    return known and (fn==nil or type(fn)=="function" and ownRead(object,"IsProtected")==false)
end
local function ownWrite(object,key,...)
    if not ownMutable(object) then return false end
    local known,fn=ordinaryField(object,key)
    if not known or type(fn)~="function" then return false end
    local ok,result=pcall(fn,object,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and (result==nil or result==true)
end
local function ownedParent(object,parent)
    local known,fn=ordinaryField(object,"GetParent")
    return known and (fn==nil or type(fn)=="function" and ownRead(object,"GetParent")==parent)
end
local function exposedToken(frame)
    if not accessible(frame) then return end
    local knownGetter,getter=ordinaryField(frame,"GetUnit")
    if not knownGetter then return end
    local function token(value)
        return usable(value,"string") and value:match("^nameplate%d+$")~=nil
    end
    if getter~=nil then
        if type(getter)~="function" then return end
        local read,value=pcall(getter,frame)
        if read and token(value) then return value end
        -- A current native nil/secret/error/false result never borrows a
        -- retained token from the pooled frame. Ordinary absent method
        -- alone supports the coherent historical fields below.
        return
    end
    local found
    for _,key in ipairs({"unitToken","namePlateUnitToken"})do
        local readable,u=ordinaryField(frame,key)
        if not readable then return end
        if u~=nil then
            if not token(u) or found and found~=u then return end
            found=u
        end
    end
    return found
end

local function pointForPlate(unit,expected)
    local frame = C_NamePlate.GetNamePlateForUnit(unit,false)
    if not usable(frame,"table") or frame~=expected or exposedToken(frame)~=unit then return end
    if not known(frame:IsVisible(),true) then return end
    -- A shown native frame can still be fully transparent. Only an
    -- ordinary positive effective alpha proves its art is visible.
    local alpha=type(frame.GetEffectiveAlpha)=="function" and frame:GetEffectiveAlpha()
    if not numeric(alpha) or alpha<=0 or alpha>1 then return end
    local x,y = frame:GetCenter()
    local sourceScale, uiScale = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not (numeric(x) and numeric(y) and numeric(sourceScale) and numeric(uiScale) and sourceScale > 0 and uiScale > 0) then return end
    local scale = sourceScale/uiScale
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if not (numeric(width) and numeric(height) and width > 0 and height > 0) then return end
    x, y = x*scale, y*scale
    if x < 0 or y < 0 or x > width or y > height-17 then return end
    return x, y, (x-width*.5)^2 + (y-height*.5)^2
end

local function conceal()
    active = nil
    if not ui or not ownMutable(ui) then return end
    if ownRead(ui,"IsShown")==false then return end
    ownWrite(ui,"Hide")
    if ownRead(ui,"IsShown")==false then return end
    -- This is our own display-only frame. A refused Hide must not leave
    -- stale NEXT artwork over another creature or across a world change.
    local alpha=ownRead(ui,"GetAlpha")
    if numeric(alpha) and alpha>0 and alpha<=1 and ownWrite(ui,"SetAlpha",0)
        and ownRead(ui,"GetAlpha")==0 then hiddenAlpha=alpha end
end

function AT.CancelNextMobHint()
    request = request + 1
    conceal()
end

local function ownParent()
    return ownedParent(ui,UIParent)
end
local function pointMatches(x,y)
    local readable,getter=ordinaryField(ui,"GetPoint")
    if not readable then return false end
    if getter==nil then return nil end
    if type(getter)~="function" then return false end
    local ok,a,b,c,dx,dy=pcall(getter,ui,1)
    return ok and usable(a,"string") and (not issecretvalue or not issecretvalue(b)) and usable(c,"string")
        and a=="BOTTOM" and rawequal(b,UIParent) and c=="BOTTOMLEFT"
        and numeric(dx) and numeric(dy) and math.abs(dx-x)<.001 and math.abs(dy-y-13)<.001
end
local function drawAt(x, y)
    if not ownParent() or not ownMutable(ui) then conceal();return end
    if active.x~=x or active.y~=y or pointMatches(x,y)==false then
        if not ownWrite(ui,"ClearAllPoints")
            or not ownWrite(ui,"SetPoint","BOTTOM",UIParent,"BOTTOMLEFT",x,y+13)
            or pointMatches(x,y)==false then conceal();return end
        active.x,active.y=x,y
    end
    if hiddenAlpha then
        local alpha=ownRead(ui,"GetAlpha")
        if not numeric(alpha) or alpha==0 and (not ownWrite(ui,"SetAlpha",hiddenAlpha)
            or ownRead(ui,"GetAlpha")~=hiddenAlpha) then conceal();return end
        hiddenAlpha=nil
    end
    local shown=ownRead(ui,"IsShown")
    if not usable(shown,"boolean") or not shown and not ownWrite(ui,"Show")
        or ownRead(ui,"IsShown")~=true then conceal();return end
    local known,getter=ordinaryField(ui,"GetEffectiveAlpha")
    if not known then conceal();return end
    if getter~=nil then
        local alpha=ownRead(ui,"GetEffectiveAlpha")
        if not numeric(alpha) or alpha<=0 or alpha>1 then conceal() end
    end
end

local function update(_, dt)
    if not active then return end
    remaining = remaining - dt
    if remaining <= 0 or not AT.db or not AT.db.enabled or AT.db.nextMobHint == false then conceal(); return end
    accumulator = accumulator + dt
    if accumulator < .08 then return end
    accumulator = 0
    local ok, x, y = pcall(function()
        local selected = UnitGUID("target")
        if not (usable(selected,"nil") or usable(selected,"string")) then return end
        local guid = readableUnit(active.unit, active.name, selected)
        if guid ~= active.guid then return end
        return pointForPlate(active.unit,active.plate)
    end)
    if not ok or not x then conceal(); return end
    drawAt(x,y)
end

local hintEvents={"NAME_PLATE_UNIT_REMOVED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD"}
local function onHintEvent(_,event,unit)
    if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_ENTERING_WORLD" then
        inWorld=event=="PLAYER_ENTERING_WORLD"
        AT.CancelNextMobHint()
    elseif active and usable(unit,"string") and unit==active.unit then conceal() end
end
local function ownValue(object,key,expected,...)
    local known,fn=ordinaryField(object,key)
    return known and (fn==nil or type(fn)=="function" and ownRead(object,key,...)==expected)
end
local function observerReady()
    if not ownMutable(ui) or not ownParent() then return false end
    if not ownValue(ui,"GetScript",update,"OnUpdate") or not ownValue(ui,"GetScript",onHintEvent,"OnEvent") then return false end
    for _,e in ipairs(hintEvents)do
        if not ownValue(ui,"IsEventRegistered",true,e) then return false end
    end
    return true
end
local function makeChild(key,...)
    local child=ownRead(ui,key,...)
    if ownMutable(child) and ownedParent(child,ui) then return child end
end
local function ensureHint()
    if not ui then
        local ok,created=pcall(CreateFrame,"Frame",nil,UIParent)
        if not ok or not usable(created,"table") or not ownedParent(created,UIParent) then return false end
        ui=created
    end
    if not ownMutable(ui) or not ownParent() then return false end
    if hintReady and observerReady() and ownMutable(background) and ownMutable(label)
        and ownedParent(background,ui) and ownedParent(label,ui) and ownValue(label,"GetText","NEXT") then return true end
    hintReady=nil
    conceal()
    if ownRead(ui,"IsShown")~=false and not (hiddenAlpha and ownRead(ui,"GetAlpha")==0) then return false end
    if not ownWrite(ui,"SetSize",56,17) or not ownWrite(ui,"SetFrameStrata","HIGH")
        or not ownWrite(ui,"EnableMouse",false) then return false end
    local known,size=ordinaryField(ui,"GetSize")
    if not known then return false end
    if size~=nil then
        if type(size)~="function" then return false end
        local ok,w,h=pcall(size,ui)
        if not ok or not numeric(w) or not numeric(h) or w~=56 or h~=17 then return false end
    end
    if not background then background=makeChild("CreateTexture",nil,"BACKGROUND") end
    if not background or not ownWrite(background,"SetAllPoints")
        or not ownWrite(background,"SetColorTexture",.015,.035,.045,.96) then return false end
    if not label then label=makeChild("CreateFontString",nil,"OVERLAY","GameFontNormalSmall") end
    if not label or not ownWrite(label,"SetPoint","CENTER")
        or not ownWrite(label,"SetText","NEXT") or not ownValue(label,"GetText","NEXT")
        or not ownWrite(label,"SetTextColor",.35,1,.82) then return false end
    -- A cold first request may be followed by a real native loading
    -- transition before its deferred render. Verify actual registration
    -- and handlers before granting the timer any census authority.
    if not ownWrite(ui,"SetScript","OnUpdate",update) or not ownWrite(ui,"SetScript","OnEvent",onHintEvent) then return false end
    for _,e in ipairs(hintEvents)do
        -- The current native registration may already have succeeded on
        -- an earlier partial setup. Do not require a duplicate register.
        local known,query=ordinaryField(ui,"IsEventRegistered")
        if not known or query~=nil and type(query)~="function" then return false end
        if query==nil or ownRead(ui,"IsEventRegistered",e)~=true then
            if not ownWrite(ui,"RegisterEvent",e) then return false end
        end
    end
    if not observerReady() then return false end
    hintReady=true
    return true
end

local function renderCandidates(name, currentGUID)
    local all=C_NamePlate.GetNamePlates(false)
    if not usable(all,"table") then return end
    local best,bestX,bestY,bestScore
    local seen,visited={},0
    -- One native visible census per explicit user request. Nameplate
    -- indices are recyclable and are not limited to the first forty.
    -- Recheck the exact public unit-to-frame binding before using geometry.
    for _,plate in pairs(all) do
        visited=visited+1
        if visited>MAX_NATIVE_PLATES then return end
        if usable(plate,"table") and not seen[plate] then
            seen[plate]=true
            local ok, guid, unit, x, y, score = pcall(function()
                local u=exposedToken(plate)
                if not u then return end
                local candidate=readableUnit(u,name,currentGUID)
                if not candidate then return end
                local sx,sy,rank=pointForPlate(u,plate)
                if sx then return candidate,u,sx,sy,rank end
            end)
            if ok and guid and (not bestScore or score<bestScore
                or score==bestScore and unit<best.unit) then
                best,bestX,bestY,bestScore={unit=unit,name=name,guid=guid,plate=plate},x,y,score
            end
        end
    end
    if not best then return end
    if not ensureHint() then return end
    active,remaining,accumulator = best,DISPLAY_SECONDS,0
    drawAt(bestX,bestY)
end

function AT.ShowNextMobHint(name)
    request = request + 1
    local generation = request
    conceal()
    if not (inWorld and AT.db and AT.db.enabled and AT.db.nextMobHint ~= false and
        C_NamePlate and type(C_NamePlate.GetNamePlateForUnit)=="function"
        and type(C_NamePlate.GetNamePlates)=="function" and UnitIsTapDenied and UnitGUID and
        usable(name,"string")) then return end
    local ok,currentGUID=pcall(function()
        local currentName, tapped, guid = UnitName("target"), UnitIsTapDenied("target"), UnitGUID("target")
        if not (usable(currentName,"string") and currentName==name and usable(tapped,"boolean")
            and usable(guid,"string") and guid~="") then return end
        if not tapped then
            local currentMark = GetRaidTargetIndex and GetRaidTargetIndex("target")
            local marker=AT.GetPrimaryMarker and AT.GetPrimaryMarker() or 8
            if not usable(currentMark,"number") or not usable(marker,"number") or currentMark~=marker then return end
        end
        return guid
    end)
    if not ok or not usable(currentGUID,"string") then return end
    local function deferred()
        if generation ~= request or not inWorld or not AT.db or not AT.db.enabled or AT.db.nextMobHint == false
            or not hintReady or not observerReady() then return end
        local latest = UnitGUID("target")
        if not usable(latest,"string") or latest ~= currentGUID then return end
        renderCandidates(name, currentGUID)
    end
    -- Capture pre-press marker/tag status above; scan only once the native macro completes.
    if C_Timer and type(C_Timer.After)=="function" then
        -- Install the hidden frame's native world-event observer before
        -- accepting the deferred render, including a first-ever request.
        -- Otherwise a loading transition can preserve stale target/plate
        -- aliases long enough for a queued callback to resurrect old art.
        if not ensureHint() or generation~=request or not inWorld then return end
        local accepted,premature,consumed
        local scheduled,result=pcall(C_Timer.After,0,function()
            if accepted==nil then premature=true;return end
            if not accepted or consumed then return end
            consumed=true;pcall(deferred)
        end)
        accepted=scheduled and (not issecretvalue or not issecretvalue(result))
            and result~=false and not premature
    end
end