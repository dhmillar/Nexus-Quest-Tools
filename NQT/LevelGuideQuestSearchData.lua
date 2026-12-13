-- Read-only catalog for the Level Guide's Quest Search view.
-- Stock character data is captured only when the visible search UI asks for it.
local _, AT = ...
local function plain(x) return not issecretvalue or not issecretvalue(x) end
local function call(fn,...)
    if not plain(fn) or type(fn)~="function" then return end
    local ok,v=pcall(fn,...);if ok and plain(v) then return v end
end
local function field(t,k)
    if plain(t) and type(t)=="table" then local v=t[k];if plain(v) then return v end end
end
local function id(x) return plain(x) and type(x)=="number" and x>0 and x<2147483648 and x%1==0 end
local function caption(x)
    if plain(x) and type(x)=="string" and #x>0 and #x<=240 and not x:find("[%z\1-\31\127]") then return x end
end
local function fold(x)
    return x:lower():gsub("’","'"):gsub("‘","'"):gsub("[%s%p]+"," "):gsub("^ ",""):gsub(" $","")
end
local function internal(q,name)
    -- Explicit source tags only. Genuine "Test of Lore" and "Target Dummy"
    -- must stay searchable. Diagnostics are isolated, never chain members.
    local n=name:lower():match("^%s*(.*)$")
    return (AT.QuestSearchInternal or {})[q]==true or n:match("^<unused>") or n:match("^<nyi>")
        or n:match("^<test>") or n:match("^%[never used%]") or n:match("^<txt>")
end
local function titleOrder(a,b)
    if a.normalized~=b.normalized then return a.normalized<b.normalized end
    return a.id<b.id
end
local function zoneOrder(a,b)
    if a.key=="unknown" or b.key=="unknown" then return a.key~=b.key and b.key=="unknown" end
    if a.label~=b.label then return a.label<b.label end
    return a.key<b.key
