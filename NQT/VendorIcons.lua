local _,AT=...
local base="Interface\\Icons\\"
local art={
    innkeeper="INV_Misc_Rune_01", vendor="INV_Misc_Bag_10", general="INV_Crate_01", reagent="INV_Misc_Dust_02", repair="Trade_BlackSmithing",
    ammo="INV_Ammo_Bullet_01", arrows="INV_Ammo_Arrow_02", weapon="INV_Sword_04",
    portal="Spell_Arcane_PortalStormWind", pet="Ability_Hunter_Pet_Wolf", riding="Spell_Nature_Swiftness",
    stable="Ability_Hunter_BeastCall", food="INV_Misc_Food_11", drink="INV_Drink_07",
    bags="INV_Misc_Bag_08", armor="INV_Chest_Chain_05", cloth="INV_Chest_Cloth_21",
    leatherarmor="INV_Chest_Leather_08", shield="INV_Shield_04", poison="Ability_Poisons",
    explosives="INV_Misc_Bomb_01", mount="Ability_Mount_RidingHorse", petgoods="INV_Box_PetCarrier_01",
    trade="INV_Crate_01", recipes="INV_Scroll_03", clothgoods="INV_Fabric_Linen_01",
    gems="INV_Misc_Gem_Ruby_01", herbs="INV_Misc_Herb_07", potions="INV_Potion_51",
    enchantinggoods="INV_Enchant_DustStrange", smithgoods="INV_Ingot_02",
    leathergoods="INV_Misc_LeatherScrap_03", mininggoods="INV_Pick_02",
    arcane="INV_Misc_Orb_01", books="INV_Misc_Book_09", tabard="INV_Shirt_GuildTabard_01",
    demon="Spell_Shadow_SummonVoidWalker",
    holiday="INV_Holiday_Christmas_Present_01", pvp="INV_BannerPVP_02",
    flight="Ability_Mount_Gryphon_01", bank="INV_Misc_Coin_02", auction="INV_Misc_Coin_01",
    transmog="INV_Misc_PocketWatch_01", guildbank="INV_Misc_Bag_07",
    fishvendor="INV_Misc_Fish_02", fishingsupplies="INV_Fishingpole_02",
    class="INV_Misc_Book_11", profession="INV_Misc_Gear_01",
    warrior="INV_Sword_27", paladin="Spell_Holy_HolyBolt",
    hunter="INV_Weapon_Bow_07", rogue="Ability_Rogue_SliceDice",
    priest="Spell_Holy_PowerWordShield", shaman="Spell_Nature_BloodLust",
    mage="Spell_Frost_FrostBolt02", warlock="Spell_Shadow_DeathCoil",
    druid="Spell_Nature_Regeneration", ["death knight"]="Spell_Deathknight_ClassIcon",
    monk="ClassIcon_Monk", ["demon hunter"]="ClassIcon_DemonHunter", evoker="ClassIcon_Evoker",
    alchemy="Trade_Alchemy", blacksmithing="INV_Hammer_20", cooking="INV_Misc_Food_15",
    enchanting="Trade_Engraving", engineering="Trade_Engineering", ["first aid"]="Spell_Holy_SealOfSacrifice",
    fishing="Trade_Fishing", herbalism="Trade_Herbalism", leatherworking="Trade_LeatherWorking",
    mining="Trade_Mining", skinning="INV_Misc_Pelt_Wolf_01", tailoring="Trade_Tailoring",
    jewelcrafting="INV_Misc_Gem_01", inscription="INV_Inscription_Tradeskill01",
}
local classes={"death knight","demon hunter","warrior","paladin","hunter","rogue","priest","shaman","mage","warlock","druid","monk","evoker"}
local professions={"first aid","alchemy","blacksmithing","cooking","enchanting","engineering","fishing","herbalism","leatherworking","mining","skinning","tailoring","jewelcrafting","inscription"}
local professionKinds={}
for _,kind in ipairs(professions) do professionKinds[kind]=true end
local function plain(v)
    return not issecretvalue or not issecretvalue(v)
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and plain(v) then return v end
end
-- Native After is asynchronous and ordinarily returns nil. A rejected
-- or prematurely invoked scheduling attempt owns no future callback.
local function nativeAfter(delay,callback)
    if not (C_Timer and type(C_Timer.After)=="function") then return false end
    local accepted,premature,consumed
    local ok,result=pcall(C_Timer.After,delay,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed then return end
        consumed=true;callback()
    end)
    accepted=ok and not premature and plain(result) and result~=false
    return accepted
end
local function pointAccepted(frame,...)
    local ok,result=pcall(frame.SetPoint,frame,...)
    return ok and plain(result) and result~=false
end
local function field(v,k)
    if plain(v) and type(v)=="table" then local x=v[k]; if plain(x) then return x end end
end
local function clean(s)
    if not plain(s) or type(s)~="string" or #s>160 then return "" end
    return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s*<?%s*",""):gsub("%s*>?%s*$",""):lower())
end
local function textOnly(s)
    if not plain(s) or type(s)~="string" or #s>160 then return "" end
    return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s*<?%s*",""):gsub("%s*>?%s*$",""))
end
local function word(s,key)
    return s:find("%f[%a]"..key.."%f[%A]")~=nil
end
local services
local function serviceNames()
    if services then return services end
    services={}
    local kinds={[1]="flight",[2]="innkeeper",[3]="repair",[4]="class",[5]="profession",[6]="vendor",[8]="bank",[9]="auction",[10]="stable",[11]="weapon",[14]="guildbank",[15]="transmog"}
    for _,rows in pairs(AT.LevelGuideNPCServices or {}) do
        for _,r in ipairs(rows) do
            local kind,name=kinds[r[1]],clean(r[5])
            if kind and name~="" then
                services[name]=services[name] or {}
                services[name][kind]=true
            end
        end
    end
    return services
