local _, AT=...
local cities={
    [1453]={name="Stormwind City",side=1},[1455]={name="Ironforge",side=1},[1457]={name="Darnassus",side=1},
    [1454]={name="Orgrimmar",side=2},[1456]={name="Thunder Bluff",side=2},[1458]={name="Undercity",side=2},
    [110]={name="Silvermoon City",side=2},[103]={name="The Exodar",side=1},
}
local cityNames={}
for id,p in pairs(cities) do cityNames[p.name:lower()]=id end
cityNames.stormwind=1453
local categories={
    {"flight","Flight Masters","Ability_Mount_Gryphon_01"},{"innkeeper","Innkeepers","INV_Misc_Rune_01"},
    {"repair","Repair","Trade_BlackSmithing"},{"food","Food and Drink","INV_Misc_Food_11"},
    {"general","General Goods","INV_Crate_01"},{"vendor","Vendors","INV_Misc_Bag_10"},
    {"bank","Banks","INV_Misc_Coin_02"},{"auction","Auction Houses","INV_Misc_Coin_01"},
    {"mailbox","Mailboxes","INV_Letter_15"},{"class","Class Trainers","INV_Misc_Book_11"},
    {"profession","Profession Trainers","INV_Misc_Gear_01"},{"weapon","Weapon Masters","INV_Sword_04"},
    {"stable","Stable Masters","Ability_Hunter_BeastCall"},{"pet","Pet Trainers","Ability_Hunter_Pet_Wolf"},
    {"riding","Riding Trainers","Spell_Nature_Swiftness"},{"portal","Portal Trainers","Spell_Arcane_PortalStormWind"},
    {"battlemaster","Battlemasters","INV_BannerPVP_02"},{"guild","Guild Services","INV_Shirt_GuildTabard_01"},
    {"transmog","Transmogrifiers","INV_Misc_PocketWatch_01"},{"transit","Transportation","INV_Misc_EngGizmos_07"},
    {"barber","Barber","INV_Misc_Scissors_01"},{"officer","Officers' Lounge","INV_Banner_03"},
    {"locksmith","Locksmith","INV_Misc_Key_03"},
    {"harbor","Harbor","Ability_Mount_RocketMount"},{"pvp","PvP Vendors","INV_BannerPVP_02"},{"tram","Deeprun Tram","INV_Misc_EngGizmos_07"},
    {"zeppelin","Zeppelin","INV_Misc_EngGizmos_07"},{"boat","Boat","INV_Misc_EngGizmos_07"},
    {"guildbank","Guild Banks","INV_Misc_Bag_07"},{"guildmaster","Guild Masters","INV_Shirt_GuildTabard_01"},
    {"ammunition","Ammo and Bows","INV_Ammo_Arrow_02"},{"reagent","Reagents","INV_Misc_Dust_02"},
    {"weapons","Weapon Shops","INV_Sword_27"},{"armor","Armor Shops","INV_Chest_Chain_05"},
    {"blackmarket","Black Market","INV_Misc_Coin_01"},{"spirithealer","Spirit Healers","Spell_Holy_Resurrection"},
}
local localOrder={2,3,4,5,6,1}
local localRoles={}
for _,i in ipairs(localOrder) do localRoles[categories[i][1]]=true end
local localServiceRadius=600 -- Keep nonessential services local, not zone-wide.
local byRole={}
for _,r in ipairs(categories) do byRole[r[1]]=r end
local mapKind=Enum and Enum.UIMapType or {}
local placeKinds={[mapKind.Zone or 3]=true,[mapKind.Micro or 5]=true}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,...)
    if not ok or not plain(a) or not plain(b) or not plain(c) then return end
    return a,b,c
end
local function field(t,k)
    if plain(t) and type(t)=="table" and plain(t[k]) then return t[k] end
end
local function finite(n)
    return plain(n) and type(n)=="number" and n==n and n>-math.huge and n<math.huge
end
local function point(map,x,y)
    return finite(map) and map>0 and finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
end
local function clean(s)
    return plain(s) and type(s)=="string" and s:lower():gsub("^%s+",""):gsub("%s+$","") or ""
end
local function city(map)
    local maps=C_Map
    for _=1,7 do
        if not finite(map) or map<=0 then return end
        if cities[map] then return map,cities[map] end
        local info=call(maps and maps.GetMapInfo,map)
        local canonical=cityNames[clean(field(info,"name"))]
        if canonical then return canonical,cities[canonical] end
        local parent=field(info,"parentMapID")
        if parent==map then return end
        map=parent
    end
end
local function side()
    local f=call(UnitFactionGroup,"player")
    return f=="Alliance" and 1 or f=="Horde" and 2 or 0
end
local function nameFor(id)
    local mobs=AT.QuestMobData and AT.QuestMobData.creatures
    local row=mobs and mobs[id]
    return row and row[1]
end
local function world(map,x,y)
    if not point(map,x,y) then return end
    local vec=call(CreateVector2D,x,y)
    local id,p=call(C_Map and C_Map.GetWorldPosFromMapPos,map,vec)
    if not finite(id) or not p then return end
    local a,b=call(p.GetXY,p)
    if finite(a) and finite(b) then return id,a,b end
end
local function inFaction(row,playerSide)
    return row.faction==nil or row.faction==0 or row.faction==playerSide
end
local guideRoles={"flight","innkeeper","repair","class","profession","vendor","mailbox","bank","auction","stable","weapon",false,false,"guild","transmog"}
local trainerSearchRoles={class=true,profession=true,weapon=true,pet=true,riding=true,portal=true}
local trainerTypeLabels={portal="Portal",pet="Pet",riding="Riding"}
-- Display receipts are private; search results and waypoint payloads stay unchanged.
local trainerTypes=setmetatable({}, {__mode="k"})
local function carryTrainerType(source,result,faction)
    local receipt=faction>0 and trainerTypes[source]
    if receipt then trainerTypes[result]=receipt end
end
local function resultTrainerType(r)
    local t=trainerTypes[r]
    if t and not r.classicReference and r.id==t.id and r.map==t.map and r.role==t.role
        and r.x==t.x and r.y==t.y and r.group==t.group then return t.label end
end
local function classOfTitle(title,guideName)
    local t=clean(title)
    -- Guide column five is a name. Only whole service words count there.
    -- Keep the existing compound matches for actual merchant titles.
    local function has(word)
        if guideName then return t:find("%f[%a]"..word.."s?%f[%A]") end
        return t:find(word,1,true)
    end
    if has("innkeeper") then return "innkeeper" end
    for _,word in ipairs({"food","drink","baker","butcher","bread","cheese","fruit","bartender","meat vendor"}) do
        if has(word) then return "food" end
    end
    if has("general goods") or has("general supplies") then return "general" end
    if has("reagent") then return "reagent" end
    if has("ammo") or has("ammunition") or has("bowyer")
        or has("gunsmith") or has("fletcher") then return "ammunition" end
    if has("weapon") then return "weapons" end
    if has("armor") or has("armour") then return "armor" end
end
local aliases={food="vendor",general="vendor",ammunition="vendor",reagent="vendor",weapons="vendor",armor="vendor"}
local merchantRoleOrder={"general","ammunition","food","reagent","weapons","armor"}
local merchantRoleLabel={general="General goods",ammunition="Ammo",food="Food & drink",reagent="Reagents",
    weapons="Weapons",armor="Armor"}
-- Published town pins can spell out a specialty on a generic vendor.
-- Normalize only explicit stock categories, never words in the NPC name.
-- The Ammo and Bows search includes the separate Bows and Arrows group.
local shopGroups={
    reagents="reagent",ammo="ammunition",["bows and arrows"]="ammunition",
    weapons="weapons",armor="armor",["general goods"]="general",["general supplies"]="general",
    ["food and drink"]="food",["food & drink"]="food",
}
local shopTitles={
    ["general goods merchant"]="general",["general goods vendor"]="general",
    ["engineering & general goods supplier"]="general",
    ["food & drink vendor"]="food",["food and drinks"]="food",["fruit vendor"]="food",
    ["drink vendor"]="food",["meat vendor"]="food",["bread vendor"]="food",
    ["bread merchant"]="food",baker="food",butcher="food",bartender="food",
    ["reagent vendor"]="reagent",["reagent merchant"]="reagent",["reagent supplier"]="reagent",
    ["reagents vendor"]="reagent",["weapons merchant"]="weapons",["weapon merchant"]="weapons",
    ["armor merchant"]="armor",["ammunition vendor"]="ammunition",
}
local function publishedRole(r,db)
    if r.role~="vendor" or r.object or not finite(r.id) or r.id<=0 or r.id%1~=0 then return r.role end
    local group=clean(r.group)
    if group~="" then return shopGroups[group] or r.role end
    if not plain(r.group) or r.group~=nil and type(r.group)~="string" then return r.role end
    -- Only fill an absent group from the same named and faction-bound NPC.
    -- Never import an older location, faction, or a live merchant receipt.
    local v=db.VerifiedVendorServices and db.VerifiedVendorServices[r.id]
    if v and v[3]==r.faction and type(v[1])=="string" and v[1]~=""
        and (v[1]==r.name or v[1]==r.nameEN) then
        local title=clean(v[2])
        return shopGroups[title] or shopTitles[title] or r.role
    end
    return r.role
end
local index
local function displayName(name)
    if type(name)~="string" or name=="" or name:match("^%?+$") then return end
    local locale=call(GetLocale) or "enUS"
    -- The Western client fonts cannot render unrelated East Asian samples.
    if locale~="koKR" and locale~="zhCN" and locale~="zhTW" and name:find("[\227-\237]") then return end
    return name