end
local unknown="Unsorted"
local cache
local function build()
    if cache then return cache end
    local base=AT.ForeverLevelGuideQuests or {}
    local supplemental,nextFor,older=AT.QuestSearchObservedQuests or {},AT.QuestSearchObservedNext or {},AT.QuestSearchOlder or {}
    if AT.GetQuestSearchSupplement then supplemental,nextFor,older=AT.GetQuestSearchSupplement() end
    local ids={}
    for k in pairs(base) do if id(k) then ids[k]=true end end
    for k in pairs(supplemental) do if id(k) then ids[k]=true end end
    local classify=call(AT.GetLevelGuideQuestSearchZoneResolver)
    local ordered,byID,byZone,zones={},{},{},{}
    for q in pairs(ids) do
        local live,old=supplemental[q],base[q]
        local name=caption(field(live,1)) or caption(field(old,9))
        if name then
            local development=not not internal(q,name)
            local area=field(live,3) or field(old,3)
            -- This is a catalog association, not a pickup, entry or reachability claim.
            local place=call(classify,area,q)
            local key,label=caption(field(place,"key")),caption(field(place,"label"))
            if not key or not label then
                local linked=call(AT.ForeverDungeonsForQuest,q)
                if type(linked)=="table" and #linked==1 then
                    local dungeon=caption(field(linked,1))
                    if dungeon then key,label="dungeon:"..fold(dungeon),dungeon end
                end
            end
            if development then key,label="internal","Internal catalog records" end
            key,label=key or "unknown",label or unknown
            local level=field(live,2) or field(old,2)
            if not id(level) then level=nil end
            local row={id=q,title=name,zoneKey=key,zoneLabel=label,level=level,previewMap=not development and field(place,"previewMap") or nil,
                source=development and "internal" or older[q] and "archive" or "catalog",observedBuild=older[q],normalized=fold(name)}
            byID[q]=row
            if not development then
                ordered[#ordered+1]=row
                local group=byZone[key]
                if not group then group={key=key,label=label,hits={}};byZone[key]=group;zones[#zones+1]=group end
                group.hits[#group.hits+1]=row
            end
        end
    end
    -- An empty search is a true zone directory. Named results retain exact
    -- title/prefix/substring/term order, then title and quest ID for ties.
    table.sort(zones,zoneOrder)
    table.sort(ordered,titleOrder)
    local directory={}
    for _,group in ipairs(zones) do
        table.sort(group.hits,titleOrder);group.count=#group.hits
        for _,row in ipairs(group.hits) do directory[#directory+1]=row end
    end
    local byNode,seen,unresolved={},{},{}
    local function edge(from,to,kind,group)
        if not id(from) or not id(to) then return end
        if from==to then unresolved[from]=true;return end
        if not byID[from] or not byID[to] or byID[from].source=="internal" or byID[to].source=="internal" then
            if byID[from] then unresolved[from]=true end;if byID[to] then unresolved[to]=true end
            return
        end
        local k=from..":"..to..":"..kind..":"..(group or "")
        if seen[k] then return end;seen[k]=true
        local e={from=from,to=to,kind=kind,group=group,
            witnessBuild=kind=="sequence" and (AT.QuestSearchPriorWitness or {})[from] or nil}
        for _,n in ipairs({from,to}) do byNode[n]=byNode[n] or {};byNode[n][#byNode[n]+1]=e end
    end
    local hard={}
    local function prerequisite(from,to,k,g)
        if id(from) and id(to) and byID[from] and byID[to] then hard[from..":"..to]=true end
        edge(from,to,k,g)
    end
    local db=AT.NQTDB or {}
    for to,list in pairs(db.RecordedStartPrerequisites or {}) do
        for _,from in ipairs(list) do prerequisite(from,to,"hard_all") end
    end
    for to,links in pairs(db.QuestSearchRecordedRelations or {}) do
        for _,link in ipairs(links) do
            local from,kind=link[1],link[2]
            if kind=="hard_all" or kind=="hard_any" then
                prerequisite(from,to,kind,link[3])
            elseif kind=="sequence" or kind=="breadcrumb" then
                edge(from,to,kind,link[3])
            end
        end
    end
    for _,e in ipairs(call(AT.GetLevelGuideQuestSearchDungeonEdges) or {}) do
        prerequisite(e.from,e.to,e.kind,e.group)
    end
    for _,e in ipairs(call(AT.GetLevelGuideQuestSearchOutdoorEdges) or {}) do
        prerequisite(e.from,e.to,e.kind,e.group)
    end
    if AT.GetLevelGuideCampaignRule then
        for to,d in pairs(base) do
            local rule=AT.GetLevelGuideCampaignRule(to,d)
            if rule and rule[7] then
                for _,from in ipairs(rule[7]) do prerequisite(from,to,"hard_all") end
            end
        end
    end
    -- Exact client nextQuestId is order evidence, not an unlock requirement.
    -- If a more recent record names an alternative, never silently stitch an older link onto it.
    local related={}
    local different=AT.QuestSearchDifferentEligibility or {}
    local heldBack=AT.QuestSearchUnpaired or {}
    local expanded=db.QuestSearchExpandedSequence or {}
    local function rel(a,b)
        if not byID[a] or not byID[b] or byID[a].source=="internal" or byID[b].source=="internal" then return end
        related[a]=related[a] or {};related[b]=related[b] or {}
        related[a][b]=true;related[b][a]=true
    end
    for to,list in pairs(db.GuideChainPredecessors or {}) do
        for _,from in ipairs(list) do
            if not hard[from..":"..to] and expanded[from]~=to then
                if heldBack[from]==to then unresolved[from]=true
                elseif different[from]==to or id(nextFor[from]) and nextFor[from]~=to then rel(from,to)
                else edge(from,to,"sequence") end
            end
        end
    end
    for from,to in pairs(nextFor) do
        if expanded[from]~=to then
            if heldBack[from]==to then unresolved[from]=true
            elseif different[from]==to then rel(from,to)
            elseif id(to) and not hard[from..":"..to] then edge(from,to,"sequence") end
        end
    end
    cache={ordered=ordered,directory=directory,byZone=byZone,byID=byID,zones=zones,byNode=byNode,related=related,unresolved=unresolved}
    return cache
end

local function rowCopy(x)
    return {id=x.id,title=x.title,zoneKey=x.zoneKey,zoneLabel=x.zoneLabel,level=x.level,source=x.source,observedBuild=x.observedBuild}
end
function AT.QueryLevelGuideQuestSearch(query,zoneKey,offset,limit)
    local c=build()
    if not plain(query) or type(query)~="string" then query="" end
    local input=query:sub(1,160):gsub("^%s+",""):gsub("%s+$","")
    local literal=tonumber(input:match("^#?(%d+)$"))
    local normalized=fold(input)
    if not plain(zoneKey) or type(zoneKey)~="string" or zoneKey=="all" then zoneKey=nil end
    if not plain(offset) or type(offset)~="number" or offset~=offset or offset<0 then offset=0 end
    if not plain(limit) or type(limit)~="number" or limit~=limit or limit<1 then limit=40 end
    offset=math.min(100000,math.floor(offset));limit=math.min(100,math.floor(limit))
    local bands={{},{},{},{}}
    local total=0
    local terms={}
    for t in normalized:gmatch("%S+") do terms[#terms+1]=t end
    local function check(row)
        if zoneKey and zoneKey~=row.zoneKey then return end
        if row.source=="internal" and row.id~=literal then return end
        local score
        if literal then if row.id==literal then score=1 end
        elseif normalized~="" then
            if row.normalized==normalized then score=1
            elseif row.normalized:sub(1,#normalized)==normalized then score=2
            elseif row.normalized:find(normalized,1,true) then score=3
            else
                local all=true
                for _,t in ipairs(terms) do if not row.normalized:find(t,1,true) then all=false;break end end
                if all and #terms>0 then score=4 end
            end
        end
        if score then total=total+1;local b=bands[score];b[#b+1]=row end
    end
    local group=zoneKey and c.byZone[zoneKey]
    local bucket=group and group.hits or not zoneKey and c.directory or {}
    local found,i={},0
    if literal then local q=c.byID[literal];if q then check(q) end
    elseif input=="" then
        total=#bucket
        for j=offset+1,math.min(total,offset+limit) do found[#found+1]=rowCopy(bucket[j]) end
    else
        for _,q in ipairs(zoneKey and bucket or c.ordered) do check(q) end
    end
    for _,b in ipairs(bands) do
        for _,x in ipairs(b) do
            i=i+1
            if i>offset and #found<limit then found[#found+1]=rowCopy(x) end
            if #found==limit then break end
        end
        if #found==limit then break end
    end
    local zones={}
    for i,z in ipairs(c.zones) do zones[i]={key=z.key,label=z.label,count=z.count} end
    return {rows=found,total=total,zones=zones,catalogCount=#c.ordered,
        exactMatchID=offset==0 and bands[1][1] and bands[1][1].id or nil}
end

local ownerKey,ownerRef,turnInEvidence
local function player()
    local guid=call(UnitGUID,"player")
    if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") then return guid end
end
-- Reads only exact, typed NPC offer records for the selected quest. An
-- objective, historical Classic relationship, rounded preview lead, or turn-in
-- can never supply coordinates here. "Recorded giver" does not assert that
-- this character can accept the quest today.
do
local function coords(x,y)
    return type(x)=="number" and x>=0 and x<=1 and type(y)=="number" and y>=0 and y<=1 and (x~=0 or y~=0)
end
local function chart(map)
    if not id(map) then return end
    local info=call(C_Map and C_Map.GetMapInfo,map)
    local kind,name=field(info,"mapType"),caption(field(info,"name"))
    local own=field(info,"mapID")
    if not name or own~=nil and own~=map then return end
    if kind==3 or kind==4 or kind==5 or kind==2 and map>=1453 and map<=1458 then
        return name
    end
end
local function raceID()
    if type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    return ok and id(race) and race or nil
end
local function allows(q,side)
    local d=(AT.ForeverLevelGuideQuests or {})[q]
    local mask=caption(field(d,5))
    if mask and not (mask:match("^0+$") or #mask==16 and mask:match("^[fF]+$")) then
        local race=raceID()
        if not race then return nil end
        if call(AT.QuestCatalogRaceAllows,mask,race,side)~=true then return false end
    end
    local classes=call(AT.GetLevelingGuideClassMask,q,d)
    if type(classes)=="number" and classes>0 and classes<2^53 and classes%1==0 then
        local class=call(AT.ReadLevelGuideClassIdentity)
        if not id(class) or class>53 then return nil end
        if math.floor(classes/2^(class-1))%2~=1 then return false end
    end
    return true
end
local function nativeContact(q,row,side)
    local w=(AT.ForeverObservedOfferContacts or {})[q]
    if not w or w[3]~=side or w[5]~=row.title then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,b=pcall(GetBuildInfo)
    local build=plain(b) and tonumber(b)
    local locale=call(GetLocale)
    if not (ok and plain(version) and version=="1.60.1" and build and build>=w[6] and
        (build==71139 or build==71309 or build==71346) and (locale=="enUS" or locale=="enGB")) then return end
    local matches=call(C_QuestLog and C_QuestLog.GetQuestsOnMap,w[2])
    if type(matches)~="table" or #matches>2000 then return end
    local here
    for _,r in ipairs(matches) do
        if field(r,"questID")==q then
            local x,y=field(r,"x"),field(r,"y")
            local who=field(r,"questGiverName")
            if not (field(r,"isQuestStart")==true and field(r,"inProgress")==false and field(r,"mapID")==w[2]
                and call(AT.LevelGuideMapOfferOwnsChart,r,w[2],w[2])==true and plain(r.questGiverName)
                and (who==nil or who==w[4]) and coords(x,y) and math.abs(x-w[7])+math.abs(y-w[8])<=.004
                and plain(r.isHidden) and plain(r.isAccountCompleted) and plain(r.isOnQuest)
                and not (field(r,"isHidden") or field(r,"isAccountCompleted") or field(r,"isOnQuest"))) then return end
            if here and (math.abs(here[2]-x)+math.abs(here[3]-y)>.0001) then return end
            here={w[2],x,y,side,w[1],w[4],0}
        end
    end
    return here
end
function AT.GetLevelGuideQuestSearchGivers(q)
    local row=id(q) and build().byID[q]
    if not row then return end
    local previewMap=row.previewMap
    local label=chart(previewMap)
    local data={options={},previewMap=label and previewMap or nil,previewName=label,owner=player()}
    if row.source=="internal" then data.reason="internal";data.previewMap=nil;return data end
    local f=call(UnitFactionGroup,"player")
    local side=f=="Alliance" and 1 or f=="Horde" and 2
    if not (data.owner and side) then data.reason="character";return data end
    local db=AT.NQTDB or {}
    local camp=field(db.QuestSearchTradeCampEvidence,q)
    local campSide=field(camp,1)
    local compatible=allows(q,side)
    if compatible~=true or campSide and campSide~=side then
        data.reason=(compatible==false or campSide and campSide~=side) and "restricted" or "character";return data
    end

    if field(AT.LevelGuideItemStarts,q) or field(db.ItemStarterWitnesses,q) or field(camp,2) then
        data.reason="item";return data
    end
    local items=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q] or {}
    local extra=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q] or {}
    local authored=db.Starts and db.Starts[q] or {}
    local opposing={}
    for _,src in ipairs({items,extra,authored}) do
        for _,r in ipairs(src) do
            if r[4]==3-side and (r[7]==nil or r[7]==0) and id(r[5]) then opposing[r[5]]=true end
        end
    end
    local object,other,invalid
    local function offer(r,provenance)
        local map,x,y,sideOf,npc,name,kind=unpack(r)
        if sideOf~=0 and sideOf~=side then
            if sideOf==3-side then other=true end
            return
        end
        if kind==1 then object=true;return end
        if kind~=0 and kind~=nil or not id(npc) or not caption(name) or not coords(x,y) then return end
        if sideOf==0 and opposing[npc] then other=true;return end
        local area=chart(map)
        if not area then invalid=true;return end
        for _,g in ipairs(data.options) do
            -- Repeated or translated captures of the same actor at the
            -- same spot are one choice. Keep genuinely distinct locations.
            if g.map==map and g.npc==npc and math.abs(x-g.x)+math.abs(y-g.y)<=.004 then return end
        end
        data.options[#data.options+1]={map=map,x=x,y=y,npc=npc,name=name,area=area,source=provenance}
    end
    for _,src in ipairs({items,extra,authored}) do
        for _,r in ipairs(src) do offer(r,"recorded") end
    end
    if #data.options==0 and not (other or object or invalid or field(AT.LevelGuideWorldStartAreas,q)) then
        local linked=call(AT.GetLevelGuideSourceLinkedStarter,q,side)
        if linked then offer({linked[2],linked[7],linked[8],side,linked[1],linked[4],0},"recorded") end
        local contact=field(camp,3)
        if #data.options==0 and contact then offer(contact,"recorded") end
        if #data.options==0 then
            local native=nativeContact(q,row,side)
            if native then offer(native,"current") end
        end
    end
    table.sort(data.options,function(a,b)
        if a.area~=b.area then return a.area<b.area end
        if a.map~=b.map then return a.map<b.map end
        if a.name~=b.name then return a.name<b.name end
        if a.npc~=b.npc then return a.npc<b.npc end
        if a.x~=b.x then return a.x<b.x end
        return a.y<b.y
    end)
    if #data.options==0 then
        data.reason=(object or field(AT.LevelGuideWorldStartAreas,q)) and "object" or other and "faction"
            or invalid and "chart" or "missing"
    end
    return data
end
end

function AT.GetLevelGuideQuestSearchSnapshot()
    local guid=player()
    if not guid then return {logged={},completed={},status={}} end
    if ownerKey~=guid or ownerRef~=AT.char then ownerKey,ownerRef,turnInEvidence=guid,AT.char,{} end
    local q=C_QuestLog
    local active,paid={},call(AT.ReadLevelGuideQuestSearchHistory)
    local list
    if type(paid)~="table" then paid={};list=call(q and q.GetAllCompletedQuestIDs) end
    if type(list)=="table" then
        for k,v in pairs(list) do
            if id(v) then paid[v]=true
            elseif plain(v) and v==true and id(k) then paid[k]=true end
        end
    end
    for k in pairs(turnInEvidence) do paid[k]=true end
    local count=call(q and q.GetNumQuestLogEntries)
    if type(count)=="number" and count>=0 and count<=1000 then
        for idx=1,math.floor(count) do
            local row=call(q and q.GetInfo,idx);local n=field(row,"questID")
            if id(n) and field(row,"isHeader")~=true and field(row,"isHidden")~=true then
                local done=call(q and q.ReadyForTurnIn,n)
                local bit=field(row,"isComplete")
                local failed=bit==-1 or field(row,"isFailed")==true or call(q and q.IsFailed,n)==true
                active[n]=failed and "failed" or (done==true or done~=false and (bit==true or bit==1)) and "ready" or "in_progress"
            end
        end
    end
    return {guid=guid,owner=AT.char,logged=active,completed=paid,status={}}
end
function AT.NoteLevelGuideQuestSearchTurnIn(q)
    local guid=player()
    if not guid or not id(q) then return end
    if ownerKey~=guid or ownerRef~=AT.char then ownerKey,ownerRef,turnInEvidence=guid,AT.char,{} end
    turnInEvidence[q]=true
end
local function progress(q,s)
    if not s then return "unknown" end
    local active=s.logged[q]
    if active then return active end
    -- If the log index is temporarily incomplete, a positive native exact
    -- held witness still takes precedence over old completion history.
    local api=C_QuestLog
    if call(api and api.IsOnQuest,q)==true then
        if call(api.IsFailed,q)==true then return "failed" end
        return call(api.ReadyForTurnIn,q)==true and "ready" or "in_progress"
    end
    if s.completed[q] or field(field(s.owner,"levelGuideTurnIns"),q)==true then return "completed" end
    local cached=s.status[q]
    if cached then return cached end
    local fn=AT.ReadLevelGuideQuestSearchFlag or C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    local yes=call(fn,q)
    if yes==nil then yes=call(_G.IsQuestFlaggedCompleted,q) end
    local state=yes==true and "completed" or yes==false and "not_completed" or "unknown"
    s.status[q]=state
    return state
end
local function legacyEdgeOrder(a,b)
    if a.from~=b.from then return a.from<b.from end
    if a.to~=b.to then return a.to<b.to end
    return a.kind<b.kind
end
local function edgeOrder(a,b)
    if a.from==b.from and a.to==b.to and a.kind==b.kind then
        return tostring(a.group or "")<tostring(b.group or "")
    end
    return legacyEdgeOrder(a,b)
end

local function searchChain(q,snapshot,focused)
    if not id(q) then return end
    local c=build()
    if not c.byID[q] then return end
    local ids,have,allEdges,got={q},{[q]=true},{},{}
    local function include(n,e)
        if not got[e] then got[e]=true;allEdges[#allEdges+1]=e end
        if not have[n] then have[n]=true;ids[#ids+1]=n end
    end
    if focused then
        -- Start both traversals at the selection, never from the results of
        -- the other traversal. A co-parent of a later step is a condition,
        -- not a new branch to walk, and a sibling of an ancestor is not part
        -- of this thread. Keep only edges actually traversed in that direction.
        local function walk(towardParents)
            local queue,visited={q},{[q]=true}
            for _,v in ipairs(queue) do
                for _,e in ipairs(c.byNode[v] or {}) do
                    local n
                    if towardParents and e.to==v then n=e.from
                    elseif not towardParents and e.from==v then n=e.to end
                    if n then
                        include(n,e)
                        if not visited[n] then visited[n]=true;queue[#queue+1]=n end
                    end
                end
            end
        end
        walk(true);walk(false)
    else
        for _,v in ipairs(ids) do
            for _,e in ipairs(c.byNode[v] or {}) do
                include(e.from==v and e.to or e.from,e)
            end
        end
    end
    local partial=false
    for _,v in ipairs(ids) do if c.unresolved[v] then partial=true;break end end
    table.sort(ids)
    table.sort(allEdges,focused and edgeOrder or legacyEdgeOrder)
    local incoming,outgoing,depth,roots={},{},{},{}
    for _,v in ipairs(ids) do incoming[v]=0;outgoing[v]={} end
    for _,e in ipairs(allEdges) do
        incoming[e.to]=incoming[e.to]+1
        outgoing[e.from][#outgoing[e.from]+1]=e.to
    end
    for _,v in ipairs(ids) do if incoming[v]==0 then roots[#roots+1]=v;depth[v]=0 end end
    local ordered={}
    for _,v in ipairs(roots) do
        ordered[#ordered+1]=v
        for _,n in ipairs(outgoing[v]) do
            depth[n]=math.max(depth[n] or 0,depth[v]+1)
            incoming[n]=incoming[n]-1
            if incoming[n]==0 then roots[#roots+1]=n end
        end
    end
    local cyclic=#ordered<#ids
    if cyclic then
        local displayed={}
        for _,v in ipairs(ordered) do displayed[v]=true end
        for _,v in ipairs(ids) do if not displayed[v] then ordered[#ordered+1]=v;depth[v]=nil end end
    end
    local s=snapshot or AT.GetLevelGuideQuestSearchSnapshot()
    if not plain(s) or type(s)~="table" or not field(s,"guid") or player()~=s.guid or s.owner~=AT.char or type(s.logged)~="table"
        or type(s.completed)~="table" or type(s.status)~="table" then s=nil end
    local nodes,edges,relatedSet,current,nCurrent={},{},{},nil,0
    for _,v in ipairs(ordered) do
        local row=rowCopy(c.byID[v])
        row.status,row.depth,row.selected=row.source=="internal" and "unknown" or progress(v,s),depth[v],v==q
        nodes[#nodes+1]=row
        if row.status=="in_progress" or row.status=="ready" then current=v;nCurrent=nCurrent+1 end
        if not focused then
            for key in pairs(c.related[v] or {}) do if not have[key] then relatedSet[key]=true end end
        end
    end
    for _,e in ipairs(allEdges) do edges[#edges+1]={from=e.from,to=e.to,kind=e.kind,group=e.group,witnessBuild=e.witnessBuild} end
    local related={}
    for v in pairs(relatedSet) do related[#related+1]=rowCopy(c.byID[v]) end
    table.sort(related,function(a,b)return a.id<b.id end)
    local result={nodes=nodes,edges=edges,currentQuestID=nCurrent==1 and current or nil,related=related,
        chainCoverage=(partial or cyclic) and "partial" or #edges==0 and "unknown" or "connected",hasCycle=cyclic}
    if focused then
        local external={}
        for _,v in ipairs(ids) do
            for _,e in ipairs(c.byNode[v] or {}) do
                if e.to==v and not got[e] and (e.kind=="hard_all" or e.kind=="hard_any") then
                    local source=c.byID[e.from]
                    local stage=progress(e.from,s)
                    local req={from=e.from,to=e.to,kind=e.kind,group=e.group,witnessBuild=e.witnessBuild,
                        title=source.title,zoneLabel=source.zoneLabel,status=stage}
                    if stage~="unknown" then req.satisfied=stage=="completed" end
                    external[#external+1]=req
                end
            end
        end
        table.sort(external,edgeOrder)
        result.externalRequirements=external
        result.selectedQuestID=q
    end
    return result
end

function AT.GetLevelGuideQuestSearchChain(q,snapshot)
    return searchChain(q,snapshot,false)
end

function AT.GetLevelGuideQuestSearchPath(q,snapshot)
    return searchChain(q,snapshot,true)
end
