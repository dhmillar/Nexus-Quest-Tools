local _, AT = ...
-- Forever's VanillaStyle finder owns the search and the listing lifecycle.
-- Read only its available results; no independent queue, invites, or background chat.
local roles={{"ALL","All roles"},{"TANK","Tank"},{"HEALER","Healer"},{"DAMAGER","DPS"}}
local roleTotals={
    {"TANK","Tanks","groupfinder-icon-role-large-tank"},
    {"DAMAGER","DPS","groupfinder-icon-role-large-dps"},
    {"HEALER","Healers","groupfinder-icon-role-large-heal"},
}
local classes={"DRUID","HUNTER","MAGE","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}
local tanks={DRUID=true,PALADIN=true,WARRIOR=true}
local healers={DRUID=true,PALADIN=true,PRIEST=true,SHAMAN=true}
local active,role,class,query=false,"ALL","ALL",""
local panel,watch,hookBrowse
local refreshPending,pendingResultUpdate,headerPending,searchReset
local watchMode,initialized,restorePending,resumePending
local inZone=false
local contacted={}
local listingTransfer
local function public(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and public(a) and public(b) then return a,b end
end
local function field(t,k)
    if public(t) and type(t)=="table" then local v=t[k];if public(v) then return v end end
end
local function clean(v,max)
    if not public(v) or type(v)~="string" or v=="" or #v>max
        or v:find("[%z\1-\31\127|]") then return end
    return v
end
local function zoneName(v)
    v=clean(v,180)
    return v and v:match("^%s*(.-)%s*$"):lower():gsub("[`]", "'"):gsub("\226\128\153", "'") or ""
end
local tanarisAreas={
    [976]="Gadgetzan",[977]="Steamwheedle Port",[978]="Zul'Farrak",[979]="Sandsorrow Watch",
    [980]="Thistleshrub Valley",[981]="The Gaping Chasm",[982]="The Noxious Lair",
    [983]="Dunemaul Compound",[984]="Eastmoon Ruins",[985]="Waterspring Field",
    [986]="Zalashji's Den",[987]="Land's End Beach",[988]="Wavestrider Beach",
    [990]="Valley of the Watchers",[991]="Gunstan's Post",[992]="Southmoon Ruins",
    [1936]="Abyssal Sands",
}
local function areaMatches(zone,value)
    local name=zoneName(value)
    if name=="" then return false end
    return zone[name] or zone[name:match("^(.-)%s+%(.+%)$") or ""]
        or zone[name:match("^(.-)%s+%-%s+.+$") or ""] or false
end
local function addZoneName(locations,name)
    local key=zoneName(name)
    if key~="" then locations[key]=true end
end
local function addZoneLocations(locations,zoneID)
    local map=C_Map
    local types=Enum and Enum.UIMapType
    local microType=types and types.Micro or 5
    if zoneID and map then
        addZoneName(locations,field(call(map.GetMapInfo,zoneID),"name"))
        local children=call(map.GetMapChildrenInfo,zoneID,microType,true)
        if type(children)=="table" then
            for _,entry in ipairs(children) do addZoneName(locations,field(entry,"name")) end
        end
    end
    if zoneID==1446 or locations.tanaris then
        for area,name in pairs(tanarisAreas) do addZoneName(locations,call(map and map.GetAreaInfo,area) or name) end
        addZoneName(locations,"Zul'Farrak Entrance")
    end
end
local function currentZone()
    local locations={}
    local function add(name) addZoneName(locations,name) end
    add(call(GetRealZoneText))
    add(call(GetZoneText))
    add(call(GetSubZoneText))
    local map=C_Map
    local id=call(map and map.GetBestMapForUnit,"player")
    local types=Enum and Enum.UIMapType
    local zoneType,microType=types and types.Zone or 3,types and types.Micro or 5
    local zoneID
    for _=1,8 do
        local info=call(map and map.GetMapInfo,id)
        local kind=field(info,"mapType")
        if kind==zoneType then zoneID=id;add(field(info,"name"));break end
        if kind~=microType then break end
        id=field(info,"parentMapID")
        if not id or id<=0 then break end
    end
    addZoneLocations(locations,zoneID)
    return locations
end
local function inDungeonZone(dungeon,area)
    if not area or not dungeon then return false end
    local mapID,zone=call(AT.GetDungeonEntranceZone,dungeon.name)
    if type(mapID)~="number" and type(zone)~="string" then return false end
    local locations={}
    addZoneName(locations,zone)
    addZoneLocations(locations,mapID)
    return areaMatches(locations,area)
end
local function className(k)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[k]) or k:sub(1,1)..k:sub(2):lower()
end
local function enabled()
    return AT.db and AT.db.enabled and AT.db.dungeonFinderTools==true
end
local function supported()
    return C_LFGList and type(C_LFGList.GetFilteredSearchResults)=="function"
        and type(C_LFGList.GetSearchResultPlayerInfo)=="function"
        and type(C_LFGList.GetActivityInfoTable)=="function" and type(C_LFGList.GetSearchResultInfo)=="function"
end
local function locked()
    local check=C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
    if type(check)=="function" then return call(check)~=false end
    return false
end
-- The Forever category menu is native data, not the Retail list of category
-- numbers. Keep the existing Dungeon contract, and recognize a native Raid
-- label without assuming its numeric ID. One lookup per typed source/category.
local lastBrowseCategory
local function browseCategory(browse)
    local drop=browse and browse.CategoryDropdown
    local id=drop and call(drop.GetValue,drop)
    if id==2 then return 2,false end
    if type(id)~="number" or id<=0 or id%1~=0 then return end
    local api=C_LFGList
    local getter=api and api.GetLfgCategoryInfo
    if type(getter)~="function" then return end
    local memo=lastBrowseCategory
    if not (memo and memo.id==id and rawequal(memo.drop,drop) and rawequal(memo.api,api)
        and rawequal(memo.getter,getter)) then
        local name=zoneName(field(call(getter,id),"name"))
        local raid=name~="" and (name=="raid" or name=="raids" or name==zoneName(RAID)
            or name==zoneName(RAIDS) or name==zoneName(LFG_TYPE_RAID))
        memo={id=id,drop=drop,api=api,getter=getter,raid=raid,known=name~=""}
        lastBrowseCategory=memo
    end
    if memo.raid then return id,true end
end
local function activityList(entry,cache,category,raid,observeDungeonZone)
    category=category or 2
    local list={}
    local ids=field(entry,"activityIDs")
    if type(ids)~="table" then return list end
    for i=1,math.min(#ids,96) do
        local id=field(ids,i)
        if type(id)=="number" and id>0 then
            if cache[id]==nil then
                local info=call(C_LFGList.GetActivityInfoTable,id)
                local actualCategory=field(info,"categoryID")
                cache[id]=actualCategory==category and (not raid or field(info,"isPvpActivity")==false)
                    and (clean(field(info,"fullName"),100) or clean(field(info,"shortName"),100)) or false
                -- Only a Dungeon In Zone redraw can reuse this result for its same-pass empty status.
                if observeDungeonZone and type(actualCategory)=="number" and actualCategory>0 and actualCategory%1==0
                    and actualCategory~=category and i==1 and next(ids)==1 and next(ids,1)==nil
                    and (clean(field(info,"fullName"),100) or clean(field(info,"shortName"),100)) then
                    local other=cache.otherDungeonCategory
                    if not other then other={};cache.otherDungeonCategory=other end
                    other[id]=true
                end
            end
            if cache[id] then list[#list+1]={id=id,name=cache[id]} end
        end
    end
    return list
end
local function activeDungeons(cache,category,raid)
    return activityList(call(C_LFGList.GetActiveEntryInfo),cache,category,raid)
end
local function listingArea(id,leader,member)
    return clean(field(leader,"areaName"),180) or clean(field(member,"areaName"),180)
end
local function candidate(id,cache,zone,includeGroups,category,raid,observeDungeonZone)
    local result=call(C_LFGList.GetSearchResultInfo,id)
    local count=field(result,"numMembers")
    if type(count)~="number" or count<1 or (count~=1 and not includeGroups)
        or field(result,"hasSelf")~=false
        or field(result,"isDelisted")~=false or field(result,"censored")==true then return nil,result end
    local dungeons=raid and activityList(result,cache,category,true) or nil
    if raid and #dungeons==0 then return end
    local leader=(count>1 or zone and not raid) and call(C_LFGList.GetSearchResultLeaderInfo,id) or nil
    if raid and field(leader,"isLeader")~=true then leader=nil end
    local member
    if count==1 then
        member=call(C_LFGList.GetSearchResultPlayerInfo,id,1) or (not raid and leader)
        if raid and zone and not clean(field(member,"areaName"),180) then
            local contact=call(C_LFGList.GetSearchResultLeaderInfo,id)
            if field(contact,"isLeader")==true then leader=contact end
        end
    else member=leader end
    if field(member,"isLeaver")==true then return end
    local name=clean(field(result,"leaderName"),100) or clean(field(member,"name"),100)
    local listingTitle=raid and clean(field(result,"name"),100)
    if not name and (not raid or count==1) then return end
    local area=listingArea(id,leader,member)
    if zone and not areaMatches(zone,area) then return end
    local advertised=field(member,"lfgRoles")
    local choices={TANK=field(advertised,"tank")==true,HEALER=field(advertised,"healer")==true,DAMAGER=field(advertised,"dps")==true}
    local assigned=field(member,"assignedRole")
    -- Some clients expose the actual role but no declared-role flags.
    if not (choices.TANK or choices.HEALER or choices.DAMAGER) and type(assigned)=="string" and choices[assigned]~=nil then choices[assigned]=true end
    dungeons=dungeons or activityList(result,cache,category,raid,observeDungeonZone)
    if #dungeons==0 then return end
    local lvl,age=field(member,"level"),field(result,"age")
    return {id=id,name=name or listingTitle or "",title=listingTitle,category=category or 2,solo=count==1,
        class=clean(field(member,"classFilename"),24) or "UNKNOWN",
        level=type(lvl)=="number" and lvl>=1 and lvl<=1000 and lvl or nil,
        age=type(age)=="number" and age>=0 and age or math.huge, roles=choices,dungeons=dungeons},result
end
local function classChoices(selectedRole,rows)
    local out,seen={"ALL"},{}
    if selectedRole~="ALL" and selectedRole~="DAMAGER" then
        for _,r in ipairs(rows) do if r.roles[selectedRole] then seen[r.class]=true end end
    end
    for _,k in ipairs(classes) do
        if selectedRole=="ALL" or selectedRole=="DAMAGER" or seen[k] or
            (selectedRole=="TANK" and tanks[k]) or (selectedRole=="HEALER" and healers[k]) then out[#out+1]=k end
    end
    return out
end
local function matches(row,own)
    local activeIDs={}
    for _,a in ipairs(own) do activeIDs[a.id]=true end
    local shared={}
    for _,a in ipairs(row.dungeons) do if activeIDs[a.id] then shared[#shared+1]=a end end
    return shared
end
local function destination(row,own,queryText,nativeIDs)
    local shared=matches(row,own)
    local options=#own>0 and shared or row.dungeons
    if #options==1 then return options[1] end
    if queryText~="" then
        local selected,count=nil,0
        for _,a in ipairs(options) do
            if a.name:lower():find(queryText,1,true) then selected=a;count=count+1 end
        end
        if count==1 then return selected end
    end
    if type(nativeIDs)=="table" then
        local chosen,seen={},{}
        for i=1,#nativeIDs do
            local id=field(nativeIDs,i)
            if type(id)=="number" then chosen[id]=true end
        end
        local selected
        for _,a in ipairs(options) do
            if chosen[a.id] and not seen[a.id] then
                if selected then return end
                seen[a.id]=true;selected=a
            end
        end
        return selected
    end
end
local function nativeActivityIDs(browse)
    local dropdown=browse and browse.ActivityDropdown
    local ids=dropdown and dropdown.selectedValues
    if public(ids) and type(ids)=="table" then return ids end
end
local function listingParty(info,id)
    -- Use only the already-read documented listing ID and partyGUID.
    if type(info)~="table" then return end
    local resultID,party=rawget(info,"searchResultID"),rawget(info,"partyGUID")
    if type(resultID)=="number" and public(resultID) and resultID==id
        and type(party)=="string" and public(party) and party:match("^[%w]+%-%w[%w%-]*$") then
        return party
    end
end
local function finderSnapshot(selectedRole,selectedClass,search,onlyMine,onlyZone,category,raid,selection,observeDungeonZone)
    category=category or 2
    local all,filtered,cache={},{},{}
    if not supported() then return filtered,{"ALL"},{},"Unavailable" end
    local own=activeDungeons(cache,category,raid)
    local _,ids=call(C_LFGList.GetFilteredSearchResults)
    if type(ids)~="table" then return filtered,classChoices(selectedRole,all),own,"Unavailable" end
    local q=type(search)=="string" and search:lower():match("^%s*(.-)%s*$") or ""
    local seen={}
    local zone=onlyZone and currentZone() or nil
    local zoneUnavailable=zone~=nil and next(zone)==nil
    for i=1,zoneUnavailable and 0 or #ids do
        local id=field(ids,i)
        if type(id)=="number" and id>0 and not seen[id] then
            seen[id]=true
            local row,info=candidate(id,cache,zone,raid or onlyZone and selectedRole=="ALL" and selectedClass=="ALL",category,raid,observeDungeonZone)
            if row then
                all[#all+1]=row
                if selection and id==selection.id then selection.info=info end
            end
        end
    end
    local available=classChoices(selectedRole,all)
    local validClass=false
    for _,k in ipairs(available) do if k==selectedClass then validClass=true end end
    if not validClass then selectedClass="ALL" end
    local totals={TANK=0,DAMAGER=0,HEALER=0}
    for _,row in ipairs(all) do
        local hit=q=="" or row.name:lower():find(q,1,true) or row.title and row.title:lower():find(q,1,true)
            or className(row.class):lower():find(q,1,true)
        if not hit then for _,a in ipairs(row.dungeons) do if a.name:lower():find(q,1,true) then hit=true;break end end end
        if hit and (selectedClass=="ALL" or row.class==selectedClass)
            and (not onlyMine or #matches(row,own)>0) then
            if row.solo or raid then
                for key in pairs(totals) do if row.roles[key] then totals[key]=totals[key]+1 end end
            end
            if selectedRole=="ALL" or row.roles[selectedRole] then
                row.destination=destination(row,own,q)
                filtered[#filtered+1]=row
            end
        end
    end
    table.sort(filtered,function(a,b)
        if a.age~=b.age then return a.age<b.age end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
    end)
    return filtered,available,own,nil,selectedClass,totals,zoneUnavailable,cache
end
function AT.GetDungeonFinderSnapshot(selectedRole,selectedClass,search,onlyMine,onlyZone,category,raid)
    return finderSnapshot(selectedRole,selectedClass,search,onlyMine,onlyZone,category,raid)
end
-- Reports only area labels and totals, never character names. No /who
-- requests or guesses from the activity name.
local function isOtherDungeonCategory(result,other)
    local ids=field(result,"activityIDs")
    local id=field(ids,1)
    return type(id)=="number" and other[id]==true and next(ids)==1 and next(ids,1)==nil
end
local function publicSingleID(ids)
    if not public(ids) or type(ids)~="table" then return end
    local key=next(ids)
    if not public(key) or key~=1 then return end
    local extra=next(ids,1)
    if not public(extra) or extra~=nil then return end
    local id=field(ids,1)
    if type(id)=="number" and id>0 and id%1==0 then return id end
end
local function wrongAwayActivity(result,id,category,cache)
    if field(result,"searchResultID")~=id or field(result,"numMembers")~=1
        or field(result,"hasSelf")~=false or field(result,"isDelisted")~=false
        or field(result,"censored")~=false then return end
    local activity=publicSingleID(field(result,"activityIDs"))
    if not activity or cache[activity]~=nil then return end
    local info=call(C_LFGList.GetActivityInfoTable,activity)
    local found=field(info,"categoryID")
    return type(found)=="number" and found>0 and found%1==0 and found~=category
        and (clean(field(info,"fullName"),100) or clean(field(info,"shortName"),100))~=nil
end
local function zoneReport(category,raid,cache,checkSingleAway)
    local other=category==2 and raid==false and cache.otherDungeonCategory
    local stats={same=0,other=0,missing=0,names={}}
    if not supported() then return stats end
    local zone=currentZone()
    local total,ids=call(C_LFGList.GetFilteredSearchResults)
    if type(ids)~="table" then return stats end
    -- Only the visible empty Dungeon diagnostic may classify one otherwise
    -- unread activity. A location alone cannot distinguish a stale Raid.
    local single=checkSingleAway and category==2 and raid==false and total==1
        and type(issecretvalue)=="function" and next(zone)~=nil and publicSingleID(ids)
    local seen={}
    for _,id in ipairs(ids) do
        if public(id) and type(id)=="number" and not seen[id] then
            seen[id]=true
            local result=call(C_LFGList.GetSearchResultInfo,id)
            local count=field(result,"numMembers")
            if type(count)=="number" and count>=1 and field(result,"hasSelf")~=true and field(result,"isDelisted")~=true
                and (not raid or #activityList(result,cache,category,true)>0) then
                local leader=call(C_LFGList.GetSearchResultLeaderInfo,id)
                local solo=count==1 and call(C_LFGList.GetSearchResultPlayerInfo,id,1) or nil
                if raid and field(leader,"isLeader")~=true then leader=nil end
                local area=listingArea(id,leader,solo)
                -- Keep unknown or unreadable locations on the established path.
                local key=not area and "missing" or areaMatches(zone,area) and "same" or "other"
                local named=area and zoneName(area)~=""
                local wrong=named and other and isOtherDungeonCategory(result,other)
                if not wrong and not (named and key=="other" and single==id
                    and wrongAwayActivity(result,id,category,cache)) then
                    stats[key]=stats[key]+1
                    if area then stats.names[area]=(stats.names[area] or 0)+1 end
                end
            end
        end
    end
    return stats
end
local function shownZoneReport()
    local category,raid=browseCategory(LFGBrowseFrame)
    return zoneReport(category,raid,{})
end
AT.GetDungeonFinderZoneReport=shownZoneReport
local function sendReady(row)
    if not enabled() or not supported() or locked() or not row or not row.destination then return false,"Whisper unavailable." end
    if LFGBrowseFrame and (LFGBrowseFrame.searching or LFGBrowseFrame.searchFailed) then return false,"Wait for a successful search." end
    local category,raid=browseCategory(LFGBrowseFrame)
    if not category or not row.solo or row.category~=category then return false,"Listing changed. Refresh the results." end
    local _,resultIDs=call(C_LFGList.GetFilteredSearchResults)
    local stillListed=false
    if type(resultIDs)=="table" then
        for i=1,#resultIDs do if field(resultIDs,i)==row.id then stillListed=true;break end end
    end
    if not stillListed then return false,"Listing left the current search." end
    local cache={}
    local fresh=candidate(row.id,cache,nil,false,category,raid)
    local own=activeDungeons(cache,category,raid)
    local to=fresh and destination(fresh,own,query:lower():match("^%s*(.-)%s*$"),nativeActivityIDs(LFGBrowseFrame))
    if not fresh or fresh.name~=row.name or not to or to.id~=row.destination.id then return false,"Listing changed. Refresh the results." end
    if (role~="ALL" and not fresh.roles[role]) or (class~="ALL" and fresh.class~=class) then return false,"Player's listed role changed." end
    local recent=contacted[fresh.name]
    local now=call(GetTime)
    if recent and (not now or now-recent<30) then return false,"Already contacted this player recently." end
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if type(send)~="function" then return false,"WoW whisper is unavailable." end
    local ok,result=pcall(send,"Hi! Are you ready to join a group for "..to.name.."?","WHISPER",nil,fresh.name)
    if not ok or public(result) and result==false then return false,"WoW did not accept the whisper." end
    contacted[fresh.name]=now or 0
    return true,"Ready-check whisper submitted."
end
local function selectedID(browse)
    local selection=browse.selectionBehavior
    local selected=selection and call(selection.GetSelectedElementData,selection)
    local first=field(selected,1)
    local id=field(field(first,"data"),"resultID")
    if type(id)=="number" then return id,first end
end
local function queryString()
    return query:lower():match("^%s*(.-)%s*$")
end
local function readyRow(browse,category,raid)
    if not category then category,raid=browseCategory(browse) end
    if not enabled() or not category or call(browse.IsVisible,browse)~=true or locked() or browse.searching or browse.searchFailed then return end
    local id,element=selectedID(browse)
    if not id then return end
    local cache={}
    local row,info=candidate(id,cache,inZone and currentZone() or nil,false,category,raid)
    if row then
        row.destination=destination(row,activeDungeons(cache,category,raid),queryString(),nativeActivityIDs(browse))
    end
    return row and row.destination and row or nil,element,info,id
end
-- Keep Blizzard's row factory, selection, and click handlers. Change both the
-- scroll extent and the row layout together so the two text lines fit.
local compactRows=setmetatable({},{__mode="k"})
local function adjustRow(row,compact)
    local icon,label=row.PartyIcon,row.PlaystyleLabel
    if not icon then return end
    local saved=compactRows[row]
    if compact and not saved then
        local point,relative,relativePoint,x,y=icon:GetPoint(1)
        if icon:GetNumPoints()~=1 or point~="TOPLEFT" or type(y)~="number" then return end
        local points={}
        if label then for i=1,label:GetNumPoints() do points[i]={label:GetPoint(i)} end end
        compactRows[row]={point,relative,relativePoint,x,y,points,label and label:GetJustifyH()}
        icon:ClearAllPoints()
        icon:SetPoint(point,relative or row,relativePoint,x,y+9)
        if label then
            label:ClearAllPoints()
            label:SetJustifyH("RIGHT")
            label:SetPoint("TOPLEFT",row,"TOPRIGHT",-118,y+9)
            label:SetPoint("TOPRIGHT",row,"TOPRIGHT",-14,y+9)
        end
    elseif not compact and saved then
        compactRows[row]=nil
        icon:ClearAllPoints()
        icon:SetPoint(saved[1],saved[2] or row,saved[3],saved[4],saved[5])
        if label and saved[7] then
            label:ClearAllPoints()
            for _,p in ipairs(saved[6]) do label:SetPoint(p[1],p[2] or row,p[3],p[4],p[5]) end
            label:SetJustifyH(saved[7])
        end
    end
end
local rowOutlines=setmetatable({},{__mode="k"})
local function restoreRowOutline(row,data)
    if data.alpha~=nil then row.Selected:SetAlpha(data.alpha);data.alpha=nil end
    for _,line in ipairs(data.lines) do line:Hide() end
end
local function selectRowOutline(row,selected)
    local stock=row.Selected
    if not stock or not stock.GetAlpha or not row.CreateTexture then return end
    local data=rowOutlines[row]
    if not selected or not enabled() then
        if data then restoreRowOutline(row,data) end
        return
    end
    if not data then
        data={lines={}};rowOutlines[row]=data
        local function edge(horizontal,start,finish,x1,y1,x2,y2)
            local tex=row:CreateTexture(nil,"OVERLAY")
            tex:SetColorTexture(.89,.67,.29,.95)
            tex:SetPoint(start,row,start,x1,y1);tex:SetPoint(finish,row,finish,x2,y2)
            if horizontal then tex:SetHeight(1.4) else tex:SetWidth(1.4) end
            data.lines[#data.lines+1]=tex
        end
        edge(true,"TOPLEFT","TOPRIGHT",4,-2,-4,-2)
        edge(true,"BOTTOMLEFT","BOTTOMRIGHT",4,2,-4,2)
        edge(false,"TOPLEFT","BOTTOMLEFT",4,-2,4,2)
        edge(false,"TOPRIGHT","BOTTOMRIGHT",-4,-2,-4,2)
    end
    if data.alpha==nil then data.alpha=stock:GetAlpha() end
    stock:SetAlpha(0)
    for _,line in ipairs(data.lines) do line:Show() end
end
local rowLocations=setmetatable({},{__mode="k"})
local function enlargeRowFont(text)
    local font,size,flags=text:GetFont()
    if type(font)~="string" or type(size)~="number" or size<=0 then return end
    text:SetFont(font,size*1.10,flags or "")
    return {font,size,flags or ""}
end
local function clearRowLocation(row,state,restoreColor)
    state.zone:Hide()
    if restoreColor and state.color then row.ActivityName:SetTextColor(unpack(state.color)) end
    if state.font then row.ActivityName:SetFont(unpack(state.font));state.font=nil end
    state.color=nil
end
local function decorateDungeonRow(row)
    local name=row.ActivityName
    if not name or not row.DataDisplay or not row.CreateFontString then return end
    local state=rowLocations[row]
    local id=row.resultID
    local category,raid=browseCategory(hookBrowse)
    if not enabled() or not category or not public(id) or type(id)~="number"
        or not row:IsShown() then
        if state then clearRowLocation(row,state,false) end
        return
    end
    local result=call(C_LFGList.GetSearchResultInfo,id)
    local dungeons=activityList(result,{},category,raid)
    local listed=field(result,"isDelisted")==false and #dungeons>0
    local transfer=listingTransfer
    if transfer and transfer.owner==panel and id==transfer.id and transfer.new
        and type(row.GetElementData)=="function" and row:GetElementData()==transfer.new then
        transfer.party=listed and listingParty(result,id) or nil
    end
    if not listed then
        if state then clearRowLocation(row,state,false) end
        return
    end
    if not state then
        local zone=row:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall")
        zone:SetJustifyH("LEFT")
        zone:SetWordWrap(false)
        zone:SetMaxLines(1)
        zone:SetTextColor(.78,.83,.88)
        enlargeRowFont(zone)
        zone:SetPoint("LEFT",name,"RIGHT",9,0)
        zone:SetPoint("RIGHT",row.DataDisplay,"LEFT",-8,0)
        state={zone=zone};rowLocations[row]=state
    end
    if not state.font then state.font=enlargeRowFont(name) end
    state.color={name:GetTextColor()}
    local count=field(result,"numMembers")
    local leader=not raid and call(C_LFGList.GetSearchResultLeaderInfo,id) or nil
    local member=count==1 and call(C_LFGList.GetSearchResultPlayerInfo,id,1) or nil
    if raid and not clean(field(member,"areaName"),180) then
        local contact=call(C_LFGList.GetSearchResultLeaderInfo,id)
        if field(contact,"isLeader")==true then leader=contact end
    end
    local area=listingArea(id,leader,member)
    if raid then
        -- No inferred raid entrance or composition; leave the native name color.
    elseif #dungeons==1 and inDungeonZone(dungeons[1],area) then
        name:SetTextColor(.43,.91,.49)
    else
        local gray=GRAY_FONT_COLOR
        name:SetTextColor(gray and gray.r or .61,gray and gray.g or .61,gray and gray.b or .61)
    end
    state.zone:SetText(area or "")
    -- Leave the native role icons and group counts unobstructed.
    local right,left=call(name.GetRight,name),call(row.DataDisplay.GetLeft,row.DataDisplay)
    state.zone:SetShown(area~=nil and (type(right)~="number" or type(left)~="number" or left-right>=39))
end
local rowHover=setmetatable({},{__mode="k"})
local hoveredResult
local function hideListingTooltip(row)
    if hoveredResult==row then
        hoveredResult=nil
        local tip=LFGBrowseSearchEntryTooltip
        if tip then call(tip.Hide,tip) end
    end
end
local function guardListingHover(row)
    if rowHover[row] or not row.GetScript or not row.SetScript then return end
    local original=row:GetScript("OnEnter")
    if type(original)~="function" then return end
    local function hasResult(owner)
        local id=owner.resultID
        return public(id) and type(id)=="number"
            and type((field(call(C_LFGList.GetSearchResultInfo,id),"numMembers")))=="number"
    end
    local function enter(self,...)
        if not hasResult(self) then
            hideListingTooltip(self)
            return
        end
        hoveredResult=self
        local ok,err=pcall(original,self,...)
        if not ok then
            hideListingTooltip(self)
            -- If the listing expired between the check and Blizzard's tooltip
            -- lookup, drop that hover. Report unrelated errors normally.
            if hasResult(self) and geterrorhandler then geterrorhandler()(err) end
        end
    end
    rowHover[row]={original=original,enter=enter}
    row:SetScript("OnEnter",enter)
end
local function resetListingHover()
    for row,saved in pairs(rowHover) do
        if row:GetScript("OnEnter")==saved.enter then row:SetScript("OnEnter",saved.original) end
        hideListingTooltip(row)
        rowHover[row]=nil
    end
end
local function applyDensity(browse,compact)
    local view=call(browse.ScrollBox.GetView,browse.ScrollBox)
    if not view or not view.SetElementExtentCalculator or not view.GetElementExtentCalculator
        or not view.GetTemplateExtentFromElementData or not view.HasElementExtent then return end
    if compact and not panel.extent then
        if view:HasElementExtent() or view:GetElementExtentCalculator() then return end
        panel.extent=function(_,node)
            local extent=view:GetTemplateExtentFromElementData(node)
            local data=field(node,"data")
            -- The client omits category on flat results when collapsible
            -- headings are off. Both stock factories identify listings by ID.
            local id=field(data,"resultID")
            return type(id)=="number" and math.min(extent,44) or extent
        end
        view:SetElementExtentCalculator(panel.extent)
    elseif not compact and panel.extent then
        if view:GetElementExtentCalculator()==panel.extent then view:SetElementExtentCalculator(nil) end
        panel.extent=false
        for row in pairs(compactRows) do adjustRow(row,false) end
    end
end
local HEADER_SCALE=1.2
local HEADER_EXTRA=68
local RESULTS_TOP=-160
local resultAnchors=setmetatable({},{__mode="k"})
local stockHeaderScales=setmetatable({},{__mode="k"})
local function scaleStockHeader(browse,show)
    for _,key in ipairs({"CategoryDropdown","ActivityDropdown","RefreshButton","OptionsButton"}) do
        local widget=browse[key]
        if (type(widget)=="table" or type(widget)=="userdata") and type(widget.GetScale)=="function" and type(widget.SetScale)=="function" then
            local original=stockHeaderScales[widget]
            if show and not original then
                original=call(widget.GetScale,widget)
                if type(original)=="number" and original>0 then
                    stockHeaderScales[widget]=original
                    widget:SetScale(original*HEADER_SCALE)
                end
            elseif not show and original then
                stockHeaderScales[widget]=nil
                widget:SetScale(original)
            end
        end
    end
end
local function layoutHeader(browse,show)
    local bg,box=browse.BackgroundArt,browse.ScrollBox
    if call(InCombatLockdown)==true or not box or not box.GetNumPoints then return end
    if bg and bg.GetPoint then
        local point,relative,relativePoint,x,y=bg:GetPoint(1)
        if point=="TOPLEFT" and type(y)=="number" and (y==-80 or y==-80-HEADER_EXTRA) then
            local target=show and -80-HEADER_EXTRA or -80
            if y~=target then bg:SetPoint(point,relative or browse,relativePoint,x,target) end
        end
    end

    -- Forever can anchor TOPLEFT to the decorative bar, the implicit parent,
    -- or the Browse page as its scrollbar changes. Replace only the vertical
    -- position of that corner, preserving the native right/bottom anchors.
    for i=1,box:GetNumPoints() do
        local p,r,rp,x,y=box:GetPoint(i)
        if p=="TOPLEFT" then
            local owned=r==browse and rp=="TOPLEFT" and y==RESULTS_TOP
            if show and not owned then
                resultAnchors[box]={p,r,rp,x,y}
                local inset=type(box.AnchorOffsetLeft)=="number" and box.AnchorOffsetLeft or 7
                if (not r or r==browse) and rp=="TOPLEFT" and type(x)=="number" then inset=x end
                box:SetPoint("TOPLEFT",browse,"TOPLEFT",inset,RESULTS_TOP)
            elseif not show and resultAnchors[box] then
                local original=resultAnchors[box]
                resultAnchors[box]=nil
                if owned then box:SetPoint(unpack(original,1,5)) end
            end
            break
        end
    end
end
local function rememberSelection(browse,category,element,info,id)
    local provider,selection=panel.filteredProvider,browse.selectionBehavior
    local old=panel.selectedListing
    if listingTransfer and listingTransfer.owner==panel and element then listingTransfer.interrupted=true end
    if element and old and old.element==element and old.provider==provider and old.selection==selection then return end
    panel.selectedListing=nil
    if not (element and id and id>0 and id%1==0 and provider and selection and selection.scrollBox==browse.ScrollBox
        and rawget(element,"dataProvider")==provider) then return end
    local party=listingParty(info,id)
    if party then
        panel.selectedListing={id=id,party=party,element=element,provider=provider,selection=selection,
            results=browse.results,category=category,api=C_LFGList,reader=C_LFGList.GetSearchResultInfo}
    end
end
local function updateButtons(browse,selectionChanged)
    if not panel or hookBrowse~=browse then return end
    local category,raid=browseCategory(browse)
    local show=enabled() and category~=nil
    if panel.browseCategory~=category then
        if listingTransfer and listingTransfer.owner==panel then listingTransfer.ownerChanged=true end
        panel.browseCategory=category
        refreshPending,pendingResultUpdate=nil,nil
        panel.feedback:Hide()
        if panel.search:GetText()~=query then
            searchReset=true;panel.search:SetText(query);searchReset=nil
        end
    end
    panel.raid=raid
    layoutHeader(browse,show)
    scaleStockHeader(browse,show)
    panel:SetShown(show)
    panel.ready:SetShown(show)
    local ready,element,info,id
    if show then ready,element,info,id=readyRow(browse,category,raid) end
    if selectionChanged then rememberSelection(browse,category,element,info,id) end
    panel.ready:SetEnabled(show and ready~=nil)
    if not show then panel.empty:Hide();panel.feedback:Hide() end
    return category,raid
end
local function updateRoleTotals(totals)
    for _,spec in ipairs(roleTotals) do
        local key,label=spec[1],spec[2]
        local button=panel.totals[key]
        button:SetText(label .. ": " .. (totals and totals[key] or "--"))
        button:SetNQTSelected(role==key)
    end
end
local function redraw(browse,nativeRebuilt,listingUpdate)
    if not panel or hookBrowse~=browse then return end
    local combat=call(InCombatLockdown)
    if combat==true then return end
    if nativeRebuilt then
        if listingTransfer and listingTransfer.owner==panel then listingTransfer.ownerChanged=true end
        panel.filterKey,panel.filteredProvider,panel.selectedListing=nil,nil,nil
        if lastBrowseCategory and not lastBrowseCategory.known then lastBrowseCategory=nil end
    end
    local category,raid=updateButtons(browse)
    panel.empty:Hide()
    if not panel:IsShown() then return end
    if browse.searching or browse.searchFailed then updateRoleTotals(nil);return end
    local hold=listingUpdate and not refreshPending and panel.selectedListing or nil
    local box=browse.ScrollBox
    local selection=hold and {id=hold.id}
    local rows,allowed,_,why,validClass,totals,zoneUnavailable,cache=
        finderSnapshot(role,class,query,false,inZone,category,raid,selection,inZone and category==2 and raid==false)
    class=validClass or class
    updateRoleTotals(totals)
    panel.allowed=allowed
    panel.role:GenerateMenu()
    panel.class:GenerateMenu()
    if why or (role=="ALL" and class=="ALL" and queryString()=="" and not inZone) then
        if type(panel.filterKey)=="string" and not nativeRebuilt then call(browse.UpdateResults,browse) end
        return
    end
    if inZone and #rows==0 then
        if zoneUnavailable then
            panel.empty:SetText((browse.totalResults or 0)>0 and "Current zone unavailable."
                or "No listing locations available yet.")
        else
            local report=zoneReport(category,raid,cache,combat==false)
            local label=report.same>0 and "Local listings excluded by the other filters."
                or report.other>0 and "No reported locations are in your zone."
                or report.missing>0 and "WoW did not report locations for these listings."
                or "No listing locations available yet."
            panel.empty:SetText(label)
        end
    else
        panel.empty:SetText(raid and "No raid listings match these filters." or "No solo players match these filters.")
    end
    panel.empty:SetShown(#rows==0 and (browse.totalResults or 0)>0)
    local found,ordered={},{}
    for _,row in ipairs(rows) do found[row.id]=row end
    local function include(id)
        if type(id)=="number" and found[id] then ordered[#ordered+1]=found[id];found[id]=nil end
    end
    local native=browse.results
    if public(native) and type(native)=="table" then
        for i=1,#native do include(field(native,i)) end
    end
    for _,row in ipairs(rows) do include(row.id) end
    local keys,stillListed={}
    for i,row in ipairs(ordered) do
        keys[i]=row.id..(row.solo and "s" or "g")
        if hold and row.id==hold.id then stillListed=true end
    end
    if not stillListed then hold=nil end
    local key=category..":"..table.concat(keys,",")
    if panel.filterKey==key then return end
    local owner=panel
    if not (hold and owner.selectedListing==hold and hold.category==category and hold.results==native
        and hold.api==C_LFGList and hold.reader==C_LFGList.GetSearchResultInfo
        and hold.selection==browse.selectionBehavior and hold.selection.scrollBox==box
        and hold.provider==owner.filteredProvider and listingParty(selection.info,hold.id)==hold.party
        and type(box.GetDataProvider)=="function" and type(hold.selection.IsElementDataSelected)=="function"
        and type(hold.selection.SelectElementData)=="function" and type(hold.selection.HasSelection)=="function"
        and box:GetDataProvider()==hold.provider and hold.selection:IsElementDataSelected(hold.element)) then
        hold=nil
    end
    panel.filterKey=key
    if not hold and not nativeRebuilt and browse.selectionBehavior then
        call(browse.selectionBehavior.ClearSelections,browse.selectionBehavior)
    end
    local provider=CreateTreeDataProvider()
    local group,kindGroup,reselect
    for i,row in ipairs(ordered) do
        local kind=row.solo and LFGVanillaBrowseDividerType.CategorySolo or LFGVanillaBrowseDividerType.CategoryGroup
        if kindGroup~=kind then group=provider:Insert({dividerType=kind});kindGroup=kind end
        local element=group:Insert({index=i,resultID=row.id,category=kind})
        if hold and row.id==hold.id then reselect=element end
    end
    -- The native ScrollBox retains its factory, row artwork, scroll bar,
    -- selection behavior, row menus, native whisper and native invite.
    local transfer
    if hold then
        transfer={owner=owner,id=hold.id,new=reselect}
        local function sameOwner()
            return not transfer.ownerChanged and active and enabled() and panel==owner and hookBrowse==browse
                and owner.filterKey==key and owner.browseCategory==category and browse.results==native
                and browse.selectionBehavior==hold.selection and browse.ScrollBox==box and browse:IsVisible() and owner:IsShown()
        end
        local previous=listingTransfer
        listingTransfer=transfer
        local ok,err=pcall(function()
            -- Stock clear was already best-effort here. Still replace the provider
            -- if it throws, but do not turn an unconfirmed clear into a restore.
            if not pcall(hold.selection.ClearSelections,hold.selection) then transfer.interrupted=true end
            if sameOwner() and box:GetDataProvider()==hold.provider then
                box:SetDataProvider(provider,ScrollBoxConstants.RetainScrollPosition)
            end
        end)
        listingTransfer=previous
        if not ok then
            if not transfer.ownerChanged and panel==owner and owner.filterKey==key and owner.filteredProvider==hold.provider then
                owner.filterKey,owner.filteredProvider,owner.selectedListing=nil,nil,nil
            end
            error(err,0)
        end
        if not sameOwner() or box:GetDataProvider()~=provider then return end
    else
        browse.ScrollBox:SetDataProvider(provider,ScrollBoxConstants.RetainScrollPosition)
    end
    panel.filteredProvider=provider
    -- Only an immediately realized stock row can confirm the already-read
    -- current listing at the swap boundary. Later or obscured rows can wait
    -- for an ordinary player selection; no extra read or retry.
    if transfer and not transfer.interrupted and transfer.party==hold.party and active and enabled()
        and reselect and rawget(reselect,"dataProvider")==provider and panel==owner and hookBrowse==browse
        and panel.filterKey==key and panel.browseCategory==category and browse.results==native
        and hold.api==C_LFGList and hold.reader==C_LFGList.GetSearchResultInfo
        and browse.selectionBehavior==hold.selection and browse.ScrollBox==box
        and browse:IsVisible() and panel:IsShown() and hold.selection:HasSelection()==false then
        hold.selection:SelectElementData(reselect)
    end
end
local function refreshBrowse()
    if hookBrowse and hookBrowse:IsVisible() and not call(InCombatLockdown) then
        call(hookBrowse.UpdateResults,hookBrowse)
    end
end
local function requestRefresh(text)
    if not active or not enabled() then return end
    if refreshPending then refreshPending.text=text;return end
    local category=browseCategory(hookBrowse)
    if not category then return end
    local ticket={browse=hookBrowse,category=category,text=text}
    refreshPending=ticket
    local function run()
        if refreshPending~=ticket then return end
        refreshPending=nil
        if active and enabled() and hookBrowse==ticket.browse and hookBrowse:IsVisible()
            and browseCategory(hookBrowse)==ticket.category then
            query=ticket.text
            refreshBrowse()
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(.15,run) else run() end
end
local function requestResultUpdate(listingUpdate)
    if not active or not enabled() then return end
    if pendingResultUpdate then
        if not listingUpdate then pendingResultUpdate.listingUpdate=nil end
        return
    end
    local ticket={browse=hookBrowse,listingUpdate=listingUpdate,
        results=listingUpdate and hookBrowse.results,category=listingUpdate and panel.browseCategory,
        provider=listingUpdate and panel.filteredProvider}
    pendingResultUpdate=ticket
    local function run()
        if pendingResultUpdate~=ticket then return end
        pendingResultUpdate=nil
        if active and enabled() and hookBrowse==ticket.browse and hookBrowse:IsVisible() then
            local sameListingView=ticket.listingUpdate and panel and ticket.provider
                and ticket.provider==panel.filteredProvider and ticket.category==panel.browseCategory
                and ticket.results==hookBrowse.results
            redraw(hookBrowse,false,sameListingView)
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(.15,run) else run() end
end
local function menuSetup(b,options,get,set)
    b:SetupMenu(function(_,root)
        for _,r in ipairs(options()) do
            local value=r[1]
            root:CreateRadio(r[2],function()return get()==value end,function()set(value)end)
        end
    end)
end
local function makeControls(browse)
    local f=CreateFrame("Frame",nil,browse)
    f:SetHeight(26)
    f:SetPoint("TOPLEFT",browse,"TOPLEFT",16,-84)
    f:SetPoint("TOPRIGHT",browse,"TOPRIGHT",-16,-84)
    f:SetFrameLevel(browse.ScrollBox:GetFrameLevel()+4)
    f:Hide()
    local function dropdown(w,x)
        local b=CreateFrame("DropdownButton",nil,f,"WowStyle1DropdownTemplate")
        b:SetScale(HEADER_SCALE);b:SetWidth(w);b:SetPoint("LEFT",f,"LEFT",x,0)
        return b
    end
    local search=CreateFrame("EditBox",nil,f,"SearchBoxTemplate")
    search:SetScale(HEADER_SCALE);search:SetHeight(20)
    search:SetAutoFocus(false);search:SetMaxLetters(80)
    if search.Instructions then search.Instructions:SetText("Search") end
    search:HookScript("OnTextChanged",function(self)
        if not searchReset and active and enabled() and panel==f then requestRefresh(self:GetText()) end
    end)
    search:HookScript("OnEnterPressed",function(self)self:ClearFocus()end)
    f.role=dropdown(100,0);f.class=dropdown(114,106)
    local function showRaidFilterHelp(self)
        if f.raid and GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Raid role and class filters use the solo player or listing leader, not the raid roster.")
            GameTooltip:Show()
        end
    end
    local function hideRaidFilterHelp()
        if f.raid and GameTooltip then GameTooltip:Hide() end
    end
    for _,control in ipairs({f.role,f.class}) do
        control:HookScript("OnEnter",showRaidFilterHelp)
        control:HookScript("OnLeave",hideRaidFilterHelp)
    end
    local zone=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    zone:SetScale(HEADER_SCALE);zone:SetSize(20,20)
    if browse.RefreshButton then zone:SetPoint("LEFT",browse.RefreshButton,"RIGHT",4,0)
    else zone:SetPoint("TOPRIGHT",browse,"TOPRIGHT",-56,-45) end
    search:SetPoint("LEFT",f.class,"RIGHT",8,0)
    search:SetPoint("RIGHT",f,"RIGHT",-2,0)
    local label=zone:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("LEFT",zone,"RIGHT",1,0);label:SetText("In Zone")
    zone:SetHitRectInsets(0,-42,0,0)
    zone:SetChecked(inZone)
    zone:SetScript("OnClick",function(self) inZone=not not self:GetChecked();refreshBrowse() end)
    zone:SetScript("OnEnter",function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Only show listings whose reported location is in your zone.")
            GameTooltip:Show()
        end
    end)
    zone:SetScript("OnLeave",function()if GameTooltip then GameTooltip:Hide()end end)
    f.zone=zone
    f.search=search
    local totalsBacking=f:CreateTexture(nil,"BACKGROUND")
    totalsBacking:SetPoint("TOPLEFT",browse,"TOPLEFT",9,-112)
    totalsBacking:SetPoint("BOTTOMRIGHT",browse,"TOPRIGHT",-9,-150)
    totalsBacking:SetColorTexture(.073,.051,.032,1)
    f.totalsBacking=totalsBacking
    f.totals={}
    for i,spec in ipairs(roleTotals) do
        local key,label=spec[1],spec[2]
        local button=CreateFrame("Button",nil,f)
        button:SetScale(HEADER_SCALE);button:SetSize(108,20)
        button:SetPoint("TOP",f,"TOP",(i-2)*112,-28)
        local icon=button:CreateTexture(nil,"ARTWORK")
        icon:SetSize(19,19);icon:SetPoint("LEFT",button,"LEFT",5,0);icon:SetAtlas(spec[3],false)
        local caption=button:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        caption:SetPoint("LEFT",icon,"RIGHT",5,0)
        button:SetFontString(caption)
        function button:SetNQTSelected(selected)
            self.nqtSelected=selected
            if selected then caption:SetTextColor(1,.80,.37)
            else caption:SetTextColor(.96,.92,.84) end
        end
        button:SetScript("OnEnter",function(self)caption:SetTextColor(1,1,1);showRaidFilterHelp(self)end)
        button:SetScript("OnLeave",function(self)self:SetNQTSelected(self.nqtSelected);hideRaidFilterHelp()end)
        button:SetNQTSelected(false)
        button:SetText(label .. ": --")
        button:SetScript("OnClick",function()
            role=role==key and "ALL" or key
            refreshBrowse()
        end)
        f.totals[key]=button
    end
    menuSetup(f.role,function()return roles end,function()return role end,function(k)role=k;refreshBrowse()end)
    menuSetup(f.class,function()
        local options={}
        for _,k in ipairs(f.allowed or {"ALL"}) do
            options[#options+1]={k,k=="ALL" and "All classes" or className(k)}
        end
        return options
    end,function()return class end,function(k)class=k;refreshBrowse()end)
    f.empty=browse:CreateFontString(nil,"OVERLAY","GameFontDisable")
    f.empty:SetPoint("TOP",browse.ScrollBox,"TOP",0,-24)
    f.empty:SetText("No solo players match these filters.");f.empty:Hide()
    f.ready=CreateFrame("Button",nil,browse,"UIPanelButtonTemplate")
    f.ready:SetPoint("LEFT",browse.SendMessageButton,"RIGHT",4,0)
    f.ready:SetSize(96,browse.SendMessageButton:GetHeight());f.ready:SetText("Ask to join");f.ready:Hide()
    f.feedback=browse:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f.feedback:SetPoint("BOTTOM",f.ready,"TOP",0,4);f.feedback:Hide()
    local feedbackTicket
    f.ready:SetScript("OnClick",function()
        local _,why=sendReady(readyRow(browse))
        local ticket={}
        feedbackTicket=ticket
        f.feedback:SetText(why);f.feedback:Show()
        if C_Timer and C_Timer.After then
            C_Timer.After(3,function()
                if feedbackTicket~=ticket then return end
                feedbackTicket=nil
                f.feedback:Hide()
            end)
        end
    end)
    f.ready:SetScript("OnEnter",function(self)
        local row=readyRow(browse)
        if GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(row and ("Send a ready-check whisper for "..row.destination.name..".")
                or (f.raid and "Select a solo player with one matching raid." or "Select a solo player with one matching dungeon."))
            GameTooltip:Show()
        end
    end)
    f.ready:SetScript("OnLeave",function()if GameTooltip then GameTooltip:Hide()end end)
    if f.ready.SetMotionScriptsWhileDisabled then f.ready:SetMotionScriptsWhileDisabled(true) end
    f:SetScript("OnHide",function()
        feedbackTicket=nil
        search:ClearFocus();f.feedback:Hide()
    end)
    return f
end
-- NQT owns the window and its content layout. WoW's original fixed root
-- stays in place as an invisible controller. Move only its visual pages,
-- tabs, and portrait into the replacement so its look and actions stay native.
local host, layoutStock, previousLayout, layoutPending
local function layoutAllowed(stock)
    return stock and call(InCombatLockdown)~=true
        and call(stock.IsForbidden,stock)~=true and call(stock.IsProtected,stock)~=true
end
local function numeric(v)
    return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge
end
local categoryBars=setmetatable({},{__mode="k"})
local function fitCategoryBars(view,windowWidth)
    local entries=view and view.CategoryButtons
    if not previousLayout or type(entries)~="table" or not numeric(windowWidth) or windowWidth<100 then return end
    local width=windowWidth-48
    for _,button in ipairs(entries) do
        if layoutAllowed(button) and type(button.SetWidth)=="function" then
            local saved=categoryBars[button]
            if not saved then
                local original=call(button.GetWidth,button)
                if numeric(original) and original>0 then
                    saved={width=original,regions={}}
                    local seen={}
                    for _,region in pairs({button.Cover,button.HighlightTexture,call(button.GetPushedTexture,button)}) do
                        if (type(region)=="table" or type(region)=="userdata") and not seen[region] then
                            seen[region]=true
                            local w=call(region.GetWidth,region)
                            if numeric(w) and w>0 and type(region.SetWidth)=="function" then
                                saved.regions[#saved.regions+1]={art=region,width=w}
                            end
                        end
                    end
                    categoryBars[button]=saved
                end
            end
            if saved then
                button:SetWidth(width)
                for _,region in ipairs(saved.regions) do
                    region.art:SetWidth(math.max(1,width+region.width-saved.width))
                end
            end
        end
    end
end
local function restoreCategoryBars()
    for button,saved in pairs(categoryBars) do
        button:SetWidth(saved.width)
        for _,region in ipairs(saved.regions) do region.art:SetWidth(region.width) end
        categoryBars[button]=nil
    end
end
local function makeHost()
    local shell=CreateFrame("Frame","NQTDungeonFinderWindow",UIParent)
    shell.sizing,shell.moving=false,false
    shell:Hide();shell:SetResizable(true);shell:SetMovable(true);shell:SetClampedToScreen(true)
    -- Native page artwork stays on top; the backing hides the world without
    -- altering any player's nameplate settings or visibility outside the pane.
    local backing=shell:CreateTexture(nil,"BACKGROUND")
    backing:SetPoint("TOPLEFT",shell,"TOPLEFT",3,-3)
    backing:SetPoint("BOTTOMRIGHT",shell,"BOTTOMRIGHT",-3,3)
    backing:SetColorTexture(.034,.028,.021,1)
    shell.backing=backing
    shell:SetScript("OnSizeChanged",function(_,width)
        local listing=LFGListingFrame
        if listing then fitCategoryBars(listing.CategoryView,width) end
    end)
    local grip=CreateFrame("Button",nil,shell)
    grip:SetSize(18,18);grip:SetPoint("BOTTOMRIGHT",-3,4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:RegisterForDrag("LeftButton")
    local function stop()
        if not shell.sizing and not shell.moving then return end
        shell.sizing=false;shell.moving=false;shell:StopMovingOrSizing()
        if AT.db then
            local prefs=type(AT.db.dungeonFinderWindow)=="table" and AT.db.dungeonFinderWindow or {}
            prefs.w,prefs.h=shell:GetWidth(),shell:GetHeight()
            local x,y=shell:GetLeft(),shell:GetTop()
            if numeric(x) and numeric(y) then prefs.x,prefs.y=x,y end
            AT.db.dungeonFinderWindow=prefs
        end
    end
    grip:SetScript("OnDragStart",function()
        if enabled() and previousLayout and layoutAllowed(layoutStock) and not shell.moving then shell.sizing=true;shell:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnDragStop",stop)
    grip:SetScript("OnMouseUp",stop)
    grip:SetScript("OnHide",stop)
    grip:SetScript("OnEnter",function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOPLEFT");GameTooltip:SetText("Drag to resize Group Finder");GameTooltip:Show()
        end
    end)
    grip:SetScript("OnLeave",function()if GameTooltip then GameTooltip:Hide()end end)
    -- The close button belongs to this chassis, not to the hidden controller.
    local close=CreateFrame("Button",nil,shell,"UIPanelCloseButtonDefaultAnchors")
    close:SetScript("OnClick",function()
        if layoutStock and type(HideUIPanel)=="function" then HideUIPanel(layoutStock) end
    end)
    -- Keep the portrait and close button outside the title's drag area.
    local titleDrag=CreateFrame("Button",nil,shell)
    titleDrag:SetPoint("TOPLEFT",shell,"TOPLEFT",60,-5)
    titleDrag:SetPoint("BOTTOMRIGHT",shell,"TOPRIGHT",-36,-25)
    titleDrag:RegisterForDrag("LeftButton")
    titleDrag:SetScript("OnDragStart",function()
        if enabled() and previousLayout and layoutAllowed(layoutStock) and not shell.sizing then
            shell.moving=true;shell:StartMoving()
        end
    end)
    titleDrag:SetScript("OnDragStop",stop)
    titleDrag:SetScript("OnMouseUp",stop)
    titleDrag:SetScript("OnHide",stop)
    shell.grip,shell.stop,shell.close,shell.titleDrag=grip,stop,close,titleDrag
    return shell
end
local function getPartLayout(part)
    local points={}
    for i=1,part:GetNumPoints() do points[i]={part:GetPoint(i)} end
    return {part=part,parent=part:GetParent(),points=points}
end
local function putPart(entry,parent,from)
    local part=entry.part
    part:SetParent(parent)
    part:ClearAllPoints()
    if from and entry.page then
        part:SetPoint("TOPLEFT",parent,"TOPLEFT",0,0)
        part:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",0,0)
    else
        for _,p in ipairs(entry.points) do
            part:SetPoint(p[1],from and (p[2]==from and parent or p[2]) or p[2],p[3],p[4],p[5])
        end
    end
end
local function stopHostControls()
    if previousLayout then host.grip:Hide();host.titleDrag:Hide();host.stop() end
end
local function restoreHost()
    local stock=layoutStock
    if not previousLayout then return end
    stopHostControls()
    if not layoutAllowed(stock) then return end
    local saved=previousLayout;previousLayout=nil
    restoreCategoryBars()
    for i=#saved.parts,1,-1 do
        local part=saved.parts[i]
        pcall(putPart,part,part.parent)
    end
    if saved.alpha then stock:SetAlpha(saved.alpha) end
    if saved.mouse~=nil then stock:EnableMouse(saved.mouse) end
    host:Hide()
end
local function hostFinder(stock)
    if not enabled() or not layoutAllowed(stock) or not stock:IsShown() or layoutStock~=stock then return end
    if previousLayout then return end
    local left,top,w,h=stock:GetLeft(),stock:GetTop(),stock:GetWidth(),stock:GetHeight()
    local uiWidth,uiHeight=UIParent:GetWidth(),UIParent:GetHeight()
    local stockScale,uiScale=stock:GetEffectiveScale(),UIParent:GetEffectiveScale()
    if not numeric(left) or not numeric(top) or not numeric(w) or not numeric(h) or w<250 or h<250
        or not numeric(uiScale) or uiScale<=0 or not numeric(stockScale)
        or not numeric(uiWidth) or not numeric(uiHeight) then return end
    if math.abs(stockScale/uiScale-1)>.001 then return end
    local parts,seen={},{}
    local function register(part,page)
        if not part or seen[part] or not layoutAllowed(part) or part:GetParent()~=stock then return end
        local meta=getPartLayout(part);meta.page=page
        parts[#parts+1]=meta;seen[part]=true
        return true
    end
    if not register(LFGBrowseFrame,true) then return end
    if LFGListingFrame and not register(LFGListingFrame,true) then return end
    if LFGWhoListFrame and not register(LFGWhoListFrame,true) then return end
    for _,part in pairs({LFGParentFramePortrait,stock.Tab1,stock.Tab2,stock.Tab3,
        stock.ListingTab,stock.BrowsingTab,stock.WhoListingTab}) do
        if part and not register(part,false) then return end
    end
    host=host or makeHost()
    -- Reserve space for the 120% native toolbar and In Zone at minimum width.
    local minW=math.max(w,math.min(596,uiWidth-48))
    local maxW=math.max(minW,math.min(1000,uiWidth-86))
    local maxH=math.max(h,math.min(1050,uiHeight-38))
    if not host.SetResizeBounds then return end
    host:SetResizeBounds(minW,h,maxW,maxH)
    local prefs=AT.db.dungeonFinderWindow
    local wantedW=type(prefs)=="table" and prefs.w
    local wantedH=type(prefs)=="table" and prefs.h
    local nextW=numeric(wantedW) and math.max(minW,math.min(wantedW,maxW)) or minW
    local nextH=numeric(wantedH) and math.max(h,math.min(wantedH,maxH)) or h
    local x=type(prefs)=="table" and prefs.x
    local y=type(prefs)=="table" and prefs.y
    host:ClearAllPoints()
    host:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",
        math.max(0,math.min(numeric(x) and x or left,uiWidth-nextW-46)),
        math.min(uiHeight,math.max(numeric(y) and y or top,nextH+4)))
    host:SetSize(nextW,nextH)
    local strata=call(stock.GetFrameStrata,stock)
    local aboveWorld={HIGH=true,DIALOG=true,FULLSCREEN=true,FULLSCREEN_DIALOG=true,TOOLTIP=true}
    host:SetFrameStrata(aboveWorld[strata] and strata or "HIGH")
    host:SetFrameLevel(call(stock.GetFrameLevel,stock) or 1)
    host:Show()
    previousLayout={parts=parts,alpha=call(stock.GetAlpha,stock),mouse=call(stock.IsMouseEnabled,stock)}
    local ok=pcall(function()
        for _,entry in ipairs(parts) do putPart(entry,host,stock) end
        stock:SetAlpha(0);stock:EnableMouse(false)
        host.grip:SetFrameLevel(host:GetFrameLevel()+30)
        host.close:SetFrameLevel(host:GetFrameLevel()+30)
        host.titleDrag:SetFrameLevel(host:GetFrameLevel()+29)
        host.titleDrag:Show()
        host.grip:Show()
        if LFGListingFrame then fitCategoryBars(LFGListingFrame.CategoryView,host:GetWidth()) end
    end)
    if not ok then restoreHost() end
end
local function scheduleHost(stock)
    if not active or not enabled() or layoutPending then return end
    local ticket={}
    layoutPending=ticket
    local function run()
        if layoutPending~=ticket then return end
        layoutPending=nil
        if active and enabled() and stock==layoutStock then hostFinder(stock) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0,run) else run() end
end
local homeTabs={browser=2,listing=1,who=3}
local homeCategoryNames={
    dungeons={dungeons=true,dungeon=true},
    quests={["quests zones"]=true,["quests and zones"]=true,["questing zones"]=true,["questing and zones"]=true,questing=true},
    battlegrounds={battlegrounds=true,battleground=true},
    custom={custom=true},
}
local function homeTab()
    if enabled() and AT.db.dungeonFinderHomeEnabled==true then
        return homeTabs[AT.db.dungeonFinderHomeTab] or 2
    end
end
local function homeCategory()
    local key=AT.db.dungeonFinderHomeCategory
    local accepted=homeCategoryNames[key] or homeCategoryNames.dungeons
    local ids=call(C_LFGList.GetAvailableCategories)
    if type(ids)~="table" then return end
    local fallback
    for _,id in ipairs(ids) do
        if public(id) and type(id)=="number" then
            local info=call(C_LFGList.GetLfgCategoryInfo,id)
            local name=zoneName(field(info,"name")):gsub("%s*&%s*"," "):gsub("%s+"," ")
            if accepted[name] then return id end
            if id==2 then fallback=id end
        end
    end
    if accepted==homeCategoryNames.dungeons then return fallback end
end
local function applyHomeCategory()
    local browse=LFGBrowseFrame
    local drop=browse and browse.CategoryDropdown
    local id=homeCategory()
    if not id or not drop or type(drop.SetValue)~="function"
        or type(LFGBrowseCategoryButton_OnClick)~="function" then return end
    local activities=nativeActivityIDs(browse)
    if call(drop.GetValue,drop)==id and (not activities or #activities==0)
        and (browse.searching or ((browse.totalResults or 0)>0 and not browse.searchFailed)) then return end
    drop:SetValue(id)
    LFGBrowseCategoryButton_OnClick()
end
local function showHome(stock,tab)
    if not tab or not stock or not stock:IsShown() or not layoutAllowed(stock) then return end
    if stock.selectedTab~=tab then call(LFGVanilla_ShowFrame,tab) end
    if tab==2 then applyHomeCategory() end
end
local function connectHost(stock)
    if layoutStock==stock then return end
    layoutStock=stock
    local opening
    stock:HookScript("OnShow",function(self)
        if enabled() then scheduleHost(self) end
        if homeTab() then
            local token={}
            opening=token
            if C_Timer and C_Timer.After then
                C_Timer.After(0,function() if opening==token then opening=nil end end)
            end
        end
    end)
    stock:HookScript("OnHide",function(self)
        opening=nil
        if active and self==layoutStock then restoreHost() end
    end)
    -- Native keyboard and micro-button toggles finish before applying the
    -- default. Direct tab clicks and explicit ShowFrame deep links retain
    -- their requested destination.
    if type(LFGVanilla_ToggleFrame)=="function" then
        hooksecurefunc("LFGVanilla_ToggleFrame",function()
            if not opening then return end
            opening=nil
            showHome(stock,homeTab())
        end)
    end
    if type(LFGVanilla_ShowFrame)=="function" then
        hooksecurefunc("LFGVanilla_ShowFrame",function()
            if enabled() and stock==layoutStock then scheduleHost(stock) end
        end)
    end
    if stock:IsShown() then scheduleHost(stock) end
end

local function bind()
    local parent,browse=LFGParentFrame,LFGBrowseFrame
    if not enabled() or not parent or not browse or not supported() or not hooksecurefunc
        or not CreateTreeDataProvider or not LFGVanillaBrowseDividerType or not ScrollBoxConstants
        or not browse.ScrollBox or not browse.SendMessageButton or not browse.GroupInviteButton
        or call(InCombatLockdown)==true or call(parent.IsForbidden,parent)==true or call(browse.IsForbidden,browse)==true then return end
    connectHost(parent)
    if hookBrowse==browse then return end
    if type(LFGListingCategorySelection_UpdateCategoryButtons)=="function" then
        hooksecurefunc("LFGListingCategorySelection_UpdateCategoryButtons",function(view)
            if active and enabled() and host and LFGListingFrame and view==LFGListingFrame.CategoryView then
                fitCategoryBars(view,host:GetWidth())
            end
        end)
    end
    hookBrowse=browse
    panel=makeControls(browse);panel.extent=false
    applyDensity(browse,true)
    if type(LFGBrowseSearchEntry_SetSelection)=="function" then
        hooksecurefunc("LFGBrowseSearchEntry_SetSelection",function(row,selected)
            if active and enabled() then selectRowOutline(row,selected) end
        end)
    end
    if type(LFGBrowseSearchEntry_Update)=="function" then
        hooksecurefunc("LFGBrowseSearchEntry_Update",function(row)
            if not active or not enabled() then return end
            local listing=public(row.resultID) and type(row.resultID)=="number"
            if listing and enabled() then
                guardListingHover(row)
                if not row:IsShown() then hideListingTooltip(row) end
            end
            if listing and panel and panel.extent and enabled() then adjustRow(row,true)
            elseif compactRows[row] then adjustRow(row,false) end
            decorateDungeonRow(row)
        end)
    end
    if browse.ScrollBar and browse.ScrollBar.HookScript then
        local function afterScrollbar()
            if not active or not enabled() or hookBrowse~=browse or headerPending then return end
            local ticket={}
            headerPending=ticket
            local function run()
                if headerPending~=ticket then return end
                headerPending=nil
                if active and enabled() and hookBrowse==browse and browse:IsVisible() then
                    layoutHeader(browse,browseCategory(browse)~=nil)
                end
            end
            if C_Timer and C_Timer.After then C_Timer.After(0,run) else run() end
        end
        browse.ScrollBar:HookScript("OnShow",afterScrollbar)
        browse.ScrollBar:HookScript("OnHide",afterScrollbar)
    end
    hooksecurefunc(browse,"UpdateResults",function(self)
        if hookBrowse~=self or not panel then return end
        if active and enabled() then redraw(self,true)
        elseif restorePending then panel.filterKey,panel.filteredProvider=nil,nil end -- Stock already replaced our list.
    end)
    hooksecurefunc(browse,"UpdateButtonState",function(self)
        if active and enabled() and hookBrowse==self and panel then updateButtons(self,true) end
    end)
    browse:HookScript("OnHide",function()
        if active and hookBrowse==browse and panel then
            if listingTransfer and listingTransfer.owner==panel then listingTransfer.ownerChanged=true end
            panel.selectedListing=nil
            if pendingResultUpdate then pendingResultUpdate.listingUpdate=nil end
            panel:Hide();panel.ready:Hide();panel.empty:Hide()
        end
    end)
end
function AT.OpenDungeonFinderTools()
    if not enabled() then AT.Say("Enable Dungeon Finder Tools in NQT Settings first.");return end
    if not LFGParentFrame and C_AddOns then call(C_AddOns.LoadAddOn,"Blizzard_GroupFinder_VanillaStyle") end
    bind()
    if not hookBrowse or type(LFGVanilla_ShowFrame)~="function" then
        AT.Say("WoW Forever's Group Finder is unavailable right now.");return
    end
    local wasShown=LFGParentFrame:IsShown()
    local preferred=homeTab()
    if wasShown and preferred then return end
    local tab=preferred or LFGPARENT_BROWSING_TAB_INDEX or 2
    call(LFGVanilla_ShowFrame,tab)
    if not wasShown and homeTab()==2 then showHome(LFGParentFrame,tab) end
    if tab==2 then refreshBrowse() end
end
local events={"ADDON_LOADED","LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "PLAYER_REGEN_ENABLED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","PLAYER_ENTERING_WORLD"}
local onFinderEvent
local function watchFinder(mode)
    if watchMode==mode then return end
    if watch and watchMode then
        for _,event in ipairs(events) do watch:UnregisterEvent(event) end
    end
    watchMode=mode
    if not mode then if watch then watch:SetScript("OnEvent",nil) end;return end
    watch=watch or CreateFrame("Frame")
    watch:SetScript("OnEvent",onFinderEvent)
    if mode=="restore" then
        watch:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        for _,event in ipairs(events) do pcall(watch.RegisterEvent,watch,event) end
    end
end

local function settleDisabled()
    if not restorePending then return end
    if call(InCombatLockdown)~=false or (previousLayout and not layoutAllowed(layoutStock))
        or (panel and hookBrowse and not layoutAllowed(hookBrowse)) then
        watchFinder("restore")
        return
    end
    restoreHost()
    if panel and hookBrowse then
        local box=hookBrowse.ScrollBox
        local owner=panel.filteredProvider
        local restoreResults=type(owner)=="table" and box and call(box.GetDataProvider,box)==owner
        panel.filterKey,panel.filteredProvider=nil,nil
        applyDensity(hookBrowse,false)
        layoutHeader(hookBrowse,false)
        scaleStockHeader(hookBrowse,false)
        for row,data in pairs(rowOutlines) do restoreRowOutline(row,data) end
        for row,state in pairs(rowLocations) do clearRowLocation(row,state,true) end
        resetListingHover()
        panel:Hide();panel.ready:Hide();panel.empty:Hide();panel.feedback:Hide()
        -- If native already owns the current list, don't rebuild it and erase
        -- a valid stock selection merely because the addon was switched off.
        if restoreResults then refreshBrowse() end
    end
    restorePending=nil
    watchFinder(nil)
end

local function showResumedFinder()
    if call(InCombatLockdown)~=false then return false end
    if previousLayout and layoutAllowed(layoutStock) and layoutStock:IsShown() then
        host.grip:Show();host.titleDrag:Show()
    end
    if panel and hookBrowse then
        if panel.search:GetText()~=query then
            searchReset=true
            panel.search:SetText(query) -- keep applied text, not an abandoned timed edit
            searchReset=nil
        end
        applyDensity(hookBrowse,true)
        if hookBrowse:IsVisible() then
            local box=hookBrowse.ScrollBox
            -- Preserve selection when a stock provider already exists. If
            -- Blizzard explicitly reports no provider, initialize its view normally.
            if box and call(box.HasDataProvider,box)==false and not selectedID(hookBrowse) then
                refreshBrowse()
            else
                redraw(hookBrowse,false)
            end
        end
    end
    return true
end

onFinderEvent=function(_,event,addon)
    if not active or not enabled() then
        if event=="PLAYER_REGEN_ENABLED" and restorePending then settleDisabled() end
        return
    end
    if event=="ADDON_LOADED" then
        if addon=="Blizzard_GroupFinder_VanillaStyle" then bind() end
    elseif event=="PLAYER_REGEN_ENABLED" then
        if previousLayout and not layoutStock:IsShown() then restoreHost() end
        if not panel then bind() end
        if layoutStock and layoutStock:IsShown() then scheduleHost(layoutStock) end
        if resumePending then resumePending=not showResumedFinder()
        elseif hookBrowse and panel and hookBrowse:IsVisible() then refreshBrowse() end
    elseif hookBrowse and panel and hookBrowse:IsVisible() then
        if (event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED" or event=="PLAYER_ENTERING_WORLD") and inZone then requestResultUpdate()
        elseif event=="LFG_LIST_SEARCH_RESULT_UPDATED" and panel:IsShown() then
            if listingTransfer then listingTransfer.interrupted=true end
            requestResultUpdate(true)
        else updateButtons(hookBrowse) end
    end
end

function AT.RefreshDungeonFinderTools()
    local before=active
    active=not not enabled()
    if not active then
        if panel then panel.selectedListing=nil end
        if listingTransfer then listingTransfer.ownerChanged=true end
        if before then
            -- Retire only this feature's current asynchronous work. Legacy
            -- After callbacks can still be delivered but no longer own a lease.
            refreshPending,pendingResultUpdate,layoutPending,headerPending,resumePending=nil,nil,nil,nil,nil
            if panel or previousLayout then
                restorePending=true
                if call(InCombatLockdown)~=false then stopHostControls() end
            end
        end
        if restorePending then settleDisabled() else watchFinder(nil) end
        return
    end
    restorePending=nil
    watchFinder("active")
    bind()
    if not before and layoutStock then scheduleHost(layoutStock) end
    if not before then resumePending=not showResumedFinder()
    elseif panel and hookBrowse and call(InCombatLockdown)==false then applyDensity(hookBrowse,true) end
end
function AT.InitDungeonFinderTools()
    if initialized then return end
    initialized=true
    if SlashCmdList then
        SLASH_NQTLFGZONE1="/nqtlfgzone"
        SlashCmdList.NQTLFGZONE=function()
            if not enabled() then AT.Say("Enable Dungeon Finder Tools first.");return end
            local stats=shownZoneReport()
            local names={}
            for name,n in pairs(stats.names) do names[#names+1]=name.." ("..n..")" end
            table.sort(names)
            while #names>10 do table.remove(names) end
            AT.Say(("Group Finder in %s: %d local, %d elsewhere, %d without a location."):format(
                clean(call(GetRealZoneText),180) or clean(call(GetZoneText),180) or "unknown zone",stats.same,stats.other,stats.missing))
            if #names>0 then AT.Say("Reported areas: "..table.concat(names,", ")) end
        end
    end
    AT.RefreshDungeonFinderTools()
end
