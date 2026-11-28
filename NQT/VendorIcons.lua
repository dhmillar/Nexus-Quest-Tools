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
local overlays,epochs={},{}
local eventFrame
local cvarKeys={"nameplateShowFriendlyNpcs","nameplateShowFriends"}
local ownedKeys,applying={},false
local function syncAvailability()
    local db=AT.db
    if not db or applying or safe(InCombatLockdown)==true then return end
    local get=C_CVar and C_CVar.GetCVar or GetCVar
    local set=C_CVar and C_CVar.SetCVar or SetCVar
    if not get or not set then return end
    local want=active() and db.vendorIconsExpandNPCs==true and safe(IsInInstance)~=true
    local lease=type(db.vendorNameplateLease)=="table" and db.vendorNameplateLease or {}
    applying=true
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
                safe(set,key,"0")
                if safe(get,key)=="0" then lease[key]=nil end
            end
        end
        if manage and value=="0" and not ownedKeys[key] then
            safe(set,key,"1")
            if safe(get,key)=="1" then lease[key]=true;ownedKeys[key]=true end
        end
    end
    if not want then ownedKeys={} end
    db.vendorNameplateLease=next(lease) and lease or nil
    applying=false
end

local function clear(token)
    epochs[token]=(epochs[token] or 0)+1
    local old=overlays[token]
    if old then
        overlays[token]=nil
        if old.token==token then
            old.token,old.nameRegion=nil,nil
            old.frame:Hide()
        end
    end
end
local function tokenOK(token)
    return plain(token) and type(token)=="string" and token:match("^nameplate%d+$")~=nil
end
local function isNPC(token)
    local function yes(v)return v==true or v==1 end
    local attack=safe(UnitCanAttack,"player",token)
    if not yes(safe(UnitExists,token)) or yes(safe(UnitIsPlayer,token))
        or yes(safe(UnitIsDeadOrGhost,token)) or yes(safe(UnitIsDead,token))
        or yes(attack) or yes(safe(UnitPlayerControlled,token)) then return false end
    local g=safe(UnitGUID,token)
    local reaction=safe(UnitReaction,token,"player")
    local friendly=attack==false or yes(safe(UnitIsFriend,"player",token))
        or type(reaction)=="number" and reaction>=4
    if not friendly then return false end
    if type(g)=="string" then return g:match("^Creature%-") or g:match("^Vehicle%-"),g end
    return safe(UnitIsPlayer,token)==false and safe(UnitPlayerControlled,token)==false
        and type(reaction)=="number" and reaction>=4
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
        icon:SetPoint("CENTER",border)
        icon:SetTexCoord(.07,.93,.07,.93)
        icons[i]={border=border,icon=icon}
    end
    local item={frame=f,icons=icons,plate=plate}
    plateCache[plate]=item
    return item
end
local function number(v,low,high,default)
    if not plain(v) or type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return default end
    return math.max(low,math.min(high,math.floor(v+.5)))
end
local questMarkers
local function liveQuestMarker(plate)
    for _,owner in ipairs({plate,field(plate,"UnitFrame") or plate,field(plate,"unitFramePlater") or plate}) do
        for _,key in ipairs({"QuestIcon","questIcon","QuestMarker","questMarker","QuestIndicator","questIndicator"}) do
            local icon=field(owner,key)
            if type(icon)=="table" and (not icon.IsForbidden or safe(icon.IsForbidden,icon)==false)
                and safe(icon.IsVisible or icon.IsShown,icon)==true and safe(icon.GetAlpha,icon)~=0 then
                local atlas=safe(icon.GetAtlas,icon)
                local texture=safe(icon.GetTexture,icon)
                if type(atlas)=="string" then
                    atlas=atlas:lower()
                    if atlas:match("^quest%-available") or atlas:match("^quest%-turnin") or atlas=="quest-recurring-available"
                        or atlas=="quest-recurring-turnin" or atlas:match("^quest%-legendary%-available") or atlas:match("^quest%-complete") then return icon end
                end
                if type(texture)=="string" then
                    local asset=texture:lower():match("([^/\\]+)$")
                    if asset=="availablequesticon" or asset=="activequesticon" or asset=="availablelegendaryquesticon"
                        or asset=="availablequesticon.blp" or asset=="activequesticon.blp" then return icon end
                end
            end
        end
    end
    return false
end

local questSizes,pendingQuestSizes={},false
local function questScale()
    local d=AT.db
    return d and d.enabled~=false and number(d.rankQuestNPCIconScale,100,250,100) or 100
end
local function sizeWritable(frame)
    return frame and safe(frame.IsForbidden,frame)==false and safe(frame.IsProtected,frame)~=true