end
local function classify(title,name,known)
    local roles={}
    local function has(w)return word(title,w)end
    local function context(w)return has(w) or word(name,w)end
    local knownClass=known and known.class
    local knownProf=known and known.profession
    local weapon=has("weapon trainer") or has("weapon master") or known and known.weapon
    if weapon then roles[#roles+1]="weapon" end
    if has("demon trainer") then roles[#roles+1]="demon" end
    local secondary={
        {"stable","stable master","stable keeper"},
        {"flight","flight master","gryphon master","wind rider master","bat handler","hippogryph master"},
        {"guildbank","guild banker","guild bank"}, {"bank","banker"}, {"auction","auctioneer"},
        {"transmog","transmogrifier"}
    }
    for _,row in ipairs(secondary) do
        local match=known and known[row[1]]
        for i=2,#row do if has(row[i]) then match=true;break end end
        if match then roles[#roles+1]=row[1];break end
    end
    local namedFishing=has("fishing instructor") or has("fishing master")
        or has("angling trainer") or has("angling instructor") or has("master fisherman")
    local trainer=has("trainer") or has("master") or namedFishing
    if trainer or knownClass or knownProf then
        local typed
        if namedFishing then roles[#roles+1]="fishing";typed=true end
        if not typed and (not knownProf or knownClass) then
            for _,k in ipairs(classes) do
                if context(k) then roles[#roles+1]=k;typed=true;break end
            end
        end
        if not typed and (not knownClass or knownProf) then
            for _,k in ipairs(professions) do
                if context(k) then roles[#roles+1]=k;typed=true;break end
            end
        end
        if not typed and not weapon and not has("demon trainer") then
            if knownProf or has("profession trainer") then roles[#roles+1]="profession"
            elseif knownClass or has("class trainer") then roles[#roles+1]="class"
            elseif has("trainer") then roles[#roles+1]="profession" end
        end
    end
    local innkeeper=context("innkeeper") or context("inn keeper") or known and known.innkeeper
    if innkeeper then roles[#roles+1]="innkeeper" end
    local reagent=context("reagent") or context("reagents")
    local bullets=context("ammunition") or context("ammo") or context("gunsmith") or context("gun merchant") or context("guns merchant")
    local arrows=context("bowyer") or context("fletcher") or context("arrows") or context("quivers") or has("bow & arrow merchant") or has("bow & gun merchant")
    local repair=context("repair") or context("repairs") or known and known.repair
    local vendor=has("vendor") or has("merchant") or has("supplies") or has("goods") or has("provisions")
        or has("quartermaster") or has("dealer") or has("trader") or has("supplier") or has("salesman") or known and known.vendor
    if reagent then roles[#roles+1]="reagent"
    elseif arrows then roles[#roles+1]="arrows"
    elseif bullets then roles[#roles+1]="ammo"
    elseif has("fishing supplies") or has("fishing supplier") then roles[#roles+1]="fishingsupplies"
    elseif has("fish vendor") or has("fishmonger") or has("fish merchant") then roles[#roles+1]="fishvendor"
    else
        local types={
            {"food","food and drink","food and drinks","food & drink","food & drinks","food vendor","baker","butcher","meat vendor","bread vendor","cheese vendor","fruit vendor","mushroom vendor","food merchant","cookery supplies","cooking supplier","cooking supplies","bread merchant","mushroom merchant"},
            {"drink","drink vendor","beverage vendor","bartender","wine vendor","wine merchant","brewer","waitress","vintner"},
            {"cloth","cloth armor","clothier","robes","cloth armour","cloth & leather armor","light armor","hatter"},
            {"leatherarmor","leather armor","leather armour"},
            {"armor","armor","armorer","armour","armourer","chainmail","mail armor","plate armor","heavy armor","armorsmith","armorcrafter"},
            {"shield","shield","shields","shieldcrafter"},
            {"weapon","weapons","weapon merchant","weapon vendor","weaponsmith","sword merchant","staff merchant","wand merchant","axe merchant","mace merchant","dagger merchant","bow merchant","staff vendor","wand vendor","mace & staff merchant","maces & staves","macecrafter","axecrafter","ranged weapon salesman"},
            {"poison","poison","poisons"}, {"explosives","explosives","fireworks","engineering supplies","engineering supplier","engineering & general goods supplier"},
            {"petgoods","pet supplies","pet vendor","pet merchant","companion vendor","snake vendor","prairie dog vendor"},
            {"mount","mount merchant","mount vendor","horse breeder","ram breeder","saber handler","kodo vendor","wolf breeder","raptor handler"},
            {"bags","bag vendor","bag merchant","bag seller","bagmaker","bags"},
            {"recipes","recipe vendor","recipes","patterns","plans"},
            {"clothgoods","tailoring supplies","cloth supplies","fabric vendor"},
            {"leathergoods","leatherworking supplies","leather supplies","skinning supplies"},
            {"gems","gem vendor","gem merchant","jewelcrafting supplies"},
            {"potions","alchemy supplies","potion vendor","potions"},
            {"herbs","herbalism supplies","herb vendor","herbal supplies","herbalism supplier"},
            {"enchantinggoods","enchanting supplies","enchanting vendor"},
            {"smithgoods","blacksmithing supplies","smithing supplies","blacksmithing supplier","blacksmith"}, {"mininggoods","mining supplies","mining supplier"},
            {"holiday","holiday vendor","festival vendor","festive supplies"},
            {"arcane","arcane goods vendor"}, {"books","book dealer"}, {"tabard","tabard vendor"},
            {"pvp","pvp vendor","honor vendor","arena vendor","battleground quartermaster","supply officer","darkspear raiders quartermaster"},
            {"general","general supplies","general goods","general merchandise"},
            {"trade","trade supplies","trade goods","artisan supplies","crafting supplies","trade supplier","tradesman","tradeswoman","basket weaver","lumberjack"},
        }
        local typed=false
        for _,row in ipairs(types) do
            if not (row[1]=="weapon" and weapon) then
                for i=2,#row do
                    if has(row[i]) then roles[#roles+1]=row[1];typed=true;break end
                end
            end
            if typed then break end
        end
        if not typed and vendor and not repair and not innkeeper then roles[#roles+1]="vendor" end
    end
    if repair then roles[#roles+1]="repair" end
    return roles
end
local function active()
    return AT.db and AT.db.enabled~=false and AT.db.vendorIcons~=false
end
local function compactActive()
    return active() and safe(IsInInstance)~=true
end
local overlays,epochs={},{}
local nameEntries,compactLabels,freeLabels,mutedStock={},{},{},{}
-- Only NQT-owned captions are shifted. Service artwork anchored
-- to them compensates this exact ordinary offset, not native geometry.
local captionHeight=setmetatable({},{__mode="k"})
-- Exact current native NPC health/level leases are independent of the
-- compact caption's font, text geometry and optional vendor classification.
local npcHealth={leases=setmetatable({},{__mode="k"}),hooks=setmetatable({},{__mode="k"}),
    clears=setmetatable({},{__mode="k"}),admissions={},failedProofs=setmetatable({},{__mode="k"})}
function npcHealth.active()
    return AT.db and AT.db.enabled~=false
        and (active() or AT.db.friendlyNames==true) and safe(IsInInstance)==false
end
local eventFrame,pollVisible,watching
local vendorPollRetry
local clickPool,clickElapsed,clickInUse={},0,0
local clickDraft,clickAttempts,clickRetryAt=nil,0,nil
local function rearmClickSetup() clickAttempts,clickRetryAt=0,nil end
local syncClickButtons
local registered={}
local vendorEvents={"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED","PLAYER_ENTERING_WORLD",
    "MERCHANT_SHOW","PLAYER_REGEN_DISABLED","RAID_TARGET_UPDATE","PLAYER_TARGET_CHANGED","UNIT_FACTION",
    "QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_TURNED_IN","QUEST_REMOVED","ZONE_CHANGED_NEW_AREA"}
local vendorEventRetry={}
local function vendorEventState(event)
    if type(eventFrame.IsEventRegistered)~="function" then return nil,false end
    local ok,value=pcall(eventFrame.IsEventRegistered,eventFrame,event)
    if ok and plain(value) and type(value)=="boolean" then return value,true end
    return nil,true
end
local function setVendorEvent(event,want)
    want=not not want
    local state,has=vendorEventState(event)
    if has and state==want or not has and (registered[event]==true)==want then
        registered[event]=want or nil;vendorEventRetry[event]=nil;return
    end
    local now=safe(GetTime)
    local retry=vendorEventRetry[event]
    if retry and retry.want==want and (type(now)~="number" or type(retry.at)~="number" or now<retry.at) then return end
    local method=want and eventFrame.RegisterEvent or eventFrame.UnregisterEvent
    local ok,result=pcall(method,eventFrame,event)
    state,has=vendorEventState(event)
    if has and state==want or not has and ok and plain(result) and result~=false then
        registered[event]=want or nil;vendorEventRetry[event]=nil
    else vendorEventRetry[event]={want=want,at=type(now)=="number" and now+.5 or nil} end
end
local function syncVendorPoll(running)
    if not eventFrame or not pollVisible then return end
    local want=next(overlays)~=nil or next(nameEntries)~=nil or next(compactLabels)~=nil
        or next(mutedStock)~=nil or next(npcHealth.leases)~=nil or (clickInUse>0 and safe(InCombatLockdown)~=true)
    if running and want and watching==true then return end -- current own callback proves delivery
    local expected=want and pollVisible or nil
    local ok,getter=pcall(function()return eventFrame.GetScript end)
    if not ok or not plain(getter) then return end
    if type(getter)=="function" then
        local readable,current=pcall(getter,eventFrame,"OnUpdate")
        if not readable or not plain(current) then return end
        if current==expected then watching=want;vendorPollRetry=nil;return end
    elseif getter~=nil or want==watching then return end
    local now=safe(GetTime)
    local retry=vendorPollRetry
    if retry and retry.want==want and (type(now)~="number"
        or retry.at and retry.start and now>=retry.start and now<retry.at) then return end
    local accepted,result=pcall(eventFrame.SetScript,eventFrame,"OnUpdate",expected)
    local current,readback
    if type(getter)=="function" then
        local read,value=pcall(getter,eventFrame,"OnUpdate")
        if read and plain(value) then current,readback=value,true end
    end
    if accepted and plain(result) and result~=false and
        (readback and current==expected or getter==nil) then
        watching=want;vendorPollRetry=nil
    else
        vendorPollRetry={want=want,start=type(now)=="number" and now or nil,at=type(now)=="number" and now+.5 or nil}
    end
end
local pendingFriend
local friendCursorScope={}
-- The friendly soft cursor can also draw quest art with the interact
-- cursor switched off. Keep the quest-only reconciliation independent
-- from vendor overlays and from the existing CVar leases.
local questCursorReceipts={}
local platerQuestReceipt
local queueQuestCursor
local questCursorHook,questCursorAttempt
local questCursorHooks=setmetatable({},{__mode="kv"})
local questCursorGeneration=0
-- Only the two native soft aliases. A stock driver repaint can have
-- exact current plate ownership through its nameplate token even while
-- the public soft-alias-to-plate lookup has an ordinary nil result.
local stockQuestWitness={}
-- Native nameplate display eligibility is an ordinary, readable context
-- receipt as well as a non-forbidden, non-protected surface.
local function cursorMember(region,key)
    if not plain(region) or type(region)~="table" then return false end
    local ok,value=pcall(function()return region[key]end)
    if ok and plain(value) then return true,value end
    return false
end
local function cursorEditable(region,texture)
    local known,forbidden=cursorMember(region,"IsForbidden")
    if not known or safe(forbidden,region)~=false then return false end
    local contextOK,context=cursorMember(region,"CanBeAccessedInContext")
    if not contextOK or context~=nil and safe(context,region)~=true then return false end
    local protectedOK,protected=cursorMember(region,"IsProtected")
    return protectedOK and (texture and protected==nil or safe(protected,region)==false)
end
local function cursorPlate(unit)
    local get=C_NamePlate and C_NamePlate.GetNamePlateForUnit
    if type(get)~="function" then return nil,false end
    local ok,p=pcall(get,unit,false)
    if not ok or not plain(p) or p~=nil and type(p)~="table" then return nil,false end
    return p,true
end
-- hooksecurefunc may expose a new callable identity on the driver. Trust
-- only the original stock method or the exact secure post-hook installed
-- by this module on that same driver/mixin; reject later replacements.
local function stockCursorMethod(driver,mixin,method)
    if not plain(driver) or not plain(mixin) or not driver or not mixin
        or safe(issecurevariable,driver,method)~=true then return false end
    local original=mixin[method]
    if not plain(original) or type(original)~="function" then return false end
    local current=driver[method]
    if not plain(current) then return false end
    if rawequal(current,original) then return true end
    local h=questCursorHook
    return h and method=="UpdateSoftTargetIconInternal"
        and rawequal(h.driver,driver) and rawequal(h.mixin,mixin)
        and rawequal(h.original,original) and rawequal(h.current,current)
        and type(current)=="function" or false
end
-- Current native plate getter may be ordinarily absent while its
-- exact attached stock child still exposes the current token. Never call
-- a hidden/replaced/failed getter or invoke stock repaint through nil.
local function cursorNativeUnit(plate,driver,base)
    local rootOK,protectedRoot=npcHealth.rootRead(plate)
    if not rootOK or not plain(driver) or not driver
        or not plain(base) or not base or field(plate,"driverFrame")~=driver
        or field(plate,"unitFrameTemplate")~="NamePlateUnitFrameTemplate" then return end
    if protectedRoot and safe(npcHealth.read(plate,"IsVisible"),plate)~=true then return end
    local getKnown,get=cursorMember(plate,"GetUnit")
    local nativeKnown,native=cursorMember(base,"GetUnit")
    if not getKnown or not nativeKnown or type(native)~="function" then return end
    local function token(v)return type(v)=="string" and v:match("^nameplate%d+$")~=nil end
    if get==native then
        local unit=safe(get,plate)
        if not token(unit) then return end
        if protectedRoot then
            -- The accessible protected native base is read-only. Require
            -- its exact ordinary visible stock attachment and raw token;
            -- never infer identity through another renderer or a cold getter.
            local stock=field(plate,"UnitFrame")
            if not cursorEditable(stock) or safe(npcHealth.read(stock,"CanBeAccessedInContext"),stock)~=true
                or safe(npcHealth.read(stock,"GetParent"),stock)~=plate then return end
            local rawOK,raw=cursorMember(plate,"unitToken")
            local childOK,childUnit=cursorMember(stock,"unit")
            if not rawOK or raw~=unit or not childOK or childUnit~=unit
                or safe(issecurevariable,plate,"UnitFrame")~=true
                or not npcHealth.optional(driver,"IsForbidden",false)
                or not npcHealth.optional(driver,"CanBeAccessedInContext",true) then return end
        end
        return unit,true,protectedRoot
    end
    if get~=nil or protectedRoot then return end
    local stock=field(plate,"UnitFrame")
    if not cursorEditable(stock) or safe(stock.GetParent,stock)~=plate then return end
    local childKnown,unit=cursorMember(stock,"unit")
    local rawKnown,raw=cursorMember(plate,"unitToken")
    if childKnown and token(unit) and rawKnown and (raw==nil or raw==unit) then return unit,false end
end
local function questCursorBuild()
    local ok,v,b=pcall(GetBuildInfo or function() end)
    return ok and plain(v) and plain(b) and v=="1.60.1" and tonumber(b)==71619
end
local function watchStockQuestCursor()
    local provider=hooksecurefunc
    if not questCursorBuild() or not AT.db or AT.db.enabled==false
        or not plain(provider) or type(provider)~="function" then return end
    local driver,mixin=NamePlateDriverFrame,NamePlateDriverMixin
    local method="UpdateSoftTargetIconInternal"
    if not plain(driver) or not plain(mixin) or not driver or not mixin
        or safe(InCombatLockdown)~=false then return end
    if questCursorHook then
        local h=questCursorHook
        local current,original=field(driver,method),field(mixin,method)
        -- A native driver can be recreated at a layout/world transition.
        -- A cold or restricted read does NOT retire a good hook. Only
        -- positive identity loss can retire its exact observer receipt;
        -- the existing post-hook becomes inert and is never removed.
        if h.driver==driver and h.mixin==mixin then
            if type(current)~="function" or type(original)~="function"
                or rawequal(h.current,current) and rawequal(h.original,original) then return end
        end
        questCursorHook,questCursorAttempt=nil,nil
        stockQuestWitness={}
    end
    -- A previously observed native driver may return. Reuse its exact
    -- surviving secure post-hook instead of registering it twice.
    local prior=questCursorHooks[driver]
    if prior and prior.accepted and prior.mixin==mixin
        and rawequal(field(driver,method),prior.current) and rawequal(field(mixin,method),prior.original)
        and safe(issecurevariable,driver,method)==true and stockCursorMethod(driver,mixin,"UpdateSoftTargetIcon") then
        questCursorHook,questCursorAttempt=prior,nil
        return
    end
    -- The replacement must independently be the exact secure native
    -- method, not a third-party wrapper or a former driver.
    if not stockCursorMethod(driver,mixin,method)
        or not stockCursorMethod(driver,mixin,"UpdateSoftTargetIcon") then return end
    local original=driver[method]
    local old=questCursorAttempt
    local same=old and old.driver==driver and old.mixin==mixin and old.original==original
        and old.provider==provider and old.generation==questCursorGeneration
    local now=safe(GetTime)
    local timeKnown=type(now)=="number" and now>=0 and now<math.huge
    if same and (old.attempts>=4 or not timeKnown or not old.retryAt or now<old.retryAt) then return end
    local attempts=same and old.attempts+1 or 1
    local receipt={driver=driver,mixin=mixin,original=original,provider=provider,generation=questCursorGeneration,
        attempts=attempts,retryAt=timeKnown and now+2^(attempts-1) or nil}
    questCursorAttempt=receipt
    local ok,result=pcall(provider,driver,method,function(self,plate,_size,enemy,friend,interact)
        -- Stock's direct and bulk repaint routes both call this method.
        -- Observe only, outside the native call stack; no stock call here,
        -- no scan across the nameplate pool, and no duplicate timers.
        if questCursorHook~=receipt or not receipt.accepted
            or self~=driver or NamePlateDriverFrame~=driver or NamePlateDriverMixin~=mixin
            or not AT.db or AT.db.enabled==false or not queueQuestCursor
            or not plain(enemy) or not plain(friend) or not plain(interact)
            or not (enemy==true or friend==true or interact==true)
            or not plain(plate) or not plate or safe(InCombatLockdown)~=false then return end
        local base=NamePlateBaseMixin
        local unit=cursorNativeUnit(plate,driver,base)
        if not unit then return end
        -- Never observe a hostile/unknown unit's cursor. Native enemy
        -- priority also wins over coincident ordinary alias readings.
        if safe(UnitCanAttack,"player",unit)~=false
            or enemy==true and safe(UnitIsUnit,unit,"softenemy")~=false then return end
        local matchFriend=friend==true and safe(UnitIsFriend,"player",unit)==true and safe(UnitIsUnit,unit,"softfriend")==true
        local matchInteract=interact==true and safe(UnitIsUnit,unit,"softinteract")==true
        if not matchFriend and not matchInteract then return end
        local mapped,readable=cursorPlate(unit)
        if not readable or not rawequal(mapped,plate) then return end
        local guid=safe(UnitGUID,unit)
        if type(guid)~="string" then return end
        local function observe(soft,flag)
            if not flag or safe(UnitGUID,soft)~=guid then return false end
            local p,known=cursorPlate(soft)
            if not known or p and not rawequal(p,plate) then return false end
            -- Exact current native frame/token/guid and positive alias
            -- identity, witnessed by stock's actual callback. Unknown or
            -- contradictory alias reads never authorize a different frame.
            stockQuestWitness[soft]={plate=plate,unit=unit,guid=guid,driver=driver,base=base,
                owner=AT.char,db=AT.db}
            return true
        end
        local f=observe("softfriend",matchFriend)
        local i=observe("softinteract",matchInteract)
        if f or i then queueQuestCursor() end
    end)
    local current=driver[method]
    if ok and plain(result) and (result==nil or result==true)
        and plain(current) and type(current)=="function" and safe(issecurevariable,driver,method)==true then
        receipt.current=current;receipt.accepted=true
        questCursorHook=receipt;questCursorAttempt=nil
        questCursorHooks[driver]=receipt
    end
end
local function syncVendorEvents()
    if not eventFrame then return end
    local want=active()
    local health=npcHealth.active()
    local healthEvents={NAME_PLATE_UNIT_ADDED=true,NAME_PLATE_UNIT_REMOVED=true,NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED=true,
        PLAYER_REGEN_DISABLED=true,PLAYER_TARGET_CHANGED=true,ZONE_CHANGED_NEW_AREA=true,UNIT_FACTION=true}
    local d=AT.db
    local pending=next(npcHealth.leases)~=nil or d and (d.vendorWorldCaptionLease or d.vendorNameplateLease or d.duplicateFriendIconLease)
    local cursorWanted=d and d.enabled~=false and questCursorBuild() or next(questCursorReceipts)~=nil or platerQuestReceipt~=nil
    local shared={NAME_PLATE_UNIT_ADDED=true,NAME_PLATE_UNIT_REMOVED=true,QUEST_LOG_UPDATE=true,
        QUEST_ACCEPTED=true,QUEST_TURNED_IN=true,QUEST_REMOVED=true,PLAYER_TARGET_CHANGED=true}
    for _,event in ipairs(vendorEvents) do
        if event=="NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED" then
            setVendorEvent(event,health)
        elseif event~="PLAYER_ENTERING_WORLD" then
            setVendorEvent(event,want or health and healthEvents[event] or cursorWanted and shared[event] or event=="NAME_PLATE_UNIT_REMOVED" and pendingFriend~=nil)
        end
    end
    for _,event in ipairs({"PLAYER_SOFT_INTERACT_CHANGED","PLAYER_SOFT_FRIEND_CHANGED"}) do
        setVendorEvent(event,cursorWanted)
    end
    -- A loot-based turn-in can change native status while the same soft
    -- target remains selected. Watch actual item/quest events only, not
    -- bag contents or game-object discovery.
    for _,event in ipairs({"BAG_UPDATE_DELAYED","QUEST_ITEM_UPDATE","QUEST_WATCH_UPDATE","QUEST_COMPLETE","QUEST_FINISHED"}) do
        setVendorEvent(event,cursorWanted)
    end
    -- The Blizzard secondary interaction icons must be reconciled even
    -- when no vendor overlay is present.
    local get=C_CVar and C_CVar.GetCVar or GetCVar
    local duplicateSupported=false
    if d and (d.enabled~=false or d.duplicateFriendIconLease==true) then
        local value=safe(get,"SoftTargetIconFriend")
        if value=="0" or value=="1" then duplicateSupported=true end
    end
    -- Both cursor reads can be cold at login with vendor overlays off.
    -- Keep the world-entry retry independent of the first read.
    setVendorEvent("PLAYER_ENTERING_WORLD",want or pending or cursorWanted or pendingFriend~=nil or d and d.enabled~=false)
    setVendorEvent("PLAYER_REGEN_ENABLED",want or health or pending or pendingFriend~=nil or duplicateSupported or cursorWanted or clickInUse>0)
    setVendorEvent("CVAR_UPDATE",duplicateSupported or pendingFriend~=nil or cursorWanted)
end
local cvarKeys={"nameplateShowFriendlyNpcs","nameplateShowFriends"}
-- These are the game-world friendly/interactive captions, separate from
-- the Lua nameplate font strings. Do not change the all-NPC, hostile,
-- quest-circle or player name switches.
local worldCaptionKeys={"UnitNameFriendlySpecialNPCName"}
local worldOwned={}
local ownedKeys,applying={},false
local function replaceWorldCaptions()
    local get=C_CVar and C_CVar.GetCVar or GetCVar
    return compactActive() and AT.db.vendorIconsExpandNPCs==true
        and safe(get,"nameplateShowFriendlyNpcs")=="1"
end
-- Changing the interaction CVar updates Blizzard's value cache, but
-- does not repaint an existing cursor until the next soft-target event.
-- Ask the stock driver to re-evaluate that one NPC after the cache settles.
-- Leave friend/enemy selection and the actual texture entirely to Blizzard.
local function cancelInteraction(receipt)
    if not receipt or pendingFriend==receipt then pendingFriend=nil end
end
local function refreshInteraction(value,key)
    if key~="SoftTargetIconFriend" then return end
    local friend,soft=true,"softfriend"
    pendingFriend=nil
    local function pending() return pendingFriend end
    if friend and safe(field(InputUtil,"IsGamepadUIEnabled"))~=false then return end
    if safe(UnitCanAttack,"player",soft)~=false or safe(UnitIsFriend,"player",soft)~=true then return end
    local guid=safe(UnitGUID,soft)
    if type(guid)~="string" or not guid:match("^Creature%-") and not guid:match("^Player%-") or not (C_Timer and type(C_Timer.After)=="function") then return end
    local plate=safe(C_NamePlate.GetNamePlateForUnit,soft,false)
    if not plate or safe(npcHealth.read(plate,"IsForbidden"),plate)~=false then return end
    local frame=field(plate,"UnitFrame")
    local target=field(frame,"SoftTargetFrame")
    local icon=field(target,"Icon")
    local driver,mixin,baseMixin=NamePlateDriverFrame,NamePlateDriverMixin,NamePlateBaseMixin
    local unit=baseMixin and plate.GetUnit==baseMixin.GetUnit and safe(plate.GetUnit,plate)
    if not (frame and target and icon and driver and mixin and type(unit)=="string"
        and unit:match("^nameplate%d+$") and safe(UnitGUID,unit)==guid
        and safe(UnitIsUnit,unit,soft)==true and safe(C_NamePlate.GetNamePlateForUnit,unit,false)==plate) then return end
    local receipt={value=value,unit=unit,db=AT.db,owner=AT.char,attempts=0}
    pendingFriend=receipt
    -- One exact pending native repaint is not another setting change.
    -- Carry it through a short cache-settle delay or the next regen.
    setVendorEvent("NAME_PLATE_UNIT_REMOVED",true)
    setVendorEvent("PLAYER_ENTERING_WORLD",true)
    setVendorEvent("PLAYER_REGEN_ENABLED",true)
    local function finish()
        if pending()==receipt then
            cancelInteraction(receipt);syncVendorEvents()
        end
    end
    local run
    local function repaint()
        if pending()~=receipt then return end
        if friend and safe(field(InputUtil,"IsGamepadUIEnabled"))~=false then return finish() end
        if receipt.db~=AT.db or receipt.owner~=AT.char or safe(UnitGUID,soft)~=guid
            or safe(C_NamePlate.GetNamePlateForUnit,soft,false)~=plate
            or safe(C_CVar and C_CVar.GetCVar or GetCVar,key)~=value then return finish() end
        local state=safe(InCombatLockdown)
        if state==true then receipt.paused=true;return end
        if state~=false then return finish() end
        receipt.paused=nil
        local function editable(f)
            return f and (not friend or cursorEditable(f)) and safe(f.IsForbidden,f)==false and safe(f.IsProtected,f)==false
        end
        if driver~=NamePlateDriverFrame or mixin~=NamePlateDriverMixin or baseMixin~=NamePlateBaseMixin
            or not editable(plate) or plate.driverFrame~=driver or plate.unitFrameTemplate~="NamePlateUnitFrameTemplate"
            or plate.GetUnit~=baseMixin.GetUnit or field(plate,"UnitFrame")~=frame
            or not editable(frame) or safe(frame.GetParent,frame)~=plate then return finish() end
        if safe(plate.GetUnit,plate)~=unit or safe(UnitGUID,unit)~=guid
            or safe(UnitIsUnit,unit,soft)~=true or safe(C_NamePlate.GetNamePlateForUnit,unit,false)~=plate
            or safe(UnitCanAttack,"player",unit)~=false or safe(UnitIsFriend,"player",unit)~=true
            or safe(UnitIsUnit,unit,"softenemy")~=false then return finish() end
        if friend and not cursorEditable(icon,true) or field(frame,"SoftTargetFrame")~=target or not editable(target) or safe(target.GetParent,target)~=frame
            or field(target,"Icon")~=icon or safe(icon.GetParent,icon)~=target or safe(icon.GetObjectType,icon)~="Texture"
            or safe(issecurevariable,frame,"SoftTargetFrame")~=true or safe(issecurevariable,target,"Icon")~=true then return finish() end
        for _,method in ipairs({"UpdateSoftTargetIcon","UpdateSoftTargetIconInternal"}) do
            if not stockCursorMethod(driver,mixin,method) then return finish() end
        end
        local cached=safe(CVarCallbackRegistry and CVarCallbackRegistry.GetCVarValue,CVarCallbackRegistry,key)
        if cached~=value then
            -- A readable opposing value is positive proof of a cache
            -- delay, not a missing/secret API or a new user preference.
            if (cached=="0" or cached=="1") and receipt.attempts<2 then
                receipt.attempts=receipt.attempts+1
                if not nativeAfter(receipt.attempts==1 and .05 or .2,run) then finish() end
                return
            end
            return finish()
        end
        finish()
        safe(driver.UpdateSoftTargetIcon,driver,plate)
    end
    run=function()
        if pending()==receipt and not pcall(repaint) then finish() end
    end
    receipt.repaint=run
    if not nativeAfter(0,run) then finish() end
end
local function syncAvailability()
    local db=AT.db
    if not db or applying or safe(InCombatLockdown)~=false then return end
    local native
    if not plain(C_CVar) then return end
    if C_CVar~=nil then
        if type(C_CVar)~="table" then return  end
        local ok,value=pcall(function()return C_CVar.SetCVar end)
        if not ok or not plain(value) or value~=nil and type(value)~="function" then return  end
        native=value
    end
    local current=type(native)=="function"
    local set=current and native or SetCVar
    local get=C_CVar and C_CVar.GetCVar or GetCVar
    if not get or not plain(set) or type(set)~="function" then return end
    local function apply(key,target)
        if safe(InCombatLockdown)~=false then return false end
        local ok,result=pcall(set,key,target)
        -- Native C_CVar.SetCVar returns a non-nullable success boolean;
        -- only the legacy global setter may use a void accepted receipt.
        return ok and plain(result) and (current and result==true or not current and result~=false)
            and safe(get,key)==target
    end
    local want=active() and db.vendorIconsExpandNPCs==true and safe(IsInInstance)~=true
    local lease=type(db.vendorNameplateLease)=="table" and db.vendorNameplateLease or {}
    applying=true
    -- Normal native soft-friend cursor preference, distinct from the
    -- engine quest effects and the nameplate allocation used by Gatherer.
    -- Own only an actual 1->0 setting change in explicitly enabled
    -- nameplate mode; a later deliberate/native change yields this scope.
    local friendKey="SoftTargetIconFriend"
    local gamepad=safe(field(InputUtil,"IsGamepadUIEnabled"))
    local friendWant=questCursorBuild() and db.enabled~=false
        and (active() or db.friendlyNames==true or db.friendlyBars==true) and gamepad==false
    -- Unknown accessibility state: retain ownership receipts, no writes.
    if gamepad==false or gamepad==true then
        if friendCursorScope.db~=db or friendCursorScope.want~=friendWant then
            friendCursorScope={db=db,want=friendWant}
        end
        local value=safe(get,friendKey)
        if value=="0" or value=="1" then
            if friendWant then
                if not friendCursorScope.seen then
                    friendCursorScope.seen=true
                    -- A prior session's receipt is not a live ownership claim
                    -- if the native option has independently returned to 1.
                    if value=="1" then db.duplicateFriendIconLease=nil end
                    friendCursorScope.expectedZero=value=="0"
                elseif friendCursorScope.expectedZero and value=="1" then
                    db.duplicateFriendIconLease=nil
                    friendCursorScope.yielded=true
                    if pendingFriend then cancelInteraction(pendingFriend) end
                end
                if not friendCursorScope.yielded and value=="1" and apply(friendKey,"0") then
                    db.duplicateFriendIconLease=true
                    friendCursorScope.expectedZero=true
                    safe(refreshInteraction,"0",friendKey)
                end
            elseif db.duplicateFriendIconLease==true then
                if value=="1" then db.duplicateFriendIconLease=nil
                elseif apply(friendKey,"1") then
                    db.duplicateFriendIconLease=nil
                    safe(refreshInteraction,"1",friendKey)
                end
            end
        end
    end
    for _,key in ipairs(cvarKeys) do
        local value=safe(get,key)
        -- Vendor icons do not own the global friendly player-nameplate switch.
        -- Migrate the old lease without disturbing Friendly Names or Bars.
        local manage=want and key=="nameplateShowFriendlyNpcs"
        if key=="nameplateShowFriends" and lease[key]==true and value=="1"
            and db.enabled~=false and (db.friendlyNames==true or db.friendlyBars==true) then
            db.friendlyDisplayLease=true
            lease[key]=nil
        end
        if lease[key]==true then
            if value=="0" then lease[key]=nil
            elseif value=="1" and not manage then
                if apply(key,"0") then lease[key]=nil end
            end
        end
        if manage and value=="0" and not ownedKeys[key] then
            if apply(key,"1") then lease[key]=true;ownedKeys[key]=true end
        end
    end
    if not want then ownedKeys={} end
    db.vendorNameplateLease=next(lease) and lease or nil
    local replace=replaceWorldCaptions()
    local captions=type(db.vendorWorldCaptionLease)=="table" and db.vendorWorldCaptionLease or {}
    for _,key in ipairs(worldCaptionKeys) do
        local value=safe(get,key)
        if captions[key]==true then
            if value=="1" then
                captions[key]=nil
                worldOwned[key]=true -- the player or another addon took ownership
            elseif value=="0" and not replace then
                if apply(key,"1") then captions[key]=nil end
            end
        end
        if replace and value=="1" and not worldOwned[key] then
            if apply(key,"0") then captions[key],worldOwned[key]=true,true end
        end
    end
    if not replace then worldOwned={} end
    db.vendorWorldCaptionLease=next(captions) and captions or nil
    applying=false
end

local function clear(token)
    epochs[token]=(epochs[token] or 0)+1
    npcHealth.admissions[token]=nil
    nameEntries[token]=nil
    if npcHealth.releaseToken then npcHealth.releaseToken(token) end
    local old=overlays[token]
    if old then
        overlays[token]=nil
        if old.token==token then
            old.token,old.nameRegion,old.identityWait=nil,nil,nil
            old.frame:Hide()
        end
    end
    syncVendorPoll()
end
local function tokenOK(token)
    return plain(token) and type(token)=="string" and token:match("^nameplate%d+$")~=nil
end
-- Current stock native frames have a precise driver, template and
-- authoritative NamePlateBaseMixin.GetUnit. The old public-field fallback
-- is retained only for ordinary legacy/custom plate layouts. It cannot
-- override a restricted, replaced, cold or contradictory stock binding.
local function stockBindingState(plate,token)
    local driver,base=NamePlateDriverFrame,NamePlateBaseMixin
    if not plain(driver) then return nil,true end
    if not driver then return true,false end
    local function ordinaryField(o,k)
        if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return nil,false end
        local ok,v=pcall(function()return o[k]end)
        if not ok or not plain(v) then return nil,false end
        return v,true
    end
    local owner,known=ordinaryField(plate,"driverFrame")
    local template,readable=ordinaryField(plate,"unitFrameTemplate")
    if not known or not readable then return nil,true end
    if owner~=driver and template~="NamePlateUnitFrameTemplate" then return true,false end
    if owner~=driver or template~="NamePlateUnitFrameTemplate" or not plain(base) or not base then return nil,true end
    local getter,ok=ordinaryField(plate,"GetUnit")
    local original,stockOK=ordinaryField(base,"GetUnit")
    if not ok or not stockOK or type(original)~="function" then return nil,true end
    if getter==nil then
        -- Ordinary method absence is distinct from a failing method
        -- result. An actual attached native stock child can positively
        -- expose its own exact current unit, never a retained field alone.
        local child,knownChild=ordinaryField(plate,"UnitFrame")
        local parent,parentOK=ordinaryField(child,"GetParent")
        local childUnit,unitOK=ordinaryField(child,"unit")
        if knownChild and parentOK and type(parent)=="function"
            and safe(parent,child)==plate and unitOK and tokenOK(childUnit) then
            return childUnit==token,true,childUnit
        end
        return nil,true
    end
    if getter~=original then return nil,true end
    local unit=safe(getter,plate)
    if not tokenOK(unit) then return nil,true end
    return unit==token,true,unit
end
local function isNPC(token)
    local function yes(v)return v==true or v==1 end
    local attack=safe(UnitCanAttack,"player",token)
    local reaction=safe(UnitReaction,token,"player")
    if attack~=false and attack~=0 or not yes(safe(UnitExists,token))
        or safe(UnitIsPlayer,token)~=false or safe(UnitPlayerControlled,token)~=false
        or yes(safe(UnitIsDeadOrGhost,token)) or yes(safe(UnitIsDead,token)) then return false end
    if type(reaction)=="number" and reaction<4 then return false end
    if safe(UnitIsFriend,"player",token)~=true and not (type(reaction)=="number" and reaction>=4) then return false end
    local g=safe(UnitGUID,token)
    return type(g)=="string" and (g:match("^Creature%-") or g:match("^Vehicle%-")),g
end
local function displayedTitle(frame,name)
    if not plain(frame) or not frame then return "" end
    local n=frame.ActorNameSpecial
    local shownName=plain(n) and n and clean(safe(n.GetText,n)) or ""
    if shownName~="" and name~="" and shownName~=name then return "" end
    local label=frame.ActorTitleSpecial
    if not plain(label) or not label or safe(label.IsShown,label)~=true then return "" end
    return textOnly(safe(label.GetText,label))
end
local function creatureID(guid)
    return plain(guid) and type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
local seenMerchants,merchantOrder={},{}
local function withMerchantRole(roles,repair)
    for _,role in ipairs(roles) do if role=="repair" then return roles end end
    if repair then roles[#roles+1]="repair"
    elseif #roles==0 then roles[1]="vendor" end
    return roles
end
local specialistTown,townProfessions
local function verifiedTownSpecialty(id,allowed)
    if not id then return end
    if not specialistTown then
        specialistTown,townProfessions={},{}
        for _,r in ipairs(AT.TownServiceData or {}) do
            local role=r.role
            if role=="profession" then
                role=clean(r.group)
                if professionKinds[role] and r.id then
                    local records=townProfessions[r.id] or {}
                    records[#records+1]={role,r.faction}
                    townProfessions[r.id]=records
                end
            end
            if role=="vendor" and r.group=="Recipes and Spices" then role="recipes" end
            if role=="portal" or role=="pet" or role=="riding" or role=="cooking" or role=="recipes" then
                specialistTown[r.id]={role,r.faction}
            end
        end
    end
    local profession
    for _,r in ipairs(townProfessions[id] or {}) do
        if allowed(r[2]) then
            if profession and profession~=r[1] then profession=nil;break end
            profession=r[1]
        end
    end
    local r=specialistTown[id]
    return r and allowed(r[2]) and r[1],profession
end
local function matchRole(token,plate,guid)
    local tooltip=C_TooltipInfo
    local offset=safe(C_CVar and C_CVar.GetCVar or GetCVar,"colorblindMode")
    local index=tonumber(offset)==1 and 3 or 2
    local data=safe(tooltip and tooltip.GetUnit,token)
    local lines=field(data,"lines")
    local first=field(field(lines,1),"leftText")
    local name=clean(safe(UnitName,token))
    if name=="" then name=clean(first) end
    local known=name~="" and serviceNames()[name]
    local function title(v)
        v=clean(v)
        if v==name or v:find("^level%s") or v:find("^quest:") then return "" end
        return v
    end
    local visibleName=textOnly(safe(UnitName,token))
    if visibleName=="" then visibleName=textOnly(first) end
    local shownTitle=field(field(lines,index),"leftText")
    local subtitle=title(shownTitle)
    if subtitle=="" and guid and tooltip and tooltip.GetHyperlink then
        local hit=safe(tooltip.GetHyperlink,"unit:"..guid)
        shownTitle=field(field(field(hit,"lines"),index),"leftText")
        subtitle=title(shownTitle)
    end
    if subtitle=="" then
        for _,f in ipairs({plate,plate.unitFramePlater or plate,plate.UnitFrame or plate}) do
            shownTitle=displayedTitle(f,name)
            subtitle=title(shownTitle)
            if subtitle~="" then break end
        end
    end
    local visibleTitle=subtitle~="" and textOnly(shownTitle) or ""
    local id=creatureID(guid)
    local witnessed=id and seenMerchants[id]
    local catalog=AT.NQTDB and AT.NQTDB.VerifiedVendorServices
    local verified=id and catalog and catalog[id]
    local faction
    if id then faction=safe(UnitFactionGroup,"player") end
    if visibleName=="" and verified then visibleName=textOnly(verified[1]) end
    if visibleTitle=="" and verified then visibleTitle=textOnly(verified[2]) end
    local trainers=AT.NQTDB and AT.NQTDB.VerifiedTrainerServices
    local trainer=id and trainers and trainers[id]
    local function allowed(side)
        return side==0 or side==1 and faction=="Alliance" or side==2 and faction=="Horde"
    end
    local specialty,profession=verifiedTownSpecialty(id,allowed)
    local function withLabels(roles)
        if profession then
            -- Town trainer identity is independent of a vendor record and
            -- remains usable even if the client does not expose a subtitle.
            for i=#roles,1,-1 do
                if roles[i]==profession or roles[i]=="profession" then table.remove(roles,i) end
            end
            table.insert(roles,1,profession)
        end
        return roles,visibleName,visibleTitle
    end
    if trainer and allowed(trainer[3]) and art[trainer[2]] then
        local role=profession or specialty or trainer[2]
        if role=="class" or role=="profession" then
            -- An exact open trainer window supplies the service kind even
            -- when the source export lacks the specialty. Honor a live
            -- class/profession subtitle when available.
            local candidates=role=="class" and classes or professions
            for _,specific in ipairs(candidates) do
                if word(subtitle,specific) then role=specific;break end
            end
        end
        local roles={role}
        if witnessed or verified and allowed(verified[3]) then
            roles[2]=(witnessed and witnessed.repair or verified and verified[4]) and "repair" or "vendor"
        end
        if visibleName=="" then visibleName=textOnly(trainer[1]) end
        return withLabels(roles)
    elseif trainer and (faction=="Alliance" or faction=="Horde") then
        return {}
    end
    local catalogInn=verified and (word(clean(verified[2]),"innkeeper") or word(clean(verified[1]),"innkeeper"))
    local function ensureInn(roles)
        if catalogInn and allowed(verified[3]) then
            for _,role in ipairs(roles) do if role=="innkeeper" then return roles end end
            table.insert(roles,1,"innkeeper")
        end
        return roles
    end
    if witnessed then
        local roles=ensureInn(classify(subtitle,name,known))
        local catalogVendor=verified and allowed(verified[3]) and verified
        if #roles==0 and catalogVendor then
            roles=classify(clean(catalogVendor[2]),clean(catalogVendor[1]),{vendor=true,repair=catalogVendor[4]})
        end
        return withLabels(withMerchantRole(roles,witnessed.repair or catalogVendor and catalogVendor[4]))
    end
    if verified then
        if allowed(verified[3]) then
            -- A discovered merchant ID works even when tooltip title/name data
            -- is unavailable. Classes/subtypes still use real service titles.
            local roles=ensureInn(classify(subtitle,name,nil))
            if #roles==0 or (#roles==1 and roles[1]=="vendor") then
                roles=classify(clean(verified[2]),clean(verified[1]),{vendor=true,repair=verified[4]})
            end
            if #roles==0 then roles[1]=specialty or "vendor"
            elseif #roles==1 and roles[1]=="vendor" and specialty then roles[1]=specialty end
            if verified[4] then
                local shown=false
                for _,role in ipairs(roles) do if role=="repair" then shown=true;break end end
                if not shown then roles[#roles+1]="repair" end
            end
            return withLabels(roles)
        elseif faction=="Alliance" or faction=="Horde" then return {} end
    end
    return withLabels(classify(subtitle,name,known))
end
local plateCache=setmetatable({},{__mode="k"})
local function frameFor(plate)
    local existing=plateCache[plate]
    if existing then return existing end
    local f=CreateFrame("Frame",nil,UIParent)
    f:EnableMouse(false)
    if f.SetFrameStrata then f:SetFrameStrata("MEDIUM") end
    f:SetFrameLevel(6)
    f:Hide()
    local icons={}
    for i=1,3 do
        local border=f:CreateTexture(nil,"BACKGROUND")
        border:SetColorTexture(.12,.075,.02,.94)
        local icon=f:CreateTexture(nil,"ARTWORK")
        local anchored=pointAccepted(icon,"CENTER",border)
        icon:SetTexCoord(.07,.93,.07,.93)
        icons[i]={border=border,icon=icon,anchored=anchored}
    end
    local item={frame=f,icons=icons,plate=plate}
    plateCache[plate]=item
    return item
end
local function number(v,low,high,default)
    if not plain(v) or type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return default end
    return math.max(low,math.min(high,math.floor(v+.5)))
end
local function npcNameHeight()
    return number(AT.db and AT.db.friendlyNPCNameHeight,-60,60,0)
end
local questMarkers
-- Asset names from Blizzard's current cursor/quest art paths (community
-- listfile, verified through native GetFileIDFromPath where available).
-- Only exact quest-status art: never generic quest objective, loot, or
-- service icons. Recognize yellow/gray, repeatable, campaign and turn-in.
local questAssets={
    quest=true,questrepeatable=true,questturnin=true,
    unablequest=true,unablequestrepeatable=true,unablequestturnin=true,
    availablequesticon=true,activequesticon=true,incompletequesticon=true,
    dailyquesticon=true,dailyactivequesticon=true,activelegendaryquesticon=true,availablelegendaryquesticon=true,
    campaignactivequesticon=true,campaignavailablequesticon=true,campaignincompletequesticon=true,
}
local questFileIDs={
    [131030]=true,[131031]=true,[131032]=true,[131057]=true,[131058]=true,[131059]=true,
    [132048]=true,[132049]=true,[365195]=true,[368364]=true,[368577]=true,[646979]=true,[646980]=true,
    [3532316]=true,[3532317]=true,[3532318]=true,
    [4624272]=true,[4675649]=true,[4675651]=true,[4675652]=true,
    [4675701]=true,[4675703]=true,[4675704]=true,[5148916]=true,
    [5201666]=true,[5376505]=true,[5376508]=true,[6009167]=true,[6074836]=true,
    [6074839]=true,[6074842]=true,[6074857]=true,[6074860]=true,[6074863]=true,
}
local function statusArt(v)
    if not plain(v) then return false end
    if type(v)=="number" then
        if questFileIDs[v] then return true end
        v=safe(C_Texture and C_Texture.GetFilenameFromFileDataID,v)
    end
    if type(v)~="string" or #v>200 then return false end
    local full=v:lower():gsub("\\","/")
    local k=full:match("([^/]+)$")
    if not k then return false end
    if k:match("%.dds$") then
        local cue=k:gsub("%.dds$","")
        if not questAssets[cue] or full~="interface/cursor/"..k
            and full~="interface/gossipframe/"..k then return false end
        k=cue
    else k=k:gsub("%.blp$","") end
    if questAssets[k] then return true end
    -- Standard native atlases for available, turn-in and incomplete status.
    if k:match("^quest%-available") or k:match("^quest%-turnin") or k:match("^quest%-complete")
        or k:match("^quest%-incomplete") or k:match("^quest%-inprogress")
        or k:match("^quest%-[%a]+%-available") or k:match("^quest%-[%a]+%-turnin")
        or k:match("^quest%-[%a]+%-incomplete") then return true end
    if k:match("^cursor_crosshair_") then
        local cue=k:gsub("^cursor_crosshair_",""):gsub("_%d+$","")
        if questAssets[cue] then return true end
    end
    local prefix=k:match("^ui([%a]*quest)cursor2x$") or k:match("^ui([%a]*quest)crosshair2x$")
    return prefix=="quest" or prefix=="campaignquest" or prefix=="legendaryquest" or prefix=="importantquest"
        or prefix=="wrapperquest" or prefix=="repeatablequest" or prefix=="recurringquest"
end
-- Exact verified file IDs (wowdev verified listfile release
-- 202612270038, SHA256 47e51884393631ce03a2ed4a019ab5ccc9ef17bce3bce962f24d0835926e75cb).
-- These are the existing six cursor kinds and their native crosshairs;
-- a nullable reverse lookup may be supplemented only by a current
-- positive forward native path-to-the-same-ID receipt.
local stockQuestPaths={
    [131030]="interface/cursor/quest.blp",
    [131031]="interface/cursor/questrepeatable.blp",
    [131032]="interface/cursor/questturnin.blp",
    [131057]="interface/cursor/unablequest.blp",
    [131058]="interface/cursor/unablequestrepeatable.blp",
    [131059]="interface/cursor/unablequestturnin.blp",
    [4675649]="interface/cursor/crosshair/quest.blp",
    [4675651]="interface/cursor/crosshair/questrepeatable.blp",
    [4675652]="interface/cursor/crosshair/questturnin.blp",
    [4675701]="interface/cursor/crosshair/unablequest.blp",
    [4675703]="interface/cursor/crosshair/unablequestrepeatable.blp",
    [4675704]="interface/cursor/crosshair/unablequestturnin.blp",
}
local function resolvedQuestPath(id)
    if not plain(id) or type(id)~="number" then return end
    if not plain(C_Texture) or C_Texture~=nil and type(C_Texture)~="table" then return end
    local known,reverse=pcall(function()return C_Texture and C_Texture.GetFilenameFromFileDataID end)
    if not known or not plain(reverse) or reverse~=nil and type(reverse)~="function" then return end
    if reverse then
        local ok,value=pcall(reverse,id)
        if not ok or not plain(value) then return end
        if type(value)=="string" and value~="" then
            local placeholder=value:lower():match("^filedata%s+id%s+(%d+)$")
            if not placeholder or tonumber(placeholder)~=id then return value end
        elseif value~=nil and value~="" then return end
    end
    local path=stockQuestPaths[id]
    local forward=GetFileIDFromPath
    if not path or not plain(forward) or type(forward)~="function" then return end
    local nativePath=path:gsub("/","\\")
    local ok,value=pcall(forward,nativePath)
    if not ok or not plain(value) then return end
    if value==id then return path end
    if value~=nil and value~=0 then return end
    local stem=path:gsub("%.blp$",""):gsub("/","\\")
    local got,other=pcall(forward,stem)
    if got and plain(other) and other==id then return path end
end
-- Optional finer distinction for already-recognized art. A native
-- available ! and an active/ready ? are different kinds; don't suppress
-- one merely because the other is visible or returned by the probe.
local function statusKind(v)
    if type(v)=="number" then return end
    if type(v)~="string" then return end
    local k=v:lower():gsub("\\","/"):match("([^/]+)$")
    if not k then return end
    k=k:gsub("%.blp$",""):gsub("%.dds$","")
    local cue=k:match("^cursor_crosshair_(.-)_%d+$") or k:match("^cursor_crosshair_(.+)$") or k
    if cue=="quest" or cue=="questrepeatable" or cue=="unablequest" or cue=="unablequestrepeatable"
        or cue:find("available",1,true) and not cue:find("unavailable",1,true)
        or cue=="dailyquesticon" then return "available" end
    if cue=="questturnin" or cue=="unablequestturnin" or cue:find("turnin",1,true)
        or cue:find("activequesticon",1,true) or cue:find("activelegendaryquesticon",1,true)
        or cue:find("complete",1,true) or cue:find("inprogress",1,true) then return "turn-in" end
end
-- A separate status texture can authorize hiding a stock cursor only
-- while its native drawing state is positively readable. An unavailable
-- native alpha is not a positive alpha and a shown region need not be
-- visible. Do not borrow proof from a restricted parent or region.
local function artMember(region,key)
    if not plain(region) or type(region)~="table" then return false end
    local ok,value=pcall(function()return region[key]end)
    if ok and plain(value) then return true,value end
    return false
end
local function artReadable(region)
    local ok,forbidden=artMember(region,"IsForbidden")
    if not ok or safe(forbidden,region)~=false then return false end
    local contextOK,context=artMember(region,"CanBeAccessedInContext")
    return contextOK and (context==nil or safe(context,region)==true)
end
local function nativeQuestArtSource(v,kind)
    if type(v)~="string" or not kind then return false end
    local path=v:lower():gsub("\\","/")
    -- Recognize only a stock cursor/GossipFrame path or ordinary native
    -- atlas for the newly expanded lanes, never an addon filename that
    -- happens to end in QuestTurnIn.
    if path:find("/",1,true) then
        if path:match("^interface/cursor/[^/]+$") or path:match("^interface/gossipframe/[^/]+$") then return true end
        local crosshair=path:match("^interface/cursor/crosshair/([^/]+)$")
        if crosshair then
            crosshair=crosshair:gsub("%.blp$","")
            return crosshair=="quest" or crosshair=="questrepeatable" or crosshair=="questturnin"
                or crosshair=="unablequest" or crosshair=="unablequestrepeatable" or crosshair=="unablequestturnin"
        end
        return false
    end
    return path:match("^quest%-")~=nil or path:match("^cursor_crosshair_")~=nil
end
local function readArt(icon,strict)
    if not artReadable(icon) then return false end
    -- Read only ordinary native artwork; no mutation of any stock region.
    for _,key in ipairs({"GetAtlas","GetTexture","GetTextureFileID","GetTextureFilePath"}) do
        local readable,method=artMember(icon,key)
        if not readable then return false end
        if method~=nil then
            if type(method)~="function" then return false end
            local ok,v=pcall(method,icon)
            if not ok or not plain(v) then return false end
            if statusArt(v) then
                if type(v)=="string" and v:lower():gsub("\\","/"):match("^interface/addons/") then return false end
                local semantic=v
                if type(v)=="number" then semantic=resolvedQuestPath(v) end
                local kind=statusKind(semantic)
                if strict and not nativeQuestArtSource(semantic,kind) then return false end
                return true,kind
            end
        end
    end
    return false
end
local function positiveArtAlpha(value)
    return plain(value) and type(value)=="number" and value>0 and value<=1
end
local function readableLootCursor(icon)
    if not artReadable(icon) then return false end
    local loot={lootall=true,pickup=true}
    local found=false
    for _,key in ipairs({"GetAtlas","GetTexture","GetTextureFileID","GetTextureFilePath"}) do
        local known,method=artMember(icon,key)
        if not known then return false end
        if method~=nil then
            if type(method)~="function" then return false end
            local ok,value=pcall(method,icon)
            if not ok or not plain(value) then return false end
            if type(value)=="number" then value=safe(C_Texture and C_Texture.GetFilenameFromFileDataID,value) end
            if type(value)=="string" then
                local path=value:lower():gsub("\\","/")
                local k=path:match("^interface/cursor/([^/]+)$")
                if k then k=k:gsub("%.blp$",""):gsub("%.dds$","")
                else k=path:match("^cursor_crosshair_(.-)_%d+$") or path:match("^cursor_crosshair_(.+)$") end
                if loot[k] then found=true end
            end
        end
    end
    return found
end
local function shownQuestArt(icon,strict)
    if not artReadable(icon) then return false end
    local visibleOK,visible=artMember(icon,"IsVisible")
    local alphaOK,alpha=artMember(icon,"GetAlpha")
    if not visibleOK or safe(visible,icon)~=true or not alphaOK then return false end
    local opacity=safe(alpha,icon)
    if not positiveArtAlpha(opacity) then return false,nil,opacity==0 end
    local effectiveOK,effective=artMember(icon,"GetEffectiveAlpha")
    if not effectiveOK then return false end
    if effective~=nil then
        opacity=safe(effective,icon)
        if not positiveArtAlpha(opacity) then return false,nil,opacity==0 end
    else
        -- GetEffectiveAlpha belongs to the current SimpleFrame API;
        -- an actual native Texture may only expose GetAlpha. In that case
        -- require a readable ignore-parent flag or its exact parent's
        -- positive effective alpha. A present but failed getter never
        -- falls back to this independent native contract.
        local ignoreOK,ignore=artMember(icon,"IsIgnoringParentAlpha")
        local ignoring=ignoreOK and safe(ignore,icon)
        if type(ignoring)~="boolean" then return false end
        if not ignoring then
            local parentOK,parent=artMember(icon,"GetParent")
            local parentFrame=parentOK and safe(parent,icon)
            if not artReadable(parentFrame) then return false end
            local parentAlphaOK,parentAlpha=artMember(parentFrame,"GetEffectiveAlpha")
            if not parentAlphaOK then return false end
            opacity=safe(parentAlpha,parentFrame)
            if not positiveArtAlpha(opacity) then return false,nil,opacity==0 end
        end
    end
    return readArt(icon,strict)
end
local function liveQuestMarker(plate,excludedCursor,expectedKind,strict,allKinds)
    local conflict,matched=false,false
    local function visible(icon)
        if not plain(icon) or rawequal(icon,excludedCursor) then return false end
        local shown,kind=shownQuestArt(icon,strict)
        if shown and expectedKind and (strict or kind) and kind~=expectedKind then conflict=true;return false end
        return shown
    end
    for _,owner in ipairs({plate,field(plate,"UnitFrame") or plate,field(plate,"unitFramePlater") or plate,
        field(plate,"unitFrame") or plate}) do
        for _,key in ipairs({"QuestIcon","questIcon","QuestMarker","questMarker","QuestIndicator","questIndicator",
            "QuestMark","questMark","QuestStatusIcon","questStatusIcon"}) do
            local icon=field(owner,key)
            if visible(icon) then
                if not allKinds then return true end
                matched=true
            end
            if plain(icon) and type(icon)=="table" and not rawequal(icon,excludedCursor) then
                if visible(field(icon,"Icon")) then
                    if not allKinds then return true end
                    matched=true
                end
                if visible(field(icon,"Texture")) then
                    if not allKinds then return true end
                    matched=true
                end
            end
        end
        -- Native SoftTargetFrame.Icon is an exposed status cursor, not the
        -- engine-rendered main mark. Read it for vendor placement only.
        local target=field(owner,"SoftTargetFrame")
        if not excludedCursor and target and visible(field(target,"Icon")) then
            if not allKinds then return true end
            matched=true
        end
    end
    return matched,conflict
end
local questProbe
local function resetQuestProbe()
    local ok,setter=pcall(function()return questProbe.SetTexture end)
    if not ok or not plain(setter) or type(setter)~="function" then return false end
    local cleared,result=pcall(setter,questProbe,nil)
    if not cleared or not plain(result) or result~=nil and result~=true and result~=1 then return false end
    -- Current native SetTexture success is not by itself a fresh cursor.
    -- Prove all ordinary art sources readArt can consume are empty before
    -- the new positive native cursor. Only our hidden scratch is touched.
    for _,key in ipairs({"GetAtlas","GetTexture","GetTextureFileID","GetTextureFilePath"})do
        local got,getter=pcall(function()return questProbe[key]end)
        if not got or not plain(getter) then return false end
        if getter==nil then
            if key=="GetTexture" then return false end
        else
            if type(getter)~="function" then return false end
            local readOK,value=pcall(getter,questProbe)
            if not readOK or not plain(value) or value~=nil and value~="" and value~=0 then return false end
        end
    end
    return true
end
local function hideQuestProbe()
    if not cursorEditable(questProbe,true) then return false end
    local known,shown=cursorMember(questProbe,"IsShown")
    if not known or type(shown)~="function" then return false end
    if safe(shown,questProbe)==false then return true end
    local readable,hide=cursorMember(questProbe,"Hide")
    if not readable or type(hide)~="function" then return false end
    local ok,result=pcall(hide,questProbe)
    return ok and plain(result) and (result==nil or result==true) and safe(shown,questProbe)==false
end
local function nativeQuestCursor(entry)
    -- The engine overhead marker need not be a Lua region. Query the public
    -- native cursor status for this exact live NPC into OUR hidden texture.
    -- No CVar changes, target changes, stock frame writes or secret probing.
    local function same()
        return entry.token and safe(UnitGUID,entry.token)==entry.guid
            and (not entry.plate or safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,entry.token,false)==entry.plate)
    end
    if not entry.token or type(entry.guid)~="string" or type(SetUnitCursorTexture)~="function"
        or not same() then return false end
    if not questProbe then
        local ok,t=pcall(UIParent.CreateTexture,UIParent,nil,"BACKGROUND")
        if not ok or not plain(t) or type(t)~="table" then return false end
        questProbe=t
    end
    -- This scratch must remain an actually hidden own texture. Refused
    -- or opaque visibility cannot publish an extra quest glyph or serve
    -- as authority for hiding the native cursor. Retry only on the next
    -- ordinary existing event; reuse the same owned draft.
    if not hideQuestProbe() or not resetQuestProbe() then return false end
    local ok,has=pcall(SetUnitCursorTexture,questProbe,entry.token,nil,true,false)
    if not hideQuestProbe() then
        if cursorEditable(questProbe,true) then resetQuestProbe() end
        return false
    end
    if not ok or not plain(has) or has~=true then return false end
    -- Nameplate pools can recycle while the native cursor receipt settles.
    -- Refuse art unless the exact same readable owner still exists.
    local art,kind=readArt(questProbe,entry.strict)
    if art and same() then return true,kind end
    if not art and readableLootCursor(questProbe) and same() then return false,nil,"loot" end
    return false
end

-- The world-rendered quest mark may not be the winning interaction cursor
-- on a vendor/trainer. Read direct visible status regions, including client
-- templates with anonymous textures, only for service placement. Never use
-- this wider scan as authority to hide a native cursor or marker.
local function vendorRegionQuestMarker(plate)
    local seen={}
    for _,owner in ipairs({plate,field(plate,"UnitFrame") or plate,field(plate,"unitFramePlater") or plate,
        field(plate,"unitFrame") or plate}) do
        if plain(owner) and type(owner)=="table" and not seen[owner] and safe(owner.IsForbidden,owner)~=true then
            seen[owner]=true
            local fn=owner.GetRegions
            if plain(fn) and type(fn)=="function" then
                local regions={pcall(fn,owner)}
                if regions[1] then
                    for i=2,math.min(#regions,25) do
                        if shownQuestArt(regions[i]) then return true end
                    end
                end
            end
        end
    end
    return false
end

local function markerIndex()
    local m,q=C_Map,C_QuestLog
    local map=safe(m and m.GetBestMapForUnit,"player")
    local now=safe(GetTime) or 0
    local faction=safe(UnitFactionGroup,"player")
    local guid=safe(UnitGUID,"player")
    if questMarkers and questMarkers.map==map and questMarkers.faction==faction
        and questMarkers.guid==guid and questMarkers.owner==AT.char
        and now>=questMarkers.at and now-questMarkers.at<2 then return questMarkers end
    local idx={map=map,at=now,ids={},names={},remoteIDs={},recipientIDs={},faction=faction,guid=guid,owner=AT.char}
    questMarkers=idx
    if type(map)~="number" or not q or type(guid)~="string"
        or (faction~="Alliance" and faction~="Horde") then return idx end
    local side=faction=="Alliance" and 1 or 2
    local function record(id,name,chart)
        if type(id)=="number" and id>0 and id%1==0 then idx.ids[id]=true
        elseif chart then
            name=clean(name)
            if name~="" then idx.names[name]=true end
        end
    end
    -- A local micro chart/subzone may not carry the zone's actual quest
    -- start POI. Include only a typed zone ancestor; never scan continents.
    local charts={[map]=true}
    local current=map
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local dungeon=Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4
    for i=1,6 do
        local info=safe(m.GetMapInfo,current)
        local kind,parent=field(info,"mapType"),field(info,"parentMapID")
        if field(info,"mapID")~=current or type(kind)~="number" or kind<=zone or kind==dungeon
            or type(parent)~="number" or parent<=0 or charts[parent] then break end
        local p=safe(m.GetMapInfo,parent)
        local k=field(p,"mapType")
        if field(p,"mapID")~=parent or type(k)~="number" or k<zone or k==dungeon then break end
        charts[parent]=true;current=parent
    end
    local function offers(rows,chart)
        for _,p in ipairs(type(rows)=="table" and rows or {}) do
            local id,startMap,poiMap=field(p,"questID"),field(p,"startMapID"),field(p,"mapID")
            if field(p,"isQuestStart")==true and field(p,"isHidden")~=true and field(p,"inProgress")~=true
                and (not startMap or charts[startMap]) and (not poiMap or charts[poiMap]) and type(id)=="number"
                and safe(q.IsOnQuest,id)~=true and (safe(q.IsQuestFlaggedCompleted,id)~=true
                    or safe(q.IsRepeatableQuest,id)==true) then
                record(field(p,"questGiverCreatureID") or field(p,"questGiverNPCID"),field(p,"questGiverName"),chart)
                for _,db in ipairs({AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {},
                    AT.NQTDB and AT.NQTDB.ClassicStarts or {}}) do
                    for _,g in ipairs(db[id] or {}) do
                        if charts[g[1]] and g[7]~=1 and (g[4]==0 or g[4]==side) then record(g[5],g[6],g[1]) end
                    end
                end
            end
        end
    end
    for chart in pairs(charts) do
        offers(safe(q.GetQuestsOnMap,chart),chart)
        offers(safe(C_QuestLine and C_QuestLine.GetAvailableQuestLines,chart),chart)
    end
    local function endpoints(rows,held)
        for _,r in ipairs(rows or {}) do
            -- A held quest's exact local creature recipient is enough
            -- to reserve space, including gray/incomplete ?. Outside these
            -- charts require that exact ID AND a positive current native
            -- relation to an active quest; never shift an unrelated
            -- same-name or remote copy. No new quest authority.
            if r[4]==1 and (r[6]==0 or r[6]==side) then
                if held and charts[r[1]] and type(r[5])=="number" and r[5]>0 and r[5]%1==0 then
                    local ids=idx.recipientIDs[r[5]] or {};idx.recipientIDs[r[5]]=ids;ids[held]=true
                end
                if charts[r[1]] then record(r[5],r[7],true)
                elseif type(r[5])=="number" and r[5]>0 and r[5]%1==0 then
                    idx.remoteIDs[r[5]]=true
                end
            end
        end
    end
    -- Marin's stock overhead marker is not always exposed as a Lua region
    -- or map pin. Only use exact, verified offers in this chain, not every
    -- possible vendor quest from the bundled catalog.
    if charts[1446] and (safe(UnitLevel,"player") or 0)>=44 then
        local function unclaimed(id)
            return safe(q.IsOnQuest,id)==false and safe(q.IsQuestFlaggedCompleted,id)==false
        end
        if unclaimed(2605) or unclaimed(2662) and safe(q.IsQuestFlaggedCompleted,2661)==true then
            record(7564)
        end
    end
    local n=safe(q.GetNumQuestLogEntries)
    for i=1,type(n)=="number" and math.min(n,250) or 0 do
        local row=safe(q.GetInfo,i)
        local id=field(row,"questID")
        if type(id)=="number" and id>0 and field(row,"isHeader")~=true and field(row,"isHidden")~=true
            and field(row,"isFailed")~=true and safe(q.IsFailed,id)~=true and safe(q.IsQuestDisabledForSession,id)~=true
            and safe(q.IsOnQuest,id)~=false then
            local held=safe(q.IsOnQuest,id)==true and id or nil
            endpoints(AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id],held)
            endpoints(AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id],held)
            endpoints(AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id],held)
            local db=AT.NQTDB
            endpoints(db and db.VerifiedCompletionTurnIns and db.VerifiedCompletionTurnIns[id],held)
            endpoints(db and db.TurnIns and db.TurnIns[id],held)
        end
    end
    return idx
end

local function questMarkerState(entry)
    if liveQuestMarker(entry.plate) or nativeQuestCursor(entry) then return true end
    local idx=markerIndex()
    if idx.ids[entry.npcID]==true or idx.names[clean(entry.labelName)]==true then return true end
    if idx.remoteIDs[entry.npcID]==true
        and safe(UnitGUID,entry.token)==entry.guid
        and safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,entry.token)==entry.plate
        and safe(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest,entry.token)==true then return true end
    return vendorRegionQuestMarker(entry.plate)
end
-- Native Forever 71619 NamePlateDriverMixin.UpdateSoftTargetIconInternal:
-- Enemy cursor branch remains entirely native; only positively nonhostile
-- friendly/interaction statuses can enter the exact duplicate path.
local function currentQuestCursor(soft,restoring)
    if not questCursorBuild() or safe(InCombatLockdown)~=false
        or safe(InputUtil and InputUtil.IsGamepadUIEnabled)==true then return end
    local guid=safe(UnitGUID,soft)
    if type(guid)~="string" or not C_NamePlate then return end
    -- Lootable quest starters/turn-ins can be native GameObjects, not
    -- creatures. Restrict this path to positively identified soft-interact
    -- objects and exact current visible stock plate ownership.
    local object=soft=="softinteract" and guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
        and safe(UnitIsGameObject,soft)==true
    if not object and not guid:match("^Creature%-") then return end
    local plate,readable=cursorPlate(soft)
    if not readable then return end
    local driver,mixin,baseMixin=NamePlateDriverFrame,NamePlateDriverMixin,NamePlateBaseMixin
    local witnessed,attached
    if not plate then
        local w=stockQuestWitness[soft]
        if w and w.guid==guid and w.owner==AT.char and w.db==AT.db
            and w.driver==driver and w.base==baseMixin and safe(UnitGUID,w.unit)==guid
            and safe(UnitIsUnit,w.unit,soft)==true then
            local exact,known=cursorPlate(w.unit)
            if known and rawequal(exact,w.plate) then plate,witnessed,attached=w.plate,w.unit,w.added end
        end
        if not plate then
            -- Ordinary nil alias lookup does not erase an independently
            -- exact current target/mouseover binding. Never scan all plates.
            for _,alias in ipairs({"target","mouseover"}) do
                if safe(UnitGUID,alias)==guid and safe(UnitIsUnit,alias,soft)==true then
                    local exact,known=cursorPlate(alias)
                    if known and exact then plate=exact;break end
                end
            end
        end
        if not plate then return end
    end
    if not mixin or not npcHealth.rootRead(plate) or safe(npcHealth.read(plate,"IsVisible"),plate)~=true then return end
    local unit,repaint,protectedRoot=cursorNativeUnit(plate,driver,baseMixin)
    if not tokenOK(unit) or witnessed and witnessed~=unit or safe(UnitGUID,unit)~=guid
        or safe(UnitIsUnit,unit,soft)~=true
        or safe(C_NamePlate.GetNamePlateForUnit,unit,false)~=plate then return end
    if soft~="softfriend" and soft~="softinteract" or safe(UnitCanAttack,"player",unit)~=false
        or safe(UnitIsUnit,unit,"softenemy")~=false then return end
    -- Even restoration cannot invoke the native enemy cursor branch.
    if (attached or not repaint or protectedRoot) and safe(field(InputUtil,"IsGamepadUIEnabled"))~=false then return end
    if object then
        if safe(UnitIsGameObject,unit)~=true or safe(UnitIsPlayer,unit)==true
            or safe(UnitPlayerControlled,unit)==true then return end
    elseif (attached or not repaint or protectedRoot) and (safe(UnitIsDead,unit)~=false or safe(UnitIsDeadOrGhost,unit)~=false)
        or not isNPC(unit) then return end
    local frame=field(plate,"UnitFrame")
    if not cursorEditable(frame) or safe(frame.GetParent,frame)~=plate then return end
    if attached and (frame~=attached or field(plate,"unitToken")~=unit) then return end
    if attached then
        local known,childUnit=cursorMember(frame,"unit")
        local rawKnown,rawUnit=cursorMember(plate,"unitToken")
        if not known or childUnit~=unit or not rawKnown or rawUnit~=nil and rawUnit~=unit then return end
    end
    local target=field(frame,"SoftTargetFrame")
    if not cursorEditable(target) or safe(target.GetParent,target)~=frame then return end
    local icon=field(target,"Icon")
    -- No root/stock/target is ever written by the duplicate mask. For
    -- this read-only protected root, positively recheck each independent
    -- attached child and its current visible parent chain.
    if protectedRoot and (not cursorEditable(icon)
        or safe(npcHealth.read(icon,"CanBeAccessedInContext"),icon)~=true
        or safe(npcHealth.read(target,"CanBeAccessedInContext"),target)~=true
        or safe(npcHealth.read(frame,"IsVisible"),frame)~=true
        or safe(npcHealth.read(target,"IsVisible"),target)~=true
        or not npcHealth.rootRead(plate)) then return end
    if not (cursorEditable(icon,true) and safe(icon.GetParent,icon)==target
        and safe(icon.GetObjectType,icon)=="Texture"
        and safe(issecurevariable,frame,"SoftTargetFrame")==true and safe(issecurevariable,target,"Icon")==true) then return end
    for _,method in ipairs({"UpdateSoftTargetIcon","UpdateSoftTargetIconInternal"}) do
        if not stockCursorMethod(driver,mixin,method) then return end
    end
    return {soft=soft,unit=unit,plate=plate,icon=icon,guid=guid,driver=driver,owner=AT.char,db=AT.db,
        repaint=repaint,strict=attached~=nil or not repaint or protectedRoot}
end
local function sameQuestCursor(r,fresh)
    return fresh and fresh.unit==r.unit and fresh.guid==r.guid and fresh.plate==r.plate
        and fresh.icon==r.icon and fresh.driver==r.driver and fresh.owner==r.owner and fresh.db==r.db
end
local function questCursorProved(r,visible)
    -- Do not count the native SoftTargetFrame icon itself as proof that
    -- this NPC is a quest NPC. Query the ordinary documented native
    -- interaction status into our own hidden texture. Unlike the stock
    -- nameplate cursor, this query explicitly includes low-priority quest
    -- status and prefers the ordinary cursor, not gamepad art.
    local art,kind=readArt(r.icon,r.strict)
    if not art or r.strict and not kind then return false end
    -- A separately exposed primary quest-status region is also positive
    -- proof, including when the ordinary cursor temporarily prefers loot.
    -- Never count any SoftTargetFrame icon as that second region. A
    -- different visible glyph is not the duplicate we intend to suppress.
    local shown,conflict=liveQuestMarker(r.plate,r.icon,kind,r.strict)
    if conflict and not shown then return false end
    if not shown then
        local native,nativeKind,reason=nativeQuestCursor({token=r.unit,guid=r.guid,plate=r.plate,strict=r.strict})
        if native then
            if r.strict and nativeKind~=kind or kind and nativeKind and kind~=nativeKind then return false end
        else
            -- An item turn-in can retain an actual stock ? while the
            -- ordinary native cursor now prefers loot and the engine
            -- overhead glyph has no Lua region. Only a positive exact
            -- local held-quest recipient plus current native relation
            -- can corroborate that small turn-in cursor. No name guesses,
            -- generic quest objectives, available ! or unknown probe art.
            local npcID=kind=="turn-in" and reason=="loot" and creatureID(r.guid)
            if not npcID or safe(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest,r.unit)~=true then return false end
            local index=markerIndex()
            local held=false
            for id in pairs(index.recipientIDs[npcID] or {}) do
                if safe(C_QuestLog.IsOnQuest,id)==true and safe(C_QuestLog.IsFailed,id)==false
                    and safe(C_QuestLog.IsQuestDisabledForSession,id)==false then held=true;break end
            end
            if not held then return false end
        end
    end
    -- The native query can repaint the same texture without changing
    -- unit or GUID. Never consume the replacement attack/loot cursor.
    if visible then
        if not cursorEditable(r.icon,true) then return false end
        local drawn,currentKind=shownQuestArt(r.icon,r.strict)
        if not drawn or currentKind~=kind then return false end
    end
    local fresh=currentQuestCursor(r.soft)
    return sameQuestCursor(r,fresh)==true and fresh.strict==r.strict
end
-- A stock plate can already be painted before our observer attaches.
-- When the public soft alias has no plate, the native added event
-- supplies one token. Never enumerate plates or trust a saved token.
local function observeAddedQuestCursor(unit)
    if not tokenOK(unit) or not AT.db or AT.db.enabled==false or not questCursorBuild()
        or safe(InCombatLockdown)~=false then return end
    local guid=safe(UnitGUID,unit)
    if type(guid)~="string" then return end
    local creature=guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
    local object=not creature and guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
        and safe(UnitIsGameObject,unit)==true
    if not creature and not object then return end
    for _,soft in ipairs({"softfriend","softinteract"}) do
        if (creature or soft=="softinteract" and safe(UnitIsGameObject,soft)==true)
            and safe(UnitGUID,soft)==guid and safe(UnitIsUnit,unit,soft)==true then
            local alias,known=cursorPlate(soft)
            if known and not alias then
                local plate,exact=cursorPlate(unit)
                local driver,base=NamePlateDriverFrame,NamePlateBaseMixin
                if exact and plate and cursorNativeUnit(plate,driver,base)==unit then
                    local stock=field(plate,"UnitFrame")
                    if cursorEditable(stock) and safe(stock.GetParent,stock)==plate
                        and field(stock,"unit")==unit and field(plate,"unitToken")==unit then
                        stockQuestWitness[soft]={plate=plate,unit=unit,guid=guid,driver=driver,base=base,
                            owner=AT.char,db=AT.db,added=stock}
                    end
                end
            end
        end
    end
end
-- Plater-v664-Forever separately constructs a direct child Texture at
-- Plater.lua:3598-3600, 3847-3848, and repaints it on ordinary ADD/soft
-- target events (8103-8150). Its own softInteractIcon can remain visible
-- independently of the custom healthbar. Never change Plater profile,
-- invoke its renderer, hook it, or touch enemy/unknown nameplates.
local function currentPlaterQuestCursor()
    if not questCursorBuild() or safe(InCombatLockdown)~=false
        or safe(field(InputUtil,"IsGamepadUIEnabled"))~=false then return end
    local soft="softinteract"
    local function friendly(unit)
        return safe(UnitExists,unit)==true and safe(UnitIsFriend,"player",unit)==true
            and safe(UnitCanAttack,"player",unit)==false and safe(UnitIsUnit,unit,"softenemy")==false
            and safe(UnitIsPlayer,unit)==false and safe(UnitPlayerControlled,unit)==false
            and safe(UnitIsGameObject,unit)==false and safe(UnitIsDead,unit)==false
            and safe(UnitIsDeadOrGhost,unit)==false
    end
    local provider=Plater
    local function exact(obj,key,value)
        local known,actual=cursorMember(obj,key)
        return known and rawequal(actual,value)
    end
    local known,loaded=cursorMember(C_AddOns,"IsAddOnLoaded")
    local updateKnown,update=cursorMember(provider,"UpdateSoftInteractTarget")
    if not known or safe(loaded,"Plater")~=true
        or not exact(provider,"versionString","Plater-v664-Forever")
        or not updateKnown or type(update)~="function" then return end
    local guid=safe(UnitGUID,soft)
    if type(guid)~="string" or not guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
        or not friendly(soft) then return end
    local plate,readable=cursorPlate(soft)
    if not readable then return end
    local driver,base=NamePlateDriverFrame,NamePlateBaseMixin
    local witness
    if not plate then
        local w=stockQuestWitness[soft]
        if w and w.guid==guid and w.owner==AT.char and w.db==AT.db and w.driver==driver and w.base==base
            and safe(UnitGUID,w.unit)==guid and safe(UnitIsUnit,w.unit,soft)==true then
            local p,ok=cursorPlate(w.unit)
            if ok and rawequal(p,w.plate) then plate,witness=p,w.unit end
        end
        if not plate then
            for _,alias in ipairs({"target","mouseover"}) do
                if safe(UnitGUID,alias)==guid and safe(UnitIsUnit,alias,soft)==true then
                    local p,ok=cursorPlate(alias)
                    if ok and p then plate=p;break end
                end
            end
        end
    end
    if not plate or not npcHealth.rootRead(plate)
        or safe(npcHealth.read(plate,"CanBeAccessedInContext"),plate)~=true
        or safe(npcHealth.read(plate,"IsVisible"),plate)~=true then return end
    local unit=cursorNativeUnit(plate,driver,base)
    if not tokenOK(unit) or witness and unit~=witness or not friendly(unit)
        or safe(UnitGUID,unit)~=guid or safe(UnitIsUnit,unit,soft)~=true
        or safe(C_NamePlate.GetNamePlateForUnit,unit,false)~=plate then return end
    local function editable(obj,texture)
        return cursorEditable(obj,texture) and safe(npcHealth.read(obj,"CanBeAccessedInContext"),obj)==true
    end
    local actorKnown,actor=cursorMember(plate,"unitFramePlater")
    if not actorKnown or not editable(actor) or not exact(plate,"unitFrame",actor)
        or not exact(plate,"Plater",true) or not exact(actor,"Plater",true)
        or not exact(actor,"PlateFrame",plate) or not exact(actor,"namePlateUnitToken",unit)
        or not exact(actor,"namePlateUnitGUID",guid) or not exact(plate,"namePlateUnitGUID",guid)
        or not exact(plate,"isSoftInteract",true) or not exact(actor,"isSoftInteract",true) then return end
    local containerKnown,container=cursorMember(actor,"softInteractIconFrame")
    local iconKnown,icon=cursorMember(actor,"softInteractIcon")
    if not containerKnown or not editable(container) or not iconKnown or not editable(icon,true)
        or safe(npcHealth.read(container,"GetParent"),container)~=plate
        or safe(npcHealth.read(icon,"GetParent"),icon)~=plate
        or safe(npcHealth.read(icon,"GetObjectType"),icon)~="Texture"
        or safe(npcHealth.read(container,"GetObjectType"),container)~="Frame"
        or safe(npcHealth.read(container,"IsShown"),container)~=true
        or safe(npcHealth.read(container,"IsVisible"),container)~=true then return end
    local plateName=safe(npcHealth.read(plate,"GetName"),plate)
    local actorName=safe(npcHealth.read(actor,"GetName"),actor)
    local frameName=safe(npcHealth.read(container,"GetName"),container)
    local iconName=safe(npcHealth.read(icon,"GetName"),icon)
    if type(plateName)~="string" or not plateName:match("^NamePlate%d+$")
        or actorName~=plateName.."PlaterUnitFrame" or frameName~=actorName.."softInteractIconFrame"
        or iconName~=frameName.."Icon" then return end
    return {soft=soft,unit=unit,guid=guid,plate=plate,actor=actor,container=container,icon=icon,
        provider=provider,update=update,driver=driver,db=AT.db,owner=AT.char}
end
local function samePlaterQuestCursor(a,b)
    return a and b and a.unit==b.unit and a.guid==b.guid and a.plate==b.plate and a.actor==b.actor
        and a.container==b.container and a.icon==b.icon and a.provider==b.provider
        and a.update==b.update and a.driver==b.driver and a.db==b.db and a.owner==b.owner
end
-- Unlike the older native cursor path, inspect every ordinary exposed
-- art source of the foreign texture; one matching field may not excuse
-- a conflicting, secret or refused second field. No path/name inference.
local function platerQuestArt(icon)
    if not artReadable(icon) then return end
    local kind,signature
    for _,key in ipairs({"GetAtlas","GetTexture","GetTextureFileID","GetTextureFilePath"}) do
        local known,fn=artMember(icon,key)
        if not known or fn~=nil and type(fn)~="function" then return end
        if fn then
            local ok,value=pcall(fn,icon)
            if not ok or not plain(value) then return end
            if value~=nil and value~="" and value~=0 then
                local semantic=value
                if type(value)=="number" then semantic=resolvedQuestPath(value) end
                local cue=statusArt(value) and statusKind(semantic)
                if not cue or not nativeQuestArtSource(semantic,cue) or kind and kind~=cue then return end
                kind=cue
                local exact=key..":"..tostring(value)..":"..semantic:lower():gsub("\\","/")
                signature=signature and signature.."|"..exact or exact
            end
        end
    end
    return kind,signature
end
local function platerQuestProved(r,kind,signature)
    local _,conflict=liveQuestMarker(r.plate,r.icon,kind,true,true)
    if conflict then return false end
    -- The engine world glyph need not have a Lua region. Require the
    -- current ordinary native same-kind quest status, independently of
    -- Plater's visible duplicate. Never infer from quest database/name.
    local native,nativeKind=nativeQuestCursor({token=r.unit,guid=r.guid,plate=r.plate,strict=true})
    if native~=true or nativeKind~=kind then return false end
    local fresh=currentPlaterQuestCursor()
    if not samePlaterQuestCursor(r,fresh) then return false end
    local current,currentSignature=platerQuestArt(r.icon)
    return current==kind and currentSignature==signature
end
local function syncPlaterQuestCursor(enabled,allowSettle)
    if not enabled and not platerQuestReceipt then return false end
    local r=currentPlaterQuestCursor()
    local prior=platerQuestReceipt
    if prior then
        if not samePlaterQuestCursor(prior,r) then
            -- No restoration on a recycled/hostile/unknown owner. A
            -- genuine Plater soft-target repaint owns the new icon.
            if prior.db~=AT.db or prior.owner~=AT.char or prior.provider~=Plater
                or safe(UnitGUID,prior.unit)~=prior.guid or safe(UnitGUID,"softinteract")~=prior.guid
                or safe(UnitIsFriend,"player",prior.unit)~=true or safe(UnitCanAttack,"player",prior.unit)~=false
                or r then platerQuestReceipt=nil
            else
                local mapped,known=cursorPlate(prior.unit)
                if not known or mapped~=prior.plate then platerQuestReceipt=nil end
            end
        else
            local shown=safe(npcHealth.read(r.icon,"IsShown"),r.icon)
            if shown==true then platerQuestReceipt=nil -- Plater repainted
            elseif shown==false and not enabled then
                local kind,signature=platerQuestArt(r.icon)
                -- Explicit addon disable restores precisely our earlier
                -- shown icon only if it is still the same current owner,
                -- same stock art, current quest and shown parent.
                if kind==prior.kind and signature==prior.signature and platerQuestProved(r,kind,signature)
                    and safe(issecurevariable,r.icon,"Show")==true then
                    local show=npcHealth.read(r.icon,"Show")
                    if not samePlaterQuestCursor(r,currentPlaterQuestCursor()) then return false end
                    local ok,accepted=pcall(show,r.icon)
                    if ok and plain(accepted) and accepted~=false
                        and safe(npcHealth.read(r.icon,"IsShown"),r.icon)==true then platerQuestReceipt=nil end
                end
            end
        end
    end
    if not enabled or not r or safe(npcHealth.read(r.icon,"IsShown"),r.icon)~=true then return false end
    local drawn,drawKind,transparent=shownQuestArt(r.icon,true)
    local kind,signature=platerQuestArt(r.icon)
    if not kind or not signature or drawn and kind~=drawKind then return false end
    if not drawn then return allowSettle and transparent==true end
    if not platerQuestProved(r,kind,signature) or safe(issecurevariable,r.icon,"Hide")~=true then return false end
    local shown,currentKind=shownQuestArt(r.icon,true)
    if not shown or currentKind~=kind then return false end
    local hide=npcHealth.read(r.icon,"Hide")
    if not samePlaterQuestCursor(r,currentPlaterQuestCursor()) then return false end
    local ok,accepted=pcall(hide,r.icon)
    if ok and plain(accepted) and accepted~=false
        and safe(npcHealth.read(r.icon,"IsShown"),r.icon)==false then
        r.kind,r.signature=kind,signature
        platerQuestReceipt=r
    end
    return false
end
local function syncQuestCursors(allowSettle)
    local settling=false
    -- Keep same-identity restoration receipts during a temporary unsafe
    -- input state; never write to gamepad or combat-controlled surfaces.
    if safe(InCombatLockdown)~=false or safe(InputUtil and InputUtil.IsGamepadUIEnabled)==true then return end
    local current={}
    for _,soft in ipairs({"softfriend","softinteract"}) do
        local r=currentQuestCursor(soft)
        if r then current[r.icon]=r end
    end
    local enabled=AT.db and AT.db.enabled~=false
    local function retainedOwner(old)
        -- Current native context may refuse access before stock ownership
        -- changes. Retain only independent ordinary exact token/GUID/plate,
        -- never read or paint that restricted native surface. If a new
        -- positively identified icon already replaced it, retire the old one.
        if old.owner~=AT.char or old.db~=AT.db or old.driver~=NamePlateDriverFrame
            or safe(UnitGUID,old.soft)~=old.guid or safe(UnitGUID,old.unit)~=old.guid then return false end
        local plate,known=cursorPlate(old.unit)
        if not known or not rawequal(plate,old.plate) then return false end
        for icon,r in pairs(current)do if icon~=old.icon and r.plate==old.plate and r.unit==old.unit then return false end end
        return true
    end
    for icon,old in pairs(questCursorReceipts) do
        local r=current[icon]
        local same=r and r.guid==old.guid and r.plate==old.plate and r.unit==old.unit
            and r.owner==old.owner and r.db==old.db and r.driver==old.driver
        -- A shown texture is no longer hidden by our previous lease.
        -- Do not ask the driver to repaint over a newer loot/attack cursor.
        if same and safe(npcHealth.read(icon,"IsShown"),icon)==true then
            questCursorReceipts[icon]=nil
        elseif not same or not enabled or not questCursorProved(r) then
            local restore=same and r or currentQuestCursor(old.soft,true)
            local exact=sameQuestCursor(old,restore)
            local fresh=exact and restore.repaint and currentQuestCursor(restore.soft,true)
            if fresh and fresh.repaint and sameQuestCursor(restore,fresh) then
                -- Restore via the real native driver only while its
                -- callable getter and exact owner remain ordinary.
                questCursorReceipts[icon]=nil
                safe(restore.driver.UpdateSoftTargetIcon,restore.driver,restore.plate)
            elseif exact or not r and retainedOwner(old) then
                -- An ordinary missing getter can authorize identifying an
                -- already painted cursor, not invoking stock repaint.
                -- Preserve this same-owner receipt until legal recovery.
            else questCursorReceipts[icon]=nil end
        end
    end
    if enabled then
        for icon,r in pairs(current) do
            -- A locally shown cursor with unknown/zero actual draw is
            -- not a visual duplicate. Require the same native drawable
            -- receipt as the separate primary, but do not use this gate
            -- on an already hidden restoration lease.
            local shownOK,shown=cursorMember(icon,"IsShown")
            local drawn,kind,transparent
            if shownOK and safe(shown,icon)==true then drawn,kind,transparent=shownQuestArt(icon,r.strict) end
            -- A stock repaint can precede the plate fade-in. Zero alpha
            -- only requests one fresh check, never permission to hide.
            if allowSettle and transparent and not settling and readArt(icon,true) then settling=true end
            if drawn and questCursorProved(r,true)
                and type(icon.Hide)=="function" and safe(issecurevariable,icon,"Hide")==true then
                local ok=pcall(icon.Hide,icon)
                if ok and safe(icon.IsShown,icon)==false then questCursorReceipts[icon]=r end
            end
        end
    end
    if syncPlaterQuestCursor(enabled,allowSettle) then settling=true end
    syncVendorEvents()
    return settling
end
local cursorTimers={}
local function deferQuestCursor(delay)
    local now=safe(GetTime)
    local previous=cursorTimers[delay]
    if previous and (type(now)~="number" or not previous.expires or now<previous.expires) then return end
    -- A native After may accept but never deliver. Existing ordinary
    -- repaint/quest events may renew that expired ticket; never poll.
    local receipt,arming={expires=type(now)=="number" and now+delay+.6 or nil},true
    cursorTimers[delay]=receipt
    local ok,result=pcall(C_Timer.After,delay,function()
        if cursorTimers[delay]~=receipt then return end
        cursorTimers[delay]=nil
        if arming then return end -- native stock observer must not recurse
        if safe(syncQuestCursors,delay==0)==true then deferQuestCursor(.12) end
    end)
    arming=false
    if cursorTimers[delay]==receipt and (not ok or not plain(result) or result==false) then cursorTimers[delay]=nil end
end
queueQuestCursor=function(settle)
    -- Both the stock hook and cursor reconciliation refuse combat.
    -- Retain existing receipts and pending precombat work; the existing
    -- PLAYER_REGEN_ENABLED wake reconciles the current native cursor.
    if safe(InCombatLockdown)==true then return end
    watchStockQuestCursor()
    if not questCursorBuild() and not next(questCursorReceipts) and not platerQuestReceipt
        or not (C_Timer and type(C_Timer.After)=="function") then return end
    -- The stock event handler owns painting. Reconcile only after its
    -- current callback and one coalesced optional settle, never recurse or scan.
    deferQuestCursor(0)
    if settle then deferQuestCursor(.12) end
end

-- Plater can switch between multiple strings on the same plate. Follow its
-- active string first, then verified aliases; never select an unrelated region.
local nameKeys={"CurrentUnitNameString","ActorNameSpecial","name","Name","NameText","nameText","unitName","UnitName","NameFontString"}
local nameLease,nameHooked=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local nameAlphaShared,nameShownHooked=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local function stockNameRegion(entry,collect,stable)
    local plate=entry.plate
    local wanted=clean(entry.labelName)
    if wanted=="" then return end
    local first
    local function accept(label)
        local owned=stable and label==entry.lastName and compactLabels[label]
        if type(label)~="table" or safe(label.IsForbidden,label)==true then return end
        local native=clean(safe(label.GetText,label))
        if native~=wanted then
            -- A stock compact plate may already supply abbreviated text.
            -- Suppress it only as an alternate, never use it as our caption.
            local prefix=native:match("^(.-)%.%.%.$") or native:match("^(.-)\226\128\166$")
            if collect and prefix and #prefix>=5 and wanted:sub(1,#prefix)==prefix then collect[label]=true end
            return
        end
        -- Keep exact native backup names in the mask even while hidden.
        -- They can be selected by the client before our next refresh.
        if collect then collect[label]=true end
        if not owned and (safe(label.IsVisible or label.IsShown,label)~=true
            or safe(label.GetAlpha,label)==0 and not compactLabels[label] and not mutedStock[label]) then return end
        if not first then first=label end
        return true
    end
    -- Keep the same visual when native hover switches or hides its font string.
    -- The caller has already verified this plate and NPC are still live.
    if stable and entry.lastName then accept(entry.lastName) end
    if collect and entry.discoveredNames then
        for label in pairs(entry.discoveredNames) do if not accept(label) and not collect[label] then entry.discoveredNames[label]=nil end end
    end
    if accept(field(plate,"CurrentUnitNameString")) and not collect then return first end
    local stock=field(plate,"UnitFrame") or plate
    local custom=field(plate,"unitFramePlater") or field(plate,"unitFrame") or plate
    local health=field(stock,"HealthBarsContainer") or stock
    local owners={stock,plate,custom,field(stock,"NameContainer") or stock,
        field(stock,"NameFrame") or stock,field(custom,"healthBar") or custom,health,
        field(health,"HealthBar") or health,field(health,"healthBar") or health}
    local visited={}
    for _,owner in ipairs(owners) do
        if not visited[owner] then
            visited[owner]=true
            for _,key in ipairs(nameKeys) do
                if accept(field(owner,key)) and not collect then return first end
            end
        end
    end
    if not first or collect and entry.aliasOwner~=first then
        if collect and first then entry.aliasOwner=first end
        -- Some stock skins use anonymous font strings under their name/health
        -- containers. Match the unit's exact text, never a generic region.
        for owner in pairs(visited) do
            local regions=field(owner,"GetRegions")
            if type(regions)=="function" and safe(owner.IsForbidden,owner)~=true then
                local function inspect(ok,...)
                    if not ok then return end
                    for i=1,math.min(select("#",...),32) do
                        local region=select(i,...)
                        if plain(region) and type(region)=="table" and safe(region.GetObjectType,region)=="FontString" then
                            local found=accept(region)
                            if found and not collect then return end
                            if collect and collect[region] then
                                entry.discoveredNames=entry.discoveredNames or {}
                                entry.discoveredNames[region]=true
                            end
                        end
                    end
                end
                inspect(pcall(regions,owner))
                if first and not collect then break end
            end
        end
    end
    return first
end

local function stockHealthRegions(plate,seen)
    local stock=field(plate,"UnitFrame")
    if not stock or safe(stock.IsForbidden,stock)==true then return end
    -- Blizzard's level badge is a sibling of the health bar; hiding
    -- the bar alone does not remove the number or its background art.
    if seen then
        local function add(part)
            if part and type(field(part,"SetAlpha"))=="function" then seen[part]=true end
        end
        for _,owner in ipairs({stock,plate}) do
            for _,key in ipairs({"PlayerLevelDiffFrame","LevelFrame","levelFrame","LevelBadge","levelBadge","UnitLevelFrame","unitLevelFrame"}) do
                local badge=field(owner,key)
                if badge then
                    add(badge)
                    -- Some skins draw the badge's text and texture with
                    -- ignoreParentAlpha. Lease those exact regions too.
                    local regions=field(badge,"GetRegions")
                    if type(regions)=="function" and safe(badge.IsForbidden,badge)~=true then
                        local function collect(ok,...)
                            if ok then for i=1,math.min(select("#",...),16) do
                                local part=select(i,...)
                                if plain(part) then add(part) end
                            end end
                        end
                        collect(pcall(regions,badge))
                    end
                    add(field(badge,"LevelText"));add(field(badge,"levelText"))
                    add(field(badge,"playerLevelDiffText"));add(field(badge,"playerLevelDiffIcon"))
                end
            end
            for _,key in ipairs({"LevelText","levelText","LevelBorder","levelBorder","LevelBackground","levelBackground"}) do
                add(field(owner,key))
            end
        end
    end
    local group=field(stock,"HealthBarsContainer")
    local groupOK=group and type(field(group,"SetAlpha"))=="function" and safe(group.IsForbidden,group)~=true
        and safe(group.IsProtected,group)~=true and type((safe(group.GetAlpha,group)))=="number"
    if groupOK then
        if not seen then return group end
        seen[group]=true
    end
    -- Some stock skins draw named sibling artwork outside this container.
    -- Only lease these exact regions; the plate and quest marks stay native.
    local anchor
    for _,key in ipairs({"healthBar","HealthBar","healthBarBorder","HealthBarBorder","healthBarBackground","HealthBarBackground"}) do
        local part=field(stock,key)
        if part and type(field(part,"SetAlpha"))=="function"
            and safe(part.IsForbidden,part)~=true and safe(part.IsProtected,part)~=true then
            if seen then seen[part]=true end
            if not anchor and (key=="healthBar" or key=="HealthBar") then anchor=part end
        end
    end
    return groupOK and group or anchor
end

local function stockTitleRegion(entry)
    local plate=entry.plate
    for _,owner in ipairs({field(plate,"UnitFrame") or plate,plate,field(plate,"unitFramePlater") or plate,field(plate,"unitFrame") or plate}) do
        for _,key in ipairs({"ActorTitleSpecial","Subtitle","subtitle","TitleText","titleText","unitSubtitle"}) do
            local label=field(owner,key)
            if type(label)=="table" and (not label.IsForbidden or safe(label.IsForbidden,label)==false)
                and safe(label.IsVisible or label.IsShown,label)==true and (safe(label.GetAlpha,label)~=0 or compactLabels[label]) then
                local title=clean(safe(label.GetText,label))
                if title~="" and title~=clean(entry.labelName) then return label end
            end
        end
    end
end

-- Anchor our text to the NPC's screen position, but not to its scale.
-- Never hide a stock region unless its replacement was drawn successfully.
-- The native show path can repaint a label without calling SetAlpha.
-- Only hide identity-checked font strings NQT is currently replacing.
-- Deferred native restoration is authorized only by the original, exact
-- token/plate/GUID/text receipt. Unknown reads retain the one existing
-- bounded frame-pool lease; an ordinary replacement/absence retires it.
local function compactRestoreState(label,owner)
    if not owner or not owner.plate then return false,"unproved" end
    if owner.protectedRoot and (safe(InCombatLockdown)~=false or not npcHealth.rootRead(owner.plate)) then
        return nil,"binding_unknown"
    end
    local plate=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,owner.token,false)
    local guid=safe(UnitGUID,owner.token)
    local text=safe(label.GetText,label)
    -- A positive contradiction is distinct from an ordinary native removal:
    -- restore our existing art as before on normal removal/disable, but do
    -- not undo old ownership on a positively different current region.
    if plate and plate~=owner.plate
        or type(owner.guid)=="string" and type(guid)=="string" and guid~=owner.guid
        or type(text)=="string" and clean(text)~=owner.wanted then return false,"changed" end
    if safe(UnitExists,owner.token)==false then return false,"absent" end
    if plate==owner.plate then
        local binding=stockBindingState(plate,owner.token)
        if binding==false then return false,"changed" end
        if binding~=true then return nil,"binding_unknown" end
    end
    if type(owner.guid)~="string" or owner.guid=="" then return false,"unproved" end
    if plate==owner.plate and guid==owner.guid and type(text)=="string" and clean(text)==owner.wanted then return true end
end
local function combatKnown()
    local state=safe(InCombatLockdown)
    return state==true or state==false
end
-- Keep a refused member read local to the affected native part.
function npcHealth.read(object,key)
    local ok,value=cursorMember(object,key)
    if ok then return value end
end
-- A previously admitted plate can lose readable members while pooled.
-- Preserve ordinary absent optional methods, never a refused lookup or call.
function npcHealth.optional(region,key,expected)
    local known,method=cursorMember(region,key)
    return known and (method==nil or safe(method,region)==expected)
end
function npcHealth.alpha(region)
    local value=safe(npcHealth.read(region,"GetAlpha"),region)
    if type(value)=="number" and value==value and value>=0 and value<=1 then return value end
end
-- The exact native nameplate base is an identity anchor, never an alpha
-- or secure-hook target. An ordinary accessible protected base can be
-- read only out of combat. Every actual stock/visual target still uses
-- the existing strict nonprotected write receipt.
function npcHealth.rootContextAllowed(plate)
    local known,forbidden=cursorMember(plate,"IsForbidden")
    if not known or safe(forbidden,plate)~=false then return end
    local accessKnown,access=cursorMember(plate,"CanBeAccessedInContext")
    if not accessKnown or access~=nil and safe(access,plate)~=true then return end
    return true,access
end
function npcHealth.rootRead(plate)
    local allowed,access=npcHealth.rootContextAllowed(plate)
    if not allowed then return end
    local protectedKnown,protected=cursorMember(plate,"IsProtected")
    if not protectedKnown then return end
    local state=safe(protected,plate)
    if state==false then return true,false end
    if state==true and type(access)=="function" and safe(InCombatLockdown)==false then return true,true end
end
function npcHealth.captionChild(region,parent,kind)
    return cursorEditable(region) and safe(npcHealth.read(region,"CanBeAccessedInContext"),region)==true
        and safe(npcHealth.read(region,"GetParent"),region)==parent
        and safe(npcHealth.read(region,"GetObjectType"),region)==kind
end
function npcHealth.exact(plate,stock,unit,expected)
    local base,mixin,driver=NamePlateBaseMixin,NamePlateUnitFrameMixin,NamePlateDriverFrame
    if not plain(base) or type(base)~="table" or not plain(mixin) or type(mixin)~="table"
        or not plain(driver) or type(driver)~="table" or not npcHealth.rootRead(plate) or not cursorEditable(stock) then return end
    local function eq(obj,key,value)
        local ok,actual=cursorMember(obj,key);return ok and actual==value
    end
    local g,get=cursorMember(base,"GetUnit")
    local c,clear=cursorMember(base,"ClearUnit")
    local m,original=cursorMember(mixin,"OnUnitCleared")
    if not (g and type(get)=="function" and c and type(clear)=="function" and m and type(original)=="function"
        and eq(plate,"driverFrame",driver) and eq(plate,"unitFrameTemplate","NamePlateUnitFrameTemplate")
        and eq(plate,"UnitFrame",stock) and eq(plate,"ClearUnit",clear)
        and safe(stock.GetParent,stock)==plate) then return end
    local read,public=cursorMember(plate,"GetUnit")
    if not read or public~=nil and public~=get then return end
    local method=type(AT.NQTNativeStockClearMethod)=="function" and AT.NQTNativeStockClearMethod(stock,original)
    if type(method)~="function" or expected and expected~=method or not eq(stock,"OnUnitCleared",method) then return end
    if type(issecurevariable)=="function" and (safe(issecurevariable,plate,"UnitFrame")~=true
        or safe(issecurevariable,stock,"OnUnitCleared")~=true) then return end
    if not eq(stock,"unit",unit) then return end
    if public==nil then
        -- Same exact attached child fallback already accepted by
        -- stockBindingState; a secret/replaced getter remains rejected.
        local tokenKnown,rawToken=cursorMember(plate,"unitToken")
        if not tokenKnown or rawToken~=nil and rawToken~=unit then return end
        if unit==nil or stockBindingState(plate,unit)==true then return original,method end
        return
    end
    local ok,value=pcall(get,plate)
    if ok and plain(value) and value==unit then return original,method end
end
-- Exact named native health art (71619 NamePlates.xml and
-- NamePlateHealthBarMixin). Ordinary parent-following art is already
-- suppressed by its container; only independently visible pieces
-- need their own lease. Membership remains valid when inheritance
-- changes, so a prior lease can still be restored.
npcHealth.barArt={"barTexture","bgTexture","selectedBorder"}
npcHealth.extraBarArt={"deselectedOverlay","Text","LeftText","RightText","myHealPrediction","otherHealPrediction",
    "totalAbsorb","totalAbsorbOverlay","myHealAbsorb","myHealAbsorbLeftShadow",
    "myHealAbsorbRightShadow","overAbsorbGlow","overHealAbsorbGlow"}
npcHealth.extraAudit=setmetatable({},{__mode="k"})
npcHealth.diffArt={"playerLevelDiffText","playerLevelDiffIcon","highLevelTexture"}
npcHealth.classicArt={"LevelText","HighLevelTexture"}
-- Only the exact native level outline has this additional positive
-- visibility witness. The health-art fast path remains flag-only.
function npcHealth.independent(region,kind)
    local observed,method=cursorMember(region,"IsIgnoringParentAlpha")
    local ignores=observed and safe(method,region)
    if ignores==true then return true end
    if kind~="level-outline" or not observed or ignores~=false then return end
    local parent=safe(npcHealth.read(region,"GetParent"),region)
    if not cursorEditable(parent) or safe(npcHealth.read(parent,"GetEffectiveAlpha"),parent)~=0 then return end
    local effective=safe(npcHealth.read(region,"GetEffectiveAlpha"),region)
    if type(effective)=="number" and effective>0 and effective<=1 then return true end
    -- The exact previous ordinary outline lease itself explains zero
    -- effective alpha. Never reacquire from a guessed or opaque receipt.
    local row=npcHealth.leases[region]
    return effective==0 and row and not row.releasing and row.levelOutline
        and npcHealth.alpha(region)==0
end
function npcHealth.parts(plate,stock,visit,membershipOnly,extended,restoreOnly)
    -- Exact pinned native XML: stock name is a distinct sibling of the
    -- HealthBarsContainer and PlayerLevelDiffFrame. Never mute the plate,
    -- stock name, raid/quest/soft cursor or arbitrary foreign child here.
    local nameRead,name=cursorMember(stock,"name")
    if not nameRead or name~=nil and (type(name)~="table" or safe(npcHealth.read(name,"GetParent"),name)~=stock) then
        -- Only a previously captured exact ordinary native region can be
        -- restored after an observed stock clear. Cold/denied caption
        -- metadata must not strand its alpha on a recycled hostile frame.
        -- Never broaden acquisition or adopt arbitrary native regions.
        if not (membershipOnly and restoreOnly) then return end
        if not nameRead then name=nil end
    end
    local function attached(part,parent)
        return type(part)=="table" and part~=name and safe(npcHealth.read(part,"GetParent"),part)==parent
    end
    local function art(part,parent,independentOnly,expectedKind,extra)
        -- Membership callers only compare a known leased region. Do not
        -- inspect every unrelated leaf's methods during restore/recycle.
        if membershipOnly and not visit(part) then return end
        if not attached(part,parent) or not cursorEditable(part,true) then return end
        -- Ordinary parent-following pieces need no type check, observer,
        -- alpha read or own write during the fast repeated style audit.
        if independentOnly and not membershipOnly
            and not npcHealth.independent(part,independentOnly) then return end
        if safe(npcHealth.read(part,"GetObjectType"),part)~=expectedKind then return end
        if membershipOnly or visit(part,independentOnly,extra) then return part end
    end
    local group=npcHealth.read(stock,"HealthBarsContainer")
    if attached(group,stock) then
        -- A native group may be inaccessible to visual writers while an
        -- exact named child is ordinary and editable. Never write the
        -- protected group merely to reach that independent child.
        if cursorEditable(group) and visit(group) then return group end
        local bar=npcHealth.read(group,"healthBar")
        if attached(bar,group) then
            if cursorEditable(bar) and visit(bar) then return bar end
            local found=art(npcHealth.read(stock,"selectionHighlight"),bar,false,"Texture")
            if found then return found end
            -- Pinned native XML exposes these exact health-art textures.
            -- Independently suppress only an explicitly ignore-parent-alpha
            -- piece; ordinary parent-following art needs no additional lease.
            for _,key in ipairs(npcHealth.barArt)do
                found=art(npcHealth.read(bar,key),bar,true,"Texture")
                if found then return found end
            end
            if membershipOnly or extended then
                for _,key in ipairs(npcHealth.extraBarArt)do
                    local kind=(key=="Text" or key=="LeftText" or key=="RightText") and "FontString" or "Texture"
                    found=art(npcHealth.read(bar,key),bar,true,kind,true)
                    if found then return found end
                end
            end
        end
    end
    -- Retail-derived Classic layout also exposes the distinct native
    -- LevelFrame.LevelText beside the health bar.
    for _,key in ipairs({"PlayerLevelDiffFrame","LevelFrame"})do
        local level=npcHealth.read(stock,key)
        if attached(level,stock) then
            if cursorEditable(level) and visit(level) then return level end
            local children=key=="LevelFrame" and npcHealth.classicArt or npcHealth.diffArt
            for _,childKey in ipairs(children)do
                local child=npcHealth.read(level,childKey)
                if attached(child,level) and cursorEditable(child,true) and visit(child) then return child end
            end
            if key=="PlayerLevelDiffFrame" and (membershipOnly or extended) then
                -- The level badge has a separate target/focus outline.
                -- Mask it only with positive independent art evidence.
                local found=art(npcHealth.read(level,"selectedBorder"),level,"level-outline","Texture",true)
                if found then return found end
            end
        end
    end
end
-- Identity-only admission is used to schedule a checked observation
-- when the camera transition precedes native visibility. It never writes.
function npcHealth.identity(token,plate,guid)
    return npcHealth.active() and combatKnown()
        and type(guid)=="string" and guid:match("^Creature%-")~=nil
        and safe(UnitGUID,token)==guid and safe(UnitExists,token)==true
        and safe(UnitIsPlayer,token)==false and safe(UnitPlayerControlled,token)==false
        and safe(UnitCanAttack,"player",token)==false and safe(UnitIsFriend,"player",token)==true
        and safe(UnitIsDeadOrGhost,token)==false and safe(UnitIsDead,token)==false
        and npcHealth.rootRead(plate)
        and safe(C_NamePlate.GetNamePlateForUnit,token,false)==plate and stockBindingState(plate,token)==true
end
function npcHealth.npc(token,plate,guid)
    return npcHealth.identity(token,plate,guid) and safe(npcHealth.read(plate,"IsVisible"),plate)==true
end
function npcHealth.same(row,region)
    if row.clear and row.clear.protectedRoot and (safe(InCombatLockdown)~=false or not npcHealth.rootRead(row.plate)) then return end
    local plate,known=cursorPlate(row.token)
    local guid=safe(UnitGUID,row.token)
    if known and plate and plate~=row.plate or type(guid)=="string" and guid~=row.guid
        or safe(UnitExists,row.token)==false then return false end
    if known and plate==row.plate and guid==row.guid then
        local binding=stockBindingState(plate,row.token)
        local read,stock=cursorMember(plate,"UnitFrame")
        if binding==false or read and stock~=nil and stock~=row.stock then return false end
        if binding==true and read and stock==row.stock
            and npcHealth.parts(plate,row.stock,function(part)return part==region end,true)==region then return true end
    end
end
function npcHealth.setAlpha(region,value)
    local known,set=cursorMember(region,"SetAlpha")
    if not known or type(set)~="function" then return false end
    if type(AT.NQTStockAlphaRestoreMethod)=="function" then
        local exact,observed=AT.NQTStockAlphaRestoreMethod(region)
        if observed then if not exact then return false end;set=exact end
    end
    return pcall(set,region,value)
end
function npcHealth.write(region,value)
    local kind=safe(region.GetObjectType,region)
    local row=npcHealth.leases[region]
    if not combatKnown() or not cursorEditable(region,kind=="Texture" or kind=="FontString")
        or value==0 and row and row.clear and row.clear.protectedRoot and safe(InCombatLockdown)~=false then return false end
    npcHealth.applying=region
    local ok,result=npcHealth.setAlpha(region,value)
    npcHealth.applying=nil
    return ok and plain(result) and result~=false and npcHealth.alpha(region)==value
end
function npcHealth.release(region,row,cleared)
    if npcHealth.leases[region]~=row then return end
    row.releasing=true
    local now=safe(GetTime)
    if not cleared and type(now)=="number" and row.retryAt and now>=row.retryStart and now<row.retryAt then return end
    local same=cleared and true or npcHealth.same(row,region)
    if same==false then npcHealth.leases[region]=nil;return end
    if same==true then
        local alpha=npcHealth.alpha(region)
        if alpha~=nil and (alpha~=0 or row.alpha==0 or npcHealth.write(region,row.alpha)) then
            npcHealth.leases[region]=nil;return
        end
    end
    if type(now)=="number" and now==now and now>=0 and now<math.huge then
        row.retryDelay=math.min(2,(row.retryDelay or .15)*1.5)
        row.retryStart,row.retryAt=now,now+row.retryDelay
    end
end
function npcHealth.clearReceipt(plate,stock,token,guid)
    local original,method=npcHealth.exact(plate,stock,token)
    if not original or type(AT.NQTObserveStockClear)~="function" then return end
    local rootOK,protectedRoot=npcHealth.rootRead(plate)
    if not rootOK then return end
    local prior=npcHealth.clears[stock]
    if prior and prior.method==method then
        prior.token,prior.guid,prior.cleared,prior.plate,prior.protectedRoot=token,guid,nil,plate,protectedRoot
        return prior
    end
    local receipt={token=token,guid=guid,epoch=0,plate=plate,protectedRoot=protectedRoot}
    method=AT.NQTObserveStockClear(stock,original,"vendor",function(self)
        if self~=stock or npcHealth.clears[stock]~=receipt then return end
        local parent=safe(npcHealth.read(stock,"GetParent"),stock)
        local independentClear=receipt.protectedRoot and (safe(InCombatLockdown)~=false or not npcHealth.rootRead(parent))
        if independentClear then
            -- Core invoked this callback only for its accepted exact native
            -- nonprotected stock-clear observer. If the ancestor's read
            -- permission has ended, do NOT inspect its identity fields:
            -- the old OOC identity and current
            -- ordinary attached cleared stock suffice ONLY to restore
            -- previously owned ordinary leaf alpha, never acquire a mask.
            local ok,unit=cursorMember(stock,"unit")
            local read,method=cursorMember(stock,"OnUnitCleared")
            if not combatKnown() or not cursorEditable(stock) or parent~=receipt.plate
                or not ok or unit~=nil or not read or method~=receipt.method then return end
        elseif not npcHealth.exact(parent,stock,nil,receipt.method) then return end
        local newClear=not receipt.cleared
        if newClear then receipt.cleared=true;receipt.epoch=receipt.epoch+1 end
        -- Ordinary healthy pool clears do no extra surface audit. Only
        -- this stock's previously exhausted hook receipts may reserve a
        -- bounded retry, and only if exact named membership still holds.
        local failed=not independentClear and newClear and npcHealth.failedProofs[stock]
        if failed then
            npcHealth.failedProofs[stock]=nil
            if type(AT.NQTReserveStockHealthProof)=="function" then
                for region,old in pairs(failed)do
                    if npcHealth.hooks[region]==old and not old.accepted and old.stock==stock and old.clear==receipt
                        and old.ownerEpoch==receipt.epoch-1 and old.attempts>=4 and not old.rearmTicket
                        and npcHealth.parts(parent,stock,function(part)return part==region end,true)==region then
                        local ticket=AT.NQTReserveStockHealthProof(region,stock,receipt.method)
                        if plain(ticket) and type(ticket)=="table" then
                            old.rearmTicket,old.rearmEpoch=ticket,receipt.epoch
                        end
                    end
                end
            end
        end
        for region,row in pairs(npcHealth.leases)do
            if row.stock==stock and row.plate==parent and row.clear==receipt
                and npcHealth.parts(parent,stock,function(part)return part==region end,true,nil,true)==region then
                npcHealth.release(region,row,true)
            end
        end
        if receipt.mark then npcHealth.releaseMark(receipt,true) end
        if npcHealth.restoreCaption then npcHealth.restoreCaption(stock,parent,receipt,independentClear) end
        if not independentClear and npcHealth.retirePlate then npcHealth.retirePlate(parent,receipt) end
    end)
    if type(method)~="function" then return end
    receipt.method=method;npcHealth.clears[stock]=receipt;return receipt
end
function npcHealth.hook(region,stock,plate,token,guid,clear)
    if clear.protectedRoot and safe(InCombatLockdown)~=false then return end
    local known,method=cursorMember(region,"SetAlpha")
    local provider=hooksecurefunc
    if not known or type(method)~="function" or not plain(provider) or type(provider)~="function"
        or type(issecurevariable)=="function" and safe(issecurevariable,region,"SetAlpha")~=true then return end
    local old=npcHealth.hooks[region]
    if old and old.accepted and old.current==method
        and (type(AT.NQTStockAlphaMethod)~="function" or AT.NQTStockAlphaMethod(region,stock)==method) then return old end
    local now=safe(GetTime)
    local timeKnown=type(now)=="number" and now==now and now>=0 and now<math.huge
    local same=old and not old.accepted and old.provider==provider and old.current==method
    -- A new ordinary assigned native owner after that exact observed
    -- pool clear may consume the one reserved prior-hook proof credit.
    local rearm=same and old.stock==stock and old.clear==clear and old.rearmTicket
        and old.rearmEpoch<=clear.epoch and old.ownerEpoch<clear.epoch
        and npcHealth.npc(token,plate,guid) and npcHealth.exact(plate,stock,token,clear.method)
        and npcHealth.parts(plate,stock,function(part)return part==region end,true)==region
    if same and not rearm and (old.attempts>=4 or not timeKnown or old.at and old.start and now>=old.start and now<old.at) then return end
    local attempts=same and old.attempts+1 or 1
    local ticket=rearm and old.rearmTicket or nil
    local receipt={provider=provider,current=method,attempts=attempts,start=timeKnown and now or nil,at=timeKnown and now+2^(attempts-1) or nil,
        stock=stock,clear=clear,ownerEpoch=clear.epoch}
    npcHealth.hooks[region]=receipt
    local function observer(self,value)
        if self~=region or npcHealth.hooks[region]~=receipt or not receipt.accepted then return end
        receipt.observed=true
        local row=npcHealth.leases[region]
        if not row or row.releasing or npcHealth.applying==self or not plain(value)
            or type(value)~="number" or not (value>0 and value<=1) then return end
        if npcHealth.npc(row.token,row.plate,row.guid) and npcHealth.same(row,region)==true
            and npcHealth.exact(row.plate,row.stock,row.token,row.clear.method) then
            row.alpha=value
            if not npcHealth.write(region,0) then npcHealth.release(region,row) end
        else npcHealth.release(region,row) end
    end
    local installed
    if clear.protectedRoot and safe(InCombatLockdown)~=false then return end
    if type(AT.NQTObserveStockAlpha)=="function" then
        installed=AT.NQTObserveStockAlpha(region,stock,"vendor-health",observer,ticket)
        if type(installed)=="function" then
            local failed=npcHealth.failedProofs[stock]
            if failed then failed[region]=nil;if not next(failed) then npcHealth.failedProofs[stock]=nil end end
            receipt.current=installed;receipt.accepted=true;return receipt
        elseif receipt.attempts>=4 then
            local failed=npcHealth.failedProofs[stock]
            if not failed then failed=setmetatable({},{__mode="k"});npcHealth.failedProofs[stock]=failed end
            failed[region]=receipt
        end
    else
        local ok,result=pcall(provider,region,"SetAlpha",observer)
        local readable
        readable,installed=cursorMember(region,"SetAlpha")
        if readable and type(installed)=="function" then receipt.current=installed end
        if ok and plain(result) and (result==nil or result==true) and readable and type(installed)=="function"
            and (type(issecurevariable)~="function" or safe(issecurevariable,region,"SetAlpha")==true) then
            receipt.accepted=true;return receipt
        end
    end
end
function npcHealth.hold(region,plate,stock,token,guid,clear,independentOnly,extra)
    if mutedStock[region] then return end -- let existing legacy lease retire first
    local old=npcHealth.leases[region]
    if old and (old.guid~=guid or old.plate~=plate or old.stock~=stock or old.token~=token) then
        npcHealth.release(region,old)
        if npcHealth.leases[region] then return end
        old=nil
    end
    local a=npcHealth.alpha(region)
    if a==nil then
        if old then npcHealth.release(region,old) end
        return
    end
    local witness=npcHealth.hook(region,stock,plate,token,guid,clear)
    -- The shared observer proves itself by invoking the native setter.
    -- Its callbacks may synchronously recycle this plate. Stop visiting
    -- siblings before assigning a zero to the replacement owner.
    if (not old or a~=0 or not witness or not witness.observed)
        and (npcHealth.clears[stock]~=clear or not npcHealth.npc(token,plate,guid)
            or not npcHealth.exact(plate,stock,token,clear.method)) then return true end
    -- The observer's same-alpha self-test may reparent/replace a
    -- particular stock leaf without changing the NPC or the UnitFrame.
    -- The exact named part must still be current before zero is written.
    if (not old or a~=0 or not witness or not witness.observed)
        and (npcHealth.parts(plate,stock,function(part)return part==region end,true)~=region
            or independentOnly and not npcHealth.independent(region,independentOnly)) then
        if old then npcHealth.release(region,old) end
        return
    end
    if not witness then
        if old then npcHealth.release(region,old) end
        return
    end
    local row=old or {plate=plate,stock=stock,token=token,guid=guid,alpha=a}
    row.clear=clear;row.extra=extra==true;row.levelOutline=independentOnly=="level-outline" and true or nil
    row.releasing,row.retryAt,row.retryStart,row.retryDelay=nil,nil,nil,nil
    if old and a~=0 then row.alpha=a end
    npcHealth.leases[region]=row
    if a~=0 or not witness.observed then
        if not npcHealth.write(region,0) or not witness.observed then
            npcHealth.release(region,row);return
        end
    end
end
function npcHealth.scan(plate,token,guid,seen)
    if type(AT.NQTObserveStockClear)~="function" then return false end -- standalone legacy path
    local base,driver=NamePlateBaseMixin,NamePlateDriverFrame
    if not plain(base) or type(base)~="table" or not plain(driver) or type(driver)~="table" then return false end
    if not npcHealth.rootRead(plate) then return true end
    local stock=npcHealth.read(plate,"UnitFrame")
    local current=npcHealth.read(plate,"driverFrame")==driver and type(npcHealth.read(base,"GetUnit"))=="function"
        and npcHealth.read(plate,"unitFrameTemplate")=="NamePlateUnitFrameTemplate" and type(stock)=="table"
    if not current then return false end
    -- Exact stock path does not fall back to unowned generic health masks
    -- if its native ownership or shared observer cannot be verified.
    if not npcHealth.npc(token,plate,guid) then return true end
    local clear=npcHealth.clearReceipt(plate,stock,token,guid)
    if clear then
        local now=safe(GetTime)
        local known=type(now)=="number" and now==now and now>=0 and now<math.huge
        local audit=npcHealth.extraAudit[stock]
        local extended=not audit or audit.clear~=clear or audit.plate~=plate or audit.token~=token or audit.guid~=guid
            or known and (not audit.at or now<audit.at or now>=audit.nextAt)
        if extended then
            local offset=(tonumber(token:match("%d+$")) or 0)%8
            npcHealth.extraAudit[stock]={clear=clear,plate=plate,token=token,guid=guid,
                at=known and now or nil,nextAt=known and now+.85+offset*.1 or nil}
        else
            -- Keep only validated supplemental leases on this exact
            -- stock owner between metadata audits. Ordinary core bar/
            -- badge paths still run at their existing cadence.
            seen[stock]=clear
        end
        npcHealth.parts(plate,stock,function(region,independentOnly,extra)
            seen[region]=true;return npcHealth.hold(region,plate,stock,token,guid,clear,independentOnly,extra)
        end,false,extended)
    end
    return true
end
function npcHealth.finish(seen)
    for region,row in pairs(npcHealth.leases)do
        local deferred=row.extra and not row.releasing and seen[row.stock]==row.clear and row.clear.token==row.token and row.clear.guid==row.guid
        if not seen[region] and not deferred then npcHealth.release(region,row) end
    end
end
function npcHealth.releaseToken(token)
    for region,row in pairs(npcHealth.leases)do
        if row.token==token and not npcHealth.npc(token,row.plate,row.guid) then npcHealth.release(region,row) end
    end
end
function npcHealth.stable()
    local now=safe(GetTime)
    for region,row in pairs(npcHealth.leases)do
        local entry=nameEntries[row.token]
        local witness=npcHealth.hooks[region]
        if row.releasing then
            if type(now)~="number" or not row.retryAt or now<row.retryStart or now>=row.retryAt then return false end
        elseif not entry or entry.plate~=row.plate or entry.guid~=row.guid
            or not witness or not witness.accepted or not witness.observed
            or not row.extra and npcHealth.alpha(region)~=0 then return false end
    end
    return true
end
local function hideOwnCaption(label)
    local row=compactLabels[label]
    if row then row.frame:Hide();if row.marker then row.marker:Hide() end end
end
local function nameOwnerStillMatches(label,owner)
    return combatKnown() and owner and not owner.releasing
        and (compactActive() or npcNameHeight()~=0 and safe(InCombatLockdown)==false and npcHealth.npc(owner.token,owner.plate,owner.guid))
        and isNPC(owner.token)
        and (not owner.protectedRoot or safe(InCombatLockdown)==false and npcHealth.rootRead(owner.plate)
            and npcHealth.captionChild(label,owner.stock,"FontString")
            and npcHealth.read(owner.stock,"name")==label
            and npcHealth.exact(owner.plate,owner.stock,owner.token,owner.clear))
        and (type(label.IsForbidden)~="function" or safe(label.IsForbidden,label)==false)
        and (type(label.IsProtected)~="function" or safe(label.IsProtected,label)==false)
        and (not label.CanBeAccessedInContext or safe(label.CanBeAccessedInContext,label)==true)
        and safe(C_NamePlate.GetNamePlateForUnit,owner.token)==owner.plate
        and stockBindingState(owner.plate,owner.token)==true
        and (not owner.guid or safe(UnitGUID,owner.token)==owner.guid)
        and nameEntries[owner.token] and nameEntries[owner.token].plate==owner.plate
        and clean(safe(label.GetText,label))==owner.wanted
end
local function suppressStockName(label,owner)
    if not combatKnown() then hideOwnCaption(label);return end
    -- Protected base caption uses the independent ordinary alpha receipt
    -- only. Never invoke native Show/Hide or anchor setters on this path.
    if owner and owner.protectedRoot then return end
    if type(label.Hide)~="function" or safe(label.IsShown,label)~=true
        or not nameOwnerStillMatches(label,owner) then return end
    if pcall(label.Hide,label) and safe(label.IsShown,label)==false then owner.hidden=true end
end
local function releaseStockName(label)
    if not combatKnown() then return false end
    local owner=nameLease[label]
    if not owner then return true end
    local state,reason=compactRestoreState(label,owner)
    if reason=="changed" or owner.releasing and state==false then
        nameLease[label]=nil
        return true,"retire" -- no deferred writes onto absent/recycled owner
    end
    if reason=="binding_unknown" then owner.releasing=true;return false end
    if owner.releasing and state~=true then return false end
    if owner.hidden then
        local shown=safe(label.IsShown,label)
        local editable=type(shown)=="boolean"
            and (type(label.IsForbidden)~="function" or safe(label.IsForbidden,label)==false)
            and (type(label.IsProtected)~="function" or safe(label.IsProtected,label)==false)
            and (not label.CanBeAccessedInContext or safe(label.CanBeAccessedInContext,label)==true)
        if not editable then owner.releasing=true;return false end
        if not shown then
            -- Keep the exact original receipt if native restoration is
            -- temporarily rejected. Secure Show hooks are passive while
            -- releasing; later proof must still be the same original owner.
            owner.releasing=true
            if not combatKnown() then return false end
            local ok,result=pcall(label.Show,label)
            if not ok or not plain(result) or result==false or safe(label.IsShown,label)~=true then return false end
        end
    end
    nameLease[label]=nil
    return true
end
local function nameAlphaObserver(self,alpha)
    if not plain(alpha) or type(alpha)~="number" or not (alpha>0 and alpha<=1) then return end
    if not combatKnown() then hideOwnCaption(self);return end
    local owner=nameLease[self]
    if not nameOwnerStillMatches(self,owner) then
        if owner and owner.protectedRoot then hideOwnCaption(self) end
        return
    end
    local replacement=compactLabels[self]
    if npcHealth.setAlpha(self,0) and safe(self.GetAlpha,self)==0 then
        if replacement then replacement.alpha=alpha else mutedStock[self]=alpha end
    end
end
local function ensureNameObserver(label,stock,alphaOnly)
    if stock and type(AT.NQTObserveStockAlpha)=="function" then
        local method=AT.NQTStockAlphaMethod(label,stock)
        if not nameAlphaShared[label] or method~=nameAlphaShared[label] then
            method=AT.NQTObserveStockAlpha(label,stock,"vendor-name",nameAlphaObserver)
            if type(method)~="function" then return false end
            nameAlphaShared[label]=method;nameHooked[label]=true
        end
    elseif not nameHooked[label] and type(hooksecurefunc)=="function" then
        nameHooked[label]=pcall(hooksecurefunc,label,"SetAlpha",nameAlphaObserver)
    end
    if not alphaOnly and not nameShownHooked[label] and type(hooksecurefunc)=="function" then
        local function onShow(self) suppressStockName(self,nameLease[self]) end
        local attached=false
        if type(label.HookScript)=="function" then
            local ok,result=pcall(label.HookScript,label,"OnShow",onShow)
            attached=ok and result~=false
        end
        if not attached then
            if type(label.Show)=="function" then pcall(hooksecurefunc,label,"Show",onShow) end
            if type(label.SetShown)=="function" then
                pcall(hooksecurefunc,label,"SetShown",function(self,shown)
                    if plain(shown) and shown==true then onShow(self) end
                end)
            end
        end
        nameShownHooked[label]=true
    end
    return nameHooked[label]==true
end
local function holdStockName(label,token,plate,guid)
    if stockBindingState(plate,token)~=true or not combatKnown() or type(label.SetAlpha)~="function"
        or type(label.IsForbidden)=="function" and safe(label.IsForbidden,label)~=false
        or type(label.IsProtected)=="function" and safe(label.IsProtected,label)~=false
        or label.CanBeAccessedInContext and safe(label.CanBeAccessedInContext,label)~=true then return end
    local wanted=clean(safe(label.GetText,label))
    if wanted=="" then return end
    local previous=nameLease[label]
    local changed=previous and (previous.token~=token or previous.plate~=plate or previous.wanted~=wanted
        or type(previous.guid)=="string" and type(guid)=="string" and previous.guid~=guid)
    if not previous or changed then
        if changed then nameLease[label]=nil;mutedStock[label]=nil end
        nameLease[label]={token=token,plate=plate,wanted=wanted,guid=guid or safe(UnitGUID,token)}
    elseif not previous.guid and type(guid)=="string" then previous.guid=guid end
    local stock=field(plate,"UnitFrame")
    local exact=stock and field(stock,"name")==label and npcHealth.clears[stock]
    if not ensureNameObserver(label,exact and stock or nil) and exact then
        nameLease[label]=nil;return
    end
    local owner=nameLease[label]
    if owner then
        owner.releasing=nil
        local row=compactLabels[label]
        if row then row.restoreOwner=owner;row.restorePending=nil;row.restoreAt=nil end
    end
    suppressStockName(label,owner)
end
local function muteDuplicate(label)
    if not combatKnown() or type(label.IsForbidden)=="function" and safe(label.IsForbidden,label)~=false
        or type(label.IsProtected)=="function" and safe(label.IsProtected,label)~=false then return end
    local alpha=safe(label.GetAlpha,label)
    if type(alpha)~="number" then return end
    if alpha>0 and combatKnown() and type(label.SetAlpha)=="function" and npcHealth.setAlpha(label,0)
        and safe(label.GetAlpha,label)==0 then mutedStock[label]=alpha end
end
local function releaseDuplicate(label)
    if not combatKnown() then return end
    local owner=nameLease[label]
    local _,reason=compactRestoreState(label,owner)
    local released,terminal=releaseStockName(label)
    if released==false then return end
    if reason=="changed" or terminal=="retire" then mutedStock[label]=nil;return end
    local alpha=safe(label.GetAlpha,label)
    if alpha==0 then
        if not combatKnown() or type(label.IsForbidden)=="function" and safe(label.IsForbidden,label)~=false
            or type(label.IsProtected)=="function" and safe(label.IsProtected,label)~=false then
            if owner then owner.releasing=true;nameLease[label]=owner end
            return
        end
        local ok,result=npcHealth.setAlpha(label,mutedStock[label])
        if not ok or not plain(result) or result==false or safe(label.GetAlpha,label)~=mutedStock[label] then
            if owner then owner.releasing=true;nameLease[label]=owner end
            return
        end
    elseif type(alpha)~="number" then
        if owner then owner.releasing=true;nameLease[label]=owner end
        return
    end
    mutedStock[label]=nil
end
local function compactWritable(label)
    return plain(label) and type(label)=="table"
        and (type(label.IsForbidden)~="function" or safe(label.IsForbidden,label)==false)
        and (type(label.IsProtected)~="function" or safe(label.IsProtected,label)==false)
        and (type(label.CanBeAccessedInContext)~="function" or safe(label.CanBeAccessedInContext,label)==true)
end
local function retireCompact(label,row)
    row.frame:Hide()
    if row.marker then row.marker:Hide() end
    row.text:ClearAllPoints()
    captionHeight[row.text]=nil
    row.colorSource,row.restoreOwner,row.restorePending,row.restoreAt,row.heightRetry=nil,nil,nil,nil,nil
    -- Retain only the prior owned RGBA in a pooled row, not the native
    -- identity/frame receipt.  A new owner must be proved independently.
    local color=row.greenReceipt
    if color then row.greenReceipt={r=color.r,g=color.g,b=color.b,a=color.a} end
    freeLabels[#freeLabels+1]=row
    compactLabels[label]=nil
end
-- Native ClearUnit first sets the base and child unit nil, then invokes
-- OnUnitCleared, before the driver releases this exact stock frame.
-- Restore only the old NPC's own exact stock name sibling receipt here;
-- normal text/GUID reads can already be cold, but no new unit is bound.
function npcHealth.restoreCaption(stock,plate,receipt,independentClear)
    local label=npcHealth.read(stock,"name")
    if receipt.captionLabel then
        local prior=compactLabels[receipt.captionLabel]
        local old=prior and prior.restoreOwner
        if old and old.protectedRoot and old.stock==stock and old.plate==plate and old.token==receipt.token
            and old.guid==receipt.guid then
            prior.frame:Hide();if prior.marker then prior.marker:Hide() end
        end
    end
    if receipt.protectedRoot then
        if not combatKnown() or not npcHealth.captionChild(label,stock,"FontString") then return end
    elseif type(label)~="table" or safe(label.GetParent,label)~=stock
        or safe(label.GetObjectType,label)~="FontString" or not combatKnown() or not cursorEditable(label,true) then return end
    local owner=nameLease[label]
    if not owner or owner.plate~=plate or owner.token~=receipt.token or type(receipt.guid)~="string"
        or owner.guid~=receipt.guid then return end
    local row=compactLabels[label]
    if row and row.restoreOwner~=owner then return end
    if independentClear and not owner.protectedRoot then return end
    if owner.protectedRoot then
        if row then row.frame:Hide();if row.marker then row.marker:Hide() end end
        if safe(InCombatLockdown)~=false or not npcHealth.captionChild(label,stock,"FontString") then return end
        -- The accepted same-stock clear callback positively proves the
        -- old owner is cleared. Restore its exact ordinary alpha only.
    end
    local original=row and row.alpha or mutedStock[label]
    local alpha=npcHealth.alpha(label)
    if alpha==nil or alpha==0 and (type(original)~="number" or original<=0 or original>1) then return end
    owner.releasing=true
    if row then row.frame:Hide();if row.marker then row.marker:Hide() end end
    if alpha==0 then
        local ok,result=npcHealth.setAlpha(label,original)
        if not ok or not plain(result) or result==false or npcHealth.alpha(label)~=original then return end
    end
    if owner.hidden and safe(label.IsShown,label)==false then
        local ok,result=pcall(label.Show,label)
        if not ok or not plain(result) or result==false or safe(label.IsShown,label)~=true then return end
    end
    nameLease[label]=nil;mutedStock[label]=nil
    if row then retireCompact(label,row) end
end
local function releaseCompact(label)
    local row=compactLabels[label]
    if not row then releaseStockName(label);return end
    row.frame:Hide()
    if row.marker then row.marker:Hide() end
    if not combatKnown() then return end
    local owner=nameLease[label] or row.restoreOwner
    if owner and owner.protectedRoot then
        local clear=owner.clearReceipt
        -- A leaf may be denied at the actual native pool clear and become
        -- ordinary while the same stock frame is still empty. The exact
        -- accepted old clear is sufficient only for that old alpha restore.
        -- Never write onto a newly bound unit or inspect the denied base.
        if safe(InCombatLockdown)==false and clear and npcHealth.clears[owner.stock]==clear and clear.cleared
            and clear.token==owner.token and clear.guid==owner.guid and clear.plate==owner.plate
            and cursorEditable(owner.stock) and safe(npcHealth.read(owner.stock,"CanBeAccessedInContext"),owner.stock)==true
            and safe(npcHealth.read(owner.stock,"GetParent"),owner.stock)==owner.plate then
            local readable,unit=cursorMember(owner.stock,"unit")
            local original=npcHealth.read(NamePlateUnitFrameMixin,"OnUnitCleared")
            local method=type(original)=="function" and type(AT.NQTNativeStockClearMethod)=="function"
                and AT.NQTNativeStockClearMethod(owner.stock,original)
            if readable and unit==nil and method==clear.method then
                npcHealth.restoreCaption(owner.stock,owner.plate,clear,true)
                if compactLabels[label]==row then owner.releasing=true;row.restorePending=true end
                return
            end
        end
        local state=compactRestoreState(label,owner)
        if state==nil or not npcHealth.captionChild(label,owner.stock,"FontString") then
            owner.releasing=true;row.restorePending=true;return
        end
        if state==true then
            local alpha=npcHealth.alpha(label)
            if alpha==nil then owner.releasing=true;row.restorePending=true;return end
            if alpha==0 then
                local ok,result=npcHealth.setAlpha(label,row.alpha)
                if not ok or result==false or npcHealth.alpha(label)~=row.alpha then
                    owner.releasing=true;row.restorePending=true;return
                end
            end
        end
        nameLease[label]=nil;retireCompact(label,row);return
    end
    local now=safe(GetTime)
    if row.restorePending and type(now)=="number" and row.restoreAt and now<row.restoreAt then return end
    local function deferRestore()
        row.restorePending=true;row.restoreOwner=owner;owner.releasing=true
        row.restoreAt=type(now)=="number" and now+.25 or nil
    end
    local alpha=safe(label.GetAlpha,label)
    local shown=owner and owner.hidden and safe(label.IsShown,label)
    local blocked=not compactWritable(label) or type(alpha)~="number"
        or owner and owner.hidden and type(shown)~="boolean"
    if row.restorePending or blocked then
        local state=compactRestoreState(label,owner)
        if state~=false then
            deferRestore()
            -- Never invoke original setters during the protected/secret
            -- interval. Retain the hidden replacement row, not a timer
            -- or new native frame hook, until legal restoration is possible.
            if state~=true or blocked then return end
            if owner.hidden and shown==false then
                if not combatKnown() then return end
                if not pcall(label.Show,label) or safe(label.IsShown,label)~=true then return end
            end
            if alpha==0 then
                if not combatKnown() then return end
                local ok,result=npcHealth.setAlpha(label,row.alpha)
                if not ok or result==false or safe(label.GetAlpha,label)~=row.alpha then return end
            end
        end
        -- Definite recycled owner: retire our record without painting or
        -- force-showing the new owner's native region.
        nameLease[label]=nil
    else
        local _,reason=compactRestoreState(label,owner)
        local released,terminal=releaseStockName(label)
        if released==false then
            if owner and compactRestoreState(label,owner)~=false then deferRestore() end
            return
        end
        if reason~="changed" and terminal~="retire" then
            if owner and owner.hidden and safe(label.IsShown,label)~=true and compactRestoreState(label,owner)~=false then
                deferRestore();return
            end
            if alpha==0 then
                if not combatKnown() then return end
                local ok,result=npcHealth.setAlpha(label,row.alpha)
                if not ok or result==false then
                    if compactRestoreState(label,owner)~=false then deferRestore();return end
                end
            end
        end
    end
    retireCompact(label,row)
end
local function measurementAllowed(region)
    if not region then return false end
    if type(region.IsAnchoringRestricted)=="function" and safe(region.IsAnchoringRestricted,region)~=false then return false end
    if type(region.CanBeAccessedInContext)=="function" and safe(region.CanBeAccessedInContext,region)~=true then return false end
    return true
end
local function screenCenter(label)
    if not measurementAllowed(label) or type(label.GetCenter)~="function" then return end
    local ok,x,y=pcall(label.GetCenter,label)
    local scale=safe(label.GetEffectiveScale,label)
    local ui=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    local function valid(v) return plain(v) and type(v)=="number" and v==v and math.abs(v)<1e6 end
    if not ok or not (valid(x) and valid(y) and valid(scale) and scale>0 and valid(ui) and ui>0) then return end
    return x*scale/ui,y*scale/ui,ui
end
-- A stock caption may only be suppressed after its independent replacement
-- actually owns drawable geometry, text and visibility. Native void setters
-- can silently decline; old non-native compatibility frames without getters
-- retain their historical explicit-receipt path.
local function captionMember(region,method)
    local ok,v=pcall(function()return region[method]end)
    if not ok or not plain(v) then return nil,false end
    return v,true
end
local function captionWrite(region,method,...)
    local fn,read=captionMember(region,method)
    if not read or type(fn)~="function" then return false end
    local ok,result=pcall(fn,region,...)
    return ok and plain(result) and result~=false
end
local function captionPointMatches(region,edge,relative,relativeEdge,x,y)
    local getter,read=captionMember(region,"GetPoint")
    if not read then return false end
    if getter==nil then return true end
    if type(getter)~="function" then return false end
    local count,readCount=captionMember(region,"GetNumPoints")
    if not readCount or count~=nil and (type(count)~="function" or safe(count,region)~=1) then return false end
    local ok,a,b,c,d,e=pcall(getter,region,1)
    return ok and plain(a) and plain(b) and plain(c) and plain(d) and plain(e)
        and a==edge and b==relative and c==relativeEdge
        and type(d)=="number" and type(e)=="number"
        and math.abs(d-x)<.01 and math.abs(e-y)<.01
end
local function captionPoint(region,edge,relative,relativeEdge,x,y)
    return captionWrite(region,"ClearAllPoints")
        and captionWrite(region,"SetPoint",edge,relative,relativeEdge,x,y)
        and captionPointMatches(region,edge,relative,relativeEdge,x,y)
end
-- If an owned caption rejects only a new height, retain its prior
-- drawable position and retry at the existing bounded metadata cadence.
-- A different setting or ordinary anchor change is immediately eligible.
local function mayTryCaptionHeight(row,wanted)
    local retry=row.heightRetry
    if not retry or retry.wanted~=wanted then return true end
    local now=safe(GetTime)
    return type(now)=="number" and now==now and now>=0 and now<math.huge
        and (type(retry.at)~="number" or now<retry.at or now-retry.at>=.5)
end
local function captionFont(region,path,points,flags)
    local setter,write=captionMember(region,"SetFont")
    local getter,read=captionMember(region,"GetFont")
    if not write or not read or type(setter)~="function" then return false end
    local accepted,result=pcall(setter,region,path,points,flags)
    if not accepted or not plain(result) or result==false then return false end
    if getter==nil then return true end
    -- Current native SetFont has a non-nil boolean success receipt.
    if result~=true or type(getter)~="function" then return false end
    local ok,p,s,f=pcall(getter,region)
    return ok and plain(p) and plain(s) and plain(f) and type(p)=="string"
        and p:lower():gsub("\\","/")==path:lower():gsub("\\","/")
        and type(s)=="number" and math.abs(s-points)<.01 and (f or "")==flags
end
local function captionText(region,caption)
    if not captionWrite(region,"SetText",caption) then return false end
    local getter,read=captionMember(region,"GetText")
    return read and (getter==nil or type(getter)=="function" and safe(getter,region)==caption)
end
local function captionOwned(row)
    local parent,read=captionMember(row.frame,"GetParent")
    if not read or parent~=nil and (type(parent)~="function" or safe(parent,row.frame)~=UIParent) then return false end
    local textParent,readText=captionMember(row.text,"GetParent")
    return readText and (textParent==nil or type(textParent)=="function" and safe(textParent,row.text)==row.frame)
end
-- The ordinary independent FontString created by NQT owns its color.
-- Never set the color of a native/Plater label.  Record the old owned
-- RGBA so an uncertain or recycled same-slot caption cannot inherit green.
function npcHealth.ownedCaptionColor(row)
    if not captionOwned(row) or not compactWritable(row.frame) or not compactWritable(row.text)
        or safe(row.frame.GetParent,row.frame)~=UIParent or safe(row.text.GetParent,row.text)~=row.frame then return end
    local getter,read=captionMember(row.text,"GetTextColor")
    if not read or type(getter)~="function" then return end
    local ok,r,g,b,a=pcall(getter,row.text)
    local function component(v)return plain(v) and type(v)=="number" and v>=0 and v<=1 end
    if ok and component(r) and component(g) and component(b) and component(a) then return r,g,b,a end
end
function npcHealth.writeCaptionColor(row,r,g,b,a)
    local x,y,z,w=npcHealth.ownedCaptionColor(row)
    if x==nil then return false end
    if math.abs(x-r)<.001 and math.abs(y-g)<.001 and math.abs(z-b)<.001 and math.abs(w-a)<.001 then return true end
    if not captionWrite(row.text,"SetTextColor",r,g,b,a) then return false end
    x,y,z,w=npcHealth.ownedCaptionColor(row)
    return x~=nil and math.abs(x-r)<.001 and math.abs(y-g)<.001 and math.abs(z-b)<.001 and math.abs(w-a)<.001
end
function npcHealth.returnCaptionColor(row)
    local prior=row.greenReceipt
    if not prior then return true end
    if not npcHealth.writeCaptionColor(row,prior.r,prior.g,prior.b,prior.a) then return false end
    if row.greenReceipt~=prior then return false end
    row.greenReceipt=nil
    return true
end
function npcHealth.tintCaption(label,row,proofs)
    local owner=row.restoreOwner
    local function current()
        local e=owner and nameEntries[owner.token]
        return e and e.plate==owner.plate and e.lastName==label and e.guid==owner.guid
            and compactLabels[label]==row and row.restoreOwner==owner and nameLease[label]==owner
            and not owner.releasing and safe(row.frame.IsShown,row.frame)==true
    end
    -- Reuse the positive identity receipt already sampled by the normal
    -- health pass; never schedule a new scan or tint a title. Before a
    -- changed owned color, reprove the exact current friendly Creature.
    local prior=row.greenReceipt
    if not current() then return end
    if proofs[owner.token]~=owner.guid then
        if prior and not npcHealth.returnCaptionColor(row) and current() then row.frame:Hide() end
        return
    end
    local r,g,b,a=npcHealth.ownedCaptionColor(row)
    if r==nil then return end
    if math.abs(r-.20)<.001 and math.abs(g-1)<.001 and math.abs(b-.25)<.001 then return end
    if prior and prior.owner==owner and prior.refused then return end
    if not npcHealth.npc(owner.token,owner.plate,owner.guid) or not current() then return end
    local receipt=prior or {r=r,g=g,b=b,a=a,owner=owner,label=label,token=owner.token,plate=owner.plate,guid=owner.guid,caption=row.caption}
    row.greenReceipt=receipt
    local painted=npcHealth.writeCaptionColor(row,.20,1,.25,a)
    -- A native event can re-enter while the independently owned setter
    -- runs.  Never restore or hide a different/reused caption, and never
    -- write native stock to recover our color.
    if not current() or row.greenReceipt~=receipt then return end
    local stillFriendly=npcHealth.npc(owner.token,owner.plate,owner.guid)
    if not current() or row.greenReceipt~=receipt then return end
    if not painted or not stillFriendly then
        local restored=npcHealth.returnCaptionColor(row)
        if current() then
            if not restored or not stillFriendly then row.frame:Hide()
            elseif not painted then
                receipt.refused=true;row.greenReceipt=receipt
            end
        end
    end
end
local function captionVisible(row)
    for _,region in ipairs({row.frame,row.text})do
        local visible,read=captionMember(region,"IsVisible")
        if not read or visible~=nil and (type(visible)~="function" or safe(visible,region)~=true) then return false end
        local getter,readAlpha=captionMember(region,"GetEffectiveAlpha")
        if not readAlpha then return false end
        -- FontString's documented direct alpha plus its parent effective
        -- alpha is sufficient on clients without a region-effective getter.
        if getter==nil then getter,readAlpha=captionMember(region,"GetAlpha") end
        if not readAlpha then return false end
        if getter~=nil then
            local alpha=safe(getter,region)
            if type(alpha)~="number" or not (alpha>0 and alpha<=1) then return false end
        end
    end
    return true
end
local function captionShown(row)
    if not captionOwned(row) then return false end
    if safe(row.frame.IsShown,row.frame)~=true and not captionWrite(row.frame,"Show") then return false end
    return safe(row.frame.IsShown,row.frame)==true and captionVisible(row)
end
function npcHealth.protectedCaptionParts(plate,stock,token,guid)
    local known,protected=npcHealth.rootRead(plate)
    if not known or not protected or not npcHealth.npc(token,plate,guid)
        or not npcHealth.exact(plate,stock,token) then return end
    local label=npcHealth.read(stock,"name")
    local bar=npcHealth.read(stock,"HealthBarsContainer")
    if not npcHealth.captionChild(label,stock,"FontString") or not npcHealth.captionChild(bar,stock,"Frame")
        or safe(npcHealth.read(bar,"IsAnchoringRestricted"),bar)~=false
        or not measurementAllowed(bar) then return end
    local name=safe(UnitName,token)
    if type(name)~="string" or clean(name)=="" or clean(safe(label.GetText,label))~=clean(name)
        or npcHealth.alpha(label)==nil then return end
    local row=compactLabels[label]
    local owner=row and row.restoreOwner
    if not owner or not owner.protectedRoot or owner.plate~=plate or owner.token~=token or owner.guid~=guid then
        -- Replace only actually drawable original stock text. An already
        -- invisible native caption may belong to another presentation path.
        local alpha=safe(npcHealth.read(label,"GetEffectiveAlpha"),label)
        if safe(npcHealth.read(label,"IsVisible"),label)~=true or type(alpha)~="number" or alpha<=0 or alpha>1 then return end
    end
    return label,bar
end
local function drawCompact(label,points,x,y,above,anchor,underBar,token,plate,guid,protectedRoot,height)
    height=height or 0
    if not UIParent or not label or not (above or anchor or underBar or x and y) or not compactWritable(label)
        or type(label.SetAlpha)~="function" then return end
    local caption=safe(label.GetText,label)
    if type(caption)~="string" or caption=="" then return end
    local stock=field(plate,"UnitFrame")
    if protectedRoot then
        local current,bar=npcHealth.protectedCaptionParts(plate,stock,token,guid)
        if current~=label or bar~=underBar then return end
    end
    if stock and field(stock,"name")==label and type(AT.NQTObserveStockAlpha)=="function"
        and field(plate,"unitFrameTemplate")=="NamePlateUnitFrameTemplate" then
        local clear=npcHealth.clearReceipt(plate,stock,token,guid)
        if not clear or not ensureNameObserver(label,stock,protectedRoot) then return end
    end
    local ok,path,_,flags=pcall(label.GetFont,label)
    if not ok or not plain(path) or not plain(flags) or type(path)~="string" or path==""
        or flags~=nil and type(flags)~="string" then
        -- Font information is cosmetic, not identity. Our independent
        -- fixed-size NPC text can use the same known default as the
        -- existing fallback, without borrowing restricted native data.
        path=plain(STANDARD_TEXT_FONT) and type(STANDARD_TEXT_FONT)=="string" and STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        flags="OUTLINE"
    end
    flags=flags or ""
    local alpha=safe(label.GetAlpha,label)
    if type(alpha)~="number" then return end
    local row=compactLabels[label]
    if row and row.restoreOwner then
        -- The caller already proved the current plate and read its native
        -- GUID during classification. Compare that receipt here instead of
        -- adding a full set of per-label native calls to every crowded pass.
        local owner=row.restoreOwner
        if owner.token~=token or owner.plate~=plate or owner.wanted~=clean(caption)
            or type(owner.guid)=="string" and type(guid)=="string" and owner.guid~=guid then
            nameLease[label]=nil;mutedStock[label]=nil;retireCompact(label,row);row=nil
        elseif row.restorePending and compactRestoreState(label,owner)~=true then return end
    end
    if not row then
        if alpha<=0 then return end
        row=table.remove(freeLabels)
        if not row then
            local frame=safe(CreateFrame,"Frame",nil,UIParent)
            if not frame then return end
            frame:Hide()
            frame:EnableMouse(false)
            if frame.SetFrameStrata then frame:SetFrameStrata("MEDIUM") end
            frame:SetFrameLevel(6)
            row={frame=frame,text=frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")}
            if row.text.SetJustifyH then row.text:SetJustifyH("CENTER") end
        end
        if row.marker then row.marker:Hide() end
        row.x,row.y,row.above,row.anchor,row.underBar,row.height=nil,nil,nil,nil,nil,nil
        row.heightRetry=nil
    end
    local requestedHeight=height
    local sameBase=row.x==x and row.y==y and row.above==above and row.anchor==anchor and row.underBar==underBar
    if sameBase and row.height~=nil and row.height~=height and not mayTryCaptionHeight(row,height) then height=row.height end
    if not sameBase or row.height~=height then
        local function place(offset)
            if above then return captionPoint(row.text,"TOP",above,"BOTTOM",0,-3) end
            if underBar then
                -- The lower edge of the hidden bar is closer to the NPC's
                -- head. Text extends down from it and stays clear of ! and ?.
                return captionPoint(row.text,"TOP",underBar,"BOTTOM",0,-5+offset)
            end
            if anchor then return captionPoint(row.text,"CENTER",anchor,"CENTER",0,offset) end
            return captionPoint(row.text,"CENTER",UIParent,"BOTTOMLEFT",x,y+offset)
        end
        local anchored=place(height)
        -- Height-only refusal is not permission to jump to the legacy
        -- different native anchor (which would move other owned markers).
        -- Restore exactly the previously accepted own geometry instead.
        if not anchored and sameBase and row.height~=nil and row.height~=height
            and compactLabels[label]==row and captionOwned(row) and place(row.height) then
            row.heightRetry={wanted=requestedHeight,at=safe(GetTime)}
            height=row.height;anchored=true
        end
        if not anchored then
            row.x,row.y,row.above,row.anchor,row.underBar,row.height=nil,nil,nil,nil,nil,nil
            row.heightRetry=nil;captionHeight[row.text]=nil
            row.frame:Hide()
            if not compactLabels[label] then freeLabels[#freeLabels+1]=row end
            return
        end
        row.x,row.y,row.above,row.anchor,row.underBar,row.height=x,y,above,anchor,underBar,height
        captionHeight[row.text]=height
    end
    if height==requestedHeight then row.heightRetry=nil end
    if row.points~=points or row.path~=path or row.flags~=flags then
        if not captionFont(row.text,path,points,flags) then
            row.frame:Hide();row.points,row.path,row.flags=nil,nil,nil
            if not compactLabels[label] then row.text:ClearAllPoints();freeLabels[#freeLabels+1]=row end
            return
        end
        row.points,row.path,row.flags=points,path,flags
    end
    if row.caption~=caption then
        if not captionText(row.text,caption) then
            row.frame:Hide();row.caption=nil
            if not compactLabels[label] then freeLabels[#freeLabels+1]=row end
            return
        end
        row.caption=caption
    end
    local green=row.greenReceipt
    local sameGreen=green and green.label==label and green.token==token and green.plate==plate
        and green.guid==guid and green.caption==caption
    if row.colorSource~=label and not sameGreen then
        -- A reused own caption must first return its previous pre-green
        -- color, even if the new native label has no readable color.
        -- This does not inspect or set the old/native label.
        if row.greenReceipt and not npcHealth.returnCaptionColor(row) then
            row.frame:Hide()
            if not compactLabels[label] then row.text:ClearAllPoints();freeLabels[#freeLabels+1]=row end
            return
        end
        if type(label.GetTextColor)=="function" then
            local color,r,g,b=pcall(label.GetTextColor,label)
            if color and plain(r) and plain(g) and plain(b) and type(r)=="number" and type(g)=="number" and type(b)=="number" then
                row.text:SetTextColor(r,g,b)
                row.colorSource=label
            end
        end
    end
    if not captionShown(row) then
        row.frame:Hide()
        if not compactLabels[label] then freeLabels[#freeLabels+1]=row end
        return
    end
    if protectedRoot then
        local current,bar=npcHealth.protectedCaptionParts(plate,stock,token,guid)
        local clear=npcHealth.clears[stock]
        local point=npcHealth.read(row.text,"GetPoint")
        local count=npcHealth.read(row.text,"GetNumPoints")
        local visible=safe(npcHealth.read(row.text,"IsVisible"),row.text)==true
            and safe(npcHealth.read(row.frame,"IsVisible"),row.frame)==true
        local alpha=safe(npcHealth.read(row.text,"GetEffectiveAlpha"),row.text)
        if current~=label or bar~=underBar or not clear or not captionOwned(row)
            or type(point)~="function" or type(count)~="function" or safe(count,row.text)~=1
            or not visible or type(alpha)~="number" or alpha<=0 or alpha>1
            or safe(npcHealth.read(row.text,"GetText"),row.text)~=caption
            or not captionPointMatches(row.text,"TOP",bar,"BOTTOM",0,-5+height) then
            row.frame:Hide();if not compactLabels[label] then freeLabels[#freeLabels+1]=row end;return
        end
        local owner={token=token,plate=plate,guid=guid,wanted=clean(caption),protectedRoot=true,stock=stock,clear=clear.method,clearReceipt=clear}
        if row.restoreOwner and row.restoreOwner.protectedRoot then owner=row.restoreOwner;owner.releasing=nil end
        nameLease[label]=owner;row.restoreOwner=owner
    end
    if alpha>0 then
        local bound
        if protectedRoot then
            local current,bar=npcHealth.protectedCaptionParts(plate,stock,token,guid)
            bound=current==label and bar==underBar
        else bound=stockBindingState(plate,token)==true end
        if not combatKnown() or not bound then
            row.frame:Hide()
            if not compactLabels[label] then
                if protectedRoot then nameLease[label]=nil;row.restoreOwner=nil end
                row.text:ClearAllPoints();freeLabels[#freeLabels+1]=row
            end
            return
        end
        local hidden,result=npcHealth.setAlpha(label,0)
        if not hidden or protectedRoot and (not plain(result) or result==false) or safe(label.GetAlpha,label)~=0 then
            row.frame:Hide()
            if not compactLabels[label] then
                if protectedRoot then nameLease[label]=nil;row.restoreOwner=nil end
                row.text:ClearAllPoints();freeLabels[#freeLabels+1]=row
            end
            return
        end
        row.alpha=alpha
    end
    compactLabels[label]=row
    if protectedRoot then npcHealth.clears[stock].captionLabel=label end
    return row.text
end
-- The visible NPC caption and native plate can have different centers
-- during the near/far layout transition. Prefer our actually rendered
-- caption; use the exact plate only when no caption is available.
local independentRaid=setmetatable({},{__mode="k"})
local function raidIndexFor(token,plate)
    local function read(unit)
        if type(GetRaidTargetIndex)~="function" then return end
        local ok,index=pcall(GetRaidTargetIndex,unit)
        if not ok then return end
        -- Only pass an opaque index directly to Blizzard's texture helper.
        -- Do not compare, format, persist or derive numbers from it.
        if not plain(index) then return index,true end
        if type(index)=="number" and index>=1 and index<=8 and index%1==0 then return index,false end
    end
    local index,opaque=read(token)
    if plain(index) and index then return index,false end
    if safe(C_NamePlate.GetNamePlateForUnit,"target")==plate and safe(UnitIsUnit,token,"target")==true then
        local target,targetOpaque=read("target")
        if plain(target) and target then return target,false end
        if targetOpaque and not opaque then return target,true end
    end
    return index,opaque
end
-- Exact Blizzard stock path. The base can be a read-only identity
-- anchor. Only the ordinary attached raid texture can lend its alpha.
-- The detached copy follows the actual current caption, including Y offset.
function npcHealth.releaseMark(receipt,cleared)
    local m=receipt.mark
    if not m then return end
    m.marker:Hide()
    if not cleared then
        if not combatKnown() or safe(UnitGUID,m.token)~=m.guid
            or safe(npcHealth.read(m.stock,"GetParent"),m.stock)~=m.plate
            or npcHealth.read(m.stock,"unit")~=m.token then return end
    end
    if not cursorEditable(m.stock) or npcHealth.read(m.stock,"RaidTargetFrame")~=m.host
        or not npcHealth.captionChild(m.host,m.stock,"Frame")
        or npcHealth.read(m.host,"RaidTargetIcon")~=m.art
        or not npcHealth.captionChild(m.art,m.host,"Texture") then return end
    local alpha=npcHealth.alpha(m.art)
    if alpha and (alpha~=0 or npcHealth.setAlpha(m.art,m.alpha) and npcHealth.alpha(m.art)==m.alpha) then
        receipt.mark=nil
    end
end
-- Region alpha is not Frame alpha in build 71619. Only use an ordinary
-- attached visible region and its exact ordinary parent. A present but
-- refused/opaque effective getter is not evidence for a fallback.
function npcHealth.markerAlpha(region,expectedParent)
    local kind=safe(npcHealth.read(region,"GetObjectType"),region)
    if kind~="FontString" and kind~="Texture" or not npcHealth.captionChild(region,expectedParent,kind) then return end
    if safe(npcHealth.read(region,"IsVisible"),region)~=true then return end
    local known,effective=cursorMember(region,"GetEffectiveAlpha")
    if not known then return end
    if effective~=nil then
        local value=safe(effective,region)
        if type(value)=="number" and value>0 and value<=1 then return value end
        return
    end
    local own=npcHealth.alpha(region)
    if not own or own<=0 then return end
    local ignoring=safe(npcHealth.read(region,"IsIgnoringParentAlpha"),region)
    if ignoring==true then return own end
    if ignoring~=false or not cursorEditable(expectedParent)
        or safe(npcHealth.read(expectedParent,"IsVisible"),expectedParent)~=true then return end
    local parentAlpha=safe(npcHealth.read(expectedParent,"GetEffectiveAlpha"),expectedParent)
    if type(parentAlpha)=="number" and parentAlpha>0 and parentAlpha<=1 then return own*parentAlpha end
end
function npcHealth.centerMark(token,plate,guid,stock,receipt,seen,fallback)
    local host=npcHealth.read(stock,"RaidTargetFrame")
    if not npcHealth.captionChild(host,stock,"Frame") or safe(host.IsVisible,host)~=true then return end
    local art=npcHealth.read(host,"RaidTargetIcon")
    if not npcHealth.captionChild(art,host,"Texture") or safe(art.IsVisible,art)~=true then return end
    local old=receipt.mark
    if old and (old.token~=token or old.guid~=guid or old.plate~=plate or old.art~=art or old.host~=host) then return end
    local alpha=npcHealth.alpha(art)
    if not alpha or alpha==0 and not old then return end
    local reaction=safe(UnitReaction,token,"player")
    if type(reaction)~="number" or not (reaction>=5 and reaction<=8) then return end
    for _,key in ipairs({"unitFramePlater","unitFrame"}) do
        local ok,other=cursorMember(plate,key)
        if not ok or other and other~=stock then return end
    end
    local name=npcHealth.read(stock,"name")
    if not npcHealth.captionChild(name,stock,"FontString") then return end
    local compact=compactLabels[name]
    -- Stock may hide the name independently of the raid target. Only
    -- follow the replacement caption drawn for this plate in this pass.
    local label,labelParent=name,stock
    if compact then
        if not captionOwned(compact) then return end
        label,labelParent=compact.text,compact.frame
    end
    if fallback and safe(name.IsShown,name)==false and captionOwned(fallback) then
        label,labelParent=fallback.text,fallback.frame
    end
    local value=clean(safe(UnitName,token))
    if not value or value=="" or clean(safe(label.GetText,label))~=value
        or safe(label.IsVisible,label)~=true or safe(label.IsAnchoringRestricted,label)~=false then return end
    local visible=npcHealth.markerAlpha(label,labelParent)
    local parentAlpha=safe(host.GetEffectiveAlpha,host)
    if type(visible)~="number" or not (visible>0 and visible<=1)
        or type(parentAlpha)~="number" or not (parentAlpha>0 and parentAlpha<=1) then return end
    local index,opaque=raidIndexFor(token,plate)
    if opaque or not index or type(SetRaidTargetIconTexture)~="function" then return end
    local row=independentRaid[plate]
    if not row then
        local holder=safe(CreateFrame,"Frame",nil,UIParent)
        if not holder then return end
        holder:EnableMouse(false);holder:SetFrameStrata("MEDIUM");holder:SetFrameLevel(8)
        holder:SetSize(1,1);holder:SetPoint("CENTER",UIParent,"CENTER")
        row={frame=holder};independentRaid[plate]=row
    end
    local icon=row.marker
    if not icon then
        icon=row.frame:CreateTexture(nil,"OVERLAY",nil,1);icon:Hide()
        row.marker=icon
    end
    if not row.stockReady then
        if not captionWrite(icon,"SetTexture","Interface\\TargetingFrame\\UI-RaidTargetingIcons")
            or not captionWrite(icon,"SetSize",44,44) then return end
        local texture=safe(icon.GetTexture,icon)
        local ok,width,height=pcall(icon.GetSize,icon)
        if not ok or not plain(width) or not plain(height) or width~=44 or height~=44
            or not (type(texture)=="string" and texture~="" or type(texture)=="number" and texture>0) then return end
        row.stockReady=true
    end
    if not captionPointMatches(icon,"BOTTOM",label,"TOP",0,5)
        and not captionPoint(icon,"BOTTOM",label,"TOP",0,5) then return end
    -- 71619 SetRaidTargetIconTexture forwards the index to SetSpriteSheetCell.
    -- Never compare, persist or infer a secret cell from resulting coordinates.
    local ok,result=pcall(SetRaidTargetIconTexture,icon,index)
    if not ok or not plain(result) or result==false then return end
    icon:Show()
    local opacity=npcHealth.markerAlpha(icon,row.frame)
    if safe(icon.IsVisible,icon)~=true or type(opacity)~="number" or not (opacity>0 and opacity<=1)
        or not npcHealth.npc(token,plate,guid) or not npcHealth.exact(plate,stock,token,receipt.method)
        or receipt.cleared or npcHealth.read(stock,"RaidTargetFrame")~=host
        or npcHealth.read(host,"RaidTargetIcon")~=art or safe(art.IsVisible,art)~=true
        or npcHealth.alpha(art)~=alpha or safe(InCombatLockdown)~=false then icon:Hide();return end
    if alpha>0 then
        local mark={marker=icon,host=host,art=art,stock=stock,plate=plate,token=token,guid=guid,alpha=alpha}
        receipt.mark=mark
        local applied,reply=npcHealth.setAlpha(art,0)
        if not applied or not plain(reply) or reply==false or npcHealth.alpha(art)~=0 or receipt.mark~=mark then
            icon:Hide();return
        end
    end
    seen[plate]=true
end
local function syncNPCRaidMarker(row,token,plate,seen,caption)
    local function clearMarker() if row and row.marker then row.marker:Hide() end end
    if not seen then return clearMarker() end
    local index,opaque=raidIndexFor(token,plate)
    local hasIndex=opaque or index~=nil
    local stock=field(plate,"UnitFrame") or plate
    local custom=field(plate,"unitFramePlater") or field(plate,"unitFrame") or stock
    local sources,regions={},{}
    local function visible(region)
        return safe(region.IsVisible or region.IsShown,region)
    end
    local function canMute(region)
        return region and safe(region.IsForbidden,region)~=true and safe(region.IsProtected,region)~=true
            and type(region.SetAlpha)=="function"
            and (not region.CanBeAccessedInContext or safe(region.CanBeAccessedInContext,region)==true)
            and type((safe(region.GetAlpha,region)))=="number"
    end
    local unmanaged
    local function consider(frame,root)
        if not frame or regions[frame] then return end
        regions[frame]=true
        local source=field(frame,"RaidTargetIcon") or field(frame,"raidTargetIcon")
            or (not root and (field(frame,"Icon") or field(frame,"icon")))
        if not source and not root and safe(frame.IsForbidden,frame)~=true and type(frame.GetRegions)=="function" then
            local function inspect(ok,...)
                if not ok then return end
                for i=1,math.min(select("#",...),12) do
                    local part=select(i,...)
                    if plain(part) and type(part)=="table" and safe(part.GetObjectType,part)=="Texture"
                        and visible(part)==true then return part end
                end
            end
            source=inspect(pcall(frame.GetRegions,frame))
        end
        if root and not source then return end
        source=source or frame
        local artVisible=visible(source)
        local live=visible(frame)~=false and artVisible~=false and
            (artVisible==true or mutedStock[source] or mutedStock[frame])
        if not live and not (hasIndex and artVisible~=false and visible(frame)==nil and canMute(frame)) then return end
        local container=not root and source~=frame and canMute(frame) and frame or nil
        local hide=container or canMute(source) and source or nil
        if not hide then unmanaged=true;return end
        sources[#sources+1]={hide=hide,source=source,container=container}
    end
    for _,owner in ipairs({stock,plate,custom}) do
        -- The native/Plater close layout may put the marker on a different
        -- owner from the far layout. Never select generic root icon regions.
        consider(field(owner,"RaidTargetFrame"),false)
        consider(field(owner,"raidTargetFrame"),false)
        consider(field(owner,"PlaterRaidTargetFrame"),false)
        consider(owner,true)
    end
    consider(field(plate,"RaidTarget"),false)
    if unmanaged or #sources==0 then return clearMarker() end
    if not row then
        if not UIParent then return end
        local holder=safe(CreateFrame,"Frame",nil,UIParent)
        if not holder then return end
        holder:EnableMouse(false)
        if holder.SetFrameStrata then holder:SetFrameStrata("MEDIUM") end
        holder:SetFrameLevel(8)
        row={frame=holder}
        independentRaid[plate]=row
    end
    if not row.marker then
        local tex=row.frame:CreateTexture(nil,"OVERLAY",nil,1)
        tex:Hide()
        row.marker=tex
        row.markerSize=nil
    end
    -- Anchor to the visible name's top center, not a Blizzard frame
    -- whose side offset/anchor permissions change in the close layout.
    local anchor=caption or plate
    if row.markerAnchor~=anchor or row.markerPlate~=plate then
        row.marker:ClearAllPoints()
        local ok,result=pcall(row.marker.SetPoint,row.marker,"BOTTOM",anchor,"TOP",0,4)
        if not ok or result==false then
            row.markerAnchor,row.markerPlate=nil,nil
            return clearMarker()
        end
        row.markerAnchor,row.markerPlate=anchor,plate
    end
    local size=44
    if size~=row.markerSize then row.marker:SetSize(size,size);row.markerSize=size end
    local painted=false
    if hasIndex and type(SetRaidTargetIconTexture)=="function" then
        row.marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        row.marker:SetTexCoord(0,0,0,0)
        local ok,result=pcall(SetRaidTargetIconTexture,row.marker,index)
        painted=ok and result~=false
    end
    if not painted and hasIndex and not opaque then
        local applied,result=pcall(row.marker.SetTexture,row.marker,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_"..index)
        if applied and result~=false then painted=pcall(row.marker.SetTexCoord,row.marker,0,1,0,1) end
    end
    if not painted then
        -- Only transfer ordinary atlas/texture coordinates from identified
        -- native artwork. Do not infer a mark from a generic plate icon.
        local function copy(source)
            local atlas=safe(source.GetAtlas,source)
            if type(atlas)=="string" and atlas~="" and type(row.marker.SetAtlas)=="function" then
                local ok,result=pcall(row.marker.SetAtlas,row.marker,atlas,false)
                return ok and result~=false
            elseif type(source.GetTexCoord)=="function" then
                local texture=safe(source.GetTexture,source)
                if type(texture)~="string" and type(texture)~="number" then return false end
                local function copyUV(ok,...)
                    local count=select("#",...)
                    if not ok or count~=4 and count~=8 then return false end
                    for i=1,count do
                        local value=select(i,...)
                        if not plain(value) or type(value)~="number" or value<0 or value>1 or value~=value then return false end
                    end
                    if row.marker:SetTexture(texture)==false then return false end
                    return pcall(row.marker.SetTexCoord,row.marker,...)
                end
                return copyUV(pcall(source.GetTexCoord,source))
            end
        end
        for _,part in ipairs(sources) do if copy(part.source) then painted=true;break end end
    end
    if not painted then return clearMarker() end
    local masked={}
    for _,part in ipairs(sources) do
        local hidden=part.hide
        muteDuplicate(hidden)
        if safe(hidden.GetAlpha,hidden)~=0 then return clearMarker() end
        if mutedStock[hidden] then masked[hidden]=true end
        if part.container and part.source~=hidden and canMute(part.source) then
            muteDuplicate(part.source)
            if mutedStock[part.source] then masked[part.source]=true end
        end
    end
    for region in pairs(masked) do seen[region]=true end
    row.marker:Show()
end
local captionFallback=setmetatable({},{__mode="k"})
function npcHealth.retirePlate(plate,receipt)
    local entry=nameEntries[receipt.token]
    if not entry or entry.plate~=plate or entry.guid~=receipt.guid then return end
    local fallback=captionFallback[plate]
    if fallback then
        fallback.frame:Hide()
        if fallback.heightRetry or fallback.height and fallback.height~=0 then
            fallback.heightRetry,fallback.height=nil,nil;captionHeight[fallback.text]=nil
        end
    end
    local own=independentRaid[plate]
    if own and own.marker then own.marker:Hide() end
    -- Only NQT-owned vendor/caption art and retries, no native frame write.
    clear(receipt.token)
end
local function drawFallbackCaption(plate,caption,size,bar,height)
    height=height or 0
    if not UIParent or caption=="" then return end
    local item=captionFallback[plate]
    if not item then
        local frame=safe(CreateFrame,"Frame",nil,UIParent)
        if not frame then return end
        frame:Hide();frame:EnableMouse(false);frame:SetFrameLevel(6)
        if frame.SetFrameStrata then frame:SetFrameStrata("MEDIUM") end
        item={frame=frame,text=frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")}
        if item.text.SetJustifyH then item.text:SetJustifyH("CENTER") end
        captionFallback[plate]=item
    end
    local anchor=bar or plate
    local requestedHeight=height
    local sameBase=item.anchor==anchor and item.caption==caption
    if sameBase and item.height~=nil and item.height~=height and not mayTryCaptionHeight(item,height) then height=item.height end
    if item.anchor~=anchor or item.height~=height then
        local function place(offset)
            return captionPoint(item.text,"TOP",anchor,"BOTTOM",0,(bar and -5 or 1)+offset)
        end
        local anchored=place(height)
        if not anchored and sameBase and item.height~=nil and item.height~=height
            and captionOwned(item) and place(item.height) then
            item.heightRetry={wanted=requestedHeight,at=safe(GetTime)}
            height=item.height;anchored=true
        end
        if not anchored then
            item.anchor,item.height,item.heightRetry=nil,nil,nil
            captionHeight[item.text]=nil;item.frame:Hide();return
        end
        item.anchor,item.height=anchor,height
        captionHeight[item.text]=height
    end
    if height==requestedHeight then item.heightRetry=nil end
    if item.size~=size then
        if not captionFont(item.text,STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size,"OUTLINE") then
            item.size=nil;item.frame:Hide();return
        end
        item.text:SetTextColor(.20,1,.25);item.size=size
    end
    if item.caption~=caption then
        if not captionText(item.text,caption) then item.caption=nil;item.frame:Hide();return end
        item.caption=caption
    end
    if not captionShown(item) then item.frame:Hide();return end
    return item.text
end
local compactRefFields={"UnitFrame","unitFramePlater","unitFrame","CurrentUnitNameString"}
local function compactRefs(plate)
    local refs={}
    for _,key in ipairs(compactRefFields)do
        local ok,value=pcall(function()return plate[key]end)
        if not ok or not plain(value) then return end
        refs[key]=value
    end
    return refs
end
local lastCompactAudit
local function syncCompactNames()
    lastCompactAudit=safe(GetTime)
    local seen,duplicates,raidSeen,ownedNames,captionSeen,healthSeen={},{},{},{},{},{}
    local combat=safe(InCombatLockdown)
    if combat~=true and combat~=false then
        -- Unknown native lockdown is neither ordinary out-of-combat nor
        -- confirmed legal friendly visual work. Hide only our own art;
        -- exact existing native leases remain pending for lawful recovery.
        lastCompactAudit=nil
        for label in pairs(compactLabels)do hideOwnCaption(label) end
        for _,row in pairs(captionFallback)do row.frame:Hide() end
        for _,row in pairs(independentRaid)do if row.marker then row.marker:Hide() end end
        return
    end
    -- Native health-only styling does not depend on caption construction,
    -- vendor discovery or the vendor icon setting when Friendly Names
    -- remains selected. Continue to reject unknown native ownership.
    local exactHealthByToken,rootReadableByToken,friendlyColorProofs={},{},{}
    if compactActive() or npcHealth.active() then
        local nativeScan=type(AT.NQTObserveStockClear)=="function" and plain(NamePlateDriverFrame)
            and type(NamePlateDriverFrame)=="table"
        for token,e in pairs(nameEntries) do
            local allowed=not nativeScan or npcHealth.rootRead(e.plate)
            rootReadableByToken[token]=allowed==true
            if allowed then
                local guid=safe(UnitGUID,token)
                if npcHealth.npc(token,e.plate,guid) then e.guid=guid;friendlyColorProofs[token]=guid end
                exactHealthByToken[token]=npcHealth.scan(e.plate,token,guid,healthSeen)
            else exactHealthByToken[token]=true end
        end
    end
    -- Friendly Names already owns these exact NPC entries independently
    -- of vendor icons. Only opt in to a replacement caption for an
    -- explicit nonzero offset. Never acquire more plates or world CVars.
    local full=compactActive()
    if full or npcHealth.active() and npcNameHeight()~=0 then
        local size=number(AT.db.friendlyNPCNameSize,7,24,10)
        local height=npcNameHeight()
        local get=C_CVar and C_CVar.GetCVar or GetCVar
        local backupCaptions=replaceWorldCaptions()
            and (safe(get,"UnitNameFriendlySpecialNPCName")=="0" or safe(get,"UnitNameInteractiveNPC")=="0")
        for token,e in pairs(nameEntries) do
            e.fastCompact=nil
            if rootReadableByToken[token] and (full or friendlyColorProofs[token]) then
            local attack=safe(UnitCanAttack,"player",token)
            local reaction=attack==nil and safe(UnitReaction,token,"player")
            local friendly=attack==false or attack==0 or type(reaction)=="number" and reaction>=5
                or attack==nil and safe(UnitIsFriend,"player",token)==true
            local stock=field(e.plate,"UnitFrame")
            local editable=not combat or friendly and npcHealth.optional(e.plate,"IsProtected",false)
                and (not stock or npcHealth.optional(stock,"IsProtected",false))
            local nativeDriver=NamePlateDriverFrame
            local exactCurrent=type(nativeDriver)=="table" and plain(nativeDriver)
                and field(e.plate,"driverFrame")==nativeDriver and field(e.plate,"unitFrameTemplate")=="NamePlateUnitFrameTemplate"
            if exactCurrent then
                editable=editable and (attack==true or attack==false) and cursorEditable(e.plate)
                    and type(stock)=="table" and cursorEditable(stock)
            end
            local npc,guid
            local rootOK,protectedRoot
            if exactCurrent and friendly then rootOK,protectedRoot=npcHealth.rootRead(e.plate) end
            if rootOK and protectedRoot then
                local currentGUID=safe(UnitGUID,token)
                local label,bar=npcHealth.protectedCaptionParts(e.plate,stock,token,currentGUID)
                if label and bar then
                    local drawn=drawCompact(label,size,nil,nil,nil,nil,bar,token,e.plate,currentGUID,true,height)
                    if drawn then
                        e.lastName=label;e.guid=currentGUID
                        seen[label],ownedNames[label]=true,true
                        local refs=compactRefs(e.plate)
                        if refs then e.fastCompact={guid=currentGUID,name=label,friendly=true,size=size,height=compactLabels[label].height or 0,heightSetting=height,refs=refs,protectedRoot=true} end
                    end
                end
            elseif not full then
                -- No discovery, duplicate suppression or raid-marker work
                -- on this path. Require a current, visible stock name.
                local currentGUID=friendlyColorProofs[token]
                if editable and exactCurrent and rootOK and currentGUID and combat==false
                    and npcHealth.exact(e.plate,stock,token) then
                    local label=npcHealth.read(stock,"name")
                    local group=npcHealth.read(stock,"HealthBarsContainer")
                    local actual=clean(safe(UnitName,token))
                    if actual and actual~="" and npcHealth.captionChild(label,stock,"FontString")
                        and npcHealth.captionChild(group,stock,"Frame") and measurementAllowed(group)
                        and clean(safe(label.GetText,label))==actual then
                        local row=compactLabels[label]
                        local alpha=safe(label.GetEffectiveAlpha,label)
                        local lease=nameLease[label]
                        local held=row and lease and row.restoreOwner==lease and lease.token==token and lease.plate==e.plate
                            and lease.guid==currentGUID and lease.wanted==actual and not lease.releasing
                        if (held or safe(label.IsVisible,label)==true and type(alpha)=="number" and alpha>0 and alpha<=1)
                            and drawCompact(label,size,nil,nil,nil,nil,group,token,e.plate,currentGUID,nil,height) then
                            e.lastName=label
                            seen[label],ownedNames[label]=true,true
                            holdStockName(label,token,e.plate,currentGUID)
                        end
                    end
                end
            elseif editable and safe(C_NamePlate.GetNamePlateForUnit,token)==e.plate
                and stockBindingState(e.plate,token)==true
                and safe(npcHealth.read(e.plate,"IsForbidden"),e.plate)==false and npcHealth.optional(e.plate,"IsVisible",true) then
                npc,guid=isNPC(token,true)
            end
            if npc and (type(e.guid)~="string" or type(guid)=="string") then
                local actual=textOnly(safe(UnitName,token))
                local recycled=type(e.guid)=="string" and e.guid~=guid
                if recycled or actual~="" and clean(actual)~=clean(e.labelName) or e.labelName=="" then
                    e.labelName=actual
                    e.lastName,e.lastTitle,e.discoveredNames,e.aliasOwner=nil,nil,nil,nil
                end
                if type(guid)=="string" then e.guid=guid end
                local candidates={}
                local exactHealth=friendly and exactHealthByToken[token]
                local shifted=height~=0 and npcHealth.npc(token,e.plate,guid) and height or 0
                local bar=friendly and stockHealthRegions(e.plate) or nil
                local raidRow,raidCaption
                local name=stockNameRegion(e,candidates,true)
                local title=name and stockTitleRegion(e)
                if name then
                    if not title and e.lastTitle and compactLabels[e.lastTitle]
                        and safe(e.lastTitle.GetText,e.lastTitle)==compactLabels[e.lastTitle].caption then
                        title=e.lastTitle
                    end
                    e.lastName,e.lastTitle=name,title
                end
                if name then
                    local x,y
                    if not bar then x,y=screenCenter(name) end
                    -- Some Forever/Plater text can still be anchored even when WoW
                    -- withholds its numerical screen position or effective scale.
                    local anchor=not bar and not x and name or nil
                    -- A previously muted alternate can become Plater's active label.
                    if mutedStock[name] then releaseDuplicate(name) end
                    local drawn=drawCompact(name,size,x,y,nil,anchor,bar,token,e.plate,guid,nil,shifted)
                    if not drawn and bar then
                        drawn=drawCompact(name,size,nil,nil,nil,name,nil,token,e.plate,guid,nil,shifted)
                    end
                    if drawn then
                        seen[name],ownedNames[name]=true,true
                        holdStockName(name,token,e.plate,guid)
                        for label in pairs(candidates) do
                            if label~=name then
                                duplicates[label],ownedNames[label]=true,true
                                holdStockName(label,token,e.plate,guid)
                            end
                        end
                        local drawnTitle
                        if title and title~=name and drawCompact(title,size-1,nil,nil,drawn,nil,nil,token,e.plate,guid) then
                            drawnTitle=title
                            seen[title],ownedNames[title]=true,true
                            holdStockName(title,token,e.plate,guid)
                        end
                        -- Stable metadata receipt only; the fast pass still
                        -- proves current native identity/eligibility and
                        -- updates screen-root movement every old cadence.
                        local refs=compactRefs(e.plate)
                        if type(guid)=="string" and refs then
                            e.fastCompact={guid=guid,name=name,title=drawnTitle,friendly=friendly,size=size,height=compactLabels[name].height or 0,heightSetting=height,refs=refs}
                        end
                        -- Suppress only NPC health artwork, never the plate
                        -- itself (which also owns quest marks and interaction).
                        -- Leave attackable neutral units, pets and players alone.
                        if friendly and not exactHealth then stockHealthRegions(e.plate,duplicates) end
                        raidRow,raidCaption=compactLabels[name],drawn
                    end
                end
                if friendly then
                    if not raidRow and backupCaptions then
                        local actual=textOnly(safe(UnitName,token))
                        local canFallback=true
                        if exactHealth then
                            local raw=stock and field(stock,"name")
                            -- A visible/unknown exact stock name cannot be
                            -- replaced by a second caption unless its text
                            -- is positively attributable to this NPC.
                            if type(raw)=="table" and safe(raw.GetParent,raw)==stock
                                and safe(raw.IsVisible,raw)~=false and safe(raw.GetAlpha,raw)~=0
                                and clean(safe(raw.GetText,raw))~=clean(actual) then canFallback=false end
                        end
                        if canFallback and actual==e.labelName then raidCaption=drawFallbackCaption(e.plate,actual,size,bar,shifted) end
                        if raidCaption then
                            captionSeen[e.plate]=captionFallback[e.plate]
                            -- The fallback caption owns the same friendly NPC artwork.
                            if not exactHealth then stockHealthRegions(e.plate,duplicates) end
                            for label in pairs(candidates) do
                                duplicates[label],ownedNames[label]=true,true
                                holdStockName(label,token,e.plate,guid)
                            end
                        end
                    end
                    if not exactCurrent and friendlyColorProofs[token] then
                        if not raidRow then raidRow=independentRaid[e.plate];raidSeen[e.plate]=true end
                        syncNPCRaidMarker(raidRow,token,e.plate,duplicates,raidCaption)
                    end
                elseif raidRow then syncNPCRaidMarker(raidRow,token,e.plate) end
            end
            end
        end
    end
    if combat==false then
        for token,guid in pairs(friendlyColorProofs) do
            local entry=nameEntries[token]
            local plate=entry and entry.plate
            local stock=plate and npcHealth.read(plate,"UnitFrame")
            local receipt=stock and npcHealth.clears[stock]
            if receipt and receipt.plate==plate and receipt.guid==guid and receipt.token==token
                and not receipt.cleared and cursorEditable(stock) then
                npcHealth.centerMark(token,plate,guid,stock,receipt,raidSeen,captionSeen[plate])
            end
        end
    end
    for _,receipt in pairs(npcHealth.clears) do
        if receipt.mark and not raidSeen[receipt.mark.plate] then npcHealth.releaseMark(receipt) end
    end
    npcHealth.finish(healthSeen)
    for plate,row in pairs(captionFallback) do
        if not captionSeen[plate] then
            row.frame:Hide()
            if row.heightRetry or row.height and row.height~=0 then
                row.heightRetry,row.height=nil,nil;captionHeight[row.text]=nil
            end
        end
    end
    for plate,row in pairs(independentRaid) do
        if not raidSeen[plate] and row.marker then row.marker:Hide() end
    end
    for label in pairs(nameLease) do if not ownedNames[label] and not compactLabels[label] and not mutedStock[label] then releaseStockName(label) end end
    for label in pairs(compactLabels) do
        if not seen[label] then
            local lease=ownedNames[label] and nameLease[label]
            releaseCompact(label)
            if lease then nameLease[label]=lease;suppressStockName(label,lease) end
        end
    end
    for label in pairs(mutedStock) do
        if not duplicates[label] or seen[label] then releaseDuplicate(label) end
    end
    for label in pairs(duplicates) do if not seen[label] and not compactLabels[label] then muteDuplicate(label) end end
    -- Once all existing stock work is complete, color only the live
    -- independently drawn main NPC name. Titles/fallback/third-party
    -- regions and native alpha/anchor leases remain unchanged.
    for label in pairs(seen)do
        local row=compactLabels[label]
        if row then npcHealth.tintCaption(label,row,friendlyColorProofs) end
    end
end

-- Stable compact captions already have their native metadata and exact
-- overlay leases. Between ordinary full metadata audits, retain the old
-- .045s motion/identity cadence without re-reading every font, walking
-- every name/health/raid region hierarchy, or writing anchored positions.
local function fastCompactNames()
    local now=safe(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge or type(lastCompactAudit)~="number"
        or lastCompactAudit~=lastCompactAudit or lastCompactAudit<0 or lastCompactAudit>=math.huge
        or now<lastCompactAudit or now-lastCompactAudit>=.18
        or not compactActive() or safe(InCombatLockdown)~=false or not npcHealth.stable() then return false end
    local size=number(AT.db.friendlyNPCNameSize,7,24,10)
    local height=npcNameHeight()
    local seen={}
    for _,row in pairs(captionFallback)do
        if safe(row.frame.IsShown,row.frame)==true then return false end
    end
    for _,row in pairs(independentRaid)do
        if row.marker and safe(row.marker.IsShown,row.marker)==true then return false end
    end
    local function keepLabel(label,token,e,state)
        local row=compactLabels[label]
        local owner=row and row.restoreOwner
        if not row or row.restorePending or not owner or nameLease[label]~=owner or owner.releasing
            or owner.token~=token or owner.plate~=e.plate or owner.guid~=state.guid
            or safe(row.frame.IsShown,row.frame)~=true or not compactWritable(label)
            or safe(label.GetText,label)~=row.caption or safe(label.GetAlpha,label)~=0
            or owner.hidden and safe(label.IsShown,label)~=false
            or row.marker and safe(row.marker.IsShown,row.marker)==true then return false end
        if row.anchor and not measurementAllowed(row.anchor)
            or row.underBar and (not measurementAllowed(row.underBar) or stockHealthRegions(e.plate)~=row.underBar)
            or row.above and (not compactLabels[state.name] or compactLabels[state.name].text~=row.above) then return false end
        if row.x~=nil and row.y~=nil and not (row.anchor or row.above or row.underBar) then
            local x,y=screenCenter(label)
            if not x then return false end
            if row.x~=x or row.y~=y then
                if not captionPoint(row.text,"CENTER",UIParent,"BOTTOMLEFT",x,y+(row.height or 0)) then
                    row.x,row.y=nil,nil;return false
                end
                row.x,row.y=x,y
            end
        end
        seen[label]=true
        return true
    end
    for token,e in pairs(nameEntries)do
        local state=e.fastCompact
        if not state or state.size~=size or state.heightSetting~=height
            or state.protectedRoot and not npcHealth.rootRead(e.plate)
            or safe(C_NamePlate.GetNamePlateForUnit,token,false)~=e.plate
            or stockBindingState(e.plate,token)~=true
            or safe(npcHealth.read(e.plate,"IsForbidden"),e.plate)~=false
            or not npcHealth.optional(e.plate,"IsVisible",true)
            or not state.protectedRoot and not npcHealth.optional(e.plate,"IsProtected",false) then return false end
        if state.protectedRoot then
            local label,bar=npcHealth.protectedCaptionParts(e.plate,state.refs.UnitFrame,token,state.guid)
            local row=label and compactLabels[label]
            if label~=state.name or not bar or not row or row.underBar~=bar then return false end
        end
        for _,key in ipairs(compactRefFields)do
            local ok,ref=pcall(function()return e.plate[key]end)
            if not ok or not plain(ref) or ref~=state.refs[key] then return false end
        end
        local stock=state.refs.UnitFrame
        if stock and not npcHealth.optional(stock,"IsProtected",false) then return false end
        local npc,guid=isNPC(token,true)
        if not npc or guid~=state.guid then return false end
        local attack=safe(UnitCanAttack,"player",token)
        local reaction=attack==nil and safe(UnitReaction,token,"player")
        local friendly=attack==false or attack==0 or type(reaction)=="number" and reaction>=5
            or attack==nil and safe(UnitIsFriend,"player",token)==true
        if (not not friendly)~=(not not state.friendly) or state.height~=0
            and (attack~=false or safe(UnitIsFriend,"player",token)~=true) then return false end
        if type(GetRaidTargetIndex)=="function" then
            local ok,index=pcall(GetRaidTargetIndex,token)
            if not ok or not plain(index) or index~=nil and index~=0 then return false end
        end
        if not keepLabel(state.name,token,e,state) or state.title and not keepLabel(state.title,token,e,state) then return false end
    end
    -- Newly removed/recycled/hidden labels and any native repaint request an
    -- immediate normal audit in this same poll, never wait for the metadata clock.
    for label in pairs(compactLabels)do if not seen[label] then return false end end
    for label in pairs(mutedStock)do if not compactWritable(label) or safe(label.GetAlpha,label)~=0 then return false end end
    for label,owner in pairs(nameLease)do
        if not seen[label] then
            local e=nameEntries[owner.token]
            local state=e and e.fastCompact
            if not state or owner.plate~=e.plate or owner.guid~=state.guid or owner.releasing
                or not compactWritable(label) or clean(safe(label.GetText,label))~=owner.wanted
                or owner.hidden and safe(label.IsShown,label)~=false then return false end
        end
    end
    return true
end

AT.RefreshCompactNPCNames=syncCompactNames

local function vendorNameAnchor(entry)
    local e=nameEntries[entry.token]
    local row=e and e.plate==entry.plate and compactLabels[e.lastName]
    local own=independentRaid[entry.plate]
    local marked=(row and row.marker and safe(row.marker.IsShown,row.marker)==true)
        or (own and own.marker and safe(own.marker.IsShown,own.marker)==true)
    local fallback=captionFallback[entry.plate]
    return row and row.text or fallback and safe(fallback.frame.IsShown,fallback.frame)==true and fallback.text or stockNameRegion(entry),marked
end

local function paint(entry,beside,label,marked)
    local f,roles=entry.frame,entry.roles
    local size=number(AT.db.vendorIconSize,16,64,34)
    f:SetSize(1,1)
    local n=math.min(3,#roles)
    local visible=0
    entry.paintPending=nil
    local flightSize=math.floor(size*1.14+.5)
    local span=size
    for i=1,n do if roles[i]=="flight" then span=flightSize;break end end
    local height=captionHeight[label] or 0
    entry.beside,entry.nameRegion,entry.marked,entry.nameHeight=beside,label,marked,height
    -- Some stock nameplates draw their name in the client, with no Lua
    -- region. Move only our icons aside with a conservative width estimate.
    local inset=math.max(30,#entry.labelName*5)
    for i,c in ipairs(entry.icons) do
        if i<=n then
            local drawn=roles[i]=="flight" and flightSize or size
            c.border:SetSize(drawn+3,drawn+3)
            c.border:ClearAllPoints()
            local placed
            if beside then
                -- Reserve a real center lane for the native world !/?.
                -- A name string can be tiny, centered off axis or hidden;
                -- anchoring just 6 px left of it can still cover the mark.
                -- Only our own service art moves; the native plate and
                -- quest marker keep their existing position and visibility.
                local gap=math.max(44,math.ceil(span*.7)+12,inset)
                local x=-6-gap-(n-i)*(span+6)
                placed=pointAccepted(c.border,"RIGHT",f,"CENTER",x,-18)
            elseif marked then
                local x=-6-(n-i)*(span+6)
                placed=label and pointAccepted(c.border,"RIGHT",label,"LEFT",x,-height)
                if not placed then placed=pointAccepted(c.border,"RIGHT",f,"CENTER",x-inset,-28) end
            else
                local x=(i-(n+1)/2)*(span+6)
                placed=label and pointAccepted(c.border,"BOTTOM",label,"TOP",x,4-height)
                if not placed then placed=pointAccepted(c.border,"BOTTOM",f,"TOP",x,4) end
            end
            if not c.anchored then c.anchored=pointAccepted(c.icon,"CENTER",c.border) end
            if placed and c.anchored then
                c.icon:SetSize(drawn,drawn)
                if not (AT.SetFlightMasterIcon and AT.SetFlightMasterIcon(c.icon,roles[i]=="flight")) then
                    c.icon:SetTexCoord(.07,.93,.07,.93)
                    if c.icon:SetTexture(base..art[roles[i]])==false then c.icon:SetTexture(base..art.vendor) end
                end
                c.icon:Show();c.border:Show();visible=visible+1
            else
                c.icon:Hide();c.border:Hide();entry.paintPending=true
            end
        else c.icon:Hide();c.border:Hide() end
    end
    if visible>0 then f:Show() else f:Hide() end
end
local function anchorVendor(entry,plate)
    entry.frame:ClearAllPoints()
    entry.anchorPending=not pointAccepted(entry.frame,"BOTTOM",plate,"TOP",0,2) or nil
    if entry.anchorPending then entry.frame:Hide();return false end
    return true
end
local function update(token)
    if not (active() or npcHealth.active()) or not tokenOK(token) then return false end
    local plate=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,token)
    if not plate or safe(npcHealth.read(plate,"IsForbidden"),plate)~=false or not npcHealth.optional(plate,"IsVisible",true)
        or stockBindingState(plate,token)~=true then return false end
    -- Evict a previous pool owner before classification, even when the
    -- replacement is not a vendor. Also invalidate that owner's retries.
    local cached=plateCache[plate]
    if cached and cached.token and cached.token~=token then clear(cached.token) end
    if compactActive() or npcHealth.active() then
        local eligible,guid=isNPC(token,true)
        if eligible then
            local name=textOnly(safe(UnitName,token))
            local entry=nameEntries[token]
            if not entry or entry.plate~=plate or (name~="" and name~=entry.labelName)
                or type(guid)=="string" and type(entry.guid)=="string" and guid~=entry.guid then
                nameEntries[token]={plate=plate,labelName=name,guid=guid}
            end
            -- The ordinary delayed same-NPC retry is also a recovery
            -- opportunity for a declined/lost own poll script receipt.
            syncVendorPoll()
        end
    end
    local npc,guid=isNPC(token)
    if not active() or not npc then return false end
    local roles,name=matchRole(token,plate,guid)
    if #roles==0 then return false end
    local entry=frameFor(plate)
    if not entry then return false end
    entry.roles,entry.labelName=roles,name or ""
    entry.npcID,entry.guid=creatureID(guid),guid
    entry.token=token;entry.identityWait=nil
    local previous=overlays[token]
    if previous and previous~=entry then
        previous.token,previous.nameRegion=nil,nil
        previous.frame:Hide()
    end
    overlays[token]=entry
    if anchorVendor(entry,plate) then
        local beside=questMarkerState(entry)
        paint(entry,beside,vendorNameAnchor(entry))
    end
    syncVendorPoll()
    return true -- exact service known; geometry may await its next legal poll
end
local function observeMerchant()
    if not active() then return end
    -- Use the merchant interaction's native NPC, never the player's current
    -- target, an unverified unit name, or a shopping UI opened by an object.
    local npc,guid=isNPC("npc")
    local id=npc and creatureID(guid)
    if not id then return end
    local repair=safe(C_MerchantFrame and C_MerchantFrame.CanMerchantRepair or CanMerchantRepair)==true
    if not seenMerchants[id] then
        if #merchantOrder>=128 then seenMerchants[table.remove(merchantOrder,1)]=nil end
        merchantOrder[#merchantOrder+1]=id
        seenMerchants[id]={repair=repair}
    elseif repair then seenMerchants[id].repair=true end
    -- Session-only evidence: do not edit nameplate CVars or saved settings.
    -- Repaint only matching visible plates, retaining the normal safeguards.
    for token in pairs(epochs) do
        if creatureID(safe(UnitGUID,token))==id then update(token) end
    end
end
-- A native plate may remain assigned behind the camera after the ADD
-- retries expire. The stock unit frame receives this documented per-unit
-- camera transition without a new ADD. Observe only that exact ordinary
-- friendly NPC, never a census or a protected/opaque surface.
local cameraRecoveries={}
function npcHealth.camera(token,behind)
    if not tokenOK(token) or not plain(behind) then return end
    if behind==true then cameraRecoveries[token]=nil;return end
    if behind~=false or not npcHealth.active() then return end
    local plate,known=cursorPlate(token)
    local driver=NamePlateDriverFrame
    local function currentNative()
        local currentDriver=NamePlateDriverFrame
        return plain(driver) and type(driver)=="table" and plain(currentDriver) and driver==currentDriver
            and cursorEditable(plate) and npcHealth.read(plate,"driverFrame")==driver
            and npcHealth.read(plate,"unitFrameTemplate")=="NamePlateUnitFrameTemplate"
    end
    if not known or not plate or not currentNative() then return end
    local stock=npcHealth.read(plate,"UnitFrame")
    local guid=safe(UnitGUID,token)
    if not cursorEditable(stock) or safe(npcHealth.read(stock,"GetParent"),stock)~=plate
        or not npcHealth.identity(token,plate,guid) then return end
    local function already()
        local row=nameEntries[token]
        return row and row.plate==plate and row.guid==guid
    end
    if already() then return end
    local visible=safe(npcHealth.read(plate,"IsVisible"),plate)
    if visible==true then cameraRecoveries[token]=nil;update(token);return end
    if visible~=false or cameraRecoveries[token] then return end
    local receipt={epoch=epochs[token],db=AT.db,char=AT.char}
    cameraRecoveries[token]=receipt
    -- Synchronous native event delivery can precede the visible layout.
    -- One delayed observation, still tied to this exact owner and receipt.
    if not nativeAfter(.15,function()
        if cameraRecoveries[token]~=receipt then return end
        cameraRecoveries[token]=nil
        if epochs[token]~=receipt.epoch or AT.db~=receipt.db or AT.char~=receipt.char or already()
            or npcHealth.read(plate,"UnitFrame")~=stock or not currentNative()
            or not cursorEditable(stock) or safe(npcHealth.read(stock,"GetParent"),stock)~=plate
            or not npcHealth.identity(token,plate,guid)
            or safe(npcHealth.read(plate,"IsVisible"),plate)~=true then return end
        update(token)
    end) then cameraRecoveries[token]=nil end
end
-- Queue only an observation of a positively identified friendly NPC
-- while its native pool binding is still ordinary and incomplete. The
-- exact owner/surface gates below update() still authorize every write.
function npcHealth.pending(token)
    local p,known=cursorPlate(token)
    if not known or not p or not cursorEditable(p)
        or safe(p.IsVisible,p)~=true or field(p,"driverFrame")~=NamePlateDriverFrame
        or field(p,"unitFrameTemplate")~="NamePlateUnitFrameTemplate" then return false end
    local guid=safe(UnitGUID,token)
    if type(guid)~="string" or not guid:match("^Creature%-")
        or safe(UnitExists,token)~=true or safe(UnitIsPlayer,token)~=false
        or safe(UnitPlayerControlled,token)~=false or safe(UnitCanAttack,"player",token)~=false
        or safe(UnitIsFriend,"player",token)~=true or safe(UnitIsDeadOrGhost,token)~=false
        or safe(UnitIsDead,token)~=false then return false end
    local ok,get=cursorMember(p,"GetUnit")
    local base=NamePlateBaseMixin
    if not ok or type(base)~="table" or not plain(base) then return false end
    local originalOK,original=cursorMember(base,"GetUnit")
    if not originalOK or type(original)~="function" or get~=nil and get~=original then return false end
    if get then
        local read,value=pcall(get,p)
        if not read or not plain(value) or value~=nil and value~=token then return false end
    end
    local stockOK,stock=cursorMember(p,"UnitFrame")
    if not stockOK or stock~=nil and (not cursorEditable(stock) or safe(stock.GetParent,stock)~=p) then return false end
    if stock then
        local read,unit=cursorMember(stock,"unit")
        if not read or unit~=nil and unit~=token then return false end
    end
    return stockBindingState(p,token)~=true
end
-- Native unit-added is the bounded observation authority, not authority
-- to write. A cold public map or identity may outlast the initial two
-- retries even when the native driver has already attached the child.
function npcHealth.admissionReceipt(token)
    local now=safe(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge then return end
    local p,known=cursorPlate(token)
    local g=safe(UnitGUID,token)
    return {db=AT.db,owner=AT.char,plate=known and p or nil,started=now,expires=now+12,
        guid=type(g)=="string" and g~="" and g or nil}
end
function npcHealth.admissionExpired(receipt,now)
    return AT.db~=receipt.db or AT.char~=receipt.owner or not npcHealth.active()
        or type(now)=="number" and (now<receipt.started or now>=receipt.expires)
end
function npcHealth.pruneAdmissions()
    if not next(npcHealth.admissions) then return end
    local now=safe(GetTime)
    for token,row in pairs(npcHealth.admissions)do
        if epochs[token]~=row.generation or npcHealth.admissionExpired(row,now) then npcHealth.admissions[token]=nil end
    end
end
function npcHealth.admissionState(token,receipt)
    if npcHealth.admissionExpired(receipt,safe(GetTime)) then return end
    local guid=safe(UnitGUID,token)
    if type(guid)=="string" and guid~="" then
        if not guid:match("^Creature%-") or receipt.guid and receipt.guid~=guid then return end
        receipt.guid=guid
    end
    if safe(UnitIsPlayer,token)==true or safe(UnitPlayerControlled,token)==true
        or safe(UnitCanAttack,"player",token)==true or safe(UnitIsDeadOrGhost,token)==true
        or safe(UnitIsDead,token)==true then return end
    local p,known=cursorPlate(token)
    if not known or not p then return "waiting" end
    if receipt.plate and receipt.plate~=p then return end
    receipt.plate=p
    if safe(npcHealth.read(p,"IsForbidden"),p)==true or safe(npcHealth.read(p,"IsProtected"),p)==true then return end
    if not cursorEditable(p) then return "waiting" end
    local driverOK,driver=cursorMember(p,"driverFrame")
    local templateOK,template=cursorMember(p,"unitFrameTemplate")
    if not driverOK or not templateOK then return "waiting" end
    local currentDriver=NamePlateDriverFrame
    if not plain(currentDriver) or type(currentDriver)~="table" then return "waiting" end
    if driver~=currentDriver or template~="NamePlateUnitFrameTemplate" then return end
    local getOK,get=cursorMember(p,"GetUnit")
    local originalOK,original=cursorMember(NamePlateBaseMixin,"GetUnit")
    if not getOK or not originalOK or type(original)~="function" then return "waiting" end
    if get~=nil and get~=original then return end
    if get then
        local ok,u=pcall(get,p)
        if not ok or not plain(u) then return "waiting" end
        if u~=nil and u~=token then return end
    end
    local childOK,child=cursorMember(p,"UnitFrame")
    if not childOK then return "waiting" end
    if child~=nil then
        if not cursorEditable(child) then return "waiting" end
        if safe(npcHealth.read(child,"GetParent"),child)~=p then return end
        local unitOK,u=cursorMember(child,"unit")
        if not unitOK then return "waiting" end
        if u~=nil and u~=token then return end
    end
    if npcHealth.npc(token,p,guid) then return "ready" end
    return "waiting"
end
local function added(token)
    if not tokenOK(token) then return end
    clear(token)
    if not (active() or npcHealth.active()) then return end
    -- A positively identified player cannot be a vendor or NPC label.
    -- Still evict a stale pooled NPC owner if the native anchor was recycled.
    -- This avoids two retry timers per player when a crowd comes into view.
    local player=safe(UnitIsPlayer,token)
    if player==true or player==1 then
        local p=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,token)
        local cached=p and plateCache[p]
        if cached and cached.token and cached.token~=token then clear(cached.token) end
        return
    end
    local generation=epochs[token]
    update(token)
    local admission=npcHealth.active() and not nameEntries[token] and npcHealth.admissionReceipt(token)
    local function retireAdmission()
        if npcHealth.admissions[token]==admission then npcHealth.admissions[token]=nil end
    end
    if admission then admission.generation=generation;npcHealth.admissions[token]=admission end
    if C_Timer and C_Timer.After then
        if not nativeAfter(.35,function()
            if epochs[token]~=generation or not (active() or npcHealth.active())
                or admission and (AT.db~=admission.db or AT.char~=admission.owner) then retireAdmission();return end
            if not update(token) and overlays[token] then clear(token);return end
            if nameEntries[token] then retireAdmission() end
            if not nativeAfter(1,function()
                if epochs[token]~=generation or not (active() or npcHealth.active())
                or admission and (AT.db~=admission.db or AT.char~=admission.owner) then retireAdmission();return end
                update(token)
                -- A bounded late observation belongs to the original
                -- token generation, frame/GUID and settings owner. It never
                -- invokes update() from a cold, opaque or contradictory owner.
                if not admission or nameEntries[token] then retireAdmission();return end
                local function current()
                    return epochs[token]==generation and npcHealth.admissions[token]==admission and not nameEntries[token]
                        and npcHealth.admissionState(token,admission)
                end
                local function retry(stage)
                    local status=current()
                    if status=="ready" then update(token);retireAdmission();return end
                    if status~="waiting" or stage>3 then retireAdmission();return end
                    if not nativeAfter(stage==1 and 1.5 or 3,function()retry(stage+1)end) then retireAdmission() end
                end
                retry(1)
            end) then retireAdmission() end
        end) then retireAdmission() end
    else retireAdmission() end
end
-- Vendor art is parented to UIParent, not the recycled native plate.
-- An old token/plate may outlive a missed removal event, so revalidate
-- the existing owner's readable native identity before retaining its art.
-- Hide only our own frame; no nameplate/CVar/target changes or new scan.
local function reconcileVendorOverlays(force)
    local pending={}
    local combat=safe(InCombatLockdown)
    for token,entry in pairs(overlays) do
        local plate=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,token)
        local visible=plate and npcHealth.rootContextAllowed(plate)
            and npcHealth.optional(plate,"IsVisible",true)
            and safe(UnitExists,token)~=false
        local binding=visible and stockBindingState(plate,token)
        local guid=visible and binding==true and safe(UnitGUID,token)
        local named=type(guid)=="string" and guid~=""
        local oldNamed=type(entry.guid)=="string" and entry.guid~=""
        local name=visible and binding==true and not oldNamed and not named and textOnly(safe(UnitName,token)) or ""
        local replaced=visible and (binding==false or plate~=entry.plate or named and guid~=entry.guid
            or name~="" and entry.labelName~="" and clean(name)~=clean(entry.labelName))
        if visible and binding==true and not isNPC(token) then
            entry.frame:Hide()
            if combat==false then pending[#pending+1]={token,entry,false} end
        elseif replaced then
            entry.frame:Hide()
            -- Defer mutation until after the overlay iteration. The same
            -- normal event path can classify a fresh visible service, or
            -- reject it; its existing bounded native delayed retry applies.
            -- This is an extra recovery path, not a native event. Do
            -- not create/reanchor fresh artwork to a replacement plate
            -- while combat state is locked or unreadable.
            if combat==false then pending[#pending+1]={token,entry,true}
            else entry.identityWait=entry.identityWait or 0 end
        elseif not visible or binding~=true or oldNamed and not named then
            entry.frame:Hide()
            entry.identityWait=(entry.identityWait or 0)+((force or combat~=false) and 0 or 1)
            -- A brief ordinary API gap is not destruction. Recover the
            -- same native owner on our next poll; retire absent ones after
            -- eight ordinary out-of-combat polls, not on a size
            -- slider change or temporary combat-protected identity.
            if entry.identityWait>=8 then pending[#pending+1]={token,entry,false} end
        else
            local recovered=entry.identityWait~=nil
            entry.identityWait=nil
            local anchored=not entry.anchorPending
            if not anchored and combat==false then anchored=anchorVendor(entry,plate);recovered=anchored end
            if anchored then
                local beside=questMarkerState(entry)
                local label,marked=vendorNameAnchor(entry)
                if force or recovered or entry.paintPending or beside~=entry.beside or label~=entry.nameRegion or marked~=entry.marked or entry.nameHeight~=(captionHeight[label] or 0) then
                    paint(entry,beside,label,marked)
                end
            end
        end
    end
    for _,r in ipairs(pending) do
        if overlays[r[1]]==r[2] then
            if r[3] then added(r[1]) else clear(r[1]) end
        end
    end
end
function AT.RefreshVendorIconSizes()
    if not active() then return end
    reconcileVendorOverlays(true)
end
function AT.RefreshFriendlyNPCNameHeight()
    syncCompactNames()
    if active() then reconcileVendorOverlays(true) end
end
-- The public native API returns a table, not a dense-array contract.
-- Blizzard's own driver enumerates it with pairs. Bound one explicit
-- refresh/diagnostic snapshot and stop on an inaccessible iterator key.
local function eachPublicNameplate(list,visit)
    if not plain(list) or type(list)~="table" then return end
    local cursor
    for _=1,1024 do
        local ok,key,plate=pcall(next,list,cursor)
        if not ok or not plain(key) or key==nil then return end
        cursor=key
        if plain(plate) and type(plate)=="table" then visit(plate) end
    end
end
function AT.RefreshVendorIcons()
    cameraRecoveries={}
    rearmClickSetup()
    watchStockQuestCursor()
    syncAvailability()
    if queueQuestCursor then queueQuestCursor() end
    npcHealth.extraAudit=setmetatable({},{__mode="k"})
    npcHealth.pruneAdmissions()
    for token in pairs(epochs) do
        local pending=npcHealth.admissions[token]
        if not pending or pending.generation~=epochs[token] or not npcHealth.active()
            or pending.db~=AT.db or pending.owner~=AT.char or nameEntries[token] or overlays[token] then clear(token) end
    end
    syncVendorEvents()
    if not (active() or npcHealth.active()) or not C_NamePlate then
        syncCompactNames()
        if syncClickButtons and clickInUse>0 then syncClickButtons() end
        syncVendorEvents()
        syncVendorPoll()
        return
    end
    local unmatched,seen,pendingNative={},{},{}
    local list=safe(C_NamePlate.GetNamePlates)
    if type(list)~="table" then return end
    -- A stock cursor can already be painted before our observer attaches.
    -- On this existing explicit login/option refresh only, identify a
    -- missing ordinary alias by its exact GUID. No extra census or
    -- per-frame scan; ordinary resolved aliases need no per-token reads.
    local coldQuestAliases={}
    if questCursorBuild() and safe(InCombatLockdown)==false then
        for _,soft in ipairs({"softfriend","softinteract"}) do
            local guid=safe(UnitGUID,soft)
            if type(guid)=="string" and (guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
                or soft=="softinteract" and guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
                    and safe(UnitIsGameObject,soft)==true) then
                local plate,known=cursorPlate(soft)
                if known and not plate then coldQuestAliases[guid]=true end
            end
        end
    end
    local coldQuest=next(coldQuestAliases)~=nil
    eachPublicNameplate(list,function(plate)
        if safe(npcHealth.read(plate,"IsForbidden"),plate)==false then
            -- The stock plate GetUnit method exposes the live token even
            -- when legacy Lua fields are omitted or retained by a recycled
            -- frame. Validate each candidate independently so a stale
            -- readable hint cannot mask a later exact native owner.
            local function exact(token)
                if tokenOK(token) and stockBindingState(plate,token)==true
                    and safe(C_NamePlate.GetNamePlateForUnit,token,false)==plate then return token end
            end
            local _,stock,native=stockBindingState(plate,nil)
            if not stock then native=safe(field(plate,"GetUnit"),plate) end
            local token=exact(native)
            if not token and not stock then
                token=exact(field(plate,"namePlateUnitToken")) or exact(field(plate,"unitToken"))
                    or exact(field(field(plate,"UnitFrame"),"unit"))
            end
            if token then
                if not seen[token] then
                    added(token);seen[token]=true
                    if coldQuest then
                        local guid=safe(UnitGUID,token)
                        if type(guid)=="string" and coldQuestAliases[guid] then
                            observeAddedQuestCursor(token)
                        end
                    end
                end
            elseif not stock then unmatched[plate]=true
            elseif npcHealth.active() and cursorEditable(plate)
                and field(plate,"driverFrame")==NamePlateDriverFrame
                and field(plate,"unitFrameTemplate")=="NamePlateUnitFrameTemplate" then
                -- Only a native mapped token may enter the bounded delayed
                -- observer; a legacy/contradictory hint never grants a lease.
                local hint=field(field(plate,"UnitFrame"),"unit") or field(plate,"unitToken")
                if tokenOK(hint) and npcHealth.pending(hint) then
                    if not seen[hint] and safe(C_NamePlate.GetNamePlateForUnit,hint,false)==plate then
                        added(hint);seen[hint]=true
                    end
                else pendingNative[plate]=true end
            end
        end
    end)
    if next(unmatched) then
        -- One bounded recovery during refresh (login, zone or options),
        -- not a per-frame scan, CVar change, or name matching fallback.
        for i=1,40 do
            local token="nameplate"..i
            if not seen[token] then
                local plate=safe(C_NamePlate.GetNamePlateForUnit,token)
                if plate and unmatched[plate] then
                    unmatched[plate]=nil
                    added(token)
                    if not next(unmatched) then break end
                end
            end
        end
    end
    if next(pendingNative) then
        -- One bounded census on explicit refresh only, never a new
        -- recurring scan. A positive native token mapping just schedules
        -- observation; inaccessible/rebound surfaces stay untouched.
        for i=1,200 do
            local token="nameplate"..i
            if not seen[token] then
                local plate=safe(C_NamePlate.GetNamePlateForUnit,token,false)
                if plate and pendingNative[plate] then
                    pendingNative[plate]=nil
                    if npcHealth.pending(token) then added(token);seen[token]=true end
                    if not next(pendingNative) then break end
                end
            end
        end
    end
    syncCompactNames()
end
-- An independent secure hitbox follows the drawn art, never parents to a
-- protected nameplate. Authorize targeting only during the actual click.
local function clickRect(art)
    if not art or type(art.GetRect)~="function" or safe(art.IsVisible or art.IsShown,art)~=true then return end
    local ok,l,b,w,h=pcall(art.GetRect,art)
    if not ok or not plain(l) or not plain(b) or not plain(w) or not plain(h)
        or type(l)~="number" or type(b)~="number" or type(w)~="number" or type(h)~="number"
        or not (w>0 and h>0 and math.abs(l)<20000 and math.abs(b)<20000 and w<150 and h<150) then return end
    return l,b,w,h
end
local function clickUnit(entry,token)
    if not entry or entry.token~=token or not entry.guid or not active()
        or safe(C_NamePlate.GetNamePlateForUnit,token)~=entry.plate
        or stockBindingState(entry.plate,token)~=true
        or safe(npcHealth.read(entry.plate,"IsForbidden"),entry.plate)~=false then return end
    local npc,guid=isNPC(token)
    return npc and guid==entry.guid and token or nil
end
local function safeCursor()
    if type(GetCursorPosition)~="function" then return end
    local ok,x,y=pcall(GetCursorPosition)
    local scale=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    if ok and plain(x) and plain(y) and type(x)=="number" and type(y)=="number"
        and type(scale)=="number" and scale>0 and x==x and y==y then return x/scale,y/scale end
end
-- Current manual secure hitboxes are armed only for the actual left
-- click. Every protected setup/update stays inside positive native OOC
-- state; the stock state driver handles the real combat transition.
local function canChangeClick(b)
    return safe(InCombatLockdown)==false and safe(field(b,"CanChangeProtectedState"),b)==true
end
local function secureWrite(fn,...)
    local b=...
    if not canChangeClick(b) or not plain(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and plain(result) and result~=false
end
local function secureValue(b,key,value)
    local getter=field(b,"GetAttribute")
    if type(getter)~="function" then return false end
    local ok,current=pcall(getter,b,key)
    return ok and plain(current) and current==value
end
local function writeAttribute(b,key,value)
    return secureWrite(field(b,"SetAttribute"),b,key,value) and secureValue(b,key,value)
end
local function clearAction(b)
    local typeOK=writeAttribute(b,"type1",nil)
    local unitOK=writeAttribute(b,"unit",nil)
    return typeOK and unitOK
end
local function mouseFlag(b,key,wanted)
    local ok,getter=pcall(function()return b[key]end)
    if not ok or not plain(getter) then return false end
    return type(getter)=="function" and safe(getter,b)==wanted
end
local function setMouse(b,wanted)
    local enabled=secureWrite(field(b,"EnableMouse"),b,wanted) and mouseFlag(b,"IsMouseEnabled",wanted)
    local setter=field(b,"SetMouseClickEnabled")
    local clicking=secureWrite(setter,b,wanted) and mouseFlag(b,"IsMouseClickEnabled",wanted)
    return enabled and clicking
end
local function retireClick(b)
    -- Independent legal disarm paths: even if one native attribute or Hide
    -- rejects, disable mouse input on this addon-owned secure button.
    local mouse=setMouse(b,false)
    local clear=clearAction(b)
    local hidden=secureWrite(field(b,"Hide"),b) and safe(field(b,"IsShown"),b)==false
    b.art,b.entry,b.npcToken=nil,nil,nil
    return mouse and clear and hidden
end
local function secureReady(b)
    return canChangeClick(b) and secureValue(b,"state-nqtnpccombat","free")
end
local function geometryMatches(b,l,y,w,h)
    local gp=field(b,"GetParent")
    if type(gp)~="function" or safe(gp,b)~=UIParent then return false end
    local point,size=field(b,"GetPoint"),field(b,"GetSize")
    if type(point)~="function" or type(size)~="function" then return false end
    local ok,a,relative,c,x,yy=pcall(point,b,1)
    local sizeOK,ww,hh=pcall(size,b)
    local function close(a,b) return plain(a) and type(a)=="number" and math.abs(a-b)<.01 end
    return ok and sizeOK and plain(a) and plain(relative) and plain(c)
        and a=="BOTTOMLEFT" and rawequal(relative,UIParent) and c=="BOTTOMLEFT"
        and close(x,l) and close(yy,y) and close(ww,w) and close(hh,h)
end
local function currentClickDraft(b)
    return canChangeClick(b) and safe(field(b,"GetParent"),b)==UIParent
        and safe(field(b,"IsForbidden"),b)==false
end
local function freshClickDriverState(b)
    -- A previously rejected registration can have partially painted a
    -- state attribute. That old "free" is not a new driver receipt.
    if not currentClickDraft(b) or safe(field(b,"IsShown"),b)~=false
        or not mouseFlag(b,"IsMouseEnabled",false) or not mouseFlag(b,"IsMouseClickEnabled",false)
        or not secureValue(b,"type1",nil) or not secureValue(b,"unit",nil) then return false end
    local key="state-nqtnpccombat"
    if secureValue(b,key,nil) then return true end
    -- Only our own ordinary stale free draft can be reset in positive OOC.
    -- Locked, restricted, foreign or unreadable state is never overridden.
    return secureValue(b,key,"free") and writeAttribute(b,key,nil)
end
local function makeClickButton()
    if safe(InCombatLockdown)~=false or clickAttempts>=2 then return end
    local now=safe(GetTime)
    if clickRetryAt and (clickRetryAt==true or type(now)~="number" or now<clickRetryAt) then return end
    local b=clickDraft or safe(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    local function deferSetup()
        clickAttempts=clickAttempts+1
        clickRetryAt=type(now)=="number" and now==now and now<math.huge and now+1 or true
    end
    if not b then deferSetup();return end
    clickDraft=b
    local function failed()
        if currentClickDraft(b) then retireClick(b) end
        deferSetup()
    end
    if not currentClickDraft(b) then deferSetup();return end
    if not retireClick(b) or not secureWrite(field(b,"SetFrameStrata"),b,"MEDIUM")
        or not secureWrite(field(b,"SetFrameLevel"),b,7)
        or not secureWrite(field(b,"RegisterForClicks"),b,"LeftButtonUp")
        or not writeAttribute(b,"useOnKeyDown",false) then failed();return end
    -- The native right-click remains pass-through. No addon interaction
    -- action is introduced; this button is only an explicit target click.
    local pass,passRead=field(b,"SetPassThroughButtons"),field(b,"ShouldButtonPassThrough")
    if not secureWrite(pass,b,"RightButton") or safe(passRead,b,"RightButton")~=true
        or safe(passRead,b,"LeftButton")~=false then failed();return end
    local driver=[[
        if newstate == "locked" then
            self:SetAttribute("type1",nil)
            self:SetAttribute("unit",nil)
            self:Hide()
        end
    ]]
    if not writeAttribute(b,"_onstate-nqtnpccombat",driver) or not freshClickDriverState(b)
        or not secureWrite(RegisterStateDriver,b,"nqtnpccombat","[combat] locked; free")
        or not secureReady(b) then failed();return end
    local function preClick(self,button)
        if not secureReady(self) then return end
        if not clearAction(self) then retireClick(self);return end
        if not plain(button) or button~="LeftButton" then return end
        local modifiedOK,modified=pcall(IsModifiedClick)
        if safe(SpellIsTargeting)~=false or safe(CursorHasItem)~=false
            or not modifiedOK or not plain(modified) or modified==true then return end
        local l,y,w,h=clickRect(self.art)
        if not l or not self.l or not geometryMatches(self,self.l,self.y,self.w,self.h) then return end
        local px,py=safeCursor()
        if px then
            if px<l or px>l+w or py<y or py>y+h then return end
        elseif math.abs(l-self.l)>.75 or math.abs(y-self.y)>.75 or math.abs(w-self.w)>.75 or math.abs(h-self.h)>.75 then return end
        local token=clickUnit(self.entry,self.npcToken)
        -- Publish target type last, only with exact current unit and
        -- accepted native attributes. The actual click remains Blizzard's.
        if token and (not writeAttribute(self,"unit",token) or not writeAttribute(self,"type1","target")) then retireClick(self) end
    end
    local function postClick(self)
        if not secureReady(self) then return end
        if not clearAction(self) then retireClick(self) end
    end
    local setScript,getScript=field(b,"SetScript"),field(b,"GetScript")
    if not secureWrite(setScript,b,"PreClick",preClick) or safe(getScript,b,"PreClick")~=preClick
        or not secureWrite(setScript,b,"PostClick",postClick) or safe(getScript,b,"PostClick")~=postClick then failed();return end
    clickDraft=nil;rearmClickSetup()
    return b
end
syncClickButtons=function()
    if safe(InCombatLockdown)~=false or type(RegisterStateDriver)~="function" then return end
    local n=0
    local function bind(art,entry,token)
        if n>=40 then return end
        local l,y,w,h=clickRect(art)
        if not l then return end
        local b=clickPool[n+1] or makeClickButton()
        if not b then return end
        n=n+1;clickPool[n]=b
        if not secureReady(b) then retireClick(b);return end
        local changed=b.entry~=entry or b.art~=art or b.npcToken~=token
            or not secureValue(b,"type1",nil) or not secureValue(b,"unit",nil)
        local moving=b.l~=l or b.y~=y or b.w~=w or b.h~=h or not geometryMatches(b,l,y,w,h)
        if changed and not retireClick(b) then return end
        -- Same already-unarmed exact owner moving normally: only its
        -- accepted native geometry changes. Don't repeatedly hide or
        -- rewrite secure attributes on every ordinary positional poll.
        if moving then
            if not secureWrite(field(b,"ClearAllPoints"),b)
                or not secureWrite(field(b,"SetPoint"),b,"BOTTOMLEFT",UIParent,"BOTTOMLEFT",l,y)
                or not secureWrite(field(b,"SetSize"),b,w,h)
                or not geometryMatches(b,l,y,w,h) then retireClick(b);return end
            b.l,b.y,b.w,b.h=l,y,w,h
        end
        if changed then b.art,b.entry,b.npcToken=art,entry,token end
        if not mouseFlag(b,"IsMouseEnabled",true) or not mouseFlag(b,"IsMouseClickEnabled",true) then
            if not setMouse(b,true) then retireClick(b);return end
        end
        if safe(field(b,"IsShown"),b)~=true and (not secureWrite(field(b,"Show"),b)
            or safe(field(b,"IsShown"),b)~=true) then retireClick(b) end
    end
    for token,entry in pairs(overlays) do
        if n>=40 then break end
        if entry.guid and entry.token==token and safe(entry.frame.IsVisible,entry.frame)==true then
            if active() then for _,card in ipairs(entry.icons) do bind(card.icon,entry,token) end end
        end
    end
    for i=n+1,#clickPool do
        local b=clickPool[i]
        if b.entry or safe(field(b,"IsShown"),b)==true or not secureValue(b,"type1",nil)
            or not secureValue(b,"unit",nil) then retireClick(b) end
    end
    clickInUse=n
    syncVendorPoll()
end
function AT.InitVendorIcons()
    if eventFrame or not C_NamePlate or not CreateFrame then return end
    eventFrame=CreateFrame("Frame")
    local elapsed,nameElapsed=0,0
    pollVisible=function(_,dt)
        if next(overlays) or clickInUse>0 then
            clickElapsed=clickElapsed+dt
            if clickElapsed>=.08 then clickElapsed=0;syncClickButtons() end
        end
        if next(nameEntries) or next(compactLabels) or next(mutedStock) or next(npcHealth.leases) then
            nameElapsed=nameElapsed+dt
            if nameElapsed>=.045 then
                nameElapsed=0
                if not fastCompactNames() then syncCompactNames() end
            end
        end
        syncVendorPoll(true)
        if not active() or not next(overlays) then return end
        elapsed=elapsed+dt
        if elapsed<.4 then return end
        elapsed=0
        reconcileVendorOverlays(false)
    end
    eventFrame:SetScript("OnEvent",function(_,event,token,behind)
        if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_REGEN_ENABLED" or event=="ZONE_CHANGED_NEW_AREA" then npcHealth.pruneAdmissions() end
        if event=="NAME_PLATE_UNIT_ADDED" then
            if tokenOK(token) then cameraRecoveries[token]=nil end
            added(token);observeAddedQuestCursor(token)
        elseif event=="NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED" then
            npcHealth.camera(token,behind)
        elseif event=="NAME_PLATE_UNIT_REMOVED" and tokenOK(token) then
            cameraRecoveries[token]=nil
            if pendingFriend and pendingFriend.unit==token then cancelInteraction(pendingFriend);syncVendorEvents() end
            for icon,r in pairs(questCursorReceipts) do if r.unit==token then questCursorReceipts[icon]=nil end end
            if platerQuestReceipt and platerQuestReceipt.unit==token then platerQuestReceipt=nil end
            for soft,r in pairs(stockQuestWitness) do if r.unit==token then stockQuestWitness[soft]=nil end end
            clear(token)
        elseif event=="PLAYER_ENTERING_WORLD" then
            questCursorGeneration=questCursorGeneration+1
            cancelInteraction();questMarkers=nil;stockQuestWitness={};platerQuestReceipt=nil;AT.RefreshVendorIcons()
        elseif event=="CVAR_UPDATE" then
            -- Some nameplate addons load their interaction preference
            -- after NQT. Reconcile it once per world entry, not a CVar war.
            if not applying and plain(token) and type(token)=="string" then
                local get=C_CVar and C_CVar.GetCVar or GetCVar
                if token:lower()=="softtargeticonfriend" then
                    if pendingFriend and safe(get,"SoftTargetIconFriend")~=pendingFriend.value then cancelInteraction(pendingFriend) end
                    syncAvailability();syncVendorEvents()
                end
            end
        elseif event=="UNIT_FACTION" and tokenOK(token) then
            -- The native unit-frame changes faction in place, not via a
            -- new nameplate-added event. Only reconcile the exact exposed
            -- affected unit. Hostile/unknown events never grant a lease.
            local p,known=cursorPlate(token)
            local guid=safe(UnitGUID,token)
            if known and p and npcHealth.npc(token,p,guid) then
                if not nameEntries[token] then update(token) end
                syncCompactNames();syncVendorPoll()
            elseif nameEntries[token] then syncCompactNames();syncVendorPoll() end
        elseif event=="MERCHANT_SHOW" then observeMerchant()
        elseif event=="PLAYER_REGEN_ENABLED" then
            questCursorGeneration=questCursorGeneration+1
            rearmClickSetup()
            syncAvailability()
            local pending=pendingFriend
            if pending and pending.paused then safe(pending.repaint) end
            syncCompactNames()
            if not active() and clickInUse>0 then syncClickButtons() end
            syncVendorEvents();syncVendorPoll()
        elseif event=="PLAYER_REGEN_DISABLED" or event=="RAID_TARGET_UPDATE" or event=="PLAYER_TARGET_CHANGED" then syncCompactNames();syncVendorPoll()
        elseif event=="PLAYER_SOFT_INTERACT_CHANGED" or event=="PLAYER_SOFT_FRIEND_CHANGED" then
            -- The stock callback paints only the cursor.
        else questMarkers=nil end
        if queueQuestCursor then
            queueQuestCursor(event=="BAG_UPDATE_DELAYED" or event=="QUEST_ITEM_UPDATE"
                or event=="QUEST_WATCH_UPDATE" or event=="QUEST_LOG_UPDATE"
                or event=="QUEST_ACCEPTED" or event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED"
                or event=="QUEST_COMPLETE" or event=="QUEST_FINISHED")
        end
    end)
    if type(SlashCmdList)=="table" then
        SLASH_NQTNAMES1="/nqtnames"
        SlashCmdList.NQTNAMES=function()
            local checked=active()
            local plate=safe(C_NamePlate.GetNamePlateForUnit,"target")
            local targetName=textOnly(safe(UnitName,"target"))
            local state
            if not checked then state="Vendor Icons is off"
            elseif not compactActive() then state="disabled here"
            elseif not plate then state="no nameplate for the current target"
            elseif safe(npcHealth.read(plate,"IsForbidden"),plate)~=false then state="target nameplate is restricted"
            elseif targetName=="" then state="target name is unreadable"
            else
                local e={plate=plate,labelName=targetName}
                local name=stockNameRegion(e)
                local row=name and compactLabels[name]
                for _,entry in pairs(nameEntries) do
                    if entry.plate==plate and compactLabels[entry.lastName] then row=compactLabels[entry.lastName];break end
                end
                if row then
                    state=("NQT label active (%s anchor, %d pt)"):format(row.underBar and "bar-edge" or row.anchor and "relative" or "screen",row.points)
                    local marker=row.marker and safe(row.marker.IsShown,row.marker)
                    if safe(GetRaidTargetIndex,"target") then
                        state=state..(marker and "; centered raid marker drawn" or "; native raid marker retained")
                    end
                elseif name then
                    state=screenCenter(name) and "stock label found; NQT label not drawn" or "stock label found; screen coordinates unavailable"
                else state="no editable text on this nameplate" end
            end
            local message="NPC Name Scale: "..state.."."
            if AT.Say then AT.Say(message) else print(message) end
        end
        SLASH_NQTVENDORS1="/nqtvendors"
        SlashCmdList.NQTVENDORS=function()
            local count,withIcon=0,0
            for _,entry in pairs(overlays) do if #entry.roles>0 then withIcon=withIcon+1 end end
            eachPublicNameplate(safe(C_NamePlate.GetNamePlates),function(p)
                if safe(npcHealth.read(p,"IsForbidden"),p)==false then count=count+1 end
            end)
            local cvar=safe(C_CVar and C_CVar.GetCVar or GetCVar,"nameplateShowFriendlyNpcs") or "not exposed"
            local message=("Vendor Icons %s: %d visible NPC icons, %d available nameplate anchors (friendly NPCs: %s)."):format(active() and "on" or "off",withIcon,count,tostring(cvar))
            if AT.Say then AT.Say(message) else print(message) end
        end
    end
    AT.RefreshVendorIcons()
    local startDB,startOwner=AT.db,AT.char
    if C_Timer and C_Timer.After then nativeAfter(1,function()
        if AT.db~=startDB or AT.char~=startOwner then return end
        if active() then
            -- Plater and other options can apply saved startup CVars after NQT.
            -- Make one retry at startup, not a perpetual setting tug-of-war.
            ownedKeys={}
            AT.RefreshVendorIcons()
        elseif AT.db and AT.db.enabled~=false and not registered.CVAR_UPDATE then
            -- Overlay disabled and both reads still cold at world entry.
            syncAvailability();syncVendorEvents()
        end
    end) end
end
