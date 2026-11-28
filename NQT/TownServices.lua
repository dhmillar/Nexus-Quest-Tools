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
    {"general","General Goods","INV_Misc_Box_01"},{"vendor","Vendors","INV_Crate_01"},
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
local function classOfTitle(title)
    local t=clean(title)
    if t:find("innkeeper",1,true) then return "innkeeper" end
    for _,word in ipairs({"food","drink","baker","butcher","bread","cheese","fruit","bartender","meat vendor"}) do
        if t:find(word,1,true) then return "food" end
    end
    if t:find("general goods",1,true) or t:find("general supplies",1,true) then return "general" end
    if t:find("reagent",1,true) then return "reagent" end
    if t:find("ammo",1,true) or t:find("ammunition",1,true) or t:find("bowyer",1,true)
        or t:find("gunsmith",1,true) or t:find("fletcher",1,true) then return "ammunition" end
    if t:find("weapon",1,true) then return "weapons" end
    if t:find("armor",1,true) or t:find("armour",1,true) then return "armor" end
end
local aliases={food="vendor",general="vendor",ammunition="vendor",reagent="vendor",weapons="vendor",armor="vendor"}
local index
local function dataset()
    if index then return index end
    local list,byMap,seen={}, {}, {}
    local function add(map,id,name,role,x,y,faction,group,capital,shop)
        if not byRole[role] or not point(map,x,y) then return end
        if type(name)~="string" or name=="" then
            if not id or id==0 then return end
            name=byRole[role][2].." #"..id
        end
        local k=table.concat({map,role,name,math.floor(x*10000+.5),math.floor(y*10000+.5),faction or 0},":")
        if seen[k] then return end
        seen[k]=true
        local row={map=map,id=id,name=name,role=role,x=x,y=y,faction=faction or 0,group=group,city=capital,shop=shop}
        list[#list+1]=row
        local m=byMap[map] or {};byMap[map]=m;m[#m+1]=row
    end
    local db=AT.NQTDB or {}
    for _,r in ipairs(AT.TownServiceData or {}) do
        add(r.map,r.id,r.name,r.role,r.x,r.y,r.faction,r.group,r.city,r.shop)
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
                if role=="vendor" then role=classOfTitle(r[5]) or role end
                add(map,nil,r[5],role,r[3],r[4],r[2],nil,nil,role=="vendor")
            end
        end
    end
    guides(AT.LevelGuideNPCServices)
    guides(db.AdditionalGuideNPCServicePins)
    guides(db.AdditionalGuideTrainerPins)
    index={rows=list,byMap=byMap}
    return index
end
local function player()
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    local instance=call(IsInInstance)
    local capital,info=city(map)
    local area=call(C_Map and C_Map.GetMapInfo,map)
    local name=field(area,"name")
    local pos=finite(map) and call(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos then x,y=call(pos.GetXY,pos) end
    if not point(map,x,y) then x,y=nil,nil end
    return map,capital,info,name,x,y,instance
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
function AT.GetTownServiceContext()
    local map,capital,_,zone,x,y,instance=player()
    return map,capital,zone,x,y,instance
end
function AT.FindTownServices(role,group)
    local map,capital,_,_,px,py,instance=player()
    if not finite(map) or instance or not byRole[role] then return {} end
    if not capital then
        local valid=false
        for _,i in ipairs(localOrder) do if categories[i][1]==role then valid=true;break end end
        if not valid then return {} end
    end
    if not capital and not px then return {} end
    local here,wx,wy=world(map,px,py)
    local width,height=call(C_Map and C_Map.GetMapWorldSize,map)
    local faction=side()
    local data=dataset()
    local out,seen,places={},{},{}
    local filter=clean(group)
    local function consider(r)
        if not inFaction(r,faction) or (r.role~=role and not (role=="vendor" and (r.shop or aliases[r.role]=="vendor"))) then return end
        if filter~="" and clean(r.group)~=filter and not clean(r.name):find(filter,1,true) then return end
        local cap=r.city or places[r.map]
        if cap==nil then cap=city(r.map) or false; places[r.map]=cap end
        local eligible=capital and cap==capital or not capital and (not cap or r.map==map)
        if not eligible then return end
        local d
        if r.map==map and px and finite(width) and width>0 and finite(height) and height>0 then
            d=math.sqrt(((px-r.x)*width)^2+((py-r.y)*height)^2)
        elseif here then
            local id,x,y=world(r.map,r.x,r.y)
            if id==here then d=math.sqrt((x-wx)^2+(y-wy)^2) end
        end
        local rank=d
        if not capital and r.map==map and not d then
            -- Rank nearby same-chart positions even when the client cannot
            -- measure this map. Do not convert the fractions into yards.
            rank=1800+math.sqrt((px-r.x)^2+(py-r.y)^2)
        end
        if not capital and r.map~=map and (not d or d>1800) then return end
        if not capital and d and d>1800 then return end
        local k=r.id and r.id>0 and ("I:"..r.id) or ("N:"..clean(r.name))
        if r.role=="mailbox" then k=k..":"..r.map..":"..math.floor(r.x*160)..":"..math.floor(r.y*160) end
        local old=seen[k]
        if old and (old.rank<=(rank or math.huge)) then return end
        local result={map=r.map,x=r.x,y=r.y,name=r.name,role=r.role,group=r.group,distance=d,rank=rank or math.huge}
        if old then out[old.index]=result;result.index=old.index
        else out[#out+1]=result;result.index=#out end
        seen[k]=result
    end
    -- Skip unrelated maps before testing hundreds of normalized rows.
    for m,rows in pairs(data.byMap) do
        local info=call(C_Map and C_Map.GetMapInfo,m)
        local mcap=city(m) or false;places[m]=mcap
        if m==map or (capital and mcap==capital) or (not capital and here and not mcap and (not info or placeKinds[field(info,"mapType")])) then
            local id=here and world(m,.5,.5)
            if m==map or capital or id==here then for _,r in ipairs(rows) do consider(r) end end
        elseif capital then
            for _,r in ipairs(rows) do if r.city==capital then consider(r) end end
        end
    end
    if role=="flight" then
        local native={}
        addNativeFlights(native,map,faction)
        if capital and capital~=map then addNativeFlights(native,capital,faction) end
        for _,r in ipairs(native) do consider(r) end
    end
    table.sort(out,function(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.name~=b.name then return a.name<b.name end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return a.x<b.x end
        return a.y<b.y
    end)
    return out
end

local tracked,settingWaypoint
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
function AT.GetTownServiceWaypoint()
    if not tracked or AT.db and AT.db.enabled==false or call(IsInInstance)==true then return end
    return tracked
end
local render
local function stopTrack(clearNative)
    local old=tracked
    tracked=nil
    if clearNative and old and old.native and same(old,nativeWaypoint()) then
        settingWaypoint=true
        call(C_Map and C_Map.ClearUserWaypoint)
        settingWaypoint=nil
    end
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if render then render() end
end
function AT.UntrackTownService(clearNative)
    if tracked then stopTrack(clearNative) end
end
function AT.TrackTownService(r)
    if type(r)~="table" or not point(r.map,r.x,r.y) or call(IsInInstance)==true then return false end
    local api=_G.UiMapPoint or _G.MapPoint
    settingWaypoint=true
    local previous=tracked
    local oldNative=nativeWaypoint()
    local marker=call(api and api.CreateFromCoordinates,r.map,r.x,r.y)
    if marker and call(C_Map and C_Map.CanSetUserWaypointOnMap,r.map)~=false then
        call(C_Map and C_Map.SetUserWaypoint,marker)
    end
    local native=nativeWaypoint()
    if not same(r,native) and previous and previous.native and same(previous,native) then
        call(C_Map and C_Map.ClearUserWaypoint)
        native=nativeWaypoint()
    end
    tracked={map=r.map,x=r.x,y=r.y,name=r.name,
        native=same(r,native) and (not same(oldNative,native) or previous and previous.native and same(previous,native))}
    if same(r,native) then call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint,true) end
    tracked.stock=native
    tracked.super=call(C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint)
    tracked.quest=call(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
    settingWaypoint=nil
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if render then render() end
    return true
end

local window,body,title,subtitle,status,catScroll,catBody,listScroll,listBody,grip,minimize,clearButton
local categoryButtons,resultButtons={},{}
local selected,selectedGroup,collapsed,activeMap,activeCapital,results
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
        self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-delta*65)))
    end)
    return f,child
end
local function state()
    if not AT.db then AT.db={} end
    if type(AT.db.townServicesWindow)~="table" then AT.db.townServicesWindow={} end
    return AT.db.townServicesWindow
end
local function remember()
    local db=state()
    local cx,cy=window:GetCenter()
    local px,py=UIParent:GetCenter()
    if finite(cx) and finite(cy) and finite(px) and finite(py) then db.x,db.y=cx-px,cy-py end
    if not collapsed then db.w,db.h=window:GetWidth(),window:GetHeight() end
end
local function dimensions()
    local d=state()
    local w=finite(d.w) and math.max(350,math.min(640,d.w)) or 492
    local h=finite(d.h) and math.max(250,math.min(760,d.h)) or 454
    return w,h
end
local function choose(role,group,activateNearest)
    selected,selectedGroup=role,group
    results=AT.FindTownServices(role,group)
    if listScroll then listScroll:SetVerticalScroll(0) end
    if activateNearest and not activeCapital and results[1] then
        AT.TrackTownService(results[1])
    elseif render then render() end
end
render=function()
    if not window or not window:IsShown() then return end
    local map,capital,zone=AT.GetTownServiceContext()
    if map~=activeMap or capital~=activeCapital then
        activeMap,activeCapital,selected,selectedGroup,results=map,capital,nil,nil,nil
    end
    local loc=capital and cities[capital].name or type(zone)=="string" and zone or "Location unavailable"
    title:SetText("Town Services")
    subtitle:SetText(loc..(capital and "  •  City directory" or "  •  Nearby services"))
    if collapsed then return end
    local width=math.max(350,window:GetWidth())
    local railWidth=math.max(133,math.min(186,math.floor(width*.35)))
    catScroll:SetWidth(railWidth)
    catBody:SetWidth(railWidth)
    local resultWidth=math.max(155,width-railWidth-40)
    listBody:SetWidth(resultWidth)
    local options={}
    local guard=AT.TownGuardMenu and AT.TownGuardMenu[activeCapital or 0]
    if activeCapital then
        local included={}
        for _,r in ipairs(type(guard)=="table" and guard or {}) do
            local c=byRole[r.role=="officers" and "officer" or r.role]
            if c then options[#options+1]={c[1],r.label or c[2],c[3],r.group,r.submenu};included[c[1]]=true end
        end
        -- Keep the requested base services even when guards omit a topic.
        for _,i in ipairs(localOrder) do local c=categories[i];if not included[c[1]] then options[#options+1]=c;included[c[1]]=true end end
        if not guard or #options<=#localOrder then
            for _,c in ipairs(categories) do if not included[c[1]] then options[#options+1]=c end end
        end
    else for _,i in ipairs(localOrder) do options[#options+1]=categories[i] end end
    local mode={innkeeper="Innkeeper",food="Food and Drink",general="General Goods",vendor="Vendor"}
    for i=1,#options do
        local cat=options[i]
        local b=categoryButtons[i]
        if not b then
            b=button(catBody,"",function(self)choose(self.role,self.group,true)end);categoryButtons[i]=b
            b:SetPoint("TOPLEFT",0,-(i-1)*27);b:SetHeight(24)
            local ico=b:CreateTexture(nil,"ARTWORK");ico:SetSize(15,15);ico:SetPoint("LEFT",5,0)
            b.ico=ico
            b.title:ClearAllPoints();b.title:SetPoint("LEFT",25,0)
        end
        b:SetWidth(railWidth-4);b.role,b.group=cat[1],cat[4]
        b.title:SetText(not activeCapital and mode[cat[1]] or cat[2])
        b.title:ClearAllPoints();b.title:SetPoint("LEFT",cat[5] and 34 or 25,0)
        b.title:SetWidth(railWidth-(cat[5] and 40 or 31))
        if b.title.SetWordWrap then b.title:SetWordWrap(false) end
        b.title:SetTextColor(selected==cat[1] and selectedGroup==cat[4] and 1 or .86,.76,.47)
        b.ico:SetTexture("Interface\\Icons\\"..cat[3]);b:Show()
    end
    for i=#options+1,#categoryButtons do categoryButtons[i]:Hide() end
    catBody:SetHeight(math.max(1,#options*27))
    local list=results or {}
    local shown=math.min(#list,140)
    for i=1,shown do
        local r=list[i]
        local b=resultButtons[i]
        if not b then
            b=button(listBody,"",function(self) AT.TrackTownService(self.result) end);resultButtons[i]=b
            b:SetPoint("TOPLEFT",0,-(i-1)*39);b:SetHeight(36)
            b.title:ClearAllPoints();b.title:SetPoint("TOPLEFT",7,-5)
            b.detail=label(b,"",9);b.detail:SetPoint("BOTTOMLEFT",7,5);b.detail:SetTextColor(.75,.73,.65)
        end
        b:SetWidth(resultWidth-3);b.title:SetWidth(resultWidth-17);b.detail:SetWidth(resultWidth-17)
        if b.title.SetWordWrap then b.title:SetWordWrap(false);b.detail:SetWordWrap(false) end
        b.result=r
        b.title:SetText(r.name)
        local destination=call(C_Map and C_Map.GetMapInfo,r.map)
        local area=r.map~=map and field(destination,"name")
        b.detail:SetText(("%.1f, %.1f"):format(r.x*100,r.y*100)
            ..(type(area)=="string" and ("  ·  "..area) or r.group and ("  ·  "..r.group) or ""))
        b:Show()
    end
    for i=shown+1,#resultButtons do resultButtons[i]:Hide() end
    listBody:SetHeight(math.max(1,shown*39))
    clearButton:SetShown(tracked~=nil)
    if tracked then status:SetText("Tracking: "..(tracked.name or "Town service"))
    elseif selected and shown==0 then status:SetText("No verified destination for this service nearby.")
    elseif not selected then status:SetText("Choose a service to find a waypoint.")
    else status:SetText(shown.." "..(shown==1 and "destination" or "destinations").." · Click to track") end
end
local function showCollapsed(value)
    local wasCollapsed=collapsed==true
    if not wasCollapsed then remember() end
    collapsed=value
    state().min=collapsed or nil
    local w,h=dimensions()
    if collapsed then
        window:SetResizable(false)
        if window.SetResizeBounds then window:SetResizeBounds(242,42,640,760) end
        window:SetSize(270,42)
    else
        if not wasCollapsed then remember() end
        window:SetSize(w,h);window:SetResizable(true)
        if window.SetResizeBounds then window:SetResizeBounds(350,250,640,760) end
    end
    minimize.title:SetText(collapsed and "+" or "-")
    body:SetShown(not collapsed);subtitle:SetShown(not collapsed)
    render()
end
local function setup()
    if window then return true end
    if not CreateFrame or not UIParent then return end
    local d=state()
    local w,h=dimensions()
    window=CreateFrame("Frame","NQTTownServicesPanel",UIParent,"BackdropTemplate")
    backdrop(window,.061,.050,.034)
    window:SetSize(w,h)
    window:SetPoint("CENTER",UIParent,"CENTER",finite(d.x) and d.x or math.min(300,UIParent:GetWidth()*.22),finite(d.y) and d.y or 48)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true);window:SetMovable(true);window:EnableMouse(true)
    local header=CreateFrame("Frame",nil,window)
    header:SetPoint("TOPLEFT",0,0);header:SetPoint("TOPRIGHT",-72,0);header:SetHeight(42)
    header:EnableMouse(true);header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function()window:StartMoving()end)
    header:SetScript("OnDragStop",function()window:StopMovingOrSizing();remember()end)
    local ico=header:CreateTexture(nil,"ARTWORK");ico:SetSize(22,22);ico:SetPoint("LEFT",10,0);ico:SetTexture("Interface\\Icons\\INV_Crate_01")
    title=label(header,"Town Services",15,true);title:SetPoint("LEFT",40,0)
    minimize=button(window,"-",function()showCollapsed(not collapsed)end)
    minimize:SetPoint("TOPRIGHT",-40,-8);minimize:SetSize(26,25)
    local close=button(window,"X",function()remember();window:Hide()end)
    close:SetPoint("TOPRIGHT",-9,-8);close:SetSize(26,25)
    subtitle=label(window,"",11,true);subtitle:SetPoint("TOPLEFT",13,-46)
    body=CreateFrame("Frame",nil,window)
    body:SetPoint("TOPLEFT",11,-68);body:SetPoint("BOTTOMRIGHT",-12,11)
    catScroll,catBody=scroll(body);listScroll,listBody=scroll(body)
    catScroll:SetPoint("TOPLEFT");catScroll:SetPoint("BOTTOMLEFT",0,30)
    listScroll:SetPoint("TOPLEFT",catScroll,"TOPRIGHT",8,0);listScroll:SetPoint("BOTTOMRIGHT",-4,30)
    status=label(body,"",10);status:SetPoint("BOTTOMLEFT",1,6);status:SetPoint("BOTTOMRIGHT",-104,6)
    if status.SetWordWrap then status:SetWordWrap(false) end
    clearButton=button(body,"Clear waypoint",function()stopTrack(true)end)
    clearButton:SetPoint("BOTTOMRIGHT",-12,0);clearButton:SetSize(89,23)
    clearButton:Hide()
    grip=CreateFrame("Button",nil,body)
    grip:SetSize(15,15);grip:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-2,2)
    local texture=grip:CreateTexture(nil,"ARTWORK");texture:SetAllPoints()
    texture:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()if not collapsed then window:StartSizing("BOTTOMRIGHT") end end)
    grip:SetScript("OnDragStop",function()window:StopMovingOrSizing();remember()end)
    window:SetScript("OnSizeChanged",function() if body and not collapsed then render() end end)
    window:SetScript("OnHide",function()window:StopMovingOrSizing()end)
    window:Hide()
    showCollapsed(d.min==true)
    local events=CreateFrame("Frame")
    for _,e in ipairs({"ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD",
        "SUPER_TRACKING_CHANGED","USER_WAYPOINT_UPDATED"}) do events:RegisterEvent(e) end
    events:SetScript("OnEvent",function(_,e)
        if tracked and not settingWaypoint and (e=="USER_WAYPOINT_UPDATED" or e=="SUPER_TRACKING_CHANGED") then
            local marker=nativeWaypoint()
            local super=call(C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint)
            local quest=call(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
            if (marker or tracked.stock) and not same(marker,tracked.stock)
                or super~=nil and tracked.super~=nil and super~=tracked.super
                or finite(quest) and quest>0 and quest~=tracked.quest then stopTrack(false) end
        end
        if e=="ZONE_CHANGED" or e=="ZONE_CHANGED_NEW_AREA" or e=="PLAYER_ENTERING_WORLD" or e=="ZONE_CHANGED_INDOORS" then
            if tracked and call(IsInInstance)==true then stopTrack(false) end
            if selected and window:IsShown() then results=AT.FindTownServices(selected,selectedGroup) end
            render()
        end
    end)
    return true
end
function AT.ToggleTownServices()
    if not setup() then return end
    if window:IsShown() then remember();window:Hide()
    else
        activeMap,activeCapital,selected,selectedGroup,results=nil,nil,nil,nil,nil
        window:Show()
        render()
    end
end