end
local function questIconWritable(icon,plate)
    if not sizeWritable(plate) or type(icon)~="table"
        or safe(icon.IsForbidden,icon)==true or safe(icon.IsProtected,icon)==true then return end
    local parent=safe(icon.GetParent,icon)
    -- Textures can lack their own restriction methods; require their parent
    -- to be an accessible UI frame and never alter the parent itself.
    return sizeWritable(parent) and type(icon.SetSize)=="function" and type(icon.GetSize)=="function"
end
local function questIconSize(icon)
    local ok,w,h=pcall(icon.GetSize,icon)
    if ok and plain(w) and plain(h) and type(w)=="number" and type(h)=="number"
        and w>0 and h>0 and w<=640 and h<=640 then return w,h end
end
function AT.RefreshRankQuestNPCIconSizes()
    if not C_NamePlate or (questScale()==100 and not next(questSizes)) then return 0 end
    if safe(InCombatLockdown)==true then return 0 end
    local scale=questScale()
    local seen,count={},0
    if scale~=100 and safe(IsInInstance)==false then
        local list=safe(C_NamePlate.GetNamePlates)
        for _,plate in ipairs(type(list)=="table" and list or {}) do
            if sizeWritable(plate) then
                local token=field(plate,"namePlateUnitToken") or field(plate,"unitToken") or field(field(plate,"UnitFrame"),"unit")
                if tokenOK(token) and safe(C_NamePlate.GetNamePlateForUnit,token)==plate and isNPC(token) then
                    local icon=liveQuestMarker(plate)
                    if questIconWritable(icon,plate) then
                        local w,h=questIconSize(icon)
                        if w and (questSizes[icon] or (w<=256 and h<=256)) then
                            local old=questSizes[icon]
                            local bw,bh=w,h
                            if old and math.abs(old.appliedW-w)<.05 and math.abs(old.appliedH-h)<.05 then
                                bw,bh=old.w,old.h
                            end
                            local nw,nh=math.min(640,bw*scale/100),math.min(640,bh*scale/100)
                            if (math.abs(nw-w)<.05 and math.abs(nh-h)<.05) or pcall(icon.SetSize,icon,nw,nh) then
                                questSizes[icon]={plate=plate,w=bw,h=bh,appliedW=nw,appliedH=nh}
                                seen[icon]=true;count=count+1
                            end
                        end
                    end
                end
            end
        end
    end
    for icon,old in pairs(questSizes) do
        if not seen[icon] then
            if questIconWritable(icon,old.plate) then
                local w,h=questIconSize(icon)
                if w and math.abs(old.appliedW-w)<.05 and math.abs(old.appliedH-h)<.05 then
                    pcall(icon.SetSize,icon,old.w,old.h)
                end
                questSizes[icon]=nil
            end
        end
    end
    return count
end
local function queueQuestIconSizes()
    if questScale()==100 and not next(questSizes) then return end
    if pendingQuestSizes then return end
    if not (C_Timer and C_Timer.After) then AT.RefreshRankQuestNPCIconSizes();return end
    pendingQuestSizes=true
    C_Timer.After(.2,function()
        pendingQuestSizes=false
        AT.RefreshRankQuestNPCIconSizes()
    end)
end

local function markerIndex()
    local m,q=C_Map,C_QuestLog
    local map=safe(m and m.GetBestMapForUnit,"player")
    local now=safe(GetTime) or 0
    if questMarkers and questMarkers.map==map and now-questMarkers.at<2 then return questMarkers end
    local idx={map=map,at=now,ids={},names={}}
    questMarkers=idx
    if type(map)~="number" or not q then return idx end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local function record(id,name)
        if type(id)=="number" and id>0 then idx.ids[id]=true
        else
            name=clean(name)
            if name~="" then idx.names[name]=true end
        end
    end
    local function offers(rows)
        for _,p in ipairs(type(rows)=="table" and rows or {}) do
            local id,startMap=field(p,"questID"),field(p,"startMapID")
            if field(p,"isQuestStart")==true and field(p,"isHidden")~=true and field(p,"inProgress")~=true
                and (not startMap or startMap==map) and type(id)=="number" and safe(q.IsOnQuest,id)~=true
                and safe(q.IsQuestFlaggedCompleted,id)~=true then
                record(field(p,"questGiverCreatureID") or field(p,"questGiverNPCID"),field(p,"questGiverName"))
                for _,g in ipairs(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[id] or {}) do
                    if g[1]==map and (g[4]==0 or g[4]==side) then record(g[5],g[6]) end
                end
            end
        end
    end
    offers(safe(q.GetQuestsOnMap,map))
    offers(safe(C_QuestLine and C_QuestLine.GetAvailableQuestLines,map))
    local function endpoints(rows)
        for _,r in ipairs(rows or {}) do
            if r[1]==map and r[4]==1 and (r[6]==0 or r[6]==side) then record(r[5],r[7]) end
        end
    end
    -- Marin's stock overhead marker is not always exposed as a Lua region
    -- or map pin. Only use exact, verified offers in this chain, not every
    -- possible vendor quest from the bundled catalog.
    if map==1446 and (safe(UnitLevel,"player") or 0)>=44 then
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
        if type(id)=="number" and field(row,"isHeader")~=true then
            local ready=safe(AT.IsQuestReadyForTurnIn,id)
            if ready==nil then ready=safe(q.ReadyForTurnIn,id) end
            if ready==true or ready==1 then
                endpoints(AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[id])
                endpoints(AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id])
            end
        end
    end
    return idx