end
-- Positive Forever 71346 merchant interactions with the matching Creature,
-- faction and chart in both records. Efficient Games, CC BY 4.0.
-- These are observed points near the merchant, not live stock or routing.
-- vendors.json / npcs.json, d74e924305bd6b602a99ee6973e0d3b0c6b6ea89
local exactVendorWindows71346={
    {340,"Kendor Kabonka",1453,0.7741,0.5287,1},
    {1303,"Felicia Gump",1453,0.6941,0.7152,1},
    {1325,"Jasper Fel",1453,0.8021,0.699,1},
    {1326,"Sloan McCoy",1453,0.7869,0.709,1},
    {1452,"Gruham Rumdnul",1437,0.1197,0.579,1},
    {1678,"Vernon Hale",1433,0.2231,0.4797,1},
    {3133,"Herble Baubbletump",1431,0.7799,0.4826,1},
    {3314,"Urtharo",1454,0.4742,0.687,2},
    {3331,"Kareth",1454,0.4542,0.557,2},
    {3361,"Shoma",1454,0.8153,0.1916,2},
    {5111,"Innkeeper Firebrew",1455,0.1871,0.5144,1},
    {5494,"Catherine Leland",1453,0.5508,0.6967,1},
    {267328,"Norzsh",1411,0.4056,0.6805,2},
}
local function dataset()
    if index then return index end
    local services,byMap,seen,exactNames={}, {}, {}, {}
    local db=AT.NQTDB or {}
    local v,b=call(GetBuildInfo)
    b=(type(b)=="number" or type(b)=="string") and tonumber(b)
    local verifiedNative=v=="1.60.1" and db.ExactObservedTownTrainers and db.ExactObservedTownTrainers[b]
    local repairs=v=="1.60.1" and db.ExactObservedTownRepairs and db.ExactObservedTownRepairs[b]
    local locale=call(GetLocale)
    local vendors=v=="1.60.1" and b==71346 and (locale=="enUS" or locale=="enGB") and exactVendorWindows71346
    for _,r in ipairs(AT.TownServiceData or {}) do
        local name=displayName(r.name) or displayName(r.nameEN)
        if r.id and not r.object and name then exactNames[r.id]=name end
    end
    local function add(map,id,name,role,x,y,faction,group,capital,shop,trainerBuild,repairBuild,merchantBuild,publishedRecord)
        if not byRole[role] or not point(map,x,y) then return end
        local native=verifiedNative and id and verifiedNative[id]
        local generic=clean(group)
        if native and map==native[5] and (role=="class" or role=="profession")
            and (generic=="" or generic=="class" or generic=="profession") then
            -- A location-only generic label does not prove that a documented
            -- riding/portal/pet trainer teaches an entire character class.
            if role~=native[2] then return end
            if native[4]==0 or faction==nil or faction==0 or faction==native[4] then
                group=native[3]
                if native[4]~=0 then faction=native[4] end
            end
        end
        name=exactNames[id] or displayName(name) or (id and displayName(nameFor(id)))
        if not name then
            if not id or id==0 then return end
            name=byRole[role][2].." #"..id
        end
        local groupKey=(role=="class" or role=="profession") and clean(group) or ""
        local actorKey=trainerSearchRoles[role] and finite(id) and id>0 and id or name
        local k=table.concat({map,role,actorKey,math.floor(x*10000+.5),math.floor(y*10000+.5),faction or 0,groupKey},":")
        if seen[k] then return end
        seen[k]=true
        -- A published shop still occupies its generic vendor alias. Suppress
        -- only a later anonymous guide copy at that exact named placement.
        if (publishedRecord and aliases[role] and finite(id) and id>0)
            or ((role=="vendor" or aliases[role]) and not id) then
            local alias=table.concat({"shop",map,name,x,y,faction or 0},":")
            if id then seen[alias]=true elseif seen[alias] then return end
        end
        local row={map=map,id=id,name=name,role=role,x=x,y=y,faction=faction or 0,group=group,city=capital,
            shop=shop,trainerBuild=trainerBuild,repairBuild=repairBuild,merchantBuild=merchantBuild,
            publishedMerchantRole=publishedRecord and aliases[role]=="vendor" and finite(id) and id>0 and role or nil}
        -- A current named menu proves this service type, not the age or
        -- accuracy of a different published placement for the same NPC.
        if native and (publishedRecord or trainerBuild==b) and name==native[1]
            and role==native[2] and role==native[3] and trainerTypeLabels[role]
            and faction==native[4] and map==native[5] and (group==nil or group==native[3]) then
            trainerTypes[row]={id=id,map=map,role=role,x=x,y=y,group=group,label=trainerTypeLabels[role]}
        end
        -- Preserve insertion order for ties and vendor aliases, using the
        -- same row objects as the map index. Only static pins live here.
        local bucket=services[role] or {}
        services[role]=bucket
        bucket[#bucket+1]=row
        if role~="vendor" and (shop or aliases[role]=="vendor") then
            local vendorsForSearch=services.vendor or {}
            services.vendor=vendorsForSearch
            vendorsForSearch[#vendorsForSearch+1]=row
        end
        local m=byMap[map] or {};byMap[map]=m;m[#m+1]=row
    end
    for _,r in ipairs(AT.TownServiceData or {}) do
        add(r.map,r.id,displayName(r.name) or displayName(r.nameEN),publishedRole(r,db),r.x,r.y,r.faction,r.group,r.city,r.shop,nil,nil,nil,not r.object)
    end
    for id,r in pairs(verifiedNative or {}) do
        add(r[5],id,r[1],r[2],r[6],r[7],r[4],r[3],nil,nil,b)
    end
    for _,r in ipairs(repairs or {}) do
        add(r[3],r[1],r[2],"repair",r[4],r[5],r[6],nil,nil,nil,nil,b)
    end
    for _,r in ipairs(vendors or {}) do
        add(r[3],r[1],r[2],"vendor",r[4],r[5],r[6],nil,nil,true,nil,nil,b)
    end
    local towns=AT.ObservedTownPins or {}
    for map,rows in pairs(towns) do
        for _,r in ipairs(rows) do
            local id,kind,faction,x,y=r[2],r[1],r[3],r[4],r[5]
            local v=(db.VerifiedVendorServices or {})[id]
            local t=(db.VerifiedTrainerServices or {})[id]
            if kind==1 then add(map,id,nameFor(id) or (v and v[1]),"innkeeper",x,y,faction)
            elseif kind==2 then add(map,id,nameFor(id),"flight",x,y,faction)
            elseif kind==3 then add(map,id,"Mailbox","mailbox",x,y,faction)
            elseif kind==4 and t then
                local spec=t[2]
                local role=(byRole[spec] and spec) or (AT.TownTrainerRole and AT.TownTrainerRole(spec)) or
                    ((spec=="warrior" or spec=="paladin" or spec=="hunter" or spec=="rogue" or spec=="priest"
                       or spec=="shaman" or spec=="mage" or spec=="warlock" or spec=="druid") and "class" or "profession")
                add(map,id,t[1],role,x,y,t[3]~=0 and t[3] or faction,spec)
            elseif v then
                local f=v[3]~=0 and v[3] or faction
                local role=classOfTitle(v[2]) or "vendor"
                add(map,id,v[1],role,x,y,f,v[2],nil,true)
                if v[4] then add(map,id,v[1],"repair",x,y,f,v[2],nil,true) end
            end
        end
    end
    local function guides(set)
        for map,rows in pairs(set or {}) do
            for _,r in ipairs(rows) do
                local role=guideRoles[r[1]]
                if role=="vendor" then role=classOfTitle(r[5],true) or role end
                local id=r[6]
                local trainer=(db.VerifiedTrainerServices or {})[id]
                local group=trainer and (role=="class" or role=="profession") and trainer[2] or nil
                add(map,id,r[5],role,r[3],r[4],r[2],group,nil,role=="vendor")
            end
        end
    end
    guides(AT.LevelGuideNPCServices)
    guides(db.AdditionalGuideNPCServicePins)
    guides(db.AdditionalGuideTrainerPins)
    local references={}
    for _,r in ipairs(AT.TownServiceClassicReference or {}) do
        if point(r.map,r.x,r.y) and type(r.name)=="string" and r.name~="" then
            local rows=references[r.map] or {}
            references[r.map]=rows
            rows[#rows+1]=r
        end
    end
    index={services=services,byMap=byMap,references=references}
    return index
end
local function chartPosition(map)
    local pos=finite(map) and call(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos then x,y=call(pos.GetXY,pos) end
    if point(map,x,y) then return x,y end
end
local function player(observeMap,bindChart)
    local reader=C_Map and C_Map.GetBestMapForUnit
    local map,missing
    if observeMap and type(reader)=="function" then
        local ok,a,b,c=pcall(reader,"player")
        if ok and plain(a) and plain(b) and plain(c) then map,missing=a,a==nil end
    else
        map=call(reader,"player")
    end
    local instance=call(IsInInstance)
    local capital,info=city(map)
    local area=call(C_Map and C_Map.GetMapInfo,map)
    local name=field(area,"name")
    local x,y=chartPosition(map)
    local chart=map
    -- A settlement/subzone map can be the best UI map yet have no
    -- coordinates. Ask the game for the same player's parent-chart point.
    for _=1,6 do
        if x then break end
        local parent=field(call(C_Map and C_Map.GetMapInfo,chart),"parentMapID")
        local parentInfo=finite(parent) and call(C_Map and C_Map.GetMapInfo,parent)
        if not finite(parent) or parent==chart or not placeKinds[field(parentInfo,"mapType")] then break end
        chart=parent
        x,y=chartPosition(chart)
    end
    return map,capital,info,name,x,y,instance,chart,missing,bindChart and field(area,"mapID")==map and field(area,"mapType")==(mapKind.Zone or 3)
end
local function addNativeFlights(rows,map,faction)
    local nodes=call(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,map)
    local taxiSide=Enum and Enum.FlightPathFaction or {}
    local taxiState=Enum and Enum.FlightPathState or {}
    for _,n in ipairs(type(nodes)=="table" and nodes or {}) do
        local factionID=field(n,"faction")
        local state=field(n,"state")
        -- Blizzard's enum uses Horde=1, Alliance=2, opposite the pack's
        -- internal flags. A legacy state-only undiscovered node is not proof.
        local eligible=finite(factionID) and (factionID==(taxiSide.Neutral or 0)
            or faction==1 and factionID==(taxiSide.Alliance or 2)
            or faction==2 and factionID==(taxiSide.Horde or 1))
            or factionID==nil and finite(state) and (state==(taxiState.Current or 0) or state==(taxiState.Reachable or 1))
        if eligible then
            local p=field(n,"position")
            local name=field(n,"name")
            local x,y
            if p then x,y=call(p.GetXY,p) end
            if point(map,x,y) and type(name)=="string" and name~="" then
                rows[#rows+1]={map=map,x=x,y=y,name=name,role="flight",faction=faction,group="Flight Master"}
            end
        end
    end
end
local function townContext()
    local map,capital,_,zone,x,y,instance=player()
    return map,capital,zone,x,y,instance
end
AT.GetTownServiceContext=townContext
local query
local emptyServices={} -- Reuse while position is unavailable; do not redraw on every poll.
local observedMerchants,merchantOrder={},{}
-- Only observations made in this session can attest to the player's
-- position at a merchant. Keep this private, including across list copies.
local merchantRows=setmetatable({},{__mode="k"})
local function rememberMerchant(source,row)
    if source.map==1453 and source.merchantSample then merchantRows[row]=source end
end
local function appendQueryRow(target,kind,row)
    local rows=target[kind] or {};target[kind]=rows
    rows[#rows+1]=row
end
local function queryServices(observeMap,bindChart)
    local bestMap,capital,_,_,px,py,instance,map,missing,directZone=player(observeMap,bindChart)
    if not finite(map) or instance or not capital and not px then
        return emptyServices,observeMap and missing and instance==false
    end
    local direct=bindChart and not capital and instance==false and bestMap==map
        and directZone and px~=nil
    local faction=side()
    local now=call(GetTime)
    if query and query.map==map and query.bestMap==bestMap and query.capital==capital
        and query.px==px and query.py==py and query.faction==faction
        and (not finite(now) or not finite(query.at) or now-query.at<15) then return query.lists,false,direct,now end
    local here,wx,wy=world(map,px,py)
    -- All points in one query share the same static native map axes.
    -- Cache only an ordinary positive pair for this exact map/provider;
    -- a cold/refused value remains eligible for the next existing read.
    -- Never retain geometry across player poses or provider replacement.
    local sizes={}
    local function mapSize(m)
        local api=C_Map
        local provider=plain(api) and type(api)=="table" and api.GetMapWorldSize
        local row=sizes[m]
        if row and plain(provider) and provider==row.provider and api==row.api then return row.w,row.h end
        local w,h=call(provider,m)
        if finite(w) and w>0 and finite(h) and h>0 and plain(provider) and type(provider)=="function"
            and plain(C_Map) and C_Map==api and plain(api.GetMapWorldSize) and api.GetMapWorldSize==provider then
            sizes[m]={api=api,provider=provider,w=w,h=h}
        end
        return w,h
    end
    local width,height=mapSize(map)
    local data=dataset()
    local lists,places={},{}
    local parentOrigins={}
    local current=bestMap
    for _=1,6 do
        local parent=field(call(C_Map and C_Map.GetMapInfo,current),"parentMapID")
        local info=finite(parent) and call(C_Map and C_Map.GetMapInfo,parent)
        if not finite(parent) or parent==current or not placeKinds[field(info,"mapType")] then break end
        local x,y=chartPosition(parent)
        if x then parentOrigins[parent]={x,y} end
        current=parent
    end
    local function consider(r)
        if not inFaction(r,faction) then return end
        local cap=r.city or places[r.map]
        if cap==nil then cap=city(r.map) or false; places[r.map]=cap end
        local eligible=capital and cap==capital or not capital and (not cap or r.map==map)
        if not eligible then return end
        local d,x0,y0,w,h
        if r.map==map then x0,y0,w,h=px,py,width,height
        elseif parentOrigins[r.map] then
            x0,y0=unpack(parentOrigins[r.map])
            w,h=mapSize(r.map)
        end
        if x0 and finite(w) and w>0 and finite(h) and h>0 then
            d=math.sqrt(((x0-r.x)*w)^2+((y0-r.y)*h)^2)
        elseif here then
            local id,x,y=world(r.map,r.x,r.y)
            if id==here then d=math.sqrt((x-wx)^2+(y-wy)^2) end
        end
        local rank=d
        if not capital and x0 and not d then
            -- Rank same-chart positions without misrepresenting fractions as yards.
            rank=1800+math.sqrt((x0-r.x)^2+(y0-r.y)^2)
        end
        if not capital and not x0 and (not d or d>1800) then return end
        if not capital and d and d>1800 then return end
        local result={map=r.map,id=r.id,x=r.x,y=r.y,name=r.name,role=r.role,group=r.group,distance=d,rank=rank or math.huge,repairBuild=r.repairBuild,merchantBuild=r.merchantBuild}
        rememberMerchant(r,result)
        carryTrainerType(r,result,faction)
        if capital or localRoles[r.role] or d and d<=localServiceRadius then appendQueryRow(lists,r.role,result) end
        if r.role~="vendor" and (r.shop or aliases[r.role]=="vendor") then appendQueryRow(lists,"vendor",result) end
    end
    -- Skip unrelated maps before testing hundreds of normalized rows.
    for m,rows in pairs(data.byMap) do
        local info=call(C_Map and C_Map.GetMapInfo,m)
        local mcap=city(m) or false;places[m]=mcap
        if m==map or parentOrigins[m] or (capital and mcap==capital) or (not capital and here and not mcap and (not info or placeKinds[field(info,"mapType")])) then
            local id=here and world(m,.5,.5)
            if m==map or parentOrigins[m] or capital or id==here then for _,r in ipairs(rows) do consider(r) end end
        elseif capital then
            for _,r in ipairs(rows) do if r.city==capital then consider(r) end end
        end
    end
    for _,shop in pairs(observedMerchants) do
        for _,r in ipairs(shop.rows) do consider(r) end
    end
    do
        local native={}
        addNativeFlights(native,map,faction)
        for m in pairs(parentOrigins) do if m~=map and m~=capital then addNativeFlights(native,m,faction) end end
        if capital and capital~=map then addNativeFlights(native,capital,faction) end
        for _,r in ipairs(native) do consider(r) end
    end
    local function nearer(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.name~=b.name then return a.name<b.name end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return a.x<b.x end
        return a.y<b.y
    end
    for _,rows in pairs(lists) do table.sort(rows,nearer) end
    local references={}
    local function addReferences(m,x,y)
        if not x then return end
        local mw,mh=mapSize(m)
        local axis=finite(mw) and mw>0 and finite(mh) and mh>0
        local currentWorld,ox,oy=world(m,x,y)
        for _,r in ipairs(data.references[m] or {}) do
            if inFaction(r,faction) and (capital and (r.city or city(m))==capital
                or not capital and not city(m)) then
                local targetWorld,tx,ty=world(m,r.x,r.y)
                if not currentWorld or not targetWorld or targetWorld==currentWorld then
                    local d
                    if currentWorld and targetWorld then d=math.sqrt((tx-ox)^2+(ty-oy)^2)
                    elseif axis then d=math.sqrt(((x-r.x)*mw)^2+((y-r.y)*mh)^2) end
                    if capital or d and d<=localServiceRadius then
                        local row={map=m,id=r.id,name=r.name,role=r.role,group=r.group,x=r.x,y=r.y,
                            distance=d,rank=d or math.huge,classicReference=true}
                        appendQueryRow(references,r.role,row)
                        if r.role~="vendor" and aliases[r.role]=="vendor" then appendQueryRow(references,"vendor",row) end
                    end
                end
            end
        end
    end
    addReferences(map,px,py)
    for m,origin in pairs(parentOrigins) do
        if m~=map then addReferences(m,unpack(origin)) end
    end
    for _,rows in pairs(references) do table.sort(rows,nearer) end
    lists.classicReferences=references
    query={map=map,bestMap=bestMap,capital=capital,px=px,py=py,faction=faction,lists=lists,at=now}
    return lists,false,direct,now
end
-- Use the same exact merchant aliases for lookups, category buttons and
-- visible results. Only a classified merchant can supply the role.
local function merchantAlias(role,filter)
    return aliases[role] and (filter==role or filter==role.." vendor" or filter==role.." merchant")
end
local function inGroup(r,filter)
    if filter=="" or clean(r.group)==filter then return true end
    -- Match canonical merchant roles and their established title aliases
    -- before falling back to literal NPC name searches.
    if merchantAlias(r.role,filter) then return true end
    return clean(r.name):find(filter,1,true)
end
local function findServices(lists,role,group)
    local out,seen={},{}
    local filter=clean(group)
    local function collect(rows)
        local named={}
        for _,r in ipairs(rows or {}) do
            if r.id and r.id>0 and r.role~="mailbox" and inGroup(r,filter) then
                local k=clean(r.name)
                local points=named[k] or {};named[k]=points;points[#points+1]=r
            end
        end
        for _,r in ipairs(rows or {}) do
            if inGroup(r,filter) then
                local hasID=r.id and r.id>0
                local name=clean(r.name)
                local k=hasID and ("I:"..r.id) or ("N:"..name)
                if not hasID or r.role=="mailbox" then
                    k=k..":"..r.map..":"..math.floor(r.x*160)..":"..math.floor(r.y*160)
                end
                local duplicate=false
                if not hasID and r.role~="mailbox" then
                    for _,p in ipairs(named[name] or {}) do
                        if p.map==r.map and (p.x-r.x)^2+(p.y-r.y)^2<=.012^2 then duplicate=true;break end
                    end
                end
                if not duplicate and not seen[k] then out[#out+1]=r;seen[k]=true end
            end
        end
    end
    collect(lists[role])
    local currentCount=#out
    local refs=lists.classicReferences and lists.classicReferences[role]
    if refs then
        -- A current result proves only that one NPC, not the entire category.
        -- Keep other corroborated Classic locations available for manual use.
        local supplements={}
        for _,r in ipairs(refs) do
            local duplicate=false
            for i=1,currentCount do
                local p=out[i]
                if r.id==p.id or (not p.id and clean(r.name)==clean(p.name)
                    and p.map==r.map and (p.x-r.x)^2+(p.y-r.y)^2<=.02^2) then
                    duplicate=true;break
                end
            end
            if not duplicate then supplements[#supplements+1]=r end
        end
        collect(supplements)
    end
    return out
end

function AT.FindTownServices(role,group,wantPositionStatus)
    local lists=queryServices()
    local result=findServices(lists,role,group)
    if wantPositionStatus and lists==emptyServices then return result,"position_unverified" end
    return result
end

-- Explicit search, not a per-frame world scan. World-space yards let a
-- closer NPC across a zone boundary beat one on the player's own chart.
local searchRadius=3000
local function serviceSpecialty(r)
    if r.role~="class" and r.role~="profession" then return end
    local group=clean(r.group)
    if group=="" or group=="class" or group=="profession" then
        local verified=AT.NQTDB and AT.NQTDB.VerifiedTrainerServices
        local trainer=verified and r.id and verified[r.id]
        group=clean(trainer and trainer[2])
    end
    if group=="" or group=="class" or group=="profession" then return end
    return (group:gsub("%s+"," "))
end
local function searchTownServices(role,group,single,receipt)
    if not byRole[role] then return nil,"Unknown service." end
    local bestMap,capital,_,_,px,py,instance,map
    local sample=receipt and (receipt.sample or receipt.pose)
    if sample then
        bestMap,capital,px,py,map=sample.best,sample.capital,sample.x,sample.y,sample.chart
        if receipt.sample then instance=sample.instance else instance=false end
    else
        bestMap,capital,_,_,px,py,instance,map=player()
    end
    if instance then return nil,"Search is available outdoors." end
    if not point(map,px,py) then
        if receipt and instance==false then
            receipt.missing,receipt.best,receipt.capital=true,bestMap,capital
        end
        return nil,"Player position is unavailable.",true
    end
    local continent,ox,oy=world(map,px,py)
    local chartWidth,chartHeight
    local function sizeOnChart()
        if chartWidth==nil then
            local w,h=call(C_Map and C_Map.GetMapWorldSize,map)
            chartWidth=finite(w) and w>0 and finite(h) and h>0 and w or false
            chartHeight=chartWidth and h
        end
        return chartWidth
    end
    local parent,ppx,ppy,parentWidth,parentHeight
    do
        local info=call(C_Map and C_Map.GetMapInfo,map)
        local candidate=field(info,"parentMapID")
        -- A visible micro-map can supply its own coordinates but not a
        -- world projection. Only use a parent chart the game independently
        -- reports the player's position on; never convert child fractions.
        if field(info,"mapType")== (mapKind.Micro or 5) and finite(candidate)
            and candidate~=map and placeKinds[field(call(C_Map and C_Map.GetMapInfo,candidate),"mapType")] then
            local a,b=chartPosition(candidate)
            if a then
                local pworld,wx,wy
                if continent then pworld,wx,wy=world(candidate,a,b) end
                local samePlayer=not continent or pworld==continent and (wx-ox)^2+(wy-oy)^2<=15^2
                local w,h
                if samePlayer then w,h=call(C_Map and C_Map.GetMapWorldSize,candidate) end
                if finite(w) and w>0 and finite(h) and h>0 then
                    parent,ppx,ppy,parentWidth,parentHeight=candidate,a,b,w,h
                end
            end
        end
    end
    local function distanceOnChart(r)
        if not point(r.map,r.x,r.y) then return end
        if r.map==map and sizeOnChart() then return ((r.x-px)*chartWidth)^2+((r.y-py)*chartHeight)^2 end
        if r.map==parent then return ((r.x-ppx)*parentWidth)^2+((r.y-ppy)*parentHeight)^2 end
    end
    local faction=side()
    local filter=clean(group)
    local best,near,bySpecialty,seen=nil,{}, {}, {}
    local rankByNPC,anonymous={},{}
    local merchantFallback=not single and role=="vendor" and filter=="" and continent and faction>0 and {} or nil
    local function less(a,b,ar,br)
        ar,br=ar or a.rank,br or b.rank
        if ar~=br then return ar<br end
        if a.name~=b.name then return a.name<b.name end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return a.x<b.x end
        if a.y~=b.y then return a.y<b.y end
        return (a.id or 0)<(b.id or 0)
    end
    local function consider(r)
        if r.role~=role and not (role=="vendor" and (r.shop or aliases[r.role]=="vendor")) then return end
        local specialty=serviceSpecialty(r)
        if not inFaction(r,faction) or not (inGroup(r,filter) or specialty==filter) then return end
        local distance
        if continent then
            local id,x,y=world(r.map,r.x,r.y)
            if id~=nil then
                if id~=continent then return end -- Never override a contradictory world.
                distance=(x-ox)^2+(y-oy)^2
            end
        end
        -- The client's chart dimensions are only meaningful on this same
        -- player chart. An unprojectable remote row remains unrankable.
        local localOnly=continent==nil
        if not distance then distance=distanceOnChart(r);localOnly=true end
        if not finite(distance) then return end
        if merchantFallback then
            if distance<=searchRadius^2 then
                merchantFallback=nil -- No distant additions when any qualifying merchant is nearby.
            elseif not localOnly and r.faction==faction and r.publishedMerchantRole then
                -- Keep typed provenance even when the generic alias for this
                -- exact NPC and placement has already entered the ordinary list.
                local k=r.publishedMerchantRole
                local old=merchantFallback[k]
                if not old then
                    merchantFallback[k]={row=r,rank=distance}
                elseif less(r,old.row,distance,old.rank) then
                    old.row,old.rank=r,distance
                end
            end
        end
        local key=table.concat({r.map,r.id and r.id>0 and r.id or r.name,("%.4f"):format(r.x),("%.4f"):format(r.y),specialty or ""},":")
        if seen[key] then return end
        seen[key]=true
        -- Outside the list radius, only the best ordinary match can be
        -- returned. Merchant fallback provenance and duplicate precedence
        -- are already recorded above. Trainers still need per-NPC grouping.
        local bestOnly=not trainerSearchRoles[role] and (single or distance>searchRadius^2)
        if bestOnly and best and not less(r,best,distance) then return end
        -- Use normalized specialty for ranking/filtering, but preserve the
        -- recorded display spelling when it already names that specialty.
        local shownGroup=specialty and (clean(r.group)==specialty and r.group or specialty) or r.group
        local row={map=r.map,id=r.id,name=r.name,role=r.role,group=shownGroup,
            x=r.x,y=r.y,rank=distance,localOnly=localOnly or nil,trainerBuild=r.trainerBuild,repairBuild=r.repairBuild,merchantBuild=r.merchantBuild,specialty=specialty}
        rememberMerchant(r,row)
        carryTrainerType(r,row,faction)
        if bestOnly then best=row;return end
        if trainerSearchRoles[role] and finite(r.id) and r.id>0 then
            -- Multiple data samples of the same NPC are not multiple people.
            -- Different IDs with the same name, and anonymous placements, are
            -- intentionally not merged.
            local bucket=rankByNPC[r.id] or {}
            rankByNPC[r.id]=bucket
            local k=specialty or ""
            local prev=bucket[k]
            if not prev or less(row,prev) then bucket[k]=row end
        else anonymous[#anonymous+1]=row end

    end
    local pins=dataset().services[role]
    if pins then for _,r in ipairs(pins) do consider(r) end end
    for _,shop in pairs(observedMerchants) do
        for _,r in ipairs(shop.rows) do consider(r) end
    end
    if role=="flight" then
        local rows={}
        addNativeFlights(rows,map,faction)
        for _,r in ipairs(rows) do consider(r) end
    end
    local function collect(row)
        if not best or less(row,best) then best=row end
        if not single then
            if row.rank<=searchRadius^2 then near[#near+1]=row end
            local specialty=row.specialty
            if specialty and (not bySpecialty[specialty] or less(row,bySpecialty[specialty])) then
                bySpecialty[specialty]=row
            end
        end
    end
    for _,bucket in pairs(rankByNPC) do
        local typed
        for k,row in pairs(bucket) do if k~="" then collect(row);typed=true end end
        if not typed and bucket[""] then collect(bucket[""]) end
    end
    for _,row in ipairs(anonymous) do collect(row) end
    if not best then
        if continent==nil and not parent and not sizeOnChart() then return nil,"Player position is unavailable.",true end
        return nil,continent~=nil and "No verified match on this continent." or "No verified match on this map."
    end
    if not single and #near==0 then
        for _,row in pairs(bySpecialty) do near[#near+1]=row end
    end
    if #near==0 then
        near[1]=best -- Always preserve the original overall result, even if untyped.
        if merchantFallback then
            for _,roleName in ipairs(merchantRoleOrder) do
                local witness=merchantFallback[roleName]
                if witness then
                    local r=witness.row
                    local row
                    for _,known in ipairs(near) do
                        if known.id==r.id and known.map==r.map and known.x==r.x and known.y==r.y then
                            row=known;break
                        end
                    end
                    if not row then
                        row={map=r.map,id=r.id,name=r.name,role=r.role,group=r.group,x=r.x,y=r.y,
                            rank=witness.rank,trainerBuild=r.trainerBuild,repairBuild=r.repairBuild,merchantBuild=r.merchantBuild,
                            additionalMerchant=true}
                        near[#near+1]=row
                    end
                    local label=merchantRoleLabel[roleName]
                    row.merchantRoles=row.merchantRoles and row.merchantRoles.." / "..label or label
                    near.merchantFallback=true
                end
            end
            if near.merchantFallback then
                for _,row in ipairs(near) do row.distantMerchant=true end
            end
        end
    end
    table.sort(near,less)
    for _,row in ipairs(near) do
        row.distance=math.sqrt(row.rank)
        row.rank=row.distance
        row.specialty=nil
    end
    if receipt then
        near.searchScope={best=bestMap,capital=capital,chart=map,faction=faction,maps=C_Map,db=AT.db,
            character=AT.char,guid=call(UnitGUID,"player"),role=role,group=group}
    end
    return near
end
function AT.FindClosestTownService(role,group)
    local rows,err=searchTownServices(role,group,true)
    return rows and rows[1],err
end
function AT.SearchTownServices(role,group)
    return searchTownServices(role,group,false)
end

local classHex={WARRIOR="c79c6e",PALADIN="f58cba",HUNTER="abd473",ROGUE="fff569",
    PRIEST="ffffff",SHAMAN="0070de",MAGE="69ccf0",WARLOCK="9482c9",DRUID="ff7d0a",
    DEATHKNIGHT="c41e3a",MONK="00ff96",DEMONHUNTER="a330c9",EVOKER="33937f"}
local function trainerSpecialty(r)
    local specialty=serviceSpecialty(r)
    if not specialty then return end
    local name=specialty:gsub("(%a)([%w]*)",function(a,b) return a:upper()..b end)
    if name=="" or name=="Class" or name=="Profession" then return end
    if r.role=="profession" then return name end
    local token=name:upper():gsub("%s+","")
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    local rgb=classHex[token]
    if color and finite(color.r) and finite(color.g) and finite(color.b) then
        local function byte(n) return math.floor(math.max(0,math.min(1,n))*255+.5) end
        rgb=("%02x%02x%02x"):format(byte(color.r),byte(color.g),byte(color.b))
    end
    return (rgb and ("|cff"..rgb..name.."|r") or name).." Trainer"
end
-- Match the established Vendor Icons artwork for professions and the
-- fallback class icons. Prefer Blizzard's own class atlas when available.
local trainerClassArt={
    WARRIOR="INV_Sword_27",PALADIN="Spell_Holy_HolyBolt",HUNTER="INV_Weapon_Bow_07",
    ROGUE="Ability_Rogue_SliceDice",PRIEST="Spell_Holy_PowerWordShield",SHAMAN="Spell_Nature_BloodLust",
    MAGE="Spell_Frost_FrostBolt02",WARLOCK="Spell_Shadow_DeathCoil",DRUID="Spell_Nature_Regeneration",
    DEATHKNIGHT="Spell_Deathknight_ClassIcon",MONK="ClassIcon_Monk",
    DEMONHUNTER="ClassIcon_DemonHunter",EVOKER="ClassIcon_Evoker",
}
local trainerProfessionArt={
    alchemy="Trade_Alchemy",blacksmithing="INV_Hammer_20",cooking="INV_Misc_Food_15",
    enchanting="Trade_Engraving",engineering="Trade_Engineering",["first aid"]="Spell_Holy_SealOfSacrifice",
    fishing="Trade_Fishing",herbalism="Trade_Herbalism",leatherworking="Trade_LeatherWorking",
    mining="Trade_Mining",skinning="INV_Misc_Pelt_Wolf_01",tailoring="Trade_Tailoring",
    jewelcrafting="INV_Misc_Gem_01",inscription="INV_Inscription_Tradeskill01",
}
local function trainerRowArt(r)
    if r.role~="class" and r.role~="profession" then return end
    local specialty=serviceSpecialty(r) or ""
    if r.role=="class" then
        local token=specialty:upper():gsub("%s+","")
        local art=trainerClassArt[token]
        if art then return art,"classicon-"..token:lower() end
    else
        local art=trainerProfessionArt[specialty]
        if art then return art end
    end
    -- Unknown specialties still get the existing category icon, never
    -- an inferred class or profession based on the NPC's name.
    return byRole[r.role][3]
end
local function updateTrainerRowIcon(b,r)
    local art,atlas=trainerRowArt(r)
    local inset=art and 20 or 0
    if b.trainerIconInset~=inset then
        b.title:ClearAllPoints();b.title:SetPoint("TOPLEFT",7+inset,-5)
        b.trainerIconInset=inset
    end
    if art then
        if not b.trainerIcon then
            local icon=b:CreateTexture(nil,"ARTWORK")
            icon:SetSize(16,16);icon:SetPoint("TOPLEFT",7,-4)
            b.trainerIcon=icon
        end
        local icon=b.trainerIcon
        local key=atlas or art
        if b.trainerIconKey~=key then
            -- Atlas assignment may adjust texture coordinates. Reset both
            -- before rebinding a shared row to another specialty.
            if icon.SetTexCoord then icon:SetTexCoord(0,1,0,1) end
            local info=atlas and call(C_Texture and C_Texture.GetAtlasInfo,atlas)
            local applied
            if type(info)=="table" and type(icon.SetAtlas)=="function" then
                local ok,result=pcall(icon.SetAtlas,icon,atlas,false)
                -- Some surface implementations explicitly reject an atlas
                -- without throwing. A normal void return is still success.
                applied=ok and plain(result) and result~=false
            end
            if not applied then
                if icon.SetTexCoord then icon:SetTexCoord(0,1,0,1) end
                icon:SetTexture("Interface\\Icons\\"..art)
            end
            b.trainerIconKey=key
        end
        icon:Show()
    elseif b.trainerIcon then
        b.trainerIcon:Hide()
        b.trainerIconKey=nil
    end
    return inset
end
local function townName(capital,zone,lists)
    if capital and cities[capital] then return cities[capital].name end
    local sub=call(GetSubZoneText)
    local function bounded(name) return type(name)=="string" and #name<=100 and clean(name)~="" end
    local origin=call(GetRealZoneText)
    if not bounded(sub) or clean(sub)==clean(origin) then sub=nil end
    local label=sub or bounded(zone) and zone or nil
    if not label then return "Nearby Services" end
    local knowsTown=false
    local normalized=clean(label)
    for _,name in ipairs({"stronghold","village","camp"," outpost","harbor"," harbour","crossroads"," hold"," lodge",
        " refuge","station","landing"," town"," keep"," mill","sanctuary"," watch"," post"}) do
        if normalized:find(name,1,true) then knowsTown=true;break end
    end
    local count=0
    for _,role in ipairs({"innkeeper","repair","food","general","vendor","flight"}) do
        local first=lists[role] and lists[role][1]
        if first and first.distance and first.distance<=185 then count=count+1 end
    end
    -- Broad zone labels (e.g. Feralas) do not identify a town. A genuine
    -- subzone name near a covered service, or a strong cluster at that
    -- subzone, is enough to provide an informative location title.
    if count>0 and knowsTown or sub and count>=2 then return label end
    return "Nearby Services"
end

local tracked,settingWaypoint,ownedNative
local function nativeWaypoint()
    local p=call(C_Map and C_Map.GetUserWaypoint)
    local map,vec=field(p,"uiMapID"),field(p,"position")
    if not vec then return end
    local x,y=call(vec.GetXY,vec)
    if point(map,x,y) then return {map=map,x=x,y=y} end
end
local function same(a,b)
    return a and b and a.map==b.map and math.abs(a.x-b.x)<.0001 and math.abs(a.y-b.y)<.0001
end
-- The requested service position may be quantized by the native API.
-- Compare two native observations exactly once we have that observed
-- marker; tolerances cannot confer ownership of a replacement marker.
local function sameNative(a,b)
    return a and b and a.map==b.map and a.x==b.x and a.y==b.y
end
local function saveNativeOwner(p)
    ownedNative=p
    if AT.char then AT.char.townServicePin=p and {map=p.map,x=p.x,y=p.y} or nil end
end
local function ownedPin(current)
    local record=ownedNative or AT.char and AT.char.townServicePin
    if type(record)~="table" or not point(record.map,record.x,record.y) then return end
    if sameNative(record,current) then return record end
    if not settingWaypoint then saveNativeOwner(nil) end
end
function AT.GetTownServiceWaypoint()
    if not tracked or AT.db and AT.db.enabled==false or call(IsInInstance)==true then return end
    if same(tracked,tracked.stock) then
        local live=nativeWaypoint()
        if live and not sameNative(tracked.stock,live) then return end
        if live then tracked.nativeUpdatePending=nil end
        if not live and (tracked.nativeUpdatePending or call(C_Map and C_Map.HasUserWaypoint)~=true) then return end
    end
    return tracked
end
-- A pure absence check for the Search control's passive stock event.
-- GetTownServiceWaypoint can read or settle native bookkeeping.
function AT.IsTownServiceWaypointAbsentForGuidePaint()
    return not settingWaypoint and tracked==nil
end
-- Fallback only for a service whose native marker is positively known to
-- have been placed by NQT. A merely local service cannot own a native pin.
function AT.GetConfirmedTownServiceNativeWaypoint()
    local p=AT.GetTownServiceWaypoint()
    if p and same(p,p.stock) and sameNative(p.stock,ownedNative) then return p end
end
local render
local merchantObserver,lastMerchant
local clickToken,merchantPin={},nil
local stockMaps,stockPoint=C_Map,UiMapPoint
local stockSet,stockGet,stockHas,stockCan=stockMaps and stockMaps.SetUserWaypoint,stockMaps and stockMaps.GetUserWaypoint,
    stockMaps and stockMaps.HasUserWaypoint,stockMaps and stockMaps.CanSetUserWaypointOnMap
local stockMake=stockPoint and stockPoint.CreateFromCoordinates
local epoch,confirmed,service,guide=AT.GetSignedOverviewPinEpoch,AT.GetConfirmedTownServiceNativeWaypoint,
    AT.GetTownServiceWaypoint,AT.GetLevelGuideRoutePoint
local guid,body,build,sideAPI,clock=UnitGUID,UnitPosition,GetBuildInfo,UnitFactionGroup,GetTime
local function scope()
    return rawequal(stockMaps,C_Map) and rawequal(stockPoint,UiMapPoint) and stockPoint
        and rawequal(stockMake,stockPoint.CreateFromCoordinates) and rawequal(stockSet,C_Map.SetUserWaypoint)
        and rawequal(stockGet,C_Map.GetUserWaypoint) and rawequal(stockHas,C_Map.HasUserWaypoint)
        and rawequal(stockCan,C_Map.CanSetUserWaypointOnMap) and rawequal(epoch,AT.GetSignedOverviewPinEpoch)
        and rawequal(confirmed,AT.GetConfirmedTownServiceNativeWaypoint) and rawequal(service,AT.GetTownServiceWaypoint)
        and rawequal(guide,AT.GetLevelGuideRoutePoint) and rawequal(guid,UnitGUID) and rawequal(body,UnitPosition)
        and rawequal(build,GetBuildInfo) and rawequal(sideAPI,UnitFactionGroup) and rawequal(clock,GetTime)
        and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil
end
local function sampleMerchant(rows)
    local version,b=build()
    if version~="1.60.1" or b~="71542" and b~=71542 or not scope() or sideAPI("player")~="Alliance"
        or stockMaps.GetBestMapForUnit("player")~=1453 or IsInInstance()~=false or IsIndoors()~=false
        or IsSwimming()~=false or IsFlying()~=false or IsFalling()~=false or UnitOnTaxi("player")~=false
        or UnitInVehicle("player")~=false or UnitIsDeadOrGhost("player")~=false or InCombatLockdown()~=false then return end
    local a,b,z,world=body("player")
    local who,at=guid("player"),clock()
    if not (finite(a) and finite(b) and finite(z) and finite(world) and world==0 and plain(who)
        and type(who)=="string" and who~="" and finite(at) and AT.char and AT.db) then return end
    for _,r in ipairs(rows) do
        r.merchantSample={rows=rows,owner=AT.char,db=AT.db,who=who,a=a,b=b,z=z,at=at}
    end
end
local function exact(p,x,y) return p and p.map==1453 and p.x==x and p.y==y end
local function prepareMerchant(r,marker)
    local src=merchantRows[r]
    local sample=src and src.merchantSample
    if not sample or not scope() or tracked or ownedNative or AT.char.townServicePin~=nil
        or guide()~=nil or stockHas()~=false or stockGet()~=nil or stockCan(1453)~=true then return end
    local _,prior=epoch()
    local x,y=marker.position:GetXY()
    local id,role=r.id,r.role
    if not (finite(prior) and marker.uiMapID==1453 and exact(r,x,y) and finite(id) and id>0
        and (role=="vendor" or role=="repair")) then return end
    local function current()
        local shop,now=observedMerchants[id],clock()
        return scope() and finite(now) and now>=sample.at and now<sample.at+120
            and shop and rawequal(shop.rows,sample.rows) and rawequal(src.merchantSample,sample)
            and src.faction==1 and src.id==id and src.role==role and exact(src,x,y)
            and rawequal(sample.owner,AT.char) and rawequal(sample.db,AT.db) and guid("player")==sample.who
            and sideAPI("player")=="Alliance" and guide()==nil
    end
    if not current() then return end
    return function(w)
        local _,e=epoch()
        local saved,native=AT.char.townServicePin,ownedNative
        -- Require the update to have occurred within this actual setter.
        -- Never adopt a later same-position placement on speculation.
        if e~=prior+1 or not exact(native,x,y) or not exact(saved,x,y) or not exact(w,x,y) then return end
        return function(pin,revision)
            if revision==e and not settingWaypoint and rawequal(w,tracked) and rawequal(saved,pin)
                and rawequal(native,ownedNative) and exact(saved,x,y) and exact(native,x,y)
                and exact(w,x,y) and exact(w.stock,x,y) and not w.nativeUpdatePending and current()
                and rawequal(confirmed(),w) and rawequal(w,tracked) and rawequal(pin,AT.char.townServicePin) then
                return sample.a,sample.b,sample.z,x,y
            end
        end
    end
end
if AT.BindSWMerchant then
    AT.BindSWMerchant(function() return merchantPin end)
end
local function observeMerchant()
    if not AT.db or AT.db.enabled==false then return end
    local guid=call(UnitGUID,"npc")
    local npcID=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    local name=call(UnitName,"npc")
    if not npcID or type(name)~="string" or name=="" or call(UnitCanAttack,"player","npc")==true then return end
    local can=call(C_MerchantFrame and C_MerchantFrame.CanMerchantRepair or CanMerchantRepair)
    local repair=can==true or can==1
    if lastMerchant and lastMerchant.id==npcID and (lastMerchant.repair or not repair) then return end
    local _,capital,_,_,x,y,instance,map=player()
    if instance or not point(map,x,y) then return end
    local faction=side()
    local old=observedMerchants[npcID]
    if not old then
        if #merchantOrder>=64 then observedMerchants[table.remove(merchantOrder,1)]=nil end
        merchantOrder[#merchantOrder+1]=npcID
    end
    local rows={}
    local function add(role)
        rows[#rows+1]={id=npcID,map=map,x=x,y=y,name=name,faction=faction,city=capital,
            role=role,shop=true,group="Seen at merchant"}
    end
    add("vendor")
    if repair or old and old.repair then add("repair");repair=true end
    if map==1453 and faction==1 then call(sampleMerchant,rows) end
    observedMerchants[npcID]={rows=rows,repair=repair}
    lastMerchant={id=npcID,repair=repair}
    query=nil
    if render then render() end
end
local function merchantClock()
    local t=call(GetTime)
    if type(t)=="number" and t>=0 and t<math.huge then return t end
end
local observerUnknown={}
local function observerState(frame,reader,key)
    local ok,fn=pcall(function()return frame[reader] end)
    if not ok or not plain(fn) then return observerUnknown,true end
    if fn==nil then return nil,false end
    if type(fn)~="function" then return observerUnknown,true end
    local good,v=pcall(fn,frame,key)
    if good and plain(v) then return v,true end
    return observerUnknown,true
end
local function observerWrite(frame,receipt,kind,key,wanted)
    local reader,writer,arg
    if kind=="event" then
        reader="IsEventRegistered";writer=wanted and "RegisterEvent" or "UnregisterEvent"
    else reader="GetScript";writer="SetScript";arg=wanted end
    local observed,available=observerState(frame,reader,key)
    local id=kind..":"..key
    local old=receipt[id]
    if available and observed==wanted and (kind=="event" or wanted~=nil or observed==nil)
        or not available and old and old.confirmed and old.wanted==wanted then
        receipt[id]={confirmed=true,wanted=wanted};return true
    end
    -- Missing native script readback is distinguishable from nil. A
    -- present script reader that throws/returns opaque is not evidence
    -- that a nonnil handler is armed, or that a requested nil is clear.
    local t=merchantClock()
    if old and old.wanted==wanted and not old.confirmed and old.at~=nil
        and (not t or old.at==true or type(old.at)=="number" and t>=old.at and t-old.at<.5) then return false end
    receipt[id]={wanted=wanted,at=t or true}
    local fn=frame[writer]
    local good,value;if kind=="event" then good,value=pcall(fn,frame,key)
    else good,value=pcall(fn,frame,key,arg) end
    local actual,has=observerState(frame,reader,key)
    local confirmed=has and actual==wanted or not has and good and plain(value) and value~=false
    if confirmed then receipt[id]={confirmed=true,wanted=wanted};return true end
    return false
end
local merchantReceipt={}
local function merchantCallback(_,e)
    if not AT.db or AT.db.enabled==false then return end
    if e=="MERCHANT_CLOSED" or e=="MERCHANT_SHOW" then lastMerchant=nil end
    if e~="MERCHANT_CLOSED" then observeMerchant() end
end
local function initMerchantObserver()
    local wanted=AT.db~=nil and AT.db.enabled~=false
    if not merchantObserver then
        if not wanted or not CreateFrame then return end
        local ok,frame=pcall(CreateFrame,"Frame")
        if not ok or not plain(frame) or type(frame)~="table" then return end
        merchantObserver=frame
    end
    observerWrite(merchantObserver,merchantReceipt,"script","OnEvent",wanted and merchantCallback or nil)
    for _,event in ipairs({"MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED"})do
        observerWrite(merchantObserver,merchantReceipt,"event",event,wanted)
    end
end
local function stopTrack(clearNative)
    merchantPin=nil
    tracked=nil
    local current=nativeWaypoint()
    if clearNative and ownedPin(current) then
        if call(AT.IsNativeWaypointClearVeto,current)~=false then
            -- The explicit local service was dismissed, not the foreign
            -- marker. Retire only this addon's stored native ownership.
            saveNativeOwner(nil)
        else
            settingWaypoint=true
            call(C_Map and C_Map.ClearUserWaypoint)
            settingWaypoint=nil
            ownedPin(nativeWaypoint())
        end
    else
        ownedPin(current)
    end
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if render then render() end
end
function AT.UntrackTownService(clearNative)
    if tracked or clearNative and ownedPin(nativeWaypoint()) then stopTrack(clearNative) end
end
local arrivalPeriod=.5
local function townDistance(destination)
    if call(UnitOnTaxi,"player")==true or call(IsFlying)==true then return end
    local best,_,_,_,x,y,instance,chart=player()
    if instance or not point(chart,x,y) then return end
    if chart==destination.map then
        local w,h=call(C_Map and C_Map.GetMapWorldSize,chart)
        if finite(w) and finite(h) and w>0 and h>0 then
            return math.sqrt(((x-destination.x)*w)^2+((y-destination.y)*h)^2)
        end
    elseif best~=chart then
        -- A missing submap can use its readable parent above. Do not
        -- compare two different map floors just because their XY overlaps.
        return
    elseif field(call(C_Map and C_Map.GetMapInfo,chart),"mapType")~=(mapKind.Zone or 3)
        or field(call(C_Map and C_Map.GetMapInfo,destination.map),"mapType")~=(mapKind.Zone or 3) then
        return
    end
    local a,ax,ay=world(chart,x,y)
    local b,bx,by=world(destination.map,destination.x,destination.y)
    if a~=nil and a==b then return math.sqrt((ax-bx)^2+(ay-by)^2) end
end
-- Keep the extra proof local to a tracked service with a known Stock pin.
local function stockServiceArrivalOwner(w)
    local owner=ownedNative
    if same(w,w.stock) and sameNative(w.stock,owner)
        and plain(OpenMap) and OpenMap==nil and plain(OpenMapAPI) and OpenMapAPI==nil
        and plain(MapWiseAPI) and MapWiseAPI==nil then return owner end
end
local function watchArrival(w)
    local after=C_Timer and C_Timer.After
    if type(after)~="function" then return end
    local function tick()
        if tracked~=w then return end
        if AT.db and AT.db.enabled==false then stopTrack(false);return end
        if call(IsInInstance)==true then stopTrack(false);return end
        if w.nativeUpdatePending then AT.GetTownServiceWaypoint() end
        local distance=not w.nativeUpdatePending and townDistance(w) or nil
        -- XY proximity cannot certify a floor or authorize clearing a
        -- Stormwind bookmark, even after the route or its receipt expired.
        if w.map==1453 and distance and distance<=8 then
            local version,b=call(GetBuildInfo)
            if not version or not b or version=="1.60.1" and (b=="71542" or b==71542
                or b=="71619" or b==71619) then distance=nil end
        end
        -- If this service can clear an actual native pin, require the same
        -- fresh footing and floor authority as the manual native watcher.
        local ownsStock=not w.nativeUpdatePending and same(w,w.stock) and sameNative(w.stock,ownedNative)
        local arrived=not w.nativeUpdatePending and AT.WaypointArrivalReached and AT.WaypointArrivalReached(w,distance,ownsStock==true)
        if arrived and ownsStock then
            local marker=nativeWaypoint()
            if not sameNative(w.stock,marker) or call(AT.IsNativeWaypointClearVeto,marker)~=false then arrived=false end
        end
        local owner=arrived and stockServiceArrivalOwner(w)
        if owner then
            local alive=call(UnitIsDeadOrGhost,"player")==false
            if tracked~=w then return end
            arrived=alive and rawequal(owner,stockServiceArrivalOwner(w))
            if arrived and not rawequal(w.arrivalAliveOwner,owner) then w.arrivalSamples=nil end
            w.arrivalAliveOwner=arrived and owner or nil
        else
            w.arrivalAliveOwner=nil
        end
        if arrived then
            w.arrivalSamples=(w.arrivalSamples or 0)+1
            if w.arrivalSamples>=2 then stopTrack(true);return end
        else
            w.arrivalSamples=nil
        end
        after(arrivalPeriod,tick)
    end
    after(arrivalPeriod,tick)
end

function AT.TrackTownService(r,token)
    if type(r)~="table" or not point(r.map,r.x,r.y) or call(IsInInstance)==true then return false end
    local api=_G.UiMapPoint or _G.MapPoint
    local oldNative=nativeWaypoint()
    local fresh=token==clickToken and r.map==1453 and not oldNative and AT.char
        and AT.char.townServicePin==nil and ownedNative==nil and tracked==nil
    local priorOwner=ownedPin(oldNative)
    settingWaypoint=true
    merchantPin=nil
    local finish
    local marker=call(api and api.CreateFromCoordinates,r.map,r.x,r.y)
    if marker and not same(r,oldNative) and call(C_Map and C_Map.CanSetUserWaypointOnMap,r.map)~=false then
        if fresh then finish=call(prepareMerchant,r,marker) end
        if finish then
            if not pcall(stockSet,marker) then finish=nil end
        else call(C_Map and C_Map.SetUserWaypoint,marker) end
    end
    local native=nativeWaypoint()
    if not same(r,native) and sameNative(priorOwner,native) then
        if call(AT.IsNativeWaypointClearVeto,native)~=false then priorOwner=nil
        else
            call(C_Map and C_Map.ClearUserWaypoint)
            native=nativeWaypoint()
        end
    end
    if sameNative(priorOwner,native) or (same(r,native) and not sameNative(oldNative,native)) then saveNativeOwner(native)
    else saveNativeOwner(nil) end
    tracked={map=r.map,x=r.x,y=r.y,name=r.name}
    if finish then merchantPin=call(finish,tracked) end
    if same(r,native) then call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint,true) end
    tracked.stock=native
    settingWaypoint=nil
    watchArrival(tracked)
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if render then render() end
    return true
end

local window,header,body,title,subtitle,status,catScroll,catBody,listScroll,listBody,grip,minimize,clearButton,backButton,closeButton,searchButton
local filterUI={text=""}
local function pinned()
    return AT.db and AT.db.enabled~=false and AT.db.townServicesAlwaysShow==true
end
local function topControls()
    local hasWaypoint=tracked~=nil or ownedPin(nativeWaypoint())~=nil
    local openMapPoint,openMapOwns
    if not hasWaypoint and AT.HasNavigationWaypoint then
        hasWaypoint,openMapPoint,openMapOwns=AT.HasNavigationWaypoint(true)
    end
    clearButton.openMapPoint,clearButton.openMapOwns=openMapPoint,openMapOwns
    clearButton:SetShown(hasWaypoint)
    local right=pinned() and 39 or 70
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT",window,"TOPLEFT",0,0)
    header:SetPoint("TOPRIGHT",window,"TOPRIGHT",-(right+(hasWaypoint and 29 or 0)),0)
end
local anchorWindow
local function appearance()
    local alpha=AT.db and AT.db.townServicesOpacity
    if not finite(alpha) then alpha=98 end
    window:SetBackdropColor(.061,.050,.034,math.max(0,math.min(100,alpha))/100)
    local scale=AT.db and AT.db.townServicesScale
    if not finite(scale) then scale=100 end
    scale=math.max(60,math.min(150,scale))/100
    if call(window.GetScale,window)~=scale then
        window:SetScale(scale)
        if anchorWindow then anchorWindow() end
    end
    closeButton:SetShown(not pinned())
    minimize:ClearAllPoints()
    minimize:SetPoint("TOPRIGHT",pinned() and -9 or -40,-8)
    if clearButton then topControls() end
end
local categoryButtons,resultButtons={},{}
local selected,selectedGroup,collapsed,activeMap,activeCapital,results
local showUnavailable=false
local wide,layoutChanging,autoHeight,heightSignature
local solid="Interface\\Buttons\\WHITE8X8"
local function backdrop(f,r,g,b)
    f:SetBackdrop({bgFile=solid,edgeFile=solid,edgeSize=1})
    f:SetBackdropColor(r,g,b,.98)
    f:SetBackdropBorderColor(.52,.38,.19,1)
end
local function label(f,text,size,gold)
    local font=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    font:SetFont(STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",size,"")
    if gold then font:SetTextColor(.96,.79,.45) end
    font:SetText(text or "")
    font:SetJustifyH("LEFT")
    return font
end
local function button(f,word,action)
    local b=CreateFrame("Button",nil,f,"BackdropTemplate")
    backdrop(b,.11,.081,.051)
    local t=label(b,word,11,true);t:SetPoint("CENTER",0,0)
    b.title=t
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function(self) self:SetBackdropColor(.24,.17,.075,.99) end)
    b:SetScript("OnLeave",function(self) self:SetBackdropColor(.11,.081,.051,.98) end)
    return b
end
local function scroll(parent)
    local f=CreateFrame("ScrollFrame",nil,parent)
    local child=CreateFrame("Frame",nil,f)
    child:SetSize(1,1);f:SetScrollChild(child)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(self,delta)
        local limit=call(self.GetVerticalScrollRange,self)
        local offset=call(self.GetVerticalScroll,self)
        if finite(delta) and finite(limit) and limit>0 and finite(offset) then
            self:SetVerticalScroll(math.max(0,math.min(limit,offset-delta*65)))
        end
    end)
    return f,child
end
local function state()
    if not AT.db then AT.db={} end
    if type(AT.db.townServicesWindow)~="table" then AT.db.townServicesWindow={} end
    return AT.db.townServicesWindow
end
local function windowRatio()
    local own=call(window and window.GetEffectiveScale,window)
    local parent=call(UIParent.GetEffectiveScale,UIParent)
    return finite(own) and own>0 and finite(parent) and parent>0 and own/parent or 1
end
local function defaultAnchor()
    return math.min(300,UIParent:GetWidth()*.22)+113,169
end
local function dockEnabled()
    return AT.db and AT.db.townServicesDock==true
end
local function anchorKeys()
    if collapsed then return "right","top","dock" end
    return "fullRight","fullTop","fullDock"
end
local function screenBounds()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if finite(w) and finite(h) and w>0 and h>0 then return w/2,h/2 end
end
local function dockPosition(edge,right,top,ratio)
    local sx,sy=screenBounds()
    if not sx then return right,top end
    local w,h=window:GetWidth()*ratio,window:GetHeight()*ratio
    local leftmost,rightmost=math.min(sx,-sx+w),sx
    local bottommost,topmost=math.min(sy,-sy+h),sy
    if type(edge)~="string" then return right,top end
    if edge=="LEFT" or edge=="TOPLEFT" or edge=="BOTTOMLEFT" then right=leftmost
    elseif edge=="RIGHT" or edge=="TOPRIGHT" or edge=="BOTTOMRIGHT" then right=rightmost end
    if edge=="BOTTOM" or edge=="BOTTOMLEFT" or edge=="BOTTOMRIGHT" then top=bottommost
    elseif edge=="TOP" or edge=="TOPLEFT" or edge=="TOPRIGHT" then top=topmost end
    return math.min(rightmost,math.max(leftmost,right)),math.min(topmost,math.max(bottommost,top))
end
anchorWindow=function()
    local d=state()
    local rk,tk,dk=anchorKeys()
    local right,top=defaultAnchor()
    if finite(d[rk]) and finite(d[tk]) then right,top=d[rk],d[tk]
    elseif collapsed and finite(d.fullRight) and finite(d.fullTop) then right,top=d.fullRight,d.fullTop end
    local ratio=windowRatio()
    if dockEnabled() then right,top=dockPosition(d[dk],right,top,ratio) end
    window:ClearAllPoints()
    window:SetPoint("TOPRIGHT",UIParent,"CENTER",right/ratio,top/ratio)
end
local function rememberPosition()
    local cx,cy=window:GetCenter()
    local px,py=UIParent:GetCenter()
    if finite(cx) and finite(cy) and finite(px) and finite(py) then
        local ratio=windowRatio()
        local d=state()
        local rk,tk,dk=anchorKeys()
        local w,h=window:GetWidth()*ratio,window:GetHeight()*ratio
        local right,top=cx*ratio+w/2-px,cy*ratio+h/2-py
        d[dk]=nil
        local sx,sy=screenBounds()
        if dockEnabled() and sx then
            local left,rightGap=math.abs(right-w+sx),math.abs(sx-right)
            local bottom,topGap=math.abs(top-h+sy),math.abs(sy-top)
            local horizontal=left<=rightGap and "LEFT" or "RIGHT"
            local vertical=bottom<=topGap and "BOTTOM" or "TOP"
            local nearX,nearY=math.min(left,rightGap),math.min(bottom,topGap)
            local cornerThreshold=28
            if nearX<=cornerThreshold and nearY<=cornerThreshold then
                d[dk]=vertical..horizontal
            else
                d[dk]=nearX<=nearY and horizontal or vertical
            end
            right,top=dockPosition(d[dk],right,top,ratio)
        end
        d[rk],d[tk]=right,top
    end
end
local function remember()
    local db=state()
    if not collapsed then
        local key=wide and "wideW" or "w"
        db[key]=window:GetWidth()
        if window:GetHeight()~=autoHeight then db.h=window:GetHeight() end
    end
end
local function dimensions()
    local d=state()
    local _,capital=AT.GetTownServiceContext()
    local w=finite(d.w) and math.max(200,math.min(350,d.w)) or 226
    local h=finite(d.h) and math.max(240,math.min(680,d.h)) or capital and 405 or 286
    return w,h
end
local function layoutColumns(showResults)
    if wide==showResults then return end
    wide=showResults
    local d=state()
    local narrow=dimensions()
    local width=wide and (finite(d.wideW) and math.max(360,math.min(640,d.wideW)) or math.max(416,narrow+185)) or narrow
    layoutChanging=true
    if window.SetResizeBounds then window:SetResizeBounds(wide and 360 or 200,240,wide and 640 or 350,680) end
    window:SetWidth(width)
    layoutChanging=nil
    if dockEnabled() and state().fullDock then anchorWindow() end
end
local function fitHeight(optionCount,resultCount)
    local scale=call(window.GetScale,window)
    local screen=call(UIParent.GetHeight,UIParent)
    if not finite(scale) or scale<=0 then scale=1 end
    local cap=finite(screen) and screen>100 and math.max(240,math.min(960,math.floor(screen/scale-24))) or 680
    local _,preferred=dimensions()
    local content=136+math.max(optionCount*27,resultCount*39)
    local goal=math.min(cap,math.max(preferred,content))
    local key=table.concat({activeMap or 0,optionCount,resultCount,cap},":")
    if heightSignature==key then return end
    heightSignature=key
    autoHeight=goal
    layoutChanging=true
    if window.SetResizeBounds then window:SetResizeBounds(wide and 360 or 200,240,wide and 640 or 350,cap) end
    if window:GetHeight()~=goal then window:SetHeight(goal) end
    layoutChanging=nil
    if dockEnabled() and state().fullDock then anchorWindow() end
end
local resetResultsScroll,lastRenderedLists
local searching,searchError,searchInTransit,searchRetries
local searchRecovery
local flightSearchHold
local activeResults
local nearbyInTransit,nearbyTransitOwner=false,nil
local function sameNearbyTransitOwner()
    local o=nearbyTransitOwner
    return o and o.db==AT.db and o.character==AT.char and o.maps==C_Map
end
local function nearbyTaxiPaused()
    local taxi=call(UnitOnTaxi,"player")
    -- Unknown is not proof of taxi by itself; after a witnessed boarding,
    -- require an ordinary false before exposing fresh clickable rows.
    return taxi==true or taxi==nil and nearbyInTransit and sameNearbyTransitOwner()==true
end
function filterUI.matches(text)
    for token in filterUI.text:gmatch("%S+") do
        if not text:find(token,1,true) then return false end
    end
    return true
end
function filterUI.categoryText(cat)
    return clean(table.concat({cat[1] or "",cat[2] or "",cat[4] or ""}," "))
end
function filterUI.rowMatches(r,cat)
    if merchantAlias(r.role,filterUI.text) then return true end
    local role=byRole[r.role]
    local text=clean(table.concat({r.name or "",r.role or "",r.group or "",
        serviceSpecialty(r) or "",r.merchantRoles or "",role and role[2] or ""}," "))
    if cat then text=text.." "..filterUI.categoryText(cat) end
    return filterUI.matches(text)
end
function filterUI.rows(rows,cat)
    if filterUI.text=="" then return rows end
    local out={lastConfirmed=rows.lastConfirmed,merchantFallback=rows.merchantFallback}
    for _,r in ipairs(rows) do if filterUI.rowMatches(r,cat) then out[#out+1]=r end end
    return out
end
-- Only already available local rows are searched. Preserve actual result
-- objects and explicit user-click waypoint ownership, never fabricate NPCs.
function filterUI.findRows(lists,role,group,memo)
    if not memo then return findServices(lists,role,group) end
    local byGroup=memo[role]
    if not byGroup then byGroup={};memo[role]=byGroup end
    local normalized=clean(group)
    local rows=byGroup[normalized]
    if not rows then rows=findServices(lists,role,group);byGroup[normalized]=rows end
    return rows
end
function filterUI.nearby(lists,memo)
    local out,seen={},{}
    for _,cat in ipairs(categories) do
        for _,r in ipairs(filterUI.findRows(lists,cat[1],cat[4],memo)) do
            if filterUI.rowMatches(r,cat) then
                local key=table.concat({r.id or clean(r.name),r.map,r.x,r.y},":")
                if not seen[key] then seen[key]=true;out[#out+1]=r end
            end
        end
    end
    table.sort(out,function(a,b)
        if (not not a.classicReference)~=(not not b.classicReference) then return not a.classicReference end
        local ad,bd=finite(a.distance) and a.distance or math.huge,finite(b.distance) and b.distance or math.huge
        if ad~=bd then return ad<bd end
        if a.name~=b.name then return a.name<b.name end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return a.x<b.x end
        return a.y<b.y
    end)
    return out
end
-- The visible Nearby selection is not a waypoint. Across one missing-map
-- update, keep only the category and context needed to re-verify it.
local nearbyChoice
local function sameNearbyOwner(c)
    return c and AT.GetTownServiceContext==townContext and c.db==AT.db and AT.db.enabled~=false and c.character==AT.char
        and c.maps==C_Map and c.best==C_Map.GetBestMapForUnit
        and c.position==C_Map.GetPlayerMapPosition and c.info==C_Map.GetMapInfo
end
local function onNearbyGround()
    return call(UnitOnTaxi,"player")==false and call(UnitIsDeadOrGhost,"player")==false
        and call(IsFlying)==false
end
local function nearbyContext(observe,bindChart)
    if AT.GetTownServiceContext==townContext then return player(observe,bindChart) end
    local map,capital,zone=AT.GetTownServiceContext()
    return map,capital,nil,zone
end
local function retainNearbyChoice(c,missing,instance,lists)
    if missing and instance==false and not collapsed and lists==emptyServices
        and sameNearbyOwner(c) and not c.started and c.faction==side() and onNearbyGround()
        and sameNearbyOwner(c) then
        local started=call(GetTime)
        if finite(started) then c.started=started;nearbyChoice=c end
    end
end
local function nearbyResults(c,map,capital,chart,x,y,directZone,instance,lists,direct,now)
    local current=not capital and instance==false and map==chart and directZone
        and x~=nil and query and query.lists==lists and query.bestMap==map
        and query.map==map and query.px==x and query.py==y and query.faction>0
    if not selected and direct and current and sameNearbyOwner(c)
        and c.started and finite(now) and now>=c.started and now-c.started<=1.5
        and c.map==map and c.faction==query.faction and onNearbyGround() and sameNearbyOwner(c) then
        local rows=findServices(lists,c.role,c.group)
        if #rows>0 then
            selected,selectedGroup,results=c.role,c.group,rows
        end
    elseif selected then
        results=findServices(lists,selected,selectedGroup)
    end
    if current and selected and results and #results>0 and type(C_Map)=="table"
        and plain(AT.char) and type(AT.char)=="table" and AT.db and AT.db.enabled~=false then
        nearbyChoice={map=map,role=selected,group=selectedGroup,faction=query.faction,character=AT.char,db=AT.db,
            maps=C_Map,best=C_Map.GetBestMapForUnit,position=C_Map.GetPlayerMapPosition,info=C_Map.GetMapInfo}
    end
end
-- A pooled result row owns a service only after the exact ordinary
-- text and native ready state are present. A stale-looking NPC must never
-- acquire another NPC's waypoint, including a click before repaint.
local function resultWrite(fn,...)
    if not plain(fn) or type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok and plain(value) and value~=false
end
local function resultReadText(region)
    local fn=region.GetText
    if not plain(fn) or type(fn)~="function" then return end
    local ok,value=pcall(fn,region)
    -- Native FontString:GetText may return ordinary nil for an empty label.
    -- A rejected/opaque read remains unavailable, not a blank receipt.
    if ok and plain(value) and (value==nil or type(value)=="string") then return value or "" end
end
local function resultText(region,want)
    if not plain(want) or type(want)~="string" then return false end
    if resultReadText(region)==want then return true end
    return resultWrite(region.SetText,region,want) and resultReadText(region)==want
end
local function resultEnabled(b,want)
    local getter=b.IsEnabled
    if not plain(getter) then return false end
    if type(getter)=="function" then
        if call(getter,b)==want then return true end
        return resultWrite(b.SetEnabled,b,want) and call(getter,b)==want
    end
    if b.nqtRowEnabled==want then return true end
    if resultWrite(b.SetEnabled,b,want) then b.nqtRowEnabled=want;return true end
    return false
end
local function resultReady(b,receipt)
    local getter,visibility=b.IsEnabled,b.IsVisible
    if not plain(getter) or not plain(visibility) then return false end
    return receipt and receipt.result==b.result and call(b.IsShown,b)==true
        and (type(visibility)~="function" or call(visibility,b)==true)
        and resultReadText(b.title)==receipt.title
        and resultReadText(b.detail)==receipt.detail
        and resultReadText(b.distance)==receipt.distance
        and (type(getter)=="function" and call(getter,b)==true
            or type(getter)~="function" and b.nqtRowEnabled==true)
end
local function retireResultRow(b)
    b.result,b.nqtRowReceipt=nil,nil
    resultEnabled(b,false)
    resultWrite(b.Hide,b)
end
local sameSearchOwner
local function renderResultRows()
    if not activeResults then return end
    local list,count,resultColumn,map=activeResults.list,activeResults.count,activeResults.width,activeResults.map
    local priorCapitalPending=activeResults.priorCapitalPending
    local lastConfirmed=list.lastConfirmed or priorCapitalPending
    local first,shown=1,count
    if activeResults.reuse then
        local offset=call(listScroll.GetVerticalScroll,listScroll)
        local viewport=call(listScroll.GetHeight,listScroll)
        if not finite(viewport) or viewport<20 then viewport=window:GetHeight() end
        first=math.max(1,math.min(count,math.floor((finite(offset) and offset or 0)/39)+1))
        shown=math.min(count-first+1,math.ceil(viewport/39)+2)
    end
    activeResults.first=first
    for i=1,shown do
        local rowIndex=first+i-1
        local r=list[rowIndex]
        local b=resultButtons[i]
        if not b then
            local slot=i
            b=button(listBody,"",function(self)
                -- A native read can synchronously re-filter or recycle this
                -- button. A click belongs to the exact displayed row only.
                local active,row,receipt=activeResults,self.result,self.nqtRowReceipt
                if self.lastConfirmed or not row or not active or not active.first
                    or active.list[active.first+slot-1]~=row or not window:IsShown() or collapsed then return end
                if not resultReady(self,receipt) then
                    if activeResults==active and self.nqtRowReceipt==receipt then retireResultRow(self) end
                    return
                end
                if searching then
                    local scope=active.reuse and active.source==results and results and results.searchScope
                    if not scope or scope.best~=activeMap or scope.capital~=activeCapital
                        or call(UnitOnTaxi,"player")~=false or not sameSearchOwner(scope) then return end
                elseif nearbyInTransit or nearbyTaxiPaused() then
                    if activeResults==active and self.nqtRowReceipt==receipt then retireResultRow(self) end
                    return
                end
                if active.faction and active.faction~=side() then return end
                if not window:IsShown() or collapsed or activeResults~=active or self.result~=row
                    or AT.db~=active.db or AT.char~=active.character or C_Map~=active.maps
                    or self.nqtRowReceipt~=receipt or self.lastConfirmed or not AT.db or AT.db.enabled==false then return end
                AT.TrackTownService(row,clickToken)
            end);resultButtons[i]=b
            b:SetHeight(36)
            b.title:ClearAllPoints();b.title:SetPoint("TOPLEFT",7,-5)
            b.detail=label(b,"",9);b.detail:SetPoint("BOTTOMLEFT",7,5);b.detail:SetTextColor(.75,.73,.65)
            b.distance=label(b,"",10,true);b.distance:SetPoint("TOPRIGHT",-7,-5)
            if b.distance.SetJustifyH then b.distance:SetJustifyH("RIGHT") end
            if b.HookScript then
                local function closeRecordedTip(self)
                    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
                end
                b:HookScript("OnEnter",function(self)
                    local r=self.result
                    local build=r and (r.trainerBuild or r.repairBuild or r.merchantBuild)
                    local distant=r and r.distantMerchant
                    if not (build or distant) or not GameTooltip then return end
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(r.name)
                    if build then
                        local evidence=r.trainerBuild and "Training menu" or r.repairBuild and "Equipment repair" or "Merchant menu"
                        GameTooltip:AddLine(evidence.." observed on Forever "..build..".",.78,.86,.94,true)
                        GameTooltip:AddLine(r.merchantBuild and "Recorded location; current stock not checked." or "Recorded location, not live tracking.",.68,.78,.85,true)
                    end
                    if distant then
                        if r.merchantRoles then GameTooltip:AddLine("Recorded roles: "..r.merchantRoles,.78,.86,.94,true) end
                        GameTooltip:AddLine("Nearest by map distance, not a verified route.",.68,.78,.85,true)
                    end
                    GameTooltip:Show()
                end)
                b:HookScript("OnLeave",closeRecordedTip)
                b:HookScript("OnHide",closeRecordedTip)
            end
        end
        local previousResult,previousReceipt=b.result,b.nqtRowReceipt
        -- Invalidate click ownership before any native paint work, including
        -- a setter that throws partway through a recycled row.
        b.result,b.nqtRowReceipt=nil,nil
        local ok,receipt=pcall(function()
            b:ClearAllPoints();b:SetPoint("TOPLEFT",0,-(rowIndex-1)*39)
            local trainerType=(selected==r.role or not searching and filterUI.text~="") and resultTrainerType(r)
            -- The detail starts at x=7; leave two units inside the same row.
            local trainerInset=updateTrainerRowIcon(b,r)
            b:SetWidth(resultColumn-3);b.title:SetWidth(resultColumn-61-trainerInset);b.detail:SetWidth(resultColumn-(trainerType and 12 or 17))
            if not resultEnabled(b,not lastConfirmed) then return false end
            local distanceText=not lastConfirmed and finite(r.distance) and (math.floor(r.distance+.5).." yd") or ""
            if not resultText(b.distance,distanceText) then return false end
            if b.title.SetWordWrap then b.title:SetWordWrap(false);b.detail:SetWordWrap(false) end
            if previousResult~=r and previousResult and (previousResult.trainerBuild or previousResult.repairBuild or previousResult.merchantBuild
                or previousResult.distantMerchant) and GameTooltip
                and GameTooltip.IsOwned and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
            if not resultText(b.title,r.name) then return false end
            local detailText=previousReceipt and previousReceipt.detail
            if not lastConfirmed or previousResult~=r or priorCapitalPending or not detailText then
                local area
                if priorCapitalPending then
                    local recordedCity=cities[r.map]
                    area=recordedCity and recordedCity.name
                elseif not lastConfirmed then
                    if r.additionalMerchant then
                        -- An added fallback row must not trigger extra native map lookups.
                        local knownCity=cities[r.map]
                        area=r.map~=map and knownCity and knownCity.name
                    else
                        local destination=call(C_Map and C_Map.GetMapInfo,r.map)
                        area=r.map~=map and field(destination,"name")
                    end
                end
                if trainerType then
                    detailText=trainerType.." "..("%.1f, %.1f"):format(r.x*100,r.y*100)
                        ..(type(area)=="string" and (" · "..area) or "")
                else
                    local specialty=r.merchantRoles or trainerSpecialty(r) or (not searching and filterUI.text~="" and byRole[r.role] and byRole[r.role][2])
                    detailText=(specialty and (specialty.."  ·  ") or "")..(r.classicReference and "Classic location: " or "")
                        ..("%.1f, %.1f"):format(r.x*100,r.y*100)
                        ..(type(area)=="string" and ("  ·  "..area) or not specialty and r.group and ("  ·  "..r.group) or "")
                end
            end
            if not resultText(b.detail,detailText) then return false end
            if call(b.IsShown,b)~=true and not resultWrite(b.Show,b) then return false end
            if call(b.IsShown,b)~=true then return false end
            return {result=r,title=r.name,detail=detailText,distance=distanceText}
        end)
        if ok and type(receipt)=="table" then
            b.lastConfirmed=lastConfirmed
            b.nqtRowReceipt,b.result=receipt,r
        else retireResultRow(b) end
    end
    for i=shown+1,#resultButtons do retireResultRow(resultButtons[i]) end
end
local function refreshSearch(retry,recovered,sample)
    if not retry then searchRetries=3;searchRecovery=nil end
    local receipt={pose=recovered,sample=sample}
    local rows,err,positionMissing=searchTownServices(selected,selectedGroup,false,receipt)
    if not recovered and positionMissing and searchRetries>0 then
        searchError=err
        return -- Keep the last confirmed rows until the new position is readable.
    end
    if not recovered and receipt.missing and searchRetries==0 and finite(receipt.best)
        and receipt.best>0 and receipt.best==activeMap and receipt.capital==activeCapital
        and call(UnitOnTaxi,"player")==false then
        local faction,now=side(),call(GetTime)
        if faction>0 and finite(now) then
            searchRecovery={remaining=6,started=now,deadline=now+7.5,role=selected,group=selectedGroup,
                best=receipt.best,capital=receipt.capital,faction=faction,maps=C_Map,db=AT.db,character=AT.char}
        end
    end
    flightSearchHold=nil
    results,searchError,searchRetries=rows or {},err,nil
end
local function trySearchRecovery()
    local r=searchRecovery
    if not r then return end
    if not searching or selected~=r.role or selectedGroup~=r.group or activeMap~=r.best
        or activeCapital~=r.capital or C_Map~=r.maps or AT.db~=r.db or AT.char~=r.character
        or not AT.db or AT.db.enabled==false or side()~=r.faction then searchRecovery=nil;return end
    local now=call(GetTime)
    if not finite(now) or now<r.started or now>r.deadline then searchRecovery=nil;return end
    -- This already-visible window tick may check the pose, but never
    -- runs the catalog or routing while the position is unavailable.
    r.remaining=r.remaining-1
    local best,capital,_,_,px,py,instance,map=player()
    if best~=r.best or capital~=r.capital or instance~=false then searchRecovery=nil;return end
    if point(map,px,py) then
        searchRecovery=nil
        refreshSearch(true,{best=best,capital=capital,x=px,y=py,chart=map})
        render()
    elseif r.remaining==0 then searchRecovery=nil end
end
local function choose(role,group)
    if not searching and nearbyTaxiPaused() then render();return end
    searchRecovery=nil
    local repeatSearch=searching and selected==role and selectedGroup==group and results and #results>0
    selected,selectedGroup=role,group
    local newSearch=searching and not repeatSearch
    if newSearch then results,flightSearchHold=nil,nil end
    resetResultsScroll=true
    render(repeatSearch,newSearch)
end
-- A confirmed search is a display-only receipt, not a destination.
-- While a positively observed taxi carries the same character across
-- charts, its last confirmed category rows remain useful for browsing.
-- Identity, faction, selected category and API ownership still match.
sameSearchOwner=function(scope)
    local guid=call(UnitGUID,"player")
    return scope and scope.maps==C_Map and scope.db==AT.db and scope.character
        and scope.character==AT.char and AT.db and AT.db.enabled~=false
        and scope.role==selected and scope.group==selectedGroup and scope.faction>0
        and scope.faction==side() and type(guid)=="string" and guid~="" and scope.guid==guid
end
local function sameSearchScope(scope,map,capital)
    return scope and finite(map) and scope.best==map and scope.capital==capital
        and scope.maps==C_Map and scope.db==AT.db and scope.character and scope.character==AT.char
end
local function sameSearchSample(scope,map,capital,chart,instance)
    return instance==false and sameSearchScope(scope,map,capital)
        and finite(chart) and scope.chart==chart and scope.role==selected and scope.group==selectedGroup
        and scope.faction>0
end
local function updateSearch(repeatSearch,newSearch,changed,map,capital,chart,x,y,instance)
    local priorCapitalPending
    local taxi=call(UnitOnTaxi,"player")
    local inTransit=taxi==true
    if taxi==nil and (searchInTransit or flightSearchHold) then
        -- Opaque travel state cannot authorize a stale destination or
        -- a new position scan. Wait for the next positive native state.
        inTransit=true
        searchRecovery,searchRetries,flightSearchHold,results=nil,nil,nil,nil
        searchError="Waiting for travel status."
    elseif inTransit then
        searchRecovery=nil
        searchError,searchRetries="Waiting for landing.",nil
        if not collapsed then
            local scope=results and results.searchScope
            local faction,guid=side(),call(UnitGUID,"player")
            if instance~=false or not sameSearchOwner(scope) then
                results,flightSearchHold=nil,nil
            elseif results and #results>0 then
                flightSearchHold=results
            end
            -- Deliberate category clicks can take one live native sample
            -- in flight. Never run the search from a timer/zone event.
            if (newSearch or repeatSearch) and selected and instance==false
                and AT.char and AT.db and AT.db.enabled~=false and faction>0
                and type(guid)=="string" and guid~="" and point(chart,x,y) then
                local owner,db,maps=AT.char,AT.db,C_Map
                local snapshot=searchTownServices(selected,selectedGroup,false,
                    {sample={best=map,capital=capital,chart=chart,x=x,y=y,instance=false}})
                if snapshot and sameSearchSample(snapshot.searchScope,map,capital,chart,instance)
                    and snapshot.searchScope.faction==faction and side()==faction
                    and AT.char==owner and AT.db==db and C_Map==maps and call(UnitGUID,"player")==guid
                    and call(UnitOnTaxi,"player")==true then
                    snapshot.searchScope.guid=guid
                    results,flightSearchHold=snapshot,snapshot
                end
            end
            if results then results.lastConfirmed=true;flightSearchHold=results end
        end
    elseif repeatSearch or newSearch then
        local scope=results and results.searchScope
        if repeatSearch and taxi==false and not point(chart,x,y)
            and sameSearchOwner(scope) and (sameSearchSample(scope,map,capital,chart,instance)
                or flightSearchHold==results and instance==false) then
            results.lastConfirmed=true
            searchRetries=3
        else
            results,flightSearchHold=nil,nil
            refreshSearch(false,nil,{best=map,capital=capital,chart=chart,x=x,y=y,instance=instance})
        end
    else
        local lastFlight=taxi==false and instance==false and results and flightSearchHold==results
            and results.lastConfirmed and sameSearchOwner(results.searchScope)
        if results and results.lastConfirmed and not lastFlight
            and (flightSearchHold==results or not sameSearchScope(results.searchScope,map,capital) or taxi==nil) then
            results,flightSearchHold=nil,nil
        end
        -- Keep the old disabled list only through the existing bounded
        -- position retries. The first real landing pose replaces it
        -- with a freshly ranked complete category; no stale pin click.
        if selected and (changed or searchInTransit) then
            refreshSearch(false,nil,{best=map,capital=capital,chart=chart,x=x,y=y,instance=instance})
        end
    end
    local scope=results and results.searchScope
    if taxi==false and instance==false and searchRetries and scope and scope.character
        and scope.db==AT.db and scope.character==AT.char and scope.maps==C_Map
        and scope.role==selected and scope.group==selectedGroup and scope.faction>0
        and finite(map) and finite(scope.best) and map~=scope.best
        and map==capital and map==chart and scope.best==scope.capital and scope.best==scope.chart
        and cities[map] and cities[scope.best] and cities[map].side==scope.faction
        and cities[scope.best].side==scope.faction and not point(chart,x,y) then
        -- Retained distances belong to the previous capital, not the current pose.
        priorCapitalPending=true
    end
    searchInTransit=inTransit
    return priorCapitalPending
end
local function nearbyRenderMode()
    if searching then return false end
    local paused=nearbyTaxiPaused()
    if paused~=nearbyInTransit then
        -- Do not hold the previous city's or a passing zone's rows,
        -- query receipt, or category across forced travel. Landing
        -- always re-ranks a fresh current pose; this is UI-local.
        nearbyChoice,selected,selectedGroup,results,activeResults=nil,nil,nil,nil,nil
        activeMap,activeCapital,query=nil,nil,nil
        lastRenderedLists=emptyServices
        showUnavailable=false
        for _,b in ipairs(resultButtons) do retireResultRow(b) end
    end
    nearbyInTransit=paused
    if paused then
        if not sameNearbyTransitOwner() then nearbyTransitOwner={db=AT.db,character=AT.char,maps=C_Map} end
    else nearbyTransitOwner=nil end
    return paused
end
local function compactNearbyLists(map,capital,chart,x,y)
    -- The compact header may reuse an exact current pose's existing
    -- receipt, but never enumerate the catalog merely to name a
    -- hidden list. An unproved location uses its ordinary city or
    -- generic Nearby title until the window expands.
    if query and query.bestMap==map and query.map==chart and query.capital==capital
        and query.px==x and query.py==y and query.faction==side() then
        local stamp=call(GetTime)
        if finite(stamp) and finite(query.at) and stamp>=query.at and stamp-query.at<15 then return query.lists end
    end
    return emptyServices
end
render=function(repeatSearch,newSearch,zoneChanged,nearbyTick)
    if not window or layoutChanging or not window:IsShown() then return end
    local paused=nearbyRenderMode()
    local previous=nearbyChoice
    nearbyChoice=nil
    local map,capital,zone,x,y,instance,chart,missing,directZone
    if searching then
        -- Use the same native pose read for context and an explicitly chosen category.
        local _
        map,capital,_,zone,x,y,instance,chart=player()
    elseif not paused then
        local _
        map,capital,_,zone,x,y,instance,chart,missing,directZone=nearbyContext(nearbyTick=="missing",selected~=nil or nearbyTick=="current")
    end
    local keep=nearbyTick=="missing" and previous and previous.map==activeMap and not activeCapital
        and previous.role==selected and previous.group==selectedGroup
    local changed=map~=activeMap or capital~=activeCapital
    if changed then
        searchRecovery=nil
        activeMap,activeCapital=map,capital
        if not searching then selected,selectedGroup,results=nil,nil,nil end
        showUnavailable=false
    end
    local priorCapitalPending
    if searching then priorCapitalPending=updateSearch(repeatSearch,newSearch,changed,map,capital,chart,x,y,instance) end
    local lists,currentDirect,now=emptyServices
    if not searching and not paused then
        if not collapsed then
            local _
            lists,_,currentDirect,now=queryServices(false,nearbyTick=="current")
        else lists=compactNearbyLists(map,capital,chart,x,y) end
    end
    if keep and not paused then retainNearbyChoice(previous,missing,instance,lists) end
    lastRenderedLists=collapsed and emptyServices or lists
    local loc=townName(capital,zone,lists)
    title:SetText(searching and "Service Search" or paused and "Nearby Services" or loc)
    subtitle:SetText(searching and "All categories" or paused and "Waiting for landing" or capital and "City directory" or "Nearby only")
    searchButton.title:SetText(searching and "Show Nearby" or "Search All")
    topControls()
    if collapsed then return end
    if not searching and not paused then
        nearbyResults(previous,map,capital,chart,x,y,directZone,instance,lists,currentDirect,now)
    end
    local source=results or {}
    local category=selected and byRole[selected]
    local combined=not searching and filterUI.text~="" and not selected
    -- A filtered repaint groups the same immutable current list twice:
    -- first for matching NPCs, then for matching menu categories. Dedup
    -- once per exact role/group for this render only (never across poses,
    -- public queries, a later event, or user edits).
    local filterMemo=combined and {} or nil
    local display=combined and filterUI.nearby(lists,filterMemo) or filterUI.rows(source,category)
    local showingResults=(selected~=nil or combined) and #display>0
    -- Keep the chosen category's pane open when an in-flight sample drops.
    local showingPane=showingResults or searching and selected~=nil and searchInTransit
    layoutColumns(not not showingPane)
    local width=window:GetWidth()
    local column=showingPane and math.max(148,math.min(220,math.floor(width*.43))) or math.max(178,width-24)
    local resultColumn=math.max(172,width-column-35)
    catScroll:ClearAllPoints()
    catScroll:SetPoint("TOPLEFT",body,"TOPLEFT",0,0)
    catScroll:SetPoint("BOTTOMLEFT",body,"BOTTOMLEFT",0,27)
    catScroll:SetWidth(column)
    listScroll:ClearAllPoints()
    listScroll:SetPoint("TOPLEFT",catScroll,"TOPRIGHT",9,0)
    listScroll:SetPoint("BOTTOMRIGHT",body,"BOTTOMRIGHT",-2,27)
    listScroll:SetShown(showingResults)
    backButton:SetShown(not not showingPane)
    catBody:SetWidth(column)
    listBody:SetWidth(resultColumn)
    local options={}
    local guard=AT.TownGuardMenu and AT.TownGuardMenu[activeCapital or 0]
    local classicGuard=not guard and AT.TownClassicGuardMenu and AT.TownClassicGuardMenu[activeCapital or 0]
    guard=guard or classicGuard
    if not searching and classicGuard then subtitle:SetText("Classic guard topics") end
    if searching then
        for _,c in ipairs(categories) do options[#options+1]=c end
    elseif activeCapital then
        local included={}
        for _,r in ipairs(type(guard)=="table" and guard or {}) do
            local c=byRole[r.role=="officers" and "officer" or r.role]
            if c then
                local role=c[1]
                if role=="class" or role=="profession" then
                    if not included[role] then options[#options+1]=c end
                else
                    options[#options+1]={role,r.label or c[2],c[3],r.group,r.submenu}
                end
                included[role]=true
            end
        end
        -- Trainer specialties describe results; they are not navigation categories.
        for _,role in ipairs({"class","profession"}) do
            if not included[role] then options[#options+1]=byRole[role];included[role]=true end
        end
        -- Keep the requested base services even when guards omit a topic.
        for _,i in ipairs(localOrder) do local c=categories[i];if not included[c[1]] then options[#options+1]=c;included[c[1]]=true end end
        local broadFallback=not guard or #options<=#localOrder
        -- Guard topics are a starting menu, not a filter on confirmed city
        -- services. Do not hide a verified role merely because guards omit it.
        for _,c in ipairs(categories) do
            local role=c[1]
            if not included[role] and (broadFallback or lists[role] and #lists[role]>0) then
                options[#options+1]=c
            end
        end
    else
        for _,i in ipairs(localOrder) do options[#options+1]=categories[i] end
        for _,cat in ipairs(categories) do
            local role=cat[1]
            if not localRoles[role] and ((lists[role] and #lists[role]>0)
                or (lists.classicReferences and lists.classicReferences[role] and #lists.classicReferences[role]>0)) then
                options[#options+1]=cat
            end
        end
    end
    local live,unavailable={},{}
    for _,cat in ipairs(options) do
        local match=filterUI.text=="" or merchantAlias(cat[1],filterUI.text) or filterUI.matches(filterUI.categoryText(cat))
        if not match and searching and cat[1]==selected and #display>0 then match=true end
        if not match and not searching then
            for _,r in ipairs(filterUI.findRows(lists,cat[1],cat[4],filterMemo)) do
                if filterUI.rowMatches(r,cat) then match=true;break end
            end
        end
        if match then
        local filter=clean(cat[4])
        local available=searching==true
        for _,r in ipairs(lists[cat[1]] or {}) do if inGroup(r,filter) then available=true;break end end
        if not available and lists.classicReferences then
            for _,r in ipairs(lists.classicReferences[cat[1]] or {}) do if inGroup(r,filter) then available=true;break end end
        end
        local set=available and live or unavailable
        set[#set+1]={cat=cat,available=available}
        end
    end
    if #unavailable>0 then
        if showUnavailable then for _,r in ipairs(unavailable) do live[#live+1]=r end end
        live[#live+1]={cat={"",("%s unavailable (%d)"):format(showUnavailable and "Hide" or "Show",#unavailable)},
            toggle=true,available=true}
    end
    fitHeight(#live,showingResults and math.min(#display,140) or 0)
    local mode={innkeeper="Innkeeper",food="Food and Drink",general="General Goods",vendor="Vendor"}
    for i,entry in ipairs(live) do
        local cat=entry.cat
        local b=categoryButtons[i]
        if not b then
            b=button(catBody,"",function(self)
                if self.toggle then showUnavailable=not showUnavailable;render()
                elseif self.available then choose(self.role,self.group) end
            end);categoryButtons[i]=b
            b:SetPoint("TOPLEFT",0,-(i-1)*27)
            local ico=b:CreateTexture(nil,"ARTWORK");ico:SetSize(15,15);ico:SetPoint("LEFT",5,0)
            b.ico=ico
            b.title:ClearAllPoints();b.title:SetPoint("LEFT",25,0)
        end
        b:SetWidth(column-4);b:SetHeight(entry.toggle and 19 or 24)
        b.role,b.group,b.toggle=cat[1],cat[4],entry.toggle
        b.title:SetText(not activeCapital and mode[cat[1]] or cat[2])
        b.title:ClearAllPoints();b.title:SetPoint("LEFT",entry.toggle and 7 or cat[5] and 34 or 25,0)
        b.title:SetWidth(column-(cat[5] and 40 or 31))
        if b.title.SetWordWrap then b.title:SetWordWrap(false) end
        local available=entry.available
        b.available=available
        b:SetEnabled(available)
        if entry.toggle then
            b.title:SetTextColor(.62,.60,.53)
            b:SetBackdropColor(.075,.075,.075,.96)
        elseif available then
            b.title:SetTextColor(selected==cat[1] and selectedGroup==cat[4] and 1 or .86,.76,.47)
            b:SetBackdropColor(.11,.081,.051,.98)
        else
            b.title:SetTextColor(.40,.40,.40)
            b:SetBackdropColor(.075,.075,.075,.96)
        end
        b.ico:SetShown(not entry.toggle)
        local side=cat[1]=="flight" and 17 or 15
        b.ico:SetSize(side,side)
        if cat[3] and not (AT.SetFlightMasterIcon and AT.SetFlightMasterIcon(b.ico,cat[1]=="flight")) then
            if b.ico.SetTexCoord then b.ico:SetTexCoord(0,1,0,1) end
            b.ico:SetTexture("Interface\\Icons\\"..cat[3])
        end
        b.ico:SetDesaturated(not available)
        b.ico:SetAlpha(available and 1 or .45)
        b:Show()
    end
    for i=#live+1,#categoryButtons do categoryButtons[i]:Hide() end
    catBody:SetHeight(math.max(1,#live*27))
    local list=showingResults and display or {}
    local shown=searching and #list or math.min(#list,140)
    local reuse=searching and shown>0
    activeResults={db=AT.db,character=AT.char,maps=C_Map,faction=not searching and query and query.faction,
        list=list,source=source,count=shown,reuse=reuse,width=resultColumn,map=map,priorCapitalPending=priorCapitalPending}
    listBody:SetHeight(math.max(1,shown*39))
    -- The range may change after ranking or resizing. Keep the offset valid
    -- before binding the buttons, so a retained bottom scroll cannot go blank.
    if showingResults then
        local offset,limit=call(listScroll.GetVerticalScroll,listScroll),call(listScroll.GetVerticalScrollRange,listScroll)
        if resetResultsScroll then
            listScroll:SetVerticalScroll(0)
        elseif finite(offset) and finite(limit) and offset>limit then
            listScroll:SetVerticalScroll(math.max(0,limit))
        end
        resetResultsScroll=nil
    end
    renderResultRows()
    status:ClearAllPoints()
    status:SetPoint("BOTTOMLEFT",body,"BOTTOMLEFT",1,7)
    status:SetPoint("BOTTOMRIGHT",body,"BOTTOMRIGHT",showingPane and -67 or -13,7)
    if paused then
        status:SetText("Nearby services resume after landing.")
    elseif showingResults and (list.lastConfirmed or priorCapitalPending) then
        status:SetText("Last confirmed · "..(searchInTransit and "Waiting for landing" or "Updating position"))
    elseif filterUI.text~="" and #list>0 then status:SetText(shown.." "..(shown==1 and "match" or "matches").." · Click to track")
    elseif filterUI.text~="" and searching and not selected and #live>0 then status:SetText("Choose a matching category.")
    elseif filterUI.text~="" and #list==0 then status:SetText(searching and not selected and "No matching category." or "No matching services.")
    elseif searching and selected and #list==0 then status:SetText(searchError or "No verified match.")
    elseif tracked then status:SetText("Tracking: "..(tracked.name or "Town service"))
    elseif selected and (not results or #results==0) then status:SetText(searching and searchError or "No verified destination nearby.")
    elseif not selected then status:SetText(searching and "Choose a category." or "Choose a service, then click an NPC.")
    elseif searching and searchRetries then status:SetText("Updating player position…")
    elseif searching and list.merchantFallback then status:SetText(shown.." · Nearest by map distance")
    elseif searching then status:SetText(shown.." "..(shown==1 and "match" or "matches").." · Click to track")
    else status:SetText(shown.." "..(shown==1 and "destination" or "destinations").." · Click to track") end
end
local function showCollapsed(value)
    local wasCollapsed=collapsed==true
    if not wasCollapsed then remember() end
    collapsed=value
    if collapsed then searchRecovery=nil end
    state().min=collapsed or nil
    local w,h=dimensions()
    if collapsed then
        window:SetResizable(false)
        if window.SetResizeBounds then window:SetResizeBounds(200,42,350,680) end
        window:SetSize(w,42)
    else
        if not wasCollapsed then remember() end
        wide,heightSignature=nil,nil
        layoutChanging=true
        window:SetSize(w,h);window:SetResizable(true)
        layoutChanging=nil
        if window.SetResizeBounds then window:SetResizeBounds(200,240,350,680) end
    end
    anchorWindow() -- Undo any screen clamp applied to the expanded frame.
    minimize.title:SetText(collapsed and "+" or "-")
    body:SetShown(not collapsed);subtitle:SetShown(not collapsed);searchButton:SetShown(not collapsed)
    filterUI.box:SetShown(not collapsed);filterUI.hint:SetShown(not collapsed and filterUI.text=="")
    filterUI.clear:SetShown(not collapsed and filterUI.text~="")
    if collapsed then call(filterUI.box.ClearFocus,filterUI.box) end
    render()
end
local function installWindowUpdates()
    local updateAt=0
    window:SetScript("OnUpdate",function(_,elapsed)
        if collapsed or not window:IsShown() then return end
        updateAt=updateAt+elapsed
        if updateAt<1.25 then return end
        -- Do not carry a selection across a skipped/slow visible update.
        local nearbyInterval=updateAt<=1.5
        updateAt=0
        if searching then
            local taxi=call(UnitOnTaxi,"player")
            local inTransit=taxi==true
            if taxi~=false then searchRecovery=nil end
            if taxi==nil and (searchInTransit or flightSearchHold) or searchInTransit~=inTransit then
                render()
            elseif inTransit and results and results.lastConfirmed then
                -- Only recheck this displayed sample's scope. An idle taxi
                -- tick never enumerates trainers or projects distances.
                local best,capital,_,_,_,_,inside,chart=player()
                local scope=results.searchScope
                if inside~=false or not sameSearchOwner(scope) or best~=activeMap
                    or capital~=activeCapital then render() end
            elseif selected and not inTransit and searchRetries and searchRetries>0 then
                searchRetries=searchRetries-1
                refreshSearch(true)
                render()
            elseif searchRecovery and taxi==false then
                trySearchRecovery()
            end
        else
            local paused=nearbyTaxiPaused()
            if paused~=nearbyInTransit then render();return end
            if paused then return end
            local c=nearbyInterval and nearbyChoice
            local lists,missing,direct=queryServices(c and not c.started,c and c.started~=nil)
            if lists~=lastRenderedLists then
                render(nil,nil,nil,missing and "missing" or direct and "current")
            elseif nearbyChoice and nearbyChoice.started then
                nearbyChoice=nil
            end
        end
    end)
    window:SetScript("OnHide",function()searchRecovery=nil;flightSearchHold=nil;nearbyChoice=nil;nearbyInTransit,nearbyTransitOwner=false,nil;call(filterUI.box.ClearFocus,filterUI.box);window:StopMovingOrSizing()end)
end
function filterUI.applyText(raw)
    if filterUI.resetting then return end
    -- A temporary native read failure is not an explicit empty search.
    -- Preserve the current visible filter and selection until a readable
    -- edit-box value arrives, rather than broadening the result list.
    if not plain(raw) or type(raw)~="string" then return end
    local value=clean(raw)
    if value==filterUI.text then return end
    filterUI.text=value
    filterUI.hint:SetShown(value=="" and not collapsed);filterUI.clear:SetShown(value~="" and not collapsed)
    if not searching then selected,selectedGroup,results=nil,nil,nil end
    resetResultsScroll=true
    render()
    if window:IsShown() and not collapsed and catBody and catBody:GetHeight()>1 then catScroll:SetVerticalScroll(0) end
end
function filterUI.resetText()
    local ok,result=pcall(filterUI.box.SetText,filterUI.box,"")
    local actual=call(filterUI.box.GetText,filterUI.box)
    -- An ordinary current native edit-box value is the visible filter,
    -- including a setter that accepted void but did not clear its text.
    if plain(actual) and type(actual)=="string" then return actual end
    -- Preserve the existing explicit user accepted-clear cold-read path.
    -- A refused/opaque setter plus no readable text cannot broaden it.
    if ok and plain(result) and result~=false then return "" end
end
function filterUI.clearText()
    local actual=filterUI.resetText()
    if actual~=nil then filterUI.applyText(actual) end
    call(filterUI.box.ClearFocus,filterUI.box)
end
function filterUI.setup()
    filterUI.box=CreateFrame("EditBox",nil,window,"BackdropTemplate")
    backdrop(filterUI.box,.075,.059,.040)
    filterUI.box:SetPoint("TOPLEFT",11,-67);filterUI.box:SetPoint("TOPRIGHT",-12,-67);filterUI.box:SetHeight(25)
    call(filterUI.box.SetFont,filterUI.box,STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",11,"")
    call(filterUI.box.SetAutoFocus,filterUI.box,false)
    call(filterUI.box.SetMaxLetters,filterUI.box,80)
    call(filterUI.box.SetTextInsets,filterUI.box,24,29,0,0)
    local searchIcon=filterUI.box:CreateTexture(nil,"ARTWORK")
    searchIcon:SetSize(14,14);searchIcon:SetPoint("LEFT",6,0)
    searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    filterUI.hint=label(filterUI.box,"Search nearby services...",11)
    filterUI.hint:SetPoint("LEFT",24,0);filterUI.hint:SetPoint("RIGHT",-25,0)
    filterUI.hint:SetTextColor(.55,.52,.46);if filterUI.hint.SetWordWrap then filterUI.hint:SetWordWrap(false) end
    filterUI.clear=button(filterUI.box,"×",filterUI.clearText)
    filterUI.clear:SetPoint("RIGHT",-3,0);filterUI.clear:SetSize(20,19);filterUI.clear:Hide()
    filterUI.box:SetScript("OnTextChanged",function(self)filterUI.applyText(call(self.GetText,self))end)
    filterUI.box:SetScript("OnEscapePressed",filterUI.clearText)
    filterUI.box:SetScript("OnEnterPressed",function(self)call(self.ClearFocus,self)end)
end
local function setup()
    if window then return true end
    if not CreateFrame or not UIParent then return end
    local d=state()
    if d.layout~=2 then d.w,d.h,d.layout=nil,nil,2 end
    local w,h=dimensions()
    window=CreateFrame("Frame","NQTTownServicesPanel",UIParent,"BackdropTemplate")
    backdrop(window,.061,.050,.034)
    window:SetSize(w,h)
    if (not finite(d.right) or not finite(d.top)) and finite(d.x) and finite(d.y) then
        local scale=math.max(60,math.min(150,tonumber(AT.db.townServicesScale) or 100))/100
        d.right,d.top=d.x+w*scale/2,d.y+(d.min and 42 or h)*scale/2
    end
    if d.positionLayout~=2 then
        if not d.min and finite(d.right) and finite(d.top) then d.fullRight,d.fullTop=d.right,d.top end
        d.positionLayout=2
    end
    d.x,d.y=nil,nil
    anchorWindow()
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true);window:SetMovable(true);window:EnableMouse(true)
    header=CreateFrame("Frame",nil,window)
    header:SetPoint("TOPLEFT",0,0);header:SetPoint("TOPRIGHT",-72,0);header:SetHeight(42)
    header:EnableMouse(true);header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function()window:StartMoving()end)
    header:SetScript("OnDragStop",function()
        window:StopMovingOrSizing()
        rememberPosition()
        anchorWindow()
    end)
    local ico=header:CreateTexture(nil,"ARTWORK");ico:SetSize(22,22);ico:SetPoint("LEFT",10,0);ico:SetTexture("Interface\\Icons\\INV_Crate_01")
    title=label(header,"Town Services",13,true)
    title:SetPoint("LEFT",40,0);title:SetPoint("RIGHT",-2,0)
    if title.SetWordWrap then title:SetWordWrap(false) end
    minimize=button(window,"-",function()showCollapsed(not collapsed)end)
    minimize:SetPoint("TOPRIGHT",-40,-8);minimize:SetSize(26,25)
    closeButton=button(window,"X",function()
        if pinned() then return end
        remember();window:Hide()
    end)
    closeButton:SetPoint("TOPRIGHT",-9,-8);closeButton:SetSize(26,25)
    clearButton=button(window,"Clear waypoint",function()
        if clearButton.openMapOwns then
            if not window:IsShown() or not clearButton:IsShown() or not AT.db or AT.db.enabled==false then return end
            -- The header's existing visibility read identified this exact
            -- provider. Do not turn a refused local clear into a global one.
            local p=clearButton.openMapPoint
            if not p or call(AT.ClearNavigationWaypoint,nil,true,p,true)~=true then
                if UIErrorsFrame then call(UIErrorsFrame.AddMessage,UIErrorsFrame,"Couldn't clear the waypoint. Try again.",1,.3,.2) end
            end
        elseif AT.ClearNavigationWaypoint then AT.ClearNavigationWaypoint() else stopTrack(true) end
        topControls()
    end)
    clearButton:SetPoint("RIGHT",minimize,"LEFT",-4,0);clearButton:SetSize(25,25)
    clearButton.title:Hide()
    local clearIcon=clearButton:CreateTexture(nil,"ARTWORK")
    clearIcon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    clearIcon:SetSize(18,18);clearIcon:SetPoint("CENTER")
    clearButton:SetScript("OnEnter",function(self)
        self:SetBackdropColor(.24,.17,.075,.99)
        if GameTooltip then GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Clear waypoint");GameTooltip:Show() end
    end)
    clearButton:SetScript("OnLeave",function(self)
        self:SetBackdropColor(.11,.081,.051,.98)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    appearance()
    subtitle=label(window,"",11,true);subtitle:SetPoint("TOPLEFT",13,-46)
    subtitle:SetWidth(97);if subtitle.SetWordWrap then subtitle:SetWordWrap(false) end
    searchButton=button(window,"Search All",function()
        searching=not searching
        selected,selectedGroup,results,searchError,searchRetries=nil,nil,nil,nil,nil
        searchRecovery,flightSearchHold=nil,nil
        showUnavailable=false
        filterUI.hint:SetText(searching and "Filter categories or results..." or "Search nearby services...")
        render()
        if catBody:GetHeight()>1 then catScroll:SetVerticalScroll(0) end
    end)
    searchButton:SetPoint("TOPRIGHT",-12,-42);searchButton:SetSize(90,21)
    filterUI.setup()
    body=CreateFrame("Frame",nil,window)
    body:SetPoint("TOPLEFT",11,-100);body:SetPoint("BOTTOMRIGHT",-12,7)
    catScroll,catBody=scroll(body);listScroll,listBody=scroll(body)
    listScroll:SetScript("OnVerticalScroll",function(_,offset)
        if activeResults and activeResults.reuse and finite(offset)
            and activeResults.first~=math.max(1,math.min(activeResults.count,math.floor(offset/39)+1)) then
            renderResultRows()
        end
    end)
    catScroll:SetPoint("TOPLEFT");catScroll:SetPoint("BOTTOMRIGHT",-2,27)
    listScroll:SetPoint("TOPLEFT");listScroll:SetPoint("BOTTOMRIGHT",-2,27)
    status=label(body,"",10);status:SetPoint("BOTTOMLEFT",1,7);status:SetPoint("BOTTOMRIGHT",-13,7)
    backButton=button(body,"Back",function()
        if filterUI.text~="" and not selected and not searching then filterUI.clearText();return end
        selected,selectedGroup,results=nil,nil,nil
        searchRecovery,flightSearchHold=nil,nil
        render()
    end)
    backButton:SetPoint("BOTTOMRIGHT",-11,0);backButton:SetSize(49,21);backButton:Hide()
    if status.SetWordWrap then status:SetWordWrap(false) end
    grip=CreateFrame("Button",nil,body)
    grip:SetSize(15,15);grip:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-2,2)
    local texture=grip:CreateTexture(nil,"ARTWORK");texture:SetAllPoints()
    texture:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()if not collapsed then window:StartSizing("BOTTOMRIGHT") end end)
    grip:SetScript("OnDragStop",function()
        window:StopMovingOrSizing();remember()
        if dockEnabled() and state().fullDock then anchorWindow() end
    end)
    window:SetScript("OnSizeChanged",function() if body and not collapsed and not layoutChanging then render() end end)
    installWindowUpdates()
    window:Hide()
    showCollapsed(d.min==true)
    local events=CreateFrame("Frame")
    for _,e in ipairs({"ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD",
        "SUPER_TRACKING_CHANGED","USER_WAYPOINT_UPDATED"}) do events:RegisterEvent(e) end
    events:SetScript("OnEvent",function(_,e)
        if not settingWaypoint and (e=="USER_WAYPOINT_UPDATED" or e=="SUPER_TRACKING_CHANGED") then
            local shown
            local owner=AT.char
            if tracked==nil and ownedNative==nil and plain(owner) and type(owner)=="table" then
                local saved=owner.townServicePin
                if plain(saved) and saved==nil then
                    shown=window:IsShown()
                    if shown==false then return end
                end
            end
            local marker=nativeWaypoint()
            local hasUnreadable=not marker and call(C_Map and C_Map.HasUserWaypoint)==true
            if not hasUnreadable then ownedPin(marker) end
            -- A native replacement event can arrive before its coordinates.
            -- A presence flag does not prove it is still our service pin.
            if tracked and same(tracked,tracked.stock) and e=="USER_WAYPOINT_UPDATED" and hasUnreadable then
                tracked.nativeUpdatePending=true
                tracked.arrivalSamples=nil
            elseif tracked and marker and sameNative(tracked.stock,marker) then
                tracked.nativeUpdatePending=nil
            end
            if tracked and e=="USER_WAYPOINT_UPDATED" and not hasUnreadable
                and ((marker or tracked.stock) and not sameNative(marker,tracked.stock)) then stopTrack(false)
            elseif shown or shown==nil and window:IsShown() then topControls() end
        end
        if e=="ZONE_CHANGED" or e=="ZONE_CHANGED_NEW_AREA" or e=="PLAYER_ENTERING_WORLD" or e=="ZONE_CHANGED_INDOORS" then
            query=nil
            if tracked and call(IsInInstance)==true then stopTrack(false) end
            render(nil,nil,true)
        end
    end)
    return true
end
local function show()
    activeMap,activeCapital,selected,selectedGroup,results=nil,nil,nil,nil,nil
    nearbyInTransit,nearbyTransitOwner=false,nil
    heightSignature=nil
    searching,searchError,searchInTransit,searchRetries=nil,nil,nil,nil
    searchRecovery,flightSearchHold=nil,nil
    -- Reopen normally clears the search, but the native current text must
    -- agree. Suppress only our synchronous reset event; render once below.
    filterUI.resetting=true
    local actual=filterUI.resetText()
    filterUI.resetting=nil
    if actual~=nil then filterUI.text=clean(actual) end
    filterUI.hint:SetText("Search nearby services...")
    filterUI.hint:SetShown(not collapsed and filterUI.text=="")
    filterUI.clear:SetShown(not collapsed and filterUI.text~="")
    query=nil
    window:Show()
    render()
end
function AT.ResetTownServicesPosition()
    local d=state()
    d.x,d.y,d.right,d.top,d.fullRight,d.fullTop,d.dock,d.fullDock=nil,nil,nil,nil,nil,nil,nil,nil
    if window then anchorWindow() end
end
function AT.RefreshTownServicesWindow()
    initMerchantObserver()
    if AT.db and AT.db.enabled==false then
        if window and window:IsShown() then remember();window:Hide() end
        return
    end
    if not window and (not pinned() or not setup()) then return end
    appearance()
    if pinned() and not window:IsShown() then show()
    else render() end
end
function AT.UpdateTownServicesVisibility()
    if pinned() then AT.RefreshTownServicesWindow()
    elseif window and window:IsShown() then remember();window:Hide() end
end
function AT.ToggleTownServices()
    initMerchantObserver()
    if AT.db and AT.db.enabled==false or not setup() then return end
    appearance()
    if window:IsShown() then
        if pinned() then
            if collapsed then showCollapsed(false) end
            return
        end
        remember();window:Hide()
    else show() end
end
