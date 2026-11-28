local AT={}
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
assert(type(AT.ObservedTownPins)=="table" and type(AT.ObservedQuestStarts)=="table" and type(AT.ObservedQuestTurnIns)=="table",
    "the new service corpus must not erase the previous compatibility tables")
local caps={[1453]=1,[1454]=2,[1455]=1,[1456]=2,[1457]=1,[1458]=2}
local byID,maps,merchant,city,role,unique={},{},{},{},{},{}
for _,r in ipairs(AT.TownServiceData or {}) do
    assert(type(r.id)=="number" and r.id%1==0 and r.id>0 and type(r.name)=="string" and #r.name>0)
    assert(type(r.map)=="number" and r.map%1==0 and r.map>1400)
    assert(type(r.x)=="number" and r.x>0 and r.x<1 and type(r.y)=="number" and r.y>0 and r.y<1)
    assert(r.faction==0 or r.faction==1 or r.faction==2)
    assert(not r.city or caps[r.city],"capital links must use the six native capitals")
    assert(not r.city or r.city==r.map or r.role=="flight" or r.role=="transit",
        "an unrelated zone cannot be promoted into the city menu")
    assert(r.role~="vendor" or not r.object,"merchants are NPCs, not equally named clickable props")
    assert(not r.object or r.role=="mailbox" or r.role=="guildbank")
    local key=table.concat({r.id,r.map,r.x,r.y,r.role,r.object and 1 or 0},":")
    assert(not unique[key]);unique[key]=true
    byID[r.id]=byID[r.id] or {}
    byID[r.id][r.role]=byID[r.id][r.role] or r
    maps[r.map]=true
    if r.role=="vendor" then merchant[r.id]=true end
    if r.city then city[r.city]=(city[r.city] or 0)+1 end
    role[r.role]=(role[r.role] or 0)+1
end
local function count(t)local n=0;for _ in pairs(t) do n=n+1 end;return n end
assert(#AT.TownServiceData>=1250 and count(maps)>=45 and count(merchant)>=510)
for map in pairs(caps) do assert(city[map] and city[map]>=18,"all six capitals have service destinations") end
for _,k in ipairs({"innkeeper","repair","food","general","vendor","flight","class","profession","bank","auction","stable","weapon","mailbox","guild","transmog","portal","pet","riding","transit"}) do
    assert(role[k] and role[k]>0,"expected category: "..k)
end
assert(byID[3838].flight.name=="Vesprystus" and byID[3838].flight.city==1457 and byID[3838].flight.map==1438)
assert(byID[3310].flight.city==1454 and byID[3310].flight.faction==2)
assert(byID[11069].stable.city==1453 and byID[11069].stable.faction==1)
assert(byID[11865].weapon.city==1455)
assert(byID[2492].portal.city==1458 and byID[5958].portal.city==1454)
assert(byID[3702].pet.map==1439 and byID[7953].riding.map==1411)
assert(byID[5620].food.map==1433 and byID[5620].food.faction==1)
assert(byID[7942].general.map==1444 and byID[7942].general.faction==1 and byID[7942].vendor)
assert(byID[7736].innkeeper.map==1444 and byID[7736].innkeeper.faction==1 and byID[7736].vendor)
assert(byID[14624].vendor.map==1427 and byID[14624].vendor.faction==0,"Thorium Point has a witnessed shop for both factions")
assert(byID[10293].repair.map==1444 and byID[10293].vendor and byID[10293].repair.faction==1)
assert(byID[256731].vendor.group=="Recipes and Spices" and not byID[256731].food)
assert(not byID[256575] or not byID[256575].vendor,"Basket of Textile Supplies isn't a merchant")
assert(byID[3370].guild.city==1454 and byID[272526].barber.city==1458)
assert(byID[12136].transit.group=="Zeppelin" and byID[12136].transit.city==1454 and byID[12136].transit.map==1411)
local function menu(map,role,group)
    for _,r in ipairs(AT.TownGuardMenu[map] or {}) do if r.role==role and r.group==group then return r end end
end
assert(count(AT.TownGuardMenu)==5 and not AT.TownGuardMenu[1457],
    "there is no observed Darnassus menu snapshot; do not fabricate guard evidence")
local darnClasses,darnProfessions=0,0
for _,r in ipairs(AT.TownClassicGuardMenu[1457]) do
    if r.submenu and r.role=="class" then darnClasses=darnClasses+1 end
    if r.submenu and r.role=="profession" then darnProfessions=darnProfessions+1 end
end
assert(darnClasses==5 and darnProfessions==9,"player's live Darnassus guard menus are reflected")
assert(byID[11042].profession.group=="Alchemy" and byID[4213].profession.group=="Enchanting"
    and byID[4159].profession.group=="Tailoring" and byID[4165].portal and byID[4753].riding)
assert(byID[4172].vendor.name=="Anadyia" and byID[4175].vendor.name=="Vinasia" and byID[4234].vendor.name=="Andrus")
assert(byID[6735].innkeeper.name=="Innkeeper Saelienne" and byID[10056].stable.name=="Alassin"
    and byID[11866].weapon.name=="Ilyenia Moonfire" and byID[4241].general and byID[4229].general and byID[4220].reagent)
assert(menu(1453,"harbor") and menu(1453,"officer") and menu(1453,"gallery")==nil)
assert(menu(1455,"transit","Deeprun Tram").submenu~=true)
assert(menu(1454,"profession","Cooking").submenu==true)
assert(menu(1456,"class","Paladin").submenu==true)
assert(menu(1458,"barber") and menu(1458,"transit","Zeppelin"))
print(("PASS %d sourced destinations, %d merchant IDs, %d maps, and five observed capital guard menus"):
    format(#AT.TownServiceData,count(merchant),count(maps)))

