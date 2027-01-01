-- Native LoadOnDemand saves cold idle memory. Once loaded, the client's
-- Lua module remains resident until reload; existing route cache release
-- is still responsible for decoded/temporary search data.
local _,AT=...
local name="NQT_Terrain"
local loading,attempts,lastAttempt,ready=false,0,nil,false
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function read(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and ordinary(a) and ordinary(b) then return a,b end
end
-- Physical residency is distinct from permission to use terrain.  Both
-- native context reporters must agree on an ordinary outdoor state.
local loadingScreen,screenEnded=false,false
local worldState,workState,generation,worldEpoch=nil,nil,0,0
local contextAt,contextPrimary,contextInfo,contextClock
local resumeWake
local function scheduleResume(world)
    if not world and not AT.RefreshLevelGuideTerrainLifecycle then return end
    if world and not (AT.RefreshAutoQuestTerrainLifecycle or AT.RefreshLevelGuideTerrainLifecycle
        or AT.RefreshGathererOverlayTerrainLifecycle) then return end
    if resumeWake and resumeWake.worldEpoch==worldEpoch then
        if world then resumeWake.world=true else resumeWake.workEpoch=generation end
        return
    end
    local timer=C_Timer
    if not ordinary(timer) or type(timer)~="table" or not ordinary(timer.After)
        or type(timer.After)~="function" then return end
    local token={worldEpoch=worldEpoch,world=world,workEpoch=not world and generation or nil}
    resumeWake=token
    local ok,result=pcall(timer.After,0,function()
        if resumeWake~=token then return end
        if token.worldEpoch~=worldEpoch or AT.IsTerrainWorldAllowed(true)~=true or token.worldEpoch~=worldEpoch then
            resumeWake=nil;return
        end
        -- Keep the coalescer through the work-state receipt. A simultaneous
        -- world/flight landing cannot queue a second positive callback.
        local work=AT.IsTerrainWorkAllowed(true)
        if resumeWake~=token then return end
        resumeWake=nil
        if token.worldEpoch~=worldEpoch then return end
        if token.world then
            read(AT.RefreshAutoQuestTerrainLifecycle)
            read(AT.RefreshGathererOverlayTerrainLifecycle)
        end
        if work and (token.world or token.workEpoch==generation) then read(AT.RefreshLevelGuideTerrainLifecycle) end
    end)
    if (not ok or not ordinary(result) or result==false) and resumeWake==token then resumeWake=nil end
end
local function rememberWorld(allowed)
    local resumed=worldState==false and allowed
    if worldState==true and not allowed then generation=generation+1;worldEpoch=worldEpoch+1 end
    if not allowed then contextAt,contextPrimary,contextInfo,contextClock=nil,nil,nil,nil end
    worldState=allowed
    -- A native context may settle after its last zone notification.
    -- Resume only paused subscribers after actual positive outdoor evidence.
    if resumed then scheduleResume(true) end
    return allowed
end
function AT.IsTerrainWorldAllowed(fresh)
    if loadingScreen and not screenEnded then return rememberWorld(false) end
    local primary,info,clock=IsInInstance,GetInstanceInfo,GetTime
    if not (ordinary(primary) and ordinary(info) and ordinary(clock)) then return rememberWorld(false) end
    local okTime,now=pcall(clock)
    if not okTime or not ordinary(now) then now=nil end
    if not fresh and not loadingScreen and contextAt~=nil and now==contextAt
        and primary==contextPrimary and info==contextInfo and clock==contextClock then return true end
    local inside,kind=read(primary)
    if inside~=false or kind~="none" then return rememberWorld(false) end
    local _,infoKind=read(info)
    if infoKind~="none" or not ordinary(IsInInstance) or not ordinary(GetInstanceInfo)
        or primary~=IsInInstance or info~=GetInstanceInfo then return rememberWorld(false) end
    if loadingScreen then loadingScreen,screenEnded=false,false end
    if ordinary(now) and type(now)=="number" and now==now and now>=0 and now<math.huge and ordinary(GetTime) and clock==GetTime then
        contextAt,contextPrimary,contextInfo,contextClock=now,primary,info,clock
    end
    return rememberWorld(true)
end
function AT.IsTerrainWorkAllowed(fresh)
    local allowed=AT.IsTerrainWorldAllowed(fresh) and read(UnitOnTaxi,"player")==false
    local resumed=workState==false and allowed
    if workState==true and not allowed then generation=generation+1 end
    workState=allowed
    -- A taxi control-gained event can still report the old airborne state.
    -- The first independently positive ordinary work receipt wakes Guide,
    -- without changing world-only auto tracking or overlay preferences.
    if resumed then scheduleResume(false) end
    return allowed
end
function AT.GetTerrainWorkEpoch() return generation end
-- All cooperative terrain slices capture the current native context epoch.
-- A loading/instance/taxi transition invalidates the callback before its
-- first terrain lookup, including when the player returns outdoors first.
function AT.ScheduleTerrainWork(delay,fn)
    if not AT.IsTerrainWorkAllowed(true) or type(fn)~="function" or not ordinary(fn) then return end
    local timer=C_Timer
    if not ordinary(timer) or type(timer)~="table" or not ordinary(timer.After) or type(timer.After)~="function" then return end
    local captured=generation
    return timer.After(delay,function(...)
        if captured==generation and AT.IsTerrainWorkAllowed(true) and captured==generation then return fn(...) end
    end)
end
local function addonProvider()
    local api=C_AddOns
    if ordinary(api) and type(api)=="table" then return api end
end
local function completed(api,stage,atlas)
    if not api or C_AddOns~=api or not stage then return false end
    local a,b=read(api.IsAddOnLoaded,name)
    return a==true and b==true
        and read(api.DoesAddOnHaveLoadError,name)==false
        and rawget(stage,"NQTTerrainModuleReady")==true
        and AT.NQTDatabaseModuleReady==true and AT.NQTDB==atlas
        and rawget(stage,"NQTDB")==atlas and C_AddOns==api
end
function AT.IsTerrainLoaded()
    -- Loading can reenter the package's normal native event listeners.
    -- Do not publish a solver in that nested callback before registration.
    return ready==true and not loading
end
function AT.CanLoadTerrain()
    if not AT.IsTerrainWorkAllowed(true) then return false end
    if AT.IsTerrainLoaded() then return true end
    local api=addonProvider()
    return api~=nil and AT.NQTDatabaseModuleReady==true
        and read(api.IsAddOnLoadOnDemand,name)==true
        and read(api.IsAddOnLoadable,name,"0",true)==true
end
-- Demand is issued by a positively selected walking route or explicit
-- Guide computation, never from login, idle poll, or settings inspection.
-- No timers needed: the existing navigation event/poll can retry safely.
function AT.EnsureTerrainLoaded()
    if not AT.IsTerrainWorkAllowed(true) then return false,"loading" end
    if AT.IsTerrainLoaded() then return true end
    if loading then return false,"loading" end
    if not AT.db or AT.db.enabled==false or AT.NQTDatabaseModuleReady~=true then
        return false,"provider_missing"
    end
    if read(InCombatLockdown)~=false or not AT.IsTerrainWorkAllowed(true) then return false,"loading" end
    local api=addonProvider()
    if not api or read(api.IsAddOnLoadOnDemand,name)~=true then return false,"provider_missing" end
    local a,b=read(api.IsAddOnLoaded,name)
    if a==true then return false,b==true and "provider_missing" or "loading" end
    if a~=false or b~=false then return false,"provider_missing" end
    if read(api.IsAddOnLoadable,name,"0",true)~=true then return false,"provider_missing" end
    local now=read(GetTime)
    if type(now)~="number" or now<0 or now~=now or now==math.huge then return false,"loading" end
    if attempts>=3 then return false,"provider_missing" end
    if lastAttempt and now>=lastAttempt and now-lastAttempt<5 then return false,"loading" end
    local load=api.LoadAddOn
    if type(load)~="function" or not ordinary(load) or C_AddOns~=api or api.LoadAddOn~=load
        or read(InCombatLockdown)~=false or not AT.IsTerrainWorkAllowed(true) then return false,"loading" end
    if _G.NQTInternalTerrainAttach~=nil then return false,"provider_missing" end
    local atlas=AT.NQTDB
    if type(atlas)~="table" then return false,"provider_missing" end
    -- The original solver closes over this exact NQTDB table. The terrain
    -- files add disjoint top-level graph fields to it; preserve existing
    -- references and remove only any additions if native loading fails.
    for _,key in ipairs({"RouteTiles","RouteWorlds","DryComponents","DryLandmarks",
        "Current71542Worlds","Zephras71542","ZephrasTransit71542"}) do
        if rawget(atlas,key)~=nil then return false,"provider_missing" end
    end
    local existing={}
    for k,v in pairs(atlas) do existing[k]=v end
    attempts=attempts+1;lastAttempt=now;loading=true
    local stage
    local function attach(addon,terrain)
        local first,second=read(api.IsAddOnLoaded,name)
        if not loading or stage or addon~=name or not ordinary(terrain) or type(terrain)~="table"
            or terrain==AT or getmetatable(terrain)~=nil or next(terrain)~=nil
            or C_AddOns~=api or first~=true or second~=false then return false end
        stage=terrain
        -- Read the canonical Core and DB, but stage top-level providers
        -- privately. Do not expose a partially initialized solver.
        setmetatable(terrain,{__index=AT})
        return true
    end
    _G.NQTInternalTerrainAttach=attach
    local loaded=read(load,name)
    if _G.NQTInternalTerrainAttach==attach then _G.NQTInternalTerrainAttach=nil end
    local valid=loaded==true and completed(api,stage,atlas)
    if valid then
        -- No terrain export may overwrite a Core function or DB value.
        for k,v in pairs(stage) do
            if rawget(AT,k)~=nil and rawget(AT,k)~=v then valid=false;break end
        end
    end
    if valid then
        for k,v in pairs(stage) do AT[k]=v;stage[k]=nil end
        setmetatable(stage,{__index=AT,__newindex=AT})
        ready=true;loading=false
        if type(AT.OnTerrainModuleReady)=="function" then AT.OnTerrainModuleReady() end
        if not AT.IsTerrainWorkAllowed(true) then return false,"loading" end
        return true
    end
    for k in pairs(atlas) do if existing[k]==nil then atlas[k]=nil end end
    for k,v in pairs(existing) do atlas[k]=v end
    if stage then
        for k in pairs(stage) do stage[k]=nil end
        setmetatable(stage,nil)
    end
    loading=false
    return false,attempts>=3 and "provider_missing" or "loading"
end

-- Native loading screens are authoritative even before either context
-- reporter knows the destination. Resume only after the end event and
-- positive agreement; never unload already-resident Lua modules.
if type(CreateFrame)=="function" then
    local observer=read(CreateFrame,"Frame")
    if observer then
        observer:RegisterEvent("LOADING_SCREEN_ENABLED")
        observer:RegisterEvent("LOADING_SCREEN_DISABLED")
        observer:RegisterEvent("PLAYER_ENTERING_WORLD")
        observer:RegisterEvent("PLAYER_MAP_CHANGED")
        observer:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        observer:RegisterEvent("PLAYER_CONTROL_LOST")
        observer:RegisterEvent("PLAYER_CONTROL_GAINED")
        observer:SetScript("OnEvent",function(_,event)
            contextAt,contextPrimary,contextInfo,contextClock=nil,nil,nil,nil
            if event=="LOADING_SCREEN_ENABLED" then
                loadingScreen,screenEnded=true,false
                generation=generation+1;worldEpoch=worldEpoch+1;worldState,workState=false,false
            elseif event=="LOADING_SCREEN_DISABLED" then
                screenEnded=true;AT.IsTerrainWorkAllowed(true)
            else AT.IsTerrainWorkAllowed(true);return end
            if AT.db then
                read(AT.RefreshQuestRoute);read(AT.RefreshQuests)
                read(AT.RefreshLevelGuideTerrainLifecycle);read(AT.RefreshGathererOverlayTerrainLifecycle)
            end
        end)
    end
end