end

local function besideQuestMarker(entry)
    if entry.labelName=="" then return false end
    local marker=liveQuestMarker(entry.plate)
    if marker then return true end
    local idx=markerIndex()
    return idx.ids[entry.npcID]==true or idx.names[clean(entry.labelName)]==true
end

-- Keep the original NPC name, subtitle, health bar and quest marker untouched.
-- A matching exposed name can be used as a relative anchor, not replaced.
local function stockNameRegion(entry)
    local plate=entry.plate
    local wanted=clean(entry.labelName)
    if wanted=="" then return end
    for _,owner in ipairs({field(plate,"UnitFrame") or plate,plate,field(plate,"unitFramePlater") or plate}) do
        for _,key in ipairs({"name","Name","NameText","nameText","unitName","ActorNameSpecial"}) do
            local label=field(owner,key)
            if type(label)=="table" and (not label.IsForbidden or safe(label.IsForbidden,label)==false)
                and safe(label.IsVisible or label.IsShown,label)==true and safe(label.GetAlpha,label)~=0
                and clean(safe(label.GetText,label))==wanted then return label end
        end
    end
end

local function paint(entry,beside,label)
    local f,roles=entry.frame,entry.roles
    local size=number(AT.db.vendorIconSize,16,64,34)
    f:SetSize(1,1)
    local n=math.min(3,#roles)
    entry.beside,entry.nameRegion=beside,label
    -- Some stock nameplates draw their name in the client, with no Lua
    -- region. Move only our icons aside with a conservative width estimate.
    local inset=math.max(30,#entry.labelName*5)
    for i,c in ipairs(entry.icons) do
        if i<=n then
            c.border:SetSize(size+3,size+3)
            c.border:ClearAllPoints()
            if beside then
                local x=-6-(n-i)*(size+6)
                if not label or not pcall(c.border.SetPoint,c.border,"RIGHT",label,"LEFT",x,0) then
                    c.border:SetPoint("RIGHT",f,"CENTER",x-inset,-28)
                end
            else
                local x=(i-(n+1)/2)*(size+6)
                if not label or not pcall(c.border.SetPoint,c.border,"BOTTOM",label,"TOP",x,4) then
                    c.border:SetPoint("BOTTOM",f,"TOP",x,4)
                end
            end
            c.icon:SetSize(size,size)
            if c.icon:SetTexture(base..art[roles[i]])==false then c.icon:SetTexture(base..art.vendor) end
            c.icon:Show();c.border:Show()
        else c.icon:Hide();c.border:Hide() end
    end
end
local function update(token)
    if not active() or not tokenOK(token) then return false end
    local plate=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,token)
    if not plate or safe(plate.IsForbidden,plate)~=false or plate.IsVisible and safe(plate.IsVisible,plate)~=true then return false end
    -- Evict a previous pool owner before classification, even when the
    -- replacement is not a vendor. Also invalidate that owner's retries.
    local cached=plateCache[plate]
    if cached and cached.token and cached.token~=token then clear(cached.token) end
    local npc,guid=isNPC(token)
    if not npc then return false end
    local roles,name=matchRole(token,plate,guid)
    if #roles==0 then return false end
    local entry=frameFor(plate)
    if not entry then return false end
    entry.frame:ClearAllPoints()
    if not pcall(entry.frame.SetPoint,entry.frame,"BOTTOM",plate,"TOP",0,2) then return false end
    entry.roles,entry.labelName=roles,name or ""
    entry.npcID=creatureID(guid)
    paint(entry,besideQuestMarker(entry),stockNameRegion(entry))
    local previous=overlays[token]
    if previous and previous~=entry then
        previous.token,previous.nameRegion=nil,nil
        previous.frame:Hide()
    end
    overlays[token]=entry
    entry.token=token
    entry.frame:Show()
    return true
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
local function added(token)
    if not tokenOK(token) then return end
    clear(token)
    if not active() then return end
    local generation=epochs[token]
    update(token)
    if C_Timer and C_Timer.After then
        C_Timer.After(.35,function()
            if epochs[token]~=generation or not active() then return end
            if not update(token) and overlays[token] then clear(token);return end
            C_Timer.After(1,function()
                if epochs[token]==generation and active() then update(token) end
            end)
        end)
    end
end
function AT.RefreshVendorIconSizes()
    if not active() then return end
    for token,entry in pairs(overlays) do
        if safe(C_NamePlate.GetNamePlateForUnit,token)==entry.plate
            and safe(entry.plate.IsForbidden,entry.plate)==false then
            paint(entry,besideQuestMarker(entry),stockNameRegion(entry))
        end
    end
end
function AT.RefreshVendorIcons()
    syncAvailability()
    AT.RefreshRankQuestNPCIconSizes()
    for token in pairs(epochs) do clear(token) end
    if not active() or not C_NamePlate then return end
    local unmatched,seen={},{}
    local list=safe(C_NamePlate.GetNamePlates)
    if type(list)~="table" then return end
    for _,plate in ipairs(list) do
        if plain(plate) and plate and safe(plate.IsForbidden,plate)==false then
            local token=plate.namePlateUnitToken
            if not tokenOK(token) then token=plate.unitToken end
            if not tokenOK(token) and plain(plate.UnitFrame) and plate.UnitFrame then token=plate.UnitFrame.unit end
            -- Some stock pools omit Lua token fields or retain yesterday's
            -- recycled token. Only accept an exact current API round-trip.
            if tokenOK(token) and safe(C_NamePlate.GetNamePlateForUnit,token)==plate then
                if not seen[token] then added(token);seen[token]=true end
            else unmatched[plate]=true end
        end
    end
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
end
function AT.InitVendorIcons()
    if eventFrame or not C_NamePlate or not CreateFrame then return end
    eventFrame=CreateFrame("Frame")
    eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    eventFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("MERCHANT_SHOW")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    for _,e in ipairs({"QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_TURNED_IN","QUEST_REMOVED","ZONE_CHANGED_NEW_AREA"}) do
        pcall(eventFrame.RegisterEvent,eventFrame,e)
    end
    local elapsed=0
    eventFrame:SetScript("OnUpdate",function(_,dt)
        if not active() or not next(overlays) then return end
        elapsed=elapsed+dt
        if elapsed<.4 then return end
        elapsed=0
        for token,entry in pairs(overlays) do
            if safe(C_NamePlate.GetNamePlateForUnit,token)==entry.plate
                and safe(entry.plate.IsForbidden,entry.plate)==false then
                local beside,label=besideQuestMarker(entry),stockNameRegion(entry)
                if beside~=entry.beside or label~=entry.nameRegion then paint(entry,beside,label) end
            end
        end
    end)
    eventFrame:SetScript("OnEvent",function(_,event,token)
        if event~="MERCHANT_SHOW" then queueQuestIconSizes() end
        if event=="NAME_PLATE_UNIT_ADDED" then added(token)
        elseif event=="NAME_PLATE_UNIT_REMOVED" and tokenOK(token) then clear(token)
        elseif event=="PLAYER_ENTERING_WORLD" then questMarkers=nil;AT.RefreshVendorIcons()
        elseif event=="MERCHANT_SHOW" then observeMerchant()
        elseif event=="PLAYER_REGEN_ENABLED" then syncAvailability()
        else questMarkers=nil end
    end)
    if type(SlashCmdList)=="table" then
        SLASH_NQTQUESTICONS1="/nqtquesticons"
        SlashCmdList.NQTQUESTICONS=function()
            local count=AT.RefreshRankQuestNPCIconSizes()
            local msg=("NPC Quest Icon Size: %d%%; %d visible editable quest icons resized. WoW-drawn overhead symbols are unchanged."):format(questScale(),count)
            if AT.Say then AT.Say(msg) else print(msg) end
        end
        SLASH_NQTVENDORS1="/nqtvendors"
        SlashCmdList.NQTVENDORS=function()
            local count,withIcon=0,0
            for _ in pairs(overlays) do withIcon=withIcon+1 end
            for _,p in ipairs(safe(C_NamePlate.GetNamePlates) or {}) do
                if safe(p.IsForbidden,p)==false then count=count+1 end
            end
            local cvar=safe(C_CVar and C_CVar.GetCVar or GetCVar,"nameplateShowFriendlyNpcs") or "not exposed"
            local message=("Vendor Icons %s: %d visible NPC icons, %d available nameplate anchors (friendly NPCs: %s)."):format(active() and "on" or "off",withIcon,count,tostring(cvar))
            if AT.Say then AT.Say(message) else print(message) end
        end
    end
    AT.RefreshVendorIcons()
    if C_Timer and C_Timer.After then C_Timer.After(1,function()
        if active() then
            -- Plater and other options can apply saved startup CVars after NQT.
            -- Make one retry at startup, not a perpetual setting tug-of-war.
            ownedKeys={}
            AT.RefreshVendorIcons()
        end
    end) end
end
