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
            local row={id=q,title=name,zoneKey=key,zoneLabel=label,level=level,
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
    local function rel(a,b)
        if not byID[a] or not byID[b] or byID[a].source=="internal" or byID[b].source=="internal" then return end
        related[a]=related[a] or {};related[b]=related[b] or {}
        related[a][b]=true;related[b][a]=true
    end
    for to,list in pairs(db.GuideChainPredecessors or {}) do
        for _,from in ipairs(list) do
            if not hard[from..":"..to] then
                if heldBack[from]==to then unresolved[from]=true
                elseif different[from]==to or id(nextFor[from]) and nextFor[from]~=to then rel(from,to)
                else edge(from,to,"sequence") end
            end
        end
    end
    for from,to in pairs(nextFor) do
        if heldBack[from]==to then unresolved[from]=true
        elseif different[from]==to then rel(from,to)
        elseif id(to) and not hard[from..":"..to] then edge(from,to,"sequence") end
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
function AT.GetLevelGuideQuestSearchChain(q,snapshot)
    if not id(q) then return end
    local c=build()
    if not c.byID[q] then return end
    local ids,have,allEdges,got={q},{[q]=true},{},{}
    local partial=false
    for _,v in ipairs(ids) do
        if c.unresolved[v] then partial=true end
        for _,e in ipairs(c.byNode[v] or {}) do
            if not got[e] then got[e]=true;allEdges[#allEdges+1]=e end
            local n=e.from==v and e.to or e.from
            if not have[n] then have[n]=true;ids[#ids+1]=n end
        end
    end
    table.sort(ids)
    table.sort(allEdges,function(a,b) if a.from~=b.from then return a.from<b.from end
        if a.to~=b.to then return a.to<b.to end
        return a.kind<b.kind end)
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
        for key in pairs(c.related[v] or {}) do if not have[key] then relatedSet[key]=true end end
    end
    for _,e in ipairs(allEdges) do edges[#edges+1]={from=e.from,to=e.to,kind=e.kind,group=e.group,witnessBuild=e.witnessBuild} end
    local related={}
    for v in pairs(relatedSet) do related[#related+1]=rowCopy(c.byID[v]) end
    table.sort(related,function(a,b)return a.id<b.id end)
    return {nodes=nodes,edges=edges,currentQuestID=nCurrent==1 and current or nil,related=related,
        chainCoverage=(partial or cyclic) and "partial" or #edges==0 and "unknown" or "connected",hasCycle=cyclic}
end
