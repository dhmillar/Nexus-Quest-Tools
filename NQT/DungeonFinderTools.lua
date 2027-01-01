local _, AT = ...
-- Forever's VanillaStyle finder owns the search and the listing lifecycle.
-- Read its available results; explicit user-click actions only, no independent queue or background invites/chat.
local roles={{"ALL","All roles"},{"TANK","Tank"},{"HEALER","Healer"},{"DAMAGER","DPS"}}
local roleTotals={
    {"TANK","Tanks","groupfinder-icon-role-large-tank"},
    {"DAMAGER","DPS","groupfinder-icon-role-large-dps"},
    {"HEALER","Healers","groupfinder-icon-role-large-heal"},
}
local classes={"DRUID","HUNTER","MAGE","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}
local tanks={DRUID=true,PALADIN=true,WARRIOR=true}
local healers={DRUID=true,PALADIN=true,PRIEST=true,SHAMAN=true}
local role,class,query="ALL","ALL",""
local panel,watch,initialized
local inZone=false
local contacted={}
local function public(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and public(a) and public(b) then return a,b end
end
local function accepted(fn,...)
    if not public(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and public(result) and result~=false
end
local function method(frame,key)
    if not public(frame) or frame==nil then return end
    return call(function()return frame[key]end)
end
local function observed(frame,key,...)
    return call(method(frame,key),frame,...)
end
local function ownFrame(frame)
    return frame~=nil and observed(frame,"IsForbidden")==false and observed(frame,"GetParent")==UIParent
end
local function writable(frame)
    return ownFrame(frame) and observed(frame,"CanChangeProtectedState")==true
end
local function ownWrite(frame,key,...)
    return writable(frame) and accepted(method(frame,key),frame,...)
end
local function shown(frame)return ownFrame(frame) and observed(frame,"IsShown")==true end
local function showOwn(frame)
    return shown(frame) or (ownWrite(frame,"Show") and shown(frame))
end
local function hideOwn(frame)
    return ownFrame(frame) and (observed(frame,"IsShown")==false or
        ownWrite(frame,"Hide") and observed(frame,"IsShown")==false)
end
local function finite(value)return type(value)=="number" and value==value and value>-math.huge and value<math.huge end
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
    return call(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)~=false
end
-- Stock Forever Browse initializes both flags to ordinary booleans and
-- explicitly sets false on a successful current search. Nil/restricted
-- values are not evidence that the displayed result packet is actionable.
local function nativeSearchState(browse)
    if not browse then return "pending" end
    local searching,failed=browse.searching,browse.searchFailed
    if not public(searching) or type(searching)~="boolean"
        or not public(failed) or type(failed)~="boolean" or searching then return "pending" end
    return failed and "failed" or "readable"
end
-- The Forever category menu is native data, not the Retail list of category
-- numbers. Keep the existing Dungeon contract, and recognize a native Raid
-- label without assuming its numeric ID. One lookup per typed source/category.
local lastBrowseCategory
local function browseCategory(browse)
    local drop=browse and browse.CategoryDropdown
    local id=drop and call(drop.GetValue,drop)
    if id==2 then return 2,false,"supported" end
    if type(id)~="number" or id<=0 or id%1~=0 then return nil,nil,"loading" end
    local api=C_LFGList
    local getter=api and api.GetLfgCategoryInfo
    if type(getter)~="function" then return nil,nil,"loading" end
    local memo=lastBrowseCategory
    local now=call(GetTime)
    -- A typed but obsolete category caption cannot suppress Raid forever.
    -- Revalidate the native category on the same bounded three-second
    -- lease as its results; loading still settles on the next native tick.
    local timed=type(now)=="number" and now==now and now<math.huge
    local expired=timed and (not memo or type(memo.at)~="number" or now<memo.at or now-memo.at>=3)
    if not (memo and memo.known and not expired and memo.id==id and rawequal(memo.drop,drop) and rawequal(memo.api,api)
        and rawequal(memo.getter,getter)) then
        local name=zoneName(field(call(getter,id),"name"))
        local raid=name~="" and (name=="raid" or name=="raids" or name==zoneName(RAID)
            or name==zoneName(RAIDS) or name==zoneName(LFG_TYPE_RAID))
        memo={id=id,drop=drop,api=api,getter=getter,raid=raid,known=name~="",at=timed and now or nil}
        lastBrowseCategory=memo
    end
    if memo.raid then return id,true,"supported" end
    return nil,nil,memo.known and "unsupported" or "loading"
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
                cache[id]=actualCategory==category and (not raid or field(info,"isPvpActivity")~=true)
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
-- Forever 1.60.1.71542's generated C_LFGList documentation specifies
-- optional direct leader and indexed member records of the same typed
-- LfgSearchResultPlayerInfo. 71619 native generated LFGListInfo and ChatInfo
-- docs (Gethe mirror 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac) retain those
-- contracts and explicitly mark both records SecretInChatMessagingLockdown.
-- Never infer a leader from member order.
local function raidGroupLeader(id,result,count,cache)
    local api=C_LFGList
    local get=api and api.GetSearchResultLeaderInfo
    local absent=type(get)~="function"
    local leaderName=clean(field(result,"leaderName"),100)
    if not absent then
        local ok,record=pcall(get,id)
        if not ok or not public(record) then return end
        if record~=nil then
            if field(record,"isLeader")~=true then return end
            local name=clean(field(record,"name"),100)
            if leaderName and name and name~=leaderName then return end
            return record
        end
    end
    -- Recovery is only for a normal absent direct packet on this known
    -- build and an exact, public grouped listing identity. Do not inspect
    -- more data to work around protected, errored or contradictory reads.
    local version,build=call(GetBuildInfo)
    local current=version=="1.60.1" and tonumber(build)==71619
    local chat=current and C_ChatInfo
    local check=chat and chat.InChatMessagingLockdown
    local function readable()
        -- Current API documents the security restriction. A missing,
        -- protected, errored, or newly changed read cannot authorize
        -- indexed recovery, even if the listing identity is public.
        return not current or (not absent and C_ChatInfo==chat and chat and chat.InChatMessagingLockdown==check
            and type(check)=="function" and call(check)==false)
    end
    if not readable() then return end
    local guid=clean(field(result,"partyGUID"),128)
    local ids=field(result,"activityIDs")
    if version~="1.60.1" or (tonumber(build)~=71542 and not current) or not (leaderName and guid
        and field(result,"searchResultID")==id and field(result,"hasSelf")==false
        and field(result,"isDelisted")==false and field(result,"censored")==false
        and type(count)=="number" and count>=2 and count<=40 and count%1==0
        and type(ids)=="table" and #ids>=1 and #ids<=96) then return end
    local activities={}
    for i=1,#ids do
        local activity=field(ids,i)
        if type(activity)~="number" or activity<=0 or activity%1~=0 then return end
        activities[i]=activity
    end
    local member=api.GetSearchResultPlayerInfo
    if type(member)~="function" then return end
    local function readMember(i)
        if not readable() then return end
        local ok,m=pcall(member,id,i)
        if not readable() or C_LFGList~=api or not ok or not public(m) or type(m)~="table"
            or not public(m.isLeader) or type(m.isLeader)~="boolean" then return end
        return m
    end
    local function exact(m)
        return field(m,"isLeader")==true and clean(field(m,"name"),100)==leaderName
            and public(m.isLeaver) and (m.isLeaver==nil or m.isLeaver==false)
    end
    local function sameActivities(current)
        if type(current)~="table" or #current~=#activities then return end
        for i=1,#activities do if field(current,i)~=activities[i] then return end end
        return true
    end
    local function finish(m,index)
        if not exact(m) or not readable() then return end
        -- A complete unique native leader record never crosses a reused
        -- result ID, changed party/leader/count, activity or listing state.
        local fresh=call(api.GetSearchResultInfo,id)
        if not readable() or C_LFGList~=api or field(fresh,"searchResultID")~=id or field(fresh,"partyGUID")~=guid
            or field(fresh,"leaderName")~=leaderName or field(fresh,"numMembers")~=count
            or field(fresh,"hasSelf")~=false or field(fresh,"isDelisted")~=false
            or field(fresh,"censored")~=false or not sameActivities(field(fresh,"activityIDs")) or not exact(m) then return end
        local nextHints=cache.nextRaidLeaderHints
        if nextHints then
            -- Only an index/identity witness is retained. Future snapshots
            -- must read the current leader class, roles and area afresh.
            nextHints[id]={guid=guid,name=leaderName,count=count,activities=activities,index=index}
        end
        return m
    end
    local hint=cache.raidLeaderHints and cache.raidLeaderHints[id]
    if hint and hint.guid==guid and hint.name==leaderName and hint.count==count
        and sameActivities(hint.activities) and hint.index>=1 and hint.index<=count then
        local budget=cache.raidLeaderHintBudget
        if budget==nil then budget=160 end
        if budget<1 then return end
        cache.raidLeaderHintBudget=budget-1
        local m=readMember(hint.index)
        if not m then return end
        if m.isLeader then
            if exact(m) then return finish(m,hint.index) end
            return
        end
        -- The previously verified index now describes a different member.
        -- A complete current scan may recover the moved exact leader.
    end
    local budget=cache.raidLeaderBudget
    if budget==nil then budget=160 end
    if budget<count then return end
    local matched,index
    for i=1,count do
        budget=budget-1
        cache.raidLeaderBudget=budget
        local m=readMember(i)
        if not m then return end
        if m.isLeader then
            if matched or not exact(m) then return end
            matched,index=m,i
        end
    end
    if matched then return finish(matched,index) end
end
-- Current native solo results may have a normally absent indexed packet
-- while the typed direct leader record is available. Recover display evidence
-- only after an exact public listing identity and fresh native confirmation.
-- A recovered-only row is display evidence, not contact/invite authority.
-- The typed solo APIs apply to both Dungeon and Raid Browse results.
local observedMemberField,displayMember,displayArea,missingSoloArea
local function currentSoloMember(id,result,zone)
    local api=C_LFGList
    local chat=C_ChatInfo
    local check=chat and chat.InChatMessagingLockdown
    local indexed=api.GetSearchResultPlayerInfo
    local direct=api.GetSearchResultLeaderInfo
    local resultGetter=api.GetSearchResultInfo
    local function readable()
        return C_LFGList==api and C_ChatInfo==chat and chat and chat.InChatMessagingLockdown==check
            and api.GetSearchResultPlayerInfo==indexed and api.GetSearchResultLeaderInfo==direct
            and api.GetSearchResultInfo==resultGetter and type(check)=="function" and call(check)==false
    end
    local startingReadable=readable()
    local ok,m=pcall(indexed,id,1)
    if not ok or not public(m) then return end
    if m~=nil then
        -- Preserve ordinary indexed evidence. Do not attempt an alternate
        -- source for opaque, errored, or contradictory packets.
        if type(m)~="table" then return end
        if zone and startingReadable and readable() then
            -- A normally absent indexed area alone warrants an exact
            -- verified direct leader read. Secret/refused or contradictory
            -- fields do not authorize any fallback or zone admission.
            local area,known=displayArea(m)
            local name=clean(field(result,"leaderName"),100)
            if name and known and not area and displayMember(m,name) then
                local recovered,contact=missingSoloArea(id,result,m,name)
                if recovered and contact and readable() then return m,contact end
            end
        end
        return m
    end
    if not startingReadable or not readable() or type(direct)~="function" then return end
    local name=clean(field(result,"leaderName"),100)
    local guid=clean(field(result,"partyGUID"),128)
    local ids=field(result,"activityIDs")
    if not (name and guid and field(result,"searchResultID")==id and field(result,"numMembers")==1
        and field(result,"hasSelf")==false and field(result,"isDelisted")==false and field(result,"censored")==false
        and type(ids)=="table" and #ids>=1 and #ids<=96) then return end
    local activities={}
    for i=1,#ids do
        local activity=field(ids,i)
        if type(activity)~="number" or activity<=0 or activity%1~=0 then return end
        activities[i]=activity
    end
    local leader=call(direct,id)
    if not readable() or field(leader,"isLeader")~=true or field(leader,"isLeaver")~=false
        or clean(field(leader,"name"),100)~=name then return end
    local fresh=call(resultGetter,id)
    local freshIDs=field(fresh,"activityIDs")
    if not readable() or field(fresh,"searchResultID")~=id or field(fresh,"partyGUID")~=guid
        or field(fresh,"leaderName")~=name or field(fresh,"numMembers")~=1 or field(fresh,"hasSelf")~=false
        or field(fresh,"isDelisted")~=false or field(fresh,"censored")~=false
        or type(freshIDs)~="table" or #freshIDs~=#activities then return end
    for i=1,#activities do if field(freshIDs,i)~=activities[i] then return end end
    if not readable() or field(leader,"isLeader")~=true or field(leader,"isLeaver")~=false
        or clean(field(leader,"name"),100)~=name then return end
    return leader,leader,true
end
-- Native 71619 LfgSearchResultPlayerInfo.name/areaName are nullable.
-- A current indexed sole member or explicit leader record identifies the
-- row without inventing a name/zone from class, activity or world data.
observedMemberField=function(record,key)
    if not public(record) or type(record)~="table" then return nil,false end
    local ok,value=pcall(function()return record[key]end)
    if ok and public(value) then return value,true end
    return nil,false
end
displayMember=function(record,name)
    local actual,known=observedMemberField(record,"name")
    local leader,leaderKnown=observedMemberField(record,"isLeader")
    local leaver,leaverKnown=observedMemberField(record,"isLeaver")
    return known and (actual==nil or clean(actual,100)==name)
        and leaderKnown and leader==true and leaverKnown and leaver==false
end
displayArea=function(record)
    local value,known=observedMemberField(record,"areaName")
    if not known then return nil,false end
    if value==nil or value=="" then return nil,true end
    local area=clean(value,180)
    return area,area~=nil
end
missingSoloArea=function(id,result,member,name)
    -- Only an ordinary absent area on the exactly current native sole
    -- player warrants one direct leader read. Do not substitute against
    -- a denied, opaque, mismatching, or no-longer-current listing.
    local version,build=call(GetBuildInfo)
    local api,chat=C_LFGList,C_ChatInfo
    if version~="1.60.1" or tonumber(build)~=71619 or not public(api) or type(api)~="table"
        or not public(chat) or type(chat)~="table" then return end
    local get,check,fresh=api.GetSearchResultLeaderInfo,chat.InChatMessagingLockdown,api.GetSearchResultInfo
    local function readable()
        return type(get)=="function" and public(get) and type(check)=="function" and public(check)
            and type(fresh)=="function" and public(fresh) and C_LFGList==api and C_ChatInfo==chat
            and api.GetSearchResultLeaderInfo==get and api.GetSearchResultInfo==fresh
            and chat.InChatMessagingLockdown==check and call(check)==false
    end
    if not readable() or not displayMember(member,name)
        or field(result,"searchResultID")~=id or clean(field(result,"leaderName"),100)~=name
        or field(result,"numMembers")~=1 or field(result,"hasSelf")~=false
        or field(result,"isDelisted")~=false or field(result,"censored")~=false then return end
    local guid=clean(field(result,"partyGUID"),128)
    local ids=field(result,"activityIDs")
    if not guid or type(ids)~="table" or #ids<1 or #ids>96 then return end
    local activities={}
    for i=1,#ids do
        local activity=field(ids,i)
        if type(activity)~="number" or activity<=0 or activity%1~=0 then return end
        activities[i]=activity
    end
    local leader=call(get,id)
    if not readable() or not displayMember(leader,name)
        or clean(field(leader,"name"),100)~=name then return end
    local area=displayArea(leader)
    if not area then return end
    local latest=call(fresh,id)
    local latestIDs=field(latest,"activityIDs")
    if not readable() or field(latest,"searchResultID")~=id or field(latest,"partyGUID")~=guid
        or field(latest,"leaderName")~=name or field(latest,"numMembers")~=1 or field(latest,"hasSelf")~=false
        or field(latest,"isDelisted")~=false or field(latest,"censored")~=false
        or type(latestIDs)~="table" or #latestIDs~=#activities then return end
    for i=1,#activities do if field(latestIDs,i)~=activities[i] then return end end
    -- The direct packet is still the same ordinary leader/area after
    -- the native result refresh. A stale/mutated record is not location.
    if not displayMember(leader,name) or clean(field(leader,"name"),100)~=name or displayArea(leader)~=area then return end
    return area,leader
end
local function candidate(id,cache,zone,includeGroups,category,raid,observeDungeonZone,displayFields)
    local result=call(C_LFGList.GetSearchResultInfo,id)
    local count=field(result,"numMembers")
    if type(count)~="number" or count<1 or (count~=1 and not includeGroups)
        or field(result,"hasSelf")~=false
        or field(result,"isDelisted")~=false or field(result,"censored")==true then return nil,result end
    local dungeons=raid and activityList(result,cache,category,true) or nil
    if raid and #dungeons==0 then return end
    -- One current-build receipt per existing result census, not one
    -- extra GetBuildInfo per Dungeon listing. Unknown build is not legacy.
    if count==1 and cache.soloBuild==nil then
        local version,build=call(GetBuildInfo)
        local n=tonumber(build)
        cache.soloBuild=version=="1.60.1" and finite(n) and n>0 and n%1==0 and n or false
    end
    local currentSolo=count==1 and cache.soloBuild==71619
    local legacySolo=count==1 and type(cache.soloBuild)=="number" and cache.soloBuild<71619
    local leader
    if raid and count>1 then leader=raidGroupLeader(id,result,count,cache)
    elseif count>1 or legacySolo and zone and not raid then leader=call(C_LFGList.GetSearchResultLeaderInfo,id) end
    local member,recoveredOnly
    if count==1 then
        if currentSolo then
            member,leader,recoveredOnly=currentSoloMember(id,result,zone)
            if not member then recoveredOnly=true end
        else
            local ok,indexed=pcall(C_LFGList.GetSearchResultPlayerInfo,id,1)
            if ok and public(indexed) then
                member=indexed
                if indexed==nil and legacySolo and not raid then member=leader;recoveredOnly=leader~=nil end
                if legacySolo and raid and zone and not clean(field(member,"areaName"),180) then
                    local contact=call(C_LFGList.GetSearchResultLeaderInfo,id)
                    if field(contact,"isLeader")==true then leader=contact end
                end
            else leader=nil;recoveredOnly=true end
        end
    else member=leader end
    if field(member,"isLeaver")==true then return end
    local name=clean(field(result,"leaderName"),100) or clean(field(member,"name"),100)
    local listingTitle=raid and clean(field(result,"name"),100)
    if not name and (not raid or count==1) then return end
    local area=listingArea(id,leader,member)
    if zone and currentSolo then
        if not displayMember(member,name) then return end
        local primary,known=displayArea(member)
        if not known then return end
        area=primary
        if not area and displayMember(leader,name) and clean(field(leader,"name"),100)==name then area=displayArea(leader) end
    end
    if zone and not areaMatches(zone,area) then return end
    local advertised=field(member,"lfgRoles")
    local choices={TANK=field(advertised,"tank")==true,HEALER=field(advertised,"healer")==true,DAMAGER=field(advertised,"dps")==true}
    local assigned=field(member,"assignedRole")
    -- Some clients expose the actual role but no declared-role flags.
    if not (choices.TANK or choices.HEALER or choices.DAMAGER) and type(assigned)=="string" and choices[assigned]~=nil then choices[assigned]=true end
    dungeons=dungeons or activityList(result,cache,category,raid,observeDungeonZone)
    if #dungeons==0 then return end
    -- Leave filter choices and zone admission identical. The row's visible
    -- role/location belong only to this native member or verified leader.
    local location,displayRoles
    if displayFields and name and not locked() and displayMember(member,name) then
        displayRoles=choices
        local readable
        location,readable=displayArea(member)
        if readable and not location then
            if leader~=member and displayMember(leader,name) and clean(field(leader,"name"),100)==name then
                location=displayArea(leader)
            elseif displayFields and count==1 and not zone and leader==nil then
                location=missingSoloArea(id,result,member,name)
            end
        end
    end
    local lvl,age=field(member,"level"),field(result,"age")
    -- Display remains read-only when an optional listing packet is cold.
    -- Explicit contact needs the exact native result and party identity,
    -- affirmative uncensored and current solo leader evidence.
    local contactGUID=not recoveredOnly and count==1 and field(result,"searchResultID")==id
        and field(result,"censored")==false and clean(field(result,"leaderName"),100)==name
        and field(member,"isLeader")==true and field(member,"isLeaver")==false
        and clean(field(result,"partyGUID"),128) or nil
    local listingGUID=field(result,"searchResultID")==id and field(result,"censored")==false
        and clean(field(result,"partyGUID"),128) or nil
    local inviteGUID
    if contactGUID and type(member)=="table" and public(member) then
        local ok,memberName=pcall(function()return member.name end)
        -- Native member name is nullable; the exact solo result's leaderName
        -- remains authoritative. A secret/refused or contradictory name is not.
        if ok and public(memberName) and (memberName==nil or clean(memberName,100)==name) then inviteGUID=contactGUID end
    end
    return {id=id,name=name or listingTitle or "",title=listingTitle,category=category or 2,solo=count==1,recoveredOnly=recoveredOnly,contactGUID=contactGUID,listingGUID=listingGUID,inviteGUID=inviteGUID,
        class=clean(field(member,"classFilename"),24) or "UNKNOWN",
        level=type(lvl)=="number" and lvl>=1 and lvl<=1000 and lvl or nil,
        age=type(age)=="number" and age>=0 and age or math.huge, roles=choices,
        displayRoles=displayRoles,location=location,dungeons=dungeons},result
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
local function finderEvidence(onlyZone,category,raid,leaderHints)
    category=category or 2
    local cache={}
    if raid and leaderHints then cache.raidLeaderHints,cache.nextRaidLeaderHints=leaderHints,{} end
    local packet={all={},own={},cache=cache,raid=raid,onlyZone=onlyZone}
    if not supported() then packet.error,packet.unsupported="Unavailable",true;return packet end
    packet.own=activeDungeons(cache,category,raid)
    local _,ids=call(C_LFGList.GetFilteredSearchResults)
    if type(ids)~="table" then packet.error="Unavailable";return packet end
    local seen={}
    local zone=onlyZone and currentZone() or nil
    packet.zoneUnavailable=zone~=nil and next(zone)==nil
    for i=1,packet.zoneUnavailable and 0 or #ids do
        local id=field(ids,i)
        if type(id)=="number" and id>0 and not seen[id] then
            seen[id]=true
            local row=candidate(id,cache,zone,raid or onlyZone,category,raid,nil,true)
            if row then packet.all[#packet.all+1]=row end
        end
    end
    return packet
end

local function filterEvidence(packet,selectedRole,selectedClass,search,onlyMine,keepClass)
    local own,raid=packet.own,packet.raid
    if packet.error then return {},packet.unsupported and {"ALL"} or classChoices(selectedRole,{}),own,packet.error end
    local q=type(search)=="string" and search:lower():match("^%s*(.-)%s*$") or ""
    local all,filtered={},{}
    local groups=raid or packet.onlyZone and selectedRole=="ALL" and selectedClass=="ALL"
    for _,r in ipairs(packet.all) do
        if groups or r.solo then all[#all+1]=r end
    end
    local available=classChoices(selectedRole,all)
    local validClass=false
    for _,k in ipairs(available) do if k==selectedClass then validClass=true end end
    if not validClass then
        if keepClass then available[#available+1]=selectedClass
        else selectedClass="ALL" end
    end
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
                -- Another filter or a selection must not mutate shared evidence.
                local view={}
                for k,value in pairs(row) do view[k]=value end
                view.destination=destination(row,own,q)
                filtered[#filtered+1]=view
            end
        end
    end
    table.sort(filtered,function(a,b)
        if a.age~=b.age then return a.age<b.age end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
    end)
    return filtered,available,own,nil,selectedClass,totals,packet.zoneUnavailable,packet.cache
end

local function finderSnapshot(selectedRole,selectedClass,search,onlyMine,onlyZone,category,raid)
    return filterEvidence(finderEvidence(onlyZone,category,raid),selectedRole,selectedClass,search,onlyMine)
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
                local leader
                if raid and count>1 then leader=raidGroupLeader(id,result,count,cache)
                else
                    leader=call(C_LFGList.GetSearchResultLeaderInfo,id)
                    if raid and field(leader,"isLeader")~=true then leader=nil end
                end
                local solo=count==1 and call(C_LFGList.GetSearchResultPlayerInfo,id,1) or nil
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
    if not enabled() or not supported() or locked() or not row or not row.destination or not row.contactGUID then return false,"Whisper unavailable." end
    local browse,api=LFGBrowseFrame,C_LFGList
    if not browse or call(browse.IsVisible,browse)~=true then return false,"Open WoW Browse first." end
    if nativeSearchState(browse)~="readable" then return false,"Wait for a successful search." end
    local category,raid=browseCategory(browse)
    if not category or not row.solo or row.category~=category then return false,"Listing changed. Refresh the results." end
    local _,resultIDs=call(C_LFGList.GetFilteredSearchResults)
    local stillListed=false
    if type(resultIDs)=="table" then
        for i=1,#resultIDs do if field(resultIDs,i)==row.id then stillListed=true;break end end
    end
    if not stillListed then return false,"Listing left the current search." end
    local cache={}
    local zone=inZone and currentZone() or nil
    local fresh,result=candidate(row.id,cache,zone,false,category,raid)
    local own=activeDungeons(cache,category,raid)
    local to=fresh and destination(fresh,own,query:lower():match("^%s*(.-)%s*$"),nativeActivityIDs(browse))
    if not fresh or not fresh.solo or fresh.recoveredOnly or fresh.name~=row.name or fresh.contactGUID~=row.contactGUID
        or not to or to.id~=row.destination.id then return false,"Listing changed. Refresh the results." end
    if (role~="ALL" and not fresh.roles[role]) or (class~="ALL" and fresh.class~=class) then return false,"Player's listed role changed." end
    local recent=contacted[fresh.name]
    local now=call(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge then return false,"Whisper timing unavailable." end
    if recent and (now<recent or now-recent<30) then return false,"Already contacted this player recently." end
    local latest=call(api.GetSearchResultInfo,row.id)
    local priorIDs,latestIDs=field(result,"activityIDs"),field(latest,"activityIDs")
    if field(latest,"searchResultID")~=row.id or field(latest,"partyGUID")~=row.contactGUID
        or field(latest,"leaderName")~=fresh.name or field(latest,"numMembers")~=1
        or field(latest,"hasSelf")~=false or field(latest,"isDelisted")~=false or field(latest,"censored")~=false
        or type(priorIDs)~="table" or type(latestIDs)~="table" or #priorIDs<1 or #priorIDs>96 or #latestIDs~=#priorIDs then
        return false,"Listing changed. Refresh the results."
    end
    for i=1,#priorIDs do
        local id=field(priorIDs,i)
        if type(id)~="number" or id<=0 or id%1~=0 or field(latestIDs,i)~=id then return false,"Listing changed. Refresh the results." end
    end
    local current,currentRaid=browseCategory(browse)
    if C_LFGList~=api or LFGBrowseFrame~=browse or call(browse.IsVisible,browse)~=true
        or current~=category or currentRaid~=raid or nativeSearchState(browse)~="readable" or locked() then
        return false,"Whisper unavailable."
    end
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if type(send)~="function" then return false,"WoW whisper is unavailable." end
    local ok,receipt=pcall(send,"Hi! Are you ready to join a group for "..to.name.."?","WHISPER",nil,fresh.name)
    if not ok or not public(receipt) then
        contacted[fresh.name]=now -- an attempted native send is never blindly retried
        return false,"Whisper status unavailable. Wait before trying again."
    end
    if receipt==false then return false,"WoW did not accept the whisper." end
    contacted[fresh.name]=now
    return true,"Ready-check whisper submitted."
end
-- Group Finder's stock Search, category selection, results provider,
-- native button handlers and search scripts are left untouched. Only the
-- ordinary native side-tab presentation may move; a reserved gutter is
-- used instead when the stock anchor cannot be safely changed.
-- This independent panel only reads successful results and does not
-- click a stock row or trigger a search, even from a hardware event.
local repaint,observe
local function readableFinder(frame)
    return public(frame) and frame and observed(frame,"IsForbidden")==false
        and observed(frame,"CanBeAccessedInContext")==true and observed(frame,"IsProtected")==false
end
local function browseVisible()
    local parent,browse=LFGParentFrame,LFGBrowseFrame
    return readableFinder(parent) and readableFinder(browse) and observed(browse,"GetParent")==parent
        and observed(parent,"IsVisible")==true and observed(browse,"IsVisible")==true
end
local function knownBrowse()
    if not browseVisible() then return end
    local browse=LFGBrowseFrame
    local cat,raid,state=browseCategory(browse)
    return browse,cat,raid,state
end
local function active()
    return enabled() and panel and shown(panel) and browseVisible()
        and panel.dockOwner==LFGParentFrame and panel.wasNative==LFGBrowseFrame
end
-- Own pooled listing rows must show the exact ordinary native labels
-- before a click can select their current listing. The native contact
-- authorization below remains independent and unchanged.
local function listingWritable(row,parent)
    return observed(row,"GetParent")==parent and observed(row,"IsForbidden")==false
        and observed(row,"CanChangeProtectedState")==true
end
local function listingText(region)
    local fn=method(region,"GetText")
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,region)
    if ok and public(value) and (value==nil or type(value)=="string") then return value or "" end
end
local function drawListingText(region,value)
    if listingText(region)==value then return true end
    return accepted(method(region,"SetText"),region,value) and listingText(region)==value
end
local function listingEnabled(row,want)
    return observed(row,"IsEnabled")==want or
        (accepted(method(row,"SetEnabled"),row,want) and observed(row,"IsEnabled")==want)
end
local function listingShown(row,want)
    return observed(row,"IsShown")==want or
        (accepted(method(row,"SetShown"),row,want) and observed(row,"IsShown")==want)
end
local function selectionArt(row,want)
    local art=row.selectionArt
    if observed(art,"GetParent")~=row or observed(art,"IsForbidden")~=false then return false end
    return listingShown(art,want)
end
local function retireListingRow(row,parent)
    row.entry,row.nqtListingReceipt=nil,nil
    if listingWritable(row,parent) then
        selectionArt(row,false)
        listingEnabled(row,false)
        listingShown(row,false)
    end
end
local function listingReady(row,parent)
    local receipt=row.nqtListingReceipt
    return receipt and row.entry==receipt.entry and listingWritable(row,parent)
        and observed(row,"IsShown")==true and observed(row,"IsVisible")==true
        and observed(row,"IsEnabled")==true
        and listingText(row.caption)==receipt.caption and listingText(row.activity)==receipt.activity
        and listingText(row.roleIcons)==receipt.roleIcons and listingText(row.location)==receipt.location
        and observed(row.selectionArt,"IsShown")==receipt.selected
end
local function clearListingSelection(f)
    f.filteredIdentity=nil
    f.selected,f.selectedIdentity=nil,nil
    for _,action in ipairs({f.ready,f.invite}) do
        action.entry=nil
        if listingWritable(action,f) then listingEnabled(action,false) end
    end
    for _,row in ipairs(f.rows) do
        if listingWritable(row,f) then
            if selectionArt(row,false) and row.nqtListingReceipt then row.nqtListingReceipt.selected=false end
        end
    end
end
-- Match the stock 71619 Browse invite policy: only a solo listing and a
-- player who is solo, leader or assistant. The native API owns eligibility
-- and any required confirmation; a denied/unknown gate never sends.
local function invitePermission()
    if call(InCombatLockdown)~=false or locked() then return false end
    local grouped=call(IsInGroup)
    return grouped==false or grouped==true and
        (call(UnitIsGroupLeader,"player")==true or call(UnitIsGroupAssistant,"player")==true)
end
local function selectedIdentity(entry,identity)
    return identity and entry and entry.id==identity.id and entry.name==identity.name
        and entry.category==identity.category and entry.solo==identity.solo
        and entry.listingGUID~=nil and entry.listingGUID==identity.listingGUID
end
local function inviteSelected(f)
    local row,identity=f.invite.entry,f.selectedIdentity
    local function selected()
        if not active() or not listingWritable(f.invite,f) or observed(f.invite,"IsEnabled")~=true
            or observed(f.invite,"IsVisible")~=true or f.invite.entry~=row or f.selectedIdentity~=identity
            or f.selected~=row.id or not selectedIdentity(row,identity) then return false end
        -- Off-screen selection retains the same explicit native identity.
        for _,visible in ipairs(f.rows) do
            if visible.entry==row and not listingReady(visible,f) then return false end
        end
        return true
    end
    if not row or not row.solo or not row.inviteGUID or not selected() or not invitePermission() then return false,"Invite unavailable." end
    local browse,category,raid=knownBrowse()
    local api,party=C_LFGList,C_PartyInfo
    local invite=party and party.InviteUnit
    if not browse or category~=row.category or nativeSearchState(browse)~="readable"
        or not supported() or not public(invite) or type(invite)~="function" then return false,"Invite unavailable." end
    local get,member,filtered=api.GetSearchResultInfo,api.GetSearchResultPlayerInfo,api.GetFilteredSearchResults
    local function current()
        local live,cat,isRaid=knownBrowse()
        return live==browse and cat==category and isRaid==raid and nativeSearchState(browse)=="readable"
            and C_LFGList==api and api.GetSearchResultInfo==get and api.GetSearchResultPlayerInfo==member
            and api.GetFilteredSearchResults==filtered and C_PartyInfo==party and party.InviteUnit==invite
            and invitePermission() and selected()
    end
    local function listed()
        local _,ids=call(filtered)
        if type(ids)=="table" then for i=1,#ids do if field(ids,i)==row.id then return true end end end
        return false
    end
    if not current() or not listed() then return false,"Listing left the current results." end
    local cache={}
    local fresh,result=candidate(row.id,cache,inZone and currentZone() or nil,false,category,raid)
    if not fresh or not fresh.solo or fresh.inviteGUID~=row.inviteGUID or not selectedIdentity(fresh,identity)
        or (role~="ALL" and not fresh.roles[role]) or (class~="ALL" and fresh.class~=class) then return false,"Listing changed. Refresh the results." end
    local q=query:lower():match("^%s*(.-)%s*$")
    local hit=q=="" or fresh.name:lower():find(q,1,true) or fresh.title and fresh.title:lower():find(q,1,true)
        or className(fresh.class):lower():find(q,1,true)
    if not hit then for _,a in ipairs(fresh.dungeons) do if a.name:lower():find(q,1,true) then hit=true;break end end end
    if not hit or not current() or not listed() then return false,"Listing changed. Refresh the results." end
    local latest=call(get,row.id)
    local priorIDs,latestIDs=field(result,"activityIDs"),field(latest,"activityIDs")
    if field(latest,"searchResultID")~=row.id or field(latest,"partyGUID")~=row.inviteGUID
        or field(latest,"leaderName")~=row.name or field(latest,"numMembers")~=1
        or field(latest,"hasSelf")~=false or field(latest,"isDelisted")~=false or field(latest,"censored")~=false
        or type(priorIDs)~="table" or type(latestIDs)~="table" or #priorIDs<1 or #priorIDs>96 or #latestIDs~=#priorIDs then
        return false,"Listing changed. Refresh the results."
    end
    for i=1,#priorIDs do
        local id=field(priorIDs,i)
        if type(id)~="number" or id<=0 or id%1~=0 or field(latestIDs,i)~=id then return false,"Listing changed. Refresh the results." end
    end
    if not current() then return false,"Invite unavailable." end
    -- The only invite action is this explicit button click. No retry or
    -- acceptance automation; an ordinary nil is the documented native return.
    local ok,receipt=pcall(invite,row.name)
    if not ok or not public(receipt) then return false,"Invite status unavailable." end
    if receipt==false then return false,"WoW did not accept the invite." end
    return true,"Invite requested through WoW."
end
local function menu(button,options,getter,setter)
    button:SetupMenu(function(_,root)
        local session=button.session
        for _,pair in ipairs(options()) do
            local k,label=pair[1],pair[2]
            root:CreateRadio(label,function() return getter()==k end,function()
                if session~=button.session or not active() then return end
                setter(k);repaint(false)
            end)
        end
    end)
end
-- The viewport is bounded. Its row buttons are rebound to exact listing
-- receipts, never used as identities. Scroll only through the filtered data.
local panelWidth,compactWidth,rowPitch=684,392,44
local function larger(region)
    local font,height,flags=region:GetFont()
    if public(font) and public(height) and public(flags) and type(font)=="string" and finite(height) and height>0 then
        region:SetFont(font,height*1.20,flags or "")
    end
end
local function classSymbol(key)
    local t=field(CLASS_ICON_TCOORDS,key)
    if t==nil then
        for _,token in ipairs(classes) do
            if token==key then return "|A:classicon-"..token:lower()..":28:28|a " end
        end
        return ""
    end
    local a,b,c,d=field(t,1),field(t,2),field(t,3),field(t,4)
    if finite(a) and finite(b) and finite(c) and finite(d) and a>=0 and a<b and b<=1 and c>=0 and c<d and d<=1 then
        return ("|TInterface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes:28:28:0:0:256:256:%d:%d:%d:%d|t "):format(
            math.floor(a*256),math.floor(b*256),math.floor(c*256),math.floor(d*256))
    end
    return ""
end
local restoreSideTab
local function themeAtlas(texture,atlas,r,g,b,a)
    -- The exact stock Browse XML supplies these ordinary atlas names.
    -- If the game cannot resolve one, preserve a readable warm fallback.
    local info=call(C_Texture and C_Texture.GetAtlasInfo,atlas)
    if type(info)=="table" and accepted(method(texture,"SetAtlas"),texture,atlas) then return end
    texture:SetColorTexture(r,g,b,a or 1)
end
local function makePanel()
    local f=CreateFrame("Frame",nil,UIParent,"BasicFrameTemplateWithInset")
    f:Hide()
    -- Seven rows align the shared header and footer with the 535-unit finder.
    local count=7
    local barY=160+count*rowPitch
    f:SetSize(panelWidth,barY+67)
    f:EnableMouse(true);f:EnableMouseWheel(true)
    -- Match LFGBrowseFrame's stone filter header, dark Group Finder list
    -- backing and native warm divider art, rather than purple flat rows.
    local artwork=f:CreateTexture(nil,"BACKGROUND",nil,1)
    artwork:SetPoint("TOPLEFT",f,"TOPLEFT",5,-26)
    artwork:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-5,5)
    themeAtlas(artwork,"groupfinder-background",.10,.075,.044,1)
    local stone=f:CreateTexture(nil,"BACKGROUND",nil,2)
    stone:SetPoint("TOPLEFT",f,"TOPLEFT",5,-27)
    stone:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT",-5,-147)
    themeAtlas(stone,"groupfinder-Stat-StoneBG",.12,.095,.075,1)
    f.stone=stone;f.dividers={}
    for _,y in ipairs({-146,-barY+4}) do
        local line=f:CreateTexture(nil,"ARTWORK")
        line:SetPoint("TOPLEFT",f,"TOPLEFT",6,y)
        line:SetPoint("TOPRIGHT",f,"TOPRIGHT",-6,y)
        line:SetHeight(3)
        themeAtlas(line,"groupfinder-ScrollLine",.42,.30,.16,1)
        f.dividers[#f.dividers+1]=line
    end
    f.compact=false;f.offset=1;f.rows={};f.buttons={};f.allowed={"ALL"}
    local function label(font,x,y)
        local l=f:CreateFontString(nil,"OVERLAY",font)
        l:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
        l:SetJustifyH("LEFT");larger(l);return l
    end
    local function button(name,width,x,y,fn)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(width,32);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,y);b:SetText(name)
        local text=call(b.GetFontString,b)
        if text then larger(text);text:SetWordWrap(false) end
        b:SetScript("OnClick",function() if active() then fn() end end)
        return b
    end
    local title=f.TitleText
    title:SetText("Group Finder Filters");larger(title);title:SetTextColor(1,.82,0)
    local close=f.CloseButton
    close:SetScript("OnClick",function()
        if not active() then return end
        if f.pageMode then f.pageOpen=false;hideOwn(f);observe(false)
        else f.dismissed=true;hideOwn(f) end
    end)
    f.subtitle=label("GameFontHighlightSmall",16,-44)
    f.subtitle:SetWidth(650);f.subtitle:SetWordWrap(false)
    local function pick(x,w)
        local b=CreateFrame("DropdownButton",nil,f,"WowStyle1DropdownTemplate")
        b:SetScale(1.2);b:SetPoint("TOPLEFT",f,"TOPLEFT",x/1.2,-66/1.2);b:SetWidth(w/1.2);return b
    end
    f.role=pick(15,148);f.class=pick(171,182)
    menu(f.role,function()return roles end,function()return role end,function(k)if role~=k then f.classChoiceRole=nil end;role=k;f.offset=1 end)
    menu(f.class,function()
        local options={}
        for _,k in ipairs(f.allowed) do options[#options+1]={k,k=="ALL" and "All classes" or className(k)} end
        return options
    end,function()return class end,function(k)class=k;f.classChoiceRole=k~="ALL" and role or nil;f.offset=1 end)
    f.search=CreateFrame("EditBox",nil,f,"SearchBoxTemplate")
    f.search:SetSize(304,26);f.search:SetPoint("TOPLEFT",f,"TOPLEFT",364,-69);larger(f.search)
    f.search:SetAutoFocus(false);f.search:SetMaxLetters(80)
    f.search:HookScript("OnTextChanged",function(self)
        if not active() then return end
        local raw=call(self.GetText,self)
        if type(raw)~="string" then return end
        local value=raw=="" and "" or clean(raw,80)
        if value==nil or value==query then return end
        query=value;f.offset=1;repaint(false)
    end)
    f.search:HookScript("OnEnterPressed",function(self)self:ClearFocus()end)
    local zone=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    zone:SetSize(26,26);zone:SetPoint("TOPLEFT",f,"TOPLEFT",15,-110)
    zone:SetHitRectInsets(0,-64,0,0);zone:SetChecked(inZone)
    local scope=label("GameFontHighlightSmall",44,-116);scope:SetText("In Zone")
    f.zone,f.scope=zone,scope
    zone:SetScript("OnClick",function(self)
        if not active() then return end
        local value=call(self.GetChecked,self)
        if type(value)~="boolean" then return end
        inZone=value;f.offset=1;repaint(true)
    end)
    for i,spec in ipairs(roleTotals) do
        local key,labelText=spec[1],spec[2]
        local b=button(labelText,176,122+(i-1)*185,-107,function()
            f.classChoiceRole=nil;role=role==key and "ALL" or key;f.offset=1;repaint(false)
        end)
        f.buttons[key]={button=b,label="|A:"..spec[3]..":24:24|a  "..labelText}
    end
    local slider=CreateFrame("Slider",nil,f)
    f.slider=slider
    slider:SetPoint("TOPRIGHT",f,"TOPRIGHT",-14,-151)
    slider:SetSize(16,count*rowPitch-2);slider:SetOrientation("VERTICAL")
    slider:EnableMouse(true);slider:SetValueStep(1);slider:SetObeyStepOnDrag(true)
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetAllPoints(slider);track:SetColorTexture(.16,.13,.12,1)
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetSize(14,36);thumb:SetColorTexture(.84,.63,.29,1)
    slider:SetThumbTexture(thumb)
    local function scroll(offset)
        if f.syncing or not active() or not f.maxOffset then return end
        local nextRow=math.max(1,math.min(f.maxOffset,offset))
        if nextRow==f.offset then return end
        f.offset=nextRow;f.scrollAnchor=nil;repaint(false)
    end
    slider:SetScript("OnValueChanged",function(_,value)
        if public(value) and finite(value) then scroll(math.floor(value+.5)) end
    end)
    local function wheel(_,delta)
        if public(delta) and finite(delta) and delta~=0 then scroll(f.offset+(delta>0 and -1 or 1)) end
    end
    f:SetScript("OnMouseWheel",wheel)
    slider:EnableMouseWheel(true);slider:SetScript("OnMouseWheel",wheel)
    for i=1,count do
        local b=CreateFrame("Button",nil,f)
        b:SetPoint("TOPLEFT",f,"TOPLEFT",14,-151-(i-1)*rowPitch)
        b:SetSize(632,rowPitch-2);b:EnableMouseWheel(true);b:SetScript("OnMouseWheel",wheel)
        local back=b:CreateTexture(nil,"BACKGROUND");back:SetAllPoints()
        themeAtlas(back,"groupfinder-highlightbar",.13,.09,.055,.88)
        local selected=b:CreateTexture(nil,"ARTWORK");selected:SetAllPoints(b)
        themeAtlas(selected,"groupfinder-highlightbar-yellow",.34,.24,.078,.82);selected:Hide()
        b.selectionArt=selected
        local hover=b:CreateTexture(nil,"HIGHLIGHT");hover:SetAllPoints();hover:SetColorTexture(.49,.34,.20,.38)
        local icons=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        icons:SetPoint("LEFT",b,"LEFT",8,0);icons:SetWidth(128);icons:SetJustifyH("LEFT");icons:SetWordWrap(false)
        local name=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        name:SetPoint("LEFT",b,"LEFT",142,9);name:SetWidth(226);name:SetJustifyH("LEFT");name:SetWordWrap(false)
        local location=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        location:SetPoint("LEFT",b,"LEFT",142,-9);location:SetWidth(226);location:SetJustifyH("LEFT");location:SetWordWrap(false)
        location:SetTextColor(.64,.73,.76)
        local activity=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        activity:SetPoint("LEFT",b,"LEFT",380,0);activity:SetWidth(244);activity:SetJustifyH("LEFT");activity:SetWordWrap(false)
        larger(name);larger(location);larger(activity)
        b.caption,b.activity,b.roleIcons,b.location=name,activity,icons,location
        b:SetScript("OnClick",function(self)
            local entry=self.entry
            if entry and active() then
                if not listingReady(self,f) then
                    retireListingRow(self,f)
                    if f.selected==entry.id then clearListingSelection(f) end
                    return
                end
                if f.selected==entry.id then
                    f.selected,f.selectedIdentity=nil,nil
                else
                    f.selected=entry.id
                    f.selectedIdentity={id=entry.id,name=entry.name,category=entry.category,solo=entry.solo,
                        listingGUID=entry.listingGUID}
                end
                repaint(false)
            end
        end)
        f.rows[i]=b
    end
    f.empty=label("GameFontDisable",19,-164)
    f.summary=label("GameFontHighlightSmall",17,-barY-9)
    f.summary:SetWidth(380);f.summary:SetWordWrap(false)
    f.ready=button("Ask to join",146,522,-barY,function()
        local row=f.ready.entry
        -- A presently visible selected row must still show its data. An
        -- ordinary off-screen selection retains the existing explicit identity.
        if row then
            for _,visibleRow in ipairs(f.rows) do
                if visibleRow.entry==row and not listingReady(visibleRow,f) then
                    retireListingRow(visibleRow,f);clearListingSelection(f);return
                end
            end
        end
        local _,reason=sendReady(row)
        f.footer:SetText(reason)
    end)
    f.invite=button("Invite",110,404,-barY,function()
        local _,reason=inviteSelected(f)
        f.footer:SetText(reason)
    end)
    f.footer=label("GameFontDisableSmall",17,-barY-42)
    f.footer:SetWidth(650);f.footer:SetWordWrap(false)
    f:SetScript("OnHide",function()
        if restoreSideTab then restoreSideTab(f) end
        f.raidLeaderHints=nil
        accepted(method(f.search,"ClearFocus"),f.search)
    end)
    f:Hide()
    return f
end

-- Reflow the same widgets rather than shrink a desktop layout until its
-- hit targets and type are unreadable. No replacement of listing receipts,
-- events, radio menus, or native controls.
local function layoutPanel(f,compact)
    if f.compact==compact then return true end
    if not writable(f) or call(InCombatLockdown)~=false then return false end
    local function write(region,key,...)
        if region==f then return ownWrite(f,key,...) end
        if not public(region) or not region or observed(region,"IsForbidden")==true
            or observed(region,"CanBeAccessedInContext")==false then return false end
        if method(region,"CanChangeProtectedState") and observed(region,"CanChangeProtectedState")~=true then return false end
        local parent=observed(region,"GetParent")
        for _=1,3 do
            if parent==f then return accepted(method(region,key),region,...) end
            parent=parent and observed(parent,"GetParent")
        end
        return false
    end
    local function place(region,parent,a,x,y,w,h,relative)
        if not write(region,"ClearAllPoints") or not write(region,"SetPoint",a,parent,relative or a,x,y) then return false end
        if w and not write(region,"SetWidth",w) then return false end
        if h and not write(region,"SetHeight",h) then return false end
        return true
    end
    local function font(region,compactHeight)
        -- Retain the existing font flags and original wide font size.
        local ok,n,sz,fl=pcall(region.GetFont,region)
        if not ok or not public(n) or not public(sz) or not public(fl) or type(n)~="string" or not finite(sz) then return false end
        f.wideFontSizes=f.wideFontSizes or {}
        if not f.wideFontSizes[region] then f.wideFontSizes[region]=sz end
        return write(region,"SetFont",n,compact and compactHeight or f.wideFontSizes[region],fl or "")
    end
    local width=compact and compactWidth or panelWidth
    local start=compact and 169 or 151
    local barY=compact and 481 or 468
    local h=535
    if not ownWrite(f,"SetSize",width,h) then return false end
    if not write(f.stone,"SetPoint","BOTTOMRIGHT",f,"TOPRIGHT",-5,-start+4) then return false end
    for idx,line in ipairs(f.dividers) do
        local y=idx==1 and -start+5 or -barY+4
        if not write(line,"SetPoint","TOPLEFT",f,"TOPLEFT",6,y)
            or not write(line,"SetPoint","TOPRIGHT",f,"TOPRIGHT",-6,y) then return false end
    end
    if not place(f.subtitle,f,"TOPLEFT",16,-44,width-34)
        or not place(f.role,f,"TOPLEFT",15/1.2,-66/1.2,148/1.2)
        or not place(f.class,f,"TOPLEFT",171/1.2,-66/1.2,(compact and 205 or 182)/1.2)
        or not place(f.search,f,"TOPLEFT",compact and 15 or 364,compact and -100 or -69,compact and 256 or 304,26)
        or not place(f.zone,f,"TOPLEFT",compact and 283 or 15,compact and -100 or -110,26,26)
        or not place(f.scope,f,"TOPLEFT",compact and 311 or 44,compact and -106 or -116)
        or not place(f.slider,f,"TOPRIGHT",-14,-start,16,#f.rows*rowPitch-2) then return false end
    for i,spec in ipairs(roleTotals) do
        local b=f.buttons[spec[1]].button
        if not place(b,f,"TOPLEFT",compact and (12+(i-1)*123) or (122+(i-1)*185),compact and -132 or -107,compact and 120 or 176,32)
            or not font(b:GetFontString(),12) then return false end
    end
    for i,b in ipairs(f.rows) do
        if not place(b,f,"TOPLEFT",14,-start-(i-1)*rowPitch,compact and 344 or 632,rowPitch-2)
            or not place(b.roleIcons,b,"LEFT",8,0,compact and 118 or 128)
            or not place(b.caption,b,"LEFT",compact and 132 or 142,compact and 13 or 9,compact and 203 or 226)
            or not place(b.location,b,"LEFT",compact and 132 or 142,compact and 0 or -9,compact and 203 or 226)
            or not place(b.activity,b,"LEFT",compact and 132 or 380,compact and -13 or 0,compact and 203 or 244)
            or not font(b.caption,13) or not font(b.location,11) or not font(b.activity,11) then return false end
    end
    if not place(f.empty,f,"TOPLEFT",19,-start-13,width-38)
        or not place(f.summary,f,"TOPLEFT",17,-barY-9,compact and 135 or 380)
        or not place(f.invite,f,"TOPLEFT",compact and 158 or 404,-barY,compact and 94 or 110,32)
        or not place(f.ready,f,"TOPLEFT",compact and 257 or 522,-barY,compact and 119 or 146,32)
        or not place(f.footer,f,"TOPLEFT",17,compact and -516 or -barY-42,width-34)
        or not font(f.subtitle,12) or not font(f.summary,11) or not font(f.footer,11)
        or not font(f.invite:GetFontString(),12) or not font(f.ready:GetFontString(),12) then return false end
    f.compact=compact
    return true
end

-- Exact stock 71619 side rail: the three actual native tabs follow the
-- first tab, which owns one TOPLEFT -> LFGParentFrame TOPRIGHT point at
-- (0,-60). No native script, size, parent, mouse action or result is modified.
local function nativePoint(frame)
    if not frame or observed(frame,"GetNumPoints")~=1 then return end
    local get=method(frame,"GetPoint")
    if type(get)~="function" then return end
    local ok,a,b,c,x,y=pcall(get,frame,1)
    if ok and public(a) and public(b) and public(c) and public(x) and public(y)
        and type(a)=="string" and type(c)=="string" and finite(x) and finite(y) then
        return a,b,c,x,y
    end
end
local function ownsPoint(frame,parent,relative,x,y)
    local a,b,c,px,py=nativePoint(frame)
    return a=="TOPLEFT" and b==parent and c==relative
        and math.abs(px-x)<.0001 and math.abs(py-y)<.0001
end
local function ordinaryTab(tab,parent)
    return public(tab) and tab and tab~=false and observed(tab,"GetParent")==parent
        and observed(tab,"IsForbidden")==false and observed(tab,"CanBeAccessedInContext")==true
end
local function writableTab(tab,parent)
    if not ordinaryTab(tab,parent) or observed(tab,"IsProtected")~=false
        or observed(tab,"CanChangeProtectedState")~=true
        or observed(tab,"IsAnchoringRestricted")~=false or observed(tab,"IsAnchoringSecret")~=false then return end
    local setter=method(tab,"SetPoint")
    if type(setter)~="function" or type(issecurevariable)=="function"
        and call(issecurevariable,tab,"SetPoint")~=true then return end
    return setter
end
local function sideRail(parent)
    local first,second,third=method(parent,"ListingTab"),method(parent,"BrowsingTab"),method(parent,"WhoListingTab")
    if not ordinaryTab(first,parent) or not ordinaryTab(second,parent) or not ordinaryTab(third,parent) then return end
    if observed(first,"GetID")~=1 or observed(second,"GetID")~=2 or observed(third,"GetID")~=3
        or not ownsPoint(second,first,"BOTTOMLEFT",0,-2)
        or not ownsPoint(third,second,"BOTTOMLEFT",0,-2) then return end
    return first,second,third
end
restoreSideTab=function(f)
    local r=f.sideRailReceipt
    if not r then return true end
    -- Restore only the exact point this addon owns. A foreign/native
    -- reanchor retires the receipt, rather than fighting another owner.
    if method(r.parent,"ListingTab")~=r.tab or not ordinaryTab(r.tab,r.parent) then
        f.sideRailReceipt=nil;return false
    end
    if ownsPoint(r.tab,r.parent,"TOPRIGHT",0,-60) then f.sideRailReceipt=nil;return true end
    if not ownsPoint(r.tab,r.parent,"TOPRIGHT",r.x,-60) then
        if nativePoint(r.tab) then f.sideRailReceipt=nil end
        return false
    end
    local setter=writableTab(r.tab,r.parent)
    if not setter then return false end
    -- Restoring this exact ordinary, non-protected presentation point is
    -- permitted only if the native accessor positively allows the write.
    accepted(setter,r.tab,"TOPLEFT",r.parent,"TOPRIGHT",0,-60)
    if not ownsPoint(r.tab,r.parent,"TOPRIGHT",0,-60) then return false end
    f.sideRailReceipt=nil;return true
end
-- A narrow viewport may have no usable side space even after reflow.
-- Offer an explicit independent Filters/Back button outside the measured
-- native rail, never automatically cover the stock Browse window.
local function hidePageButton(f)
    if f.pageButton then hideOwn(f.pageButton) end
end
local function resetPage(f)
    hidePageButton(f)
    f.pageMode,f.pageOpen=nil,nil
end
local function pageButton(f,parent,ratio,rail,rightRoom,leftRoom)
    local combat=call(InCombatLockdown)~=false
    local width=112
    local a,b,x="TOPLEFT","TOPRIGHT",rail/ratio
    if rightRoom<width*ratio then
        if leftRoom<width*ratio then return false end
        a,b,x="TOPRIGHT","TOPLEFT",0
    end
    local page=f.pageButton
    if not page then
        if combat then return false end
        page=CreateFrame("Button",nil,UIParent,"UIPanelButtonTemplate")
        f.pageButton=page;hideOwn(page)
        if not ownWrite(page,"SetSize",width,34) or not ownWrite(page,"SetFrameStrata","DIALOG") then return false end
        page:SetScript("OnClick",function()
            if not enabled() or not browseVisible() or not f.pageMode or f.dockOwner~=LFGParentFrame
                or f.wasNative~=LFGBrowseFrame or call(InCombatLockdown)~=false then return end
            f.pageOpen=not f.pageOpen
            if not f.pageOpen then hideOwn(f) end
            observe(true)
        end)
    end
    local _,owner,relative,px,py=nativePoint(page)
    local point=observed(page,"GetNumPoints")==1 and owner==parent and relative==b and px==x and py==0
        and nativePoint(page)==a
    if not point or observed(page,"GetScale")~=ratio then
        if combat or not hideOwn(page) or not ownWrite(page,"SetScale",ratio)
            or not ownWrite(page,"ClearAllPoints") or not ownWrite(page,"SetPoint",a,parent,b,x,0) then return false end
    end
    local label=f.pageOpen and "Back to Browse" or "Filters"
    if observed(page,"GetText")~=label and (combat or not ownWrite(page,"SetText",label)) then return false end
    if combat then return shown(page) end
    return showOwn(page)
end
local function dock(f,parent)
    if not public(parent) or not parent or not writable(f)
        or observed(parent,"IsAnchoringRestricted")~=false or observed(parent,"IsAnchoringSecret")~=false then return end
    local w,h=observed(UIParent,"GetWidth"),observed(UIParent,"GetHeight")
    local us,ps=observed(UIParent,"GetEffectiveScale"),observed(parent,"GetEffectiveScale")
    local left,right,top=observed(parent,"GetLeft"),observed(parent,"GetRight"),observed(parent,"GetTop")
    local height=observed(parent,"GetHeight")
    if not finite(w) or not finite(h) or not finite(us) or not finite(ps) or us<=0 or ps<=0
        or not finite(left) or not finite(right) or left>=right or not finite(top)
        or not finite(height) or height<=0 then return end
    local ratio=ps/us
    left,right,top=left*ratio,right*ratio,top*ratio
    if left>=w or right<=0 or top<=8 or top>h+0.5 then return end
    local first,second,third=sideRail(parent)
    local railScale=first and observed(first,"GetEffectiveScale")
    railScale=finite(railScale) and railScale>0 and railScale/us or nil
    local r=f.sideRailReceipt
    if r and (r.parent~=parent or r.tab~=first or not ownsPoint(r.tab,r.parent,"TOPRIGHT",r.x,-60)) then
        restoreSideTab(f);r=f.sideRailReceipt
    end
    local combat=call(InCombatLockdown)~=false
    local version,build=call(GetBuildInfo)
    local deny=f.sideRailDenied
    local refused=deny and deny.parent==parent and deny.tab==first and deny.setter==method(first,"SetPoint")
    local movable=not refused and version=="1.60.1" and tonumber(build)==71619 and first and railScale and writableTab(first,parent)
        and (ownsPoint(first,parent,"TOPRIGHT",0,-60) or r and r.parent==parent and r.tab==first)
        and (not combat or r~=nil)
    local rail=0
    -- Reserve the measured native tab/atlas envelope (with a small art
    -- margin); opaque/restricted tab geometry has a conservative gutter.
    for _,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"}) do
        local tab=method(parent,key)
        if tab and tab~=false then
            local ts=observed(tab,"GetEffectiveScale")
            ts=finite(ts) and ts>0 and ts/us or ratio
            local tw=observed(tab,"GetWidth")
            local bg=method(tab,"Background")
            local bw=bg and observed(bg,"GetWidth")
            local width=math.max(finite(tw) and tw or 70,finite(bw) and bw or 0,0)*ts+8*ratio
            local tr=observed(tab,"GetRight")
            if not movable and finite(tr) then width=math.max(width,tr*ts-right+8*ratio) end
            rail=math.max(rail,width)
        end
    end
    -- Right-side room always accounts for the native rail, whether the
    -- actual tab can move to the outer edge or must remain in its gutter.
    local room=w-right-8-rail
    local a,b="TOPLEFT","TOPRIGHT"
    if room<compactWidth*ratio*.90 and left-8<compactWidth*ratio*.90 then
        -- The user must explicitly open the compact page; no native write.
        if not restoreSideTab(f) or f.sideRailReceipt then hidePageButton(f);return end
        if math.min(ratio,height*ratio/535,(top-8)/535,(right-left)/compactWidth)<ratio*.90 then hidePageButton(f);return end
        f.pageMode=true
        if not pageButton(f,parent,ratio,rail,room,left-8) then hidePageButton(f);return end
        f.dockOwner=parent
        if not f.pageOpen then hideOwn(f);return "pageClosed" end
        a,b="TOPLEFT","TOPLEFT"
        room=(right-left)
    else
        resetPage(f)
    end
    if not f.pageMode and room<compactWidth*ratio*.9 and left-8>room then
        room=left-8;a,b="TOPRIGHT","TOPLEFT"
    end
    local compact=f.pageMode or room<panelWidth*ratio*.90
    local width=compact and compactWidth or panelWidth
    local scale=math.min(ratio,height*ratio/535,room/width,(top-8)/535)
    if not finite(scale) or scale<=0 then restoreSideTab(f);return end
    local function attached(x)
        if observed(f,"GetNumPoints")~=1 then return false end
        local p,owner,q,px,py=nativePoint(f)
        return p==a and owner==parent and q==b and finite(px) and math.abs(px-x)<.0001 and py==0
    end
    local function position(x)
        local actual=observed(f,"GetScale")
        if not f.normalStrata then f.normalStrata=observed(f,"GetFrameStrata") end
        local strata=f.pageMode and "DIALOG" or f.normalStrata
        if f.compact~=compact or not attached(x) or not finite(actual) or math.abs(actual-scale)>.0001
            or observed(f,"GetFrameStrata")~=strata then
            if combat then return end
            -- Hide before changing either frame's geometry, so even a
            -- refused relocation can never paint over the native rail.
            if not hideOwn(f) then return end
            if not layoutPanel(f,compact) or not ownWrite(f,"SetScale",scale) then return end
            if strata and observed(f,"GetFrameStrata")~=strata and not ownWrite(f,"SetFrameStrata",strata) then return end
            actual=observed(f,"GetScale")
            if not finite(actual) or math.abs(actual-scale)>.0001 then return end
            if not attached(x) then
                if observed(f,"GetNumPoints")~=0 and not ownWrite(f,"ClearAllPoints") then return end
                if observed(f,"GetNumPoints")~=0 or not ownWrite(f,"SetPoint",a,parent,b,x,0) or not attached(x) then return end
            end
        end
        return true
    end
    if f.pageMode then
        if not position(0) or not browseVisible() then return end
        f.dockOwner=parent;return true
    end
    if a=="TOPLEFT" and movable then
        local x=width*scale/railScale
        if position(0) then
            local setter=writableTab(first,parent)
            if setter and (ownsPoint(first,parent,"TOPRIGHT",0,-60)
                or f.sideRailReceipt and f.sideRailReceipt.tab==first
                and ownsPoint(first,parent,"TOPRIGHT",f.sideRailReceipt.x,-60)) then
                local placed=ownsPoint(first,parent,"TOPRIGHT",x,-60)
                if not placed and not combat then
                    placed=accepted(setter,first,"TOPLEFT",parent,"TOPRIGHT",x,-60)
                end
                if ownsPoint(first,parent,"TOPRIGHT",x,-60) then
                    -- A changed readback from a refused setter is owned
                    -- only for rollback, never proof that relocation is usable.
                    f.sideRailReceipt={tab=first,parent=parent,x=x}
                    if placed and public(LFGParentFrame) and parent==LFGParentFrame and browseVisible() then
                        f.dockOwner=parent;return true
                    end
                end
            end
        end
        -- A rejected/changed native point must not become an overlapping
        -- own panel; restore our receipt and reserve the live gutter.
        if not combat then
            -- A refused native relocation stays in the measured gutter for
            -- this visible session; never flash/retry once per watch tick.
            f.sideRailDenied={parent=parent,tab=first,setter=method(first,"SetPoint")}
        end
        restoreSideTab(f)
    else restoreSideTab(f) end
    if a=="TOPLEFT" then
        for _,key in ipairs({"ListingTab","BrowsingTab","WhoListingTab"}) do
            local tab=method(parent,key)
            local ts=tab and observed(tab,"GetEffectiveScale")
            local tr=tab and observed(tab,"GetRight")
            if finite(ts) and ts>0 and finite(tr) then rail=math.max(rail,tr*ts/us-right+8*ratio) end
        end
        room=w-right-8-rail
        scale=math.min(scale,room/width)
    end
    if not finite(scale) or scale<=0 or not position(a=="TOPLEFT" and rail/scale or 0) then return end
    if not public(LFGParentFrame) or parent~=LFGParentFrame or not browseVisible() then return end
    f.dockOwner=parent
    return true
end

repaint=function(force)
    if not panel or not shown(panel) or not enabled() then return end
    local f=panel
    local browse,cat,raid,categoryState=knownBrowse()
    local state=nativeSearchState(browse)
    local searching,failed=state=="pending",state=="failed"
    local keepClass=f.classChoiceRole==role and class~="ALL"
    local key=(cat and tostring(cat) or "none")..":"..role..":"..class..":"..query..":"..tostring(inZone)..":"..tostring(keepClass)
    local mode=not browse and "Open Browse in WoW Group Finder."
        or categoryState=="loading" and "Waiting for WoW to identify the current category."
        or not cat and "Select Dungeons or Raids in WoW Group Finder."
        or searching and "Waiting for WoW to finish searching."
        or failed and "WoW search failed. Use the native Refresh button."
        or nil
    local rows,allowed,_,why,valid,totals,zoneUnavailable
    if not mode then
        local now=call(GetTime)
        local e=f.evidence
        local expired=type(now)~="number" or now~=now or not e or type(e.at)~="number"
            or now<e.at or now-e.at>=3
        if force or expired or e.owner~=browse or e.category~=cat or e.raid~=raid or e.zone~=inZone
            or e.api~=C_LFGList or not supported() then
            local hintScope=f.raidLeaderHints
            if raid and not (hintScope and hintScope.owner==browse and hintScope.category==cat
                and hintScope.api==C_LFGList) then
                hintScope={owner=browse,category=cat,api=C_LFGList,rows={}}
            elseif not raid then hintScope=nil end
            e={owner=browse,category=cat,raid=raid,zone=inZone,api=C_LFGList,at=now,
                data=finderEvidence(inZone,cat,raid,hintScope and hintScope.rows)}
            local live,liveCat,liveRaid=knownBrowse()
            if live~=browse or liveCat~=cat or liveRaid~=raid or e.api~=C_LFGList
                or nativeSearchState(browse)~="readable" then
                mode="Waiting for WoW's current search."
                f.evidence,f.cacheKey,f.cache=nil,nil,nil
                f.raidLeaderHints=nil
                f.refreshRetryAt=type(now)=="number" and now==now and now<math.huge and now+3 or nil
            else
                f.refreshRetryAt=nil
                f.evidence=e
                if hintScope then hintScope.rows=e.data.cache.nextRaidLeaderHints or {} end
                f.raidLeaderHints=hintScope
                f.cacheKey,f.cache=nil,nil
            end
        end
        if not mode and (f.cacheKey~=key or not f.cache) then
            rows,allowed,_,why,valid,totals,zoneUnavailable=filterEvidence(e.data,role,class,query,false,keepClass)
            class=valid or class
            if class=="ALL" then f.classChoiceRole=nil end
            f.cacheKey=key;f.cache={rows,allowed,why,totals,zoneUnavailable}
        elseif not mode then
            local c=f.cache;rows,allowed,why,totals,zoneUnavailable=c[1],c[2],c[3],c[4],c[5]
        end
    else f.cacheKey,f.cache,f.evidence,f.raidLeaderHints=nil,nil,nil,nil end
    f.allowed=allowed or {"ALL"}
    if keepClass then
        local available=false
        for _,k in ipairs(f.allowed) do if k==class then available=true;break end end
        if not available then
            -- The selected radio remains available even during a no-data redraw.
            -- Copy choices so result cache and public snapshot remain untouched.
            local choices={}
            for i,k in ipairs(f.allowed) do choices[i]=k end
            choices[#choices+1]=class
            f.allowed=choices
        end
    end
    -- Menu descriptions depend on choices and selection, not query text,
    -- page position, or listing titles. Keep an open menu stable while typing.
    if f.menuRole~=role then
        f.menuRole=role;f.role:GenerateMenu()
    end
    local classMenu=class..":"..table.concat(f.allowed,",")
    if f.menuClass~=classMenu then
        f.menuClass=classMenu;f.class:GenerateMenu()
    end
    local subtitle=raid and "Raids  /  Role and class match the listing leader or solo player."
        or cat and "Dungeons  /  Filter WoW’s current Browse results." or "Use the stock Group Finder to choose a category and search."
    f.subtitle:SetText(subtitle)
    for k,x in pairs(f.buttons) do
        x.button:SetText(x.label..(role==k and " *" or "")..": "..(totals and totals[k] or "--"))
    end
    rows=rows or {}
    local selected,top,selectedIndex
    local identity=f.selectedIdentity or f.filteredIdentity
    local anchor=f.scrollAnchor
    local waiting=searching and browse and cat and not locked()
    local restore=anchor and anchor.key==key
    if identity or (restore and anchor.entry) then
        for index,entry in ipairs(rows) do
            if identity and selectedIdentity(entry,identity) then selected,selectedIndex=entry,index end
            if restore and selectedIdentity(entry,anchor.entry) then top=index end
        end
    end
    f.filteredIdentity=nil
    if selected then
        f.selected,f.selectedIdentity=selected.id,identity
        if anchor and anchor.key~=key then
            f.offset=math.max(1,selectedIndex-1)
        end
    else
        -- A filtered-out row has no actionable selection. Only remember it
        -- while the exact native party still exists in this category.
        if identity and waiting then
            f.filteredIdentity=identity
        elseif identity and not mode and f.evidence and not locked() then
            for _,entry in ipairs(f.evidence.data.all) do
                if selectedIdentity(entry,identity) then f.filteredIdentity=identity;break end
            end
        end
        f.selected,f.selectedIdentity=nil,nil
    end
    f.maxOffset=math.max(1,#rows-#f.rows+1)
    if restore and selectedIndex and anchor.selectedSlot and anchor.selected==selected.id then
        top=math.max(1,selectedIndex-anchor.selectedSlot+1)
    end
    f.offset=math.min(top or f.offset,f.maxOffset)
    local slot=selectedIndex and selectedIndex-f.offset+1
    if not waiting then
        f.scrollAnchor={key=key,entry=rows[f.offset],selected=f.selected,
            selectedSlot=slot and slot>=1 and slot<=#f.rows and slot or nil}
    end
    f.syncing=true
    if f.sliderMax~=f.maxOffset then
        f.sliderMax=f.maxOffset
        f.slider:SetMinMaxValues(1,math.max(2,f.maxOffset))
        f.slider:SetShown(f.maxOffset>1)
    end
    if call(f.slider.GetValue,f.slider)~=f.offset then f.slider:SetValue(f.offset) end
    f.syncing=nil
    local selectedPaintFailed=false
    -- A cached, previously public label must not survive a newly locked
    -- result provider. Other existing filters/contact rules stay unchanged.
    local displayReadable=not locked()
    for i,b in ipairs(f.rows) do
        local entry=rows[i+f.offset-1]
        b.entry,b.nqtListingReceipt=nil,nil
        if entry then
            local name=entry.title and entry.title~="" and entry.title or entry.name
            local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
            local first=entry.dungeons[1]
            local activity=first and (first.name..(#entry.dungeons>1 and ("  +"..(#entry.dungeons-1)) or "")) or ""
            local icons={}
            for _,spec in ipairs(roleTotals) do
                if displayReadable and entry.displayRoles and entry.displayRoles[spec[1]] then
                    icons[#icons+1]="|A:"..spec[3]..":28:28|a"
                end
            end
            local roleIcons=(displayReadable and entry.displayRoles and classSymbol(entry.class) or "")..table.concat(icons)
            local location=displayReadable and entry.location and ((entry.solo and "At: " or "Leader at: ")..entry.location) or "Location unavailable"
            if listingWritable(b,f) and drawListingText(b.caption,name)
                and accepted(method(b.caption,"SetTextColor"),b.caption,c and c.r or .94,c and c.g or .88,c and c.b or .81)
                and drawListingText(b.activity,activity) and drawListingText(b.roleIcons,roleIcons)
                and drawListingText(b.location,location) and selectionArt(b,entry==selected) and listingEnabled(b,true) and listingShown(b,true) then
                b.nqtListingReceipt={entry=entry,caption=name,activity=activity,roleIcons=roleIcons,location=location,selected=entry==selected}
                b.entry=entry
            else
                retireListingRow(b,f)
                if entry==selected then selectedPaintFailed=true end
            end
        else retireListingRow(b,f) end
    end
    if selectedPaintFailed then clearListingSelection(f);selected=nil end
    local msg=mode or (why and "No readable search results yet.")
        or (zoneUnavailable and "Your current zone is unavailable.")
        or (cat and #rows==0 and (raid and "No raid listings match these filters." or "No dungeon listings match these filters."))
    f.empty:SetText(msg or "");f.empty:SetShown(type(msg)=="string")
    f.summary:SetText(("%d listing%s"):format(#rows,#rows==1 and "" or "s")..
        (selected and displayReadable and ("   /   Selected: "..selected.name) or ""))
    f.ready.entry=selected and selected.solo and not selected.recoveredOnly and selected.contactGUID and selected.destination and selected or nil
    if listingWritable(f.ready,f) then
        if not listingEnabled(f.ready,f.ready.entry~=nil) then f.ready.entry=nil end
    else f.ready.entry=nil end
    f.invite.entry=selected and selected.solo and selected.inviteGUID and invitePermission() and selected or nil
    if listingWritable(f.invite,f) then
        if not listingEnabled(f.invite,f.invite.entry~=nil) then f.invite.entry=nil end
    else f.invite.entry=nil end
    f.footer:SetText("Select a player to invite or ask to join.")
end

observe=function(force)
    if not enabled() then return end
    local browse,category,raid,categoryState=knownBrowse()
    if not browse then
        if panel then
            local lostBrowse=panel.wasNative~=nil
            panel.wasNative,panel.dismissed,panel.observedCategory,panel.categoryState,panel.hadSupported=nil,nil,nil,nil,nil
            if lostBrowse then
                panel.raidLeaderHints=nil
                panel.scrollAnchor,panel.filteredIdentity=nil,nil
                panel.offset,panel.selected,panel.selectedIdentity,panel.cache,panel.cacheKey,panel.evidence,panel.refreshRetryAt=1,nil,nil,nil,nil,nil,nil
                clearListingSelection(panel)
                for _,row in ipairs(panel.rows) do retireListingRow(row,panel) end
            end
            hideOwn(panel);resetPage(panel);restoreSideTab(panel);panel.sideRailDenied=nil;panel.dockOwner=nil
        end
        return
    end
    if not panel then
        if not category then return end
        panel=makePanel()
    end
    local f=panel
    if f.wasNative and f.wasNative~=browse or f.dockOwner and f.dockOwner~=LFGParentFrame then resetPage(f) end
    local changed=f.observedCategory~=category or f.wasNative~=browse or f.categoryState~=categoryState
        or f.dockOwner~=LFGParentFrame
    if f.wasNative~=browse or categoryState=="unsupported" then f.hadSupported=nil end
    if category then f.hadSupported=true end
    local state=nativeSearchState(browse)
    local stateChanged=f.nativeState~=state
    f.nativeState=state
    if changed then
        f.raidLeaderHints=nil
        f.scrollAnchor,f.filteredIdentity=nil,nil
        f.offset,f.selected,f.selectedIdentity,f.cache,f.cacheKey,f.evidence,f.refreshRetryAt=1,nil,nil,nil,nil,nil,nil
    end
    f.wasNative,f.observedCategory,f.categoryState=browse,category,categoryState
    -- A known Browse session can briefly lose its category ID/name while
    -- Dungeons switches to Raids. Keep the filter shell and choices open,
    -- but never keep the old results or their actions during the gap.
    if (category or categoryState=="loading" and f.hadSupported) and not f.dismissed then
        local docked=dock(f,LFGParentFrame)
        if not docked then hideOwn(f);hidePageButton(f);f.dockOwner=nil;return end
        if docked=="pageClosed" then return end
        local wasShown=shown(f)
        if not wasShown then showOwn(f) end
        -- The existing three-second expiry used by repaint must also
        -- work when the native result packet settles without an event.
        -- No result read on a closed, dismissed, loading or failed view.
        local e=f.evidence
        local now=call(GetTime)
        local expired=category and state=="readable" and type(now)=="number" and now==now and now<math.huge
            and (not f.refreshRetryAt or now>=f.refreshRetryAt)
            and (not e or e.api~=C_LFGList or type(e.at)~="number" or now<e.at or now-e.at>=3)
        if force or changed or stateChanged or not wasShown or expired then repaint(true) end
    else
        if shown(f) then repaint(true);hideOwn(f) end
        resetPage(f);restoreSideTab(f);f.sideRailDenied=nil
    end
end
local enableHint="Select Enable LFG Filters in NQT Settings under General."
local wakeWatch
function AT.OpenDungeonFinderTools()
    if not enabled() then AT.Say(enableHint);return end
    if not knownBrowse() then AT.Say("Open Browse in Group Finder to show filters.");return end
    if not panel then panel=makePanel() end
    panel.dismissed=nil;panel.sideRailDenied=nil;panel.pageOpen=true
    if wakeWatch then wakeWatch() end
    observe(true)
end
local clock,dirty=0,false
local watchEvents={"LFG_LIST_SEARCH_RESULTS_RECEIVED","LFG_LIST_SEARCH_FAILED","LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","GROUP_ROSTER_UPDATE"}
local watchPending,watchRetryAt=false,nil
local watchScripts,stopWatch
local parentHooks=setmetatable({},{__mode="k"})
local parked,parkAttempt
local auditCursor=0
local function retirePark()
    local old=parked;parked=nil
    if old then
        local cancel=method(old.handle,"Cancel")
        if type(cancel)=="function" then accepted(cancel,old.handle) end
    end
end
wakeWatch=function()
    retirePark()
    dirty=true
    if watch then showOwn(watch) end
end
local function nativeParent()
    local parent=LFGParentFrame
    if not public(parent) or not parent or observed(parent,"IsForbidden")~=false
        or call(InCombatLockdown)~=false then return end
    local contextOK,context=pcall(function()return parent.CanBeAccessedInContext end)
    if not contextOK or not public(context) or context~=nil
        and (type(context)~="function" or call(context,parent)~=true) then return end
    if observed(parent,"IsProtected")~=false then return end
    local provider=method(parent,"HookScript")
    if type(provider)~="function" or type(issecurevariable)=="function"
        and call(issecurevariable,parent,"HookScript")~=true then return end
    return parent,provider
end
local function observeParentHooks()
    local parent,provider=nativeParent()
    if not parent then return end
    local record=parentHooks[parent]
    if not record or record.provider~=provider then
        record={provider=provider};parentHooks[parent]=record
    end
    for _,event in ipairs({"OnShow","OnHide"}) do
        local old=record[event]
        if not old or not old.accepted then
            local now=call(GetTime)
            local waiting=old and (old.attempts>=3 or not finite(now) or not old.retryAt or now<old.retryAt)
            if not waiting then
                local attempts=old and old.attempts+1 or 1
                local ticket={attempts=attempts,retryAt=finite(now) and now+2^(attempts-1) or nil}
                record[event]=ticket
                local ok,result=pcall(provider,parent,event,function(self)
                    if not public(self) or not public(LFGParentFrame) or self~=LFGParentFrame
                        or parentHooks[self]~=record or record[event]~=ticket
                        or not ticket.accepted or not enabled() then return end
                    local current,currentProvider=nativeParent()
                    if current~=self or currentProvider~=record.provider then return end
                    local actual=observed(self,"IsShown")
                    if actual~=(event=="OnShow") then return end
                    if event=="OnHide" and panel and panel.dockOwner==self then hideOwn(panel);resetPage(panel) end
                    ticket.observed=true
                    wakeWatch()
                end)
                ticket.accepted=ok and public(result) and (result==nil or result==true)
            end
        end
    end
    -- A void HookScript receipt does not prove a silent/foreign provider
    -- delivered its hook. Keep the old watch until BOTH exact lifecycle
    -- notifications have actually been observed.
    if record.OnShow and record.OnShow.accepted and record.OnShow.observed
        and record.OnHide and record.OnHide.accepted and record.OnHide.observed then
        return parent,record
    end
end
local function closedParent()
    local parent,record=observeParentHooks()
    if not parent or watchPending or not public(LFGParentFrame) or LFGParentFrame~=parent or observed(parent,"IsShown")~=false
        or panel and (panel.wasNative or shown(panel)) then return end
    return parent,record
end
local updateWatchVisibility
local function ensurePark(parent,record)
    local provider=C_Timer and C_Timer.NewTicker
    if not public(provider) or type(provider)~="function" then return end
    local now=call(GetTime)
    local old=parked
    if old and old.parent==parent and old.record==record and old.db==AT.db and old.owner==AT.char
        and old.provider==provider and (old.observed or not finite(now) or not old.start or now-old.start<7) then return old end
    if old then retirePark() end
    local prior=parkAttempt
    local same=prior and prior.parent==parent and prior.record==record and prior.provider==provider
        and prior.db==AT.db and prior.owner==AT.char
    if same and (prior.attempts>=3 or not finite(now) or not prior.retryAt or now<prior.retryAt) then return end
    local attempts=same and prior.attempts+1 or 1
    local ticket={parent=parent,record=record,provider=provider,db=AT.db,owner=AT.char,start=now,
        attempts=attempts,retryAt=finite(now) and now+2^attempts or nil}
    parkAttempt=ticket
    local arming,premature=true,false
    local ok,handle=pcall(provider,2,function()
        if arming then premature=true;return end
        if parked~=ticket then return end
        if not enabled() then if stopWatch then stopWatch() else retirePark() end;return end
        if ticket.db~=AT.db or ticket.owner~=AT.char or not public(LFGParentFrame)
            or LFGParentFrame~=ticket.parent then wakeWatch();return end
        local current,currentRecord=closedParent()
        if current~=ticket.parent or currentRecord~=ticket.record then wakeWatch();return end
        -- Slow bounded recovery even if a later native replacement or
        -- visibility transition omitted its expected post-hook. Also
        -- audit one actual event receipt each time, without a full scan.
        auditCursor=auditCursor%#watchEvents+1
        if observed(watch,"GetScript","OnEvent")~=watchScripts.OnEvent
            or observed(watch,"GetScript","OnUpdate")~=watchScripts.OnUpdate
            or observed(watch,"IsEventRegistered",watchEvents[auditCursor])~=true then
            watchPending=true;wakeWatch();return
        end
        ticket.observed=true;parkAttempt=nil
        if not ticket.parked then
            -- The exact slow callback already proved the current ordinary
            -- native parent. Only the first park (or a refused own hide)
            -- needs another boundary read; steady idle ticks never
            -- re-enter the entire visible/parking lifecycle.
            local exact,hookProvider=nativeParent()
            if exact==current and hookProvider==currentRecord.provider
                and observed(current,"IsShown")==false and hideOwn(watch) then
                ticket.parked=true;ticket.hideAttempts=nil;clock=0
            else
                ticket.hideAttempts=(ticket.hideAttempts or 0)+1
                if ticket.hideAttempts>=3 then
                    parkAttempt={parent=ticket.parent,record=ticket.record,provider=ticket.provider,
                        db=ticket.db,owner=ticket.owner,attempts=3}
                    retirePark()
                end
            end
        end
    end)
    arming=false
    local cancel=ok and public(handle) and method(handle,"Cancel")
    if type(cancel)~="function" then return end
    if premature then accepted(cancel,handle);return end
    ticket.handle=handle;parked=ticket
    return ticket
end
updateWatchVisibility=function()
    if not ownFrame(watch) then return end
    local provider=C_Timer and C_Timer.NewTicker
    -- While an ordinary slow recovery provider is unavailable or an
    -- accepted timer is still unobserved, the original active watcher
    -- already supplies all necessary visibility/native discovery. Do
    -- not double its ordinary visibility probes on the failed path.
    if not public(provider) or type(provider)~="function" then
        retirePark();parkAttempt=nil;showOwn(watch);return
    end
    local now=call(GetTime)
    local function sameScope(ticket)
        return ticket and public(LFGParentFrame) and ticket.parent==LFGParentFrame
            and ticket.provider==provider and ticket.db==AT.db and ticket.owner==AT.char
    end
    local current=parked
    if sameScope(current) and not current.parked
        and (current.observed or not finite(now) or not finite(current.start) or now-current.start<7) then
        showOwn(watch);return
    end
    local attempt=parkAttempt
    if not current and sameScope(attempt)
        and (attempt.attempts>=3 or not finite(now) or not attempt.retryAt or now<attempt.retryAt) then
        showOwn(watch);return
    end
    local parent,record=closedParent()
    local ticket=parent and ensurePark(parent,record)
    if ticket and ticket.parked and parked==ticket and sameScope(ticket) then
        local exact,hookProvider=nativeParent()
        if exact==parent and hookProvider==record.provider and observed(parent,"IsShown")==false
            and hideOwn(watch) then clock=0;return end
        ticket.parked=false
    elseif not parent then retirePark();parkAttempt=nil end
    showOwn(watch)
end
local function syncWatch()
    if not ownFrame(watch) then return end
    watchPending=false
    if watchScripts then
        for key,handler in pairs(watchScripts)do
            if observed(watch,"GetScript",key)~=handler and
                (not accepted(method(watch,"SetScript"),watch,key,handler) or observed(watch,"GetScript",key)~=handler) then
                watchPending=true
            end
        end
    end
    for _,event in ipairs(watchEvents) do
        if observed(watch,"IsEventRegistered",event)~=true then
            if not accepted(method(watch,"RegisterEvent"),watch,event) or observed(watch,"IsEventRegistered",event)~=true then
                watchPending=true
            end
        end
    end
    local now=call(GetTime)
    watchRetryAt=watchPending and finite(now) and now+.5 or nil
    updateWatchVisibility()
end
local function retryWatch()
    local now=watchPending and call(GetTime)
    if watchPending and finite(now) and (not watchRetryAt or now>=watchRetryAt) then syncWatch() end
end
stopWatch=function()
    retirePark();parkAttempt=nil
    if not ownFrame(watch) then return end
    hideOwn(watch)
    local pending=false
    for _,event in ipairs(watchEvents) do
        if observed(watch,"IsEventRegistered",event)~=false then pending=true;break end
    end
    if pending then accepted(method(watch,"UnregisterAllEvents"),watch) end
    watchPending,watchRetryAt=false,nil
    -- A disabled pane normally retires all listeners. If an earlier
    -- ordinary tab point becomes restricted, listen only for regen and
    -- attempt the exact owned restore again; no idle scanning or bypass.
    if panel and panel.sideRailReceipt and not restoreSideTab(panel) then
        accepted(method(watch,"RegisterEvent"),watch,"PLAYER_REGEN_ENABLED")
    end
end
function AT.RefreshDungeonFinderTools()
    if not enabled() then
        if watch then stopWatch() end
        clock,dirty,lastBrowseCategory=0,false,nil
        local f=panel
        if f then hideOwn(f);resetPage(f);restoreSideTab(f);f.sideRailDenied=nil end
        if f and not f.paused then
            f.paused=true
            -- Retain choices only. A listing ID can be reused by a new search.
            f.scrollAnchor,f.filteredIdentity=nil,nil
            f.offset,f.selected,f.selectedIdentity,f.cache,f.cacheKey,f.evidence,f.refreshRetryAt=1,nil,nil,nil,nil,nil,nil
            f.wasNative,f.observedCategory,f.dismissed,f.nativeState,f.categoryState,f.hadSupported=nil,nil,nil,nil,nil,nil
            clearListingSelection(f)
            for _,row in ipairs(f.rows) do retireListingRow(row,f) end
            for _,button in ipairs({f.role,f.class}) do
                button.session={}
                call(button.CloseMenu,button)
            end
            f.menuRole,f.menuClass=nil,nil
        end
        return
    end
    if not watch then
        watch=CreateFrame("Frame",nil,UIParent)
        watch:Hide()
        local onEvent=function()
            if not enabled() then stopWatch();return end
            retryWatch()
            dirty=true
            if panel then panel.evidence,panel.cache,panel.cacheKey=nil,nil,nil end
            updateWatchVisibility()
        end
        local onUpdate=function(_,dt)
            if not enabled() then stopWatch();return end
            if not finite(dt) or dt<0 then return end
            clock=clock+dt
            if clock>=.25 then
                clock=0
                retryWatch()
                observe(dirty);dirty=false
                updateWatchVisibility()
            end
        end
        watchScripts={OnEvent=onEvent,OnUpdate=onUpdate}
    end
    syncWatch()
    if panel and panel.paused then
        panel.paused=nil
        panel.zone:SetChecked(inZone)
        if panel.search:GetText()~=query then panel.search:SetText(query) end
    end
    clock,dirty=0,false
    observe(true)
    updateWatchVisibility()
end
function AT.InitDungeonFinderTools()
    if initialized then return end
    initialized=true
    if SlashCmdList then
        SLASH_NQTLFGZONE1="/nqtlfgzone"
        SlashCmdList.NQTLFGZONE=function()
            if not enabled() then AT.Say(enableHint);return end
            local stats=shownZoneReport()
            AT.Say(("Group Finder: %d local, %d elsewhere, %d without a location."):format(stats.same,stats.other,stats.missing))
        end
    end
    AT.RefreshDungeonFinderTools()
end
