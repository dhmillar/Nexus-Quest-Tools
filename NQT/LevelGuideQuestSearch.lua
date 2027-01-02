local _,AT=...
local orderKey=AT.TakeOrderSearchKey and AT.TakeOrderSearchKey()
local floor,min,max=math.floor,math.min,math.max
local ink,gold,muted={.94,.91,.84,1},{1,.80,.49,1},{.70,.67,.61,1}
local cold={.64,.65,.67,1}
local pickupAreaInk={.58,.88,.92,1}
local pickupAreaLabel="Pickup area (approx.)"
local npcOfferAreaLabel="Quest location (approx.)"
local completedGreen={.36,1,.29,1}
local tone={
    completed={"Completed",cold},
    in_progress={"In progress",{.40,.82,.92,1}},
    failed={"Failed",{.96,.53,.45,1}},
    unavailable={"In log · unavailable",{.96,.68,.38,1}},
    ready={"Ready to turn in",{.58,.89,.65,1}},
    not_completed={"Not completed",gold},
    unknown={"Progress unknown",muted},
}
local edgeTone={hard_all={.75,.59,.34,1},hard_any={.69,.60,.87,1},
    breadcrumb={.47,.65,.66,1},sequence={.53,.55,.57,1}}
local function payload(v,t)
    return (not issecretvalue or not issecretvalue(v)) and type(v)==t
end
local function idOf(v)
    return payload(v,"number") and v>0 and v<2147483648 and floor(v)==v and v
end
local function s(v,d)
    return payload(v,"string") and v~="" and v or d
end
local function tab(v)
    if payload(v,"table") then return v end
end
local function xpInt(n)
    return payload(n,"number") and n>=0 and n<17592186044416 and floor(n) or 0
end
local function formattedXP(n)
    local t=tostring(xpInt(n))
    return t:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
end
local function xpHeadline(data,filterHeader)
    if not data then return "Remaining: unknown" end
    if data.levelOnlyCap or data.capped then return "Remaining: level cap" end
    local r,e=xpInt(data.reportedXP),xpInt(data.estimatedXP)
    local estimated=xpInt(data.estimatedCount)>0
    local reported=xpInt(data.reportedCount)>0
    if not data.unavailable and (r+e>0 or estimated or reported) then
        -- Exact zero is a known reward, not an empty subtotal. Show partial
        -- coverage on both the whole-filter and connected-chain headers.
        local partial=xpInt(data.unknownCount)>0 or xpInt(data.referenceCount)>0
        local amount=((e>0 or estimated) and "Est. " or "")..formattedXP(r+e).." XP"
        return partial and amount.." + ?" or "Remaining: "..amount
    end
    -- A source-backed inactive catalogue reference is not a confirmed
    -- available reward. Show a separate, compact reference label instead
    -- of concealing all known catalogue XP behind "unknown".
    if not data.unavailable and xpInt(data.referenceCount)>0 then
        local reference=(filterHeader and "Possible XP: " or "Ref. ")..formattedXP(data.referenceXP).." XP"
        return xpInt(data.unknownCount)>0 and reference.." + ?" or reference
    end
    if xpInt(data.unknownCount)>0 or xpInt(data.referenceCount)>0 or data.unavailable then return "Remaining: unknown" end
    return "Remaining: none known"
end
local function earnedHeadline(data)
    if not data then return "Earned XP: unrecorded" end
    local value=data.recorded>0 and formattedXP(data.xp).." XP earned" or "Earned XP: —"
    if data.partial and data.recorded>0 then return value..(" (%d quests)"):format(data.recorded) end
    if not data.partial and data.completed>0 then return value..(" (%d/%d)"):format(data.recorded,data.completed) end
    return value
end
local function xpFootnote(earned,data,scope)
    local history=not earned and "Earned XP unavailable."
        or earned.recorded==0 and "No earned XP available for these quests."
        or (formattedXP(earned.xp).." XP paid across "..earned.recorded..(earned.recorded==1 and " completed quest." or " completed quests."))
    if earned and earned.completed>0 then
        history=history..(" Earned XP available for %d of %s%d completed quests."):format(
            earned.recorded,earned.partial and "at least " or "",earned.completed)
    end
    history=scope..". "..history
        .." Earlier unrecorded completions have unknown XP, not zero. One-time quest payments only."
    if data and (data.levelOnlyCap or data.capped) then return history.." Level cap reached; no further leveling XP." end
    if not data then return history.." Remaining rewards unavailable." end
    return history..("\nRemaining rewards: %s XP game-reported + %s XP estimated. %s XP reference only (not included); %s without trusted rewards, %s excluded."):format(
        formattedXP(data.reportedXP),formattedXP(data.estimatedXP),formattedXP(data.referenceXP),
        formattedXP(data.unknownCount),formattedXP(data.excludedCount))
end

local function invoke(f,...)
    if type(f)~="function" then return end
    local ok,res,extra=pcall(f,...)
    if ok then return res,extra end
end
local function place(o,host,x,y,w,h)
    o:ClearAllPoints();o:SetPoint("TOPLEFT",host,"TOPLEFT",x,-y)
    o:SetSize(max(1,w),max(1,h))
end
local function trim(v)
    return (v:gsub("^%s+",""):gsub("%s+$",""))
end
local function clipped(t,v,w)
    t:SetWidth(max(1,w));t:SetText(v or "")
end
local function tip(frame,title,detail)
    if not GameTooltip or not title then return end
    GameTooltip:SetOwner(frame,"ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(title)
    if detail then GameTooltip:AddLine(detail,.85,.82,.76,true) end
    GameTooltip:Show()
end
local function hideTip(frame)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
end

-- Only explicit provider edges attach branches. Each quest appears once; additional
-- parents are described by ID and witness kind rather than a fictional serial step.
local function witness(row)
    if row.observedBuild then return "  /  Seen in build "..row.observedBuild end
    return ""
end
local function edgeKey(from,to,kind,group)
    return from..":"..to..":"..kind..":"..(group or "")
end

local function letter(n)
    local out=""
    repeat
        n=n-1;out=string.char(65+n%26)..out;n=floor(n/26)
    until n==0
    return out
end

-- A shared paid hard requirement can expose concurrent siblings, not
-- one canonical current step. Do not cycle between alternate options
-- for the same OR, or between linked stages of an unfinished branch.
local function concurrentLogSteps(active,nodes)
    if #active<2 or #active>40 then return end
    local held,parents,choices={},{},{}
    for i,q in ipairs(active) do
        if not q.depth then return end
        held[q.id]=true
        local same={}
        for _,e in ipairs(q.incoming) do
            local from=nodes[e.from]
            if e.kind=="hard_all" and from and from.state=="completed" and (i==1 or parents[e.from]) then
                same[e.from]=true
            end
        end
        if not next(same) then return end
        parents=same
        for _,e in ipairs(q.after) do
            if e.kind=="hard_any" then
                local key=e.to..":"..(e.group or "")
                if choices[key] and choices[key]~=q.id then return end
                choices[key]=q.id
            end
        end
    end
    local steps={}
    for _,q in ipairs(active) do
        local queue,seen={q.id},{[q.id]=true}
        for _,id in ipairs(queue) do
            for _,e in ipairs(nodes[id].after) do
                if held[e.to] then return end
                if not seen[e.to] then
                    if #queue>=128 then return end
                    seen[e.to]=true;queue[#queue+1]=e.to
                end
            end
        end
        steps[#steps+1]=q.id
    end
    return steps
end

-- Full component and highlighted strand are different scopes. Only the
-- provider's typed connected edges can draw a stroke; nearby or related
-- quest records do not enter this chart. The same stage keeps its number
-- across paging and changes in the selected strand.
local function readTree(data,focused,selected)
    local result={rows={},index={},related={},links={},lanes=0,current=nil,tail=false}
    if not data then return result end
    local strand,focusLinks={},{}
    result.faction=data.characterSide==1 and 1 or data.characterSide==2 and 2 or nil
    result.missingChoices={}
    for _,m in ipairs(tab(data.missingChoices) or {}) do
        if tab(m) and idOf(m.to) and idOf(m.count) and s(m.group,nil) then
            local list=result.missingChoices[m.to] or {}
            list[#list+1]=m;result.missingChoices[m.to]=list
        end
    end
    for _,q in ipairs(focused and tab(focused.nodes) or {}) do
        if tab(q) and idOf(q.id) then strand[q.id]=true end
    end
    for _,e in ipairs(focused and tab(focused.edges) or {}) do
        if tab(e) and idOf(e.from) and idOf(e.to) and edgeTone[s(e.kind,"")] then
            local group=s(e.group,nil) or (idOf(e.group) and tostring(e.group))
            focusLinks[edgeKey(e.from,e.to,e.kind,group)]=true
        end
    end
    local nodes,all,roots={},{},{}
    for _,q in ipairs(tab(data.nodes) or {}) do
        if tab(q) and idOf(q.id) and not nodes[q.id] then
            local state=s(q.status,"unknown")
            nodes[q.id]={id=q.id,title=s(q.title,("Quest #%d"):format(q.id)),onPath=strand[q.id]==true or q.id==selected,
                observedBuild=idOf(q.observedBuild),zoneLabel=s(q.zoneLabel,"Unknown area"),
                state=tone[state] and state or "unknown",incoming={},after={},depth=0}
            all[#all+1]=q.id
        end
    end
    local dedup={}
    for _,e in ipairs(tab(data.edges) or {}) do
        if tab(e) and idOf(e.from) and idOf(e.to) and e.from~=e.to and nodes[e.from] and nodes[e.to]
            and edgeTone[s(e.kind,"")] then
            local group=s(e.group,nil) or (idOf(e.group) and tostring(e.group))
            local sig=edgeKey(e.from,e.to,e.kind,group)
            if not dedup[sig] then
                dedup[sig]=true
                local child,parent=nodes[e.to],nodes[e.from]
                local link={from=e.from,to=e.to,kind=e.kind,group=group,witnessBuild=idOf(e.witnessBuild),
                    onPath=focusLinks[sig]==true,fromTitle=parent.title,toTitle=child.title,fromState=parent.state,
                    optionSide=e.optionSide,targetSide=e.targetSide}
                child.incoming[#child.incoming+1]=link
                parent.after[#parent.after+1]=link
                result.links[#result.links+1]=link
            end
        end
    end
    local pending={}
    for id,node in pairs(nodes) do
        pending[id]=#node.incoming
        if pending[id]==0 then roots[#roots+1]=id end
        table.sort(node.incoming,function(a,b)
            if a.kind~=b.kind then return a.kind<b.kind end
            if a.group~=b.group then return (a.group or "")<(b.group or "") end
            return a.from<b.from
        end)
        local nonGateOnly=#node.incoming>0 and #node.after==0
        for _,e in ipairs(node.incoming) do
            if e.kind=="hard_all" or e.kind=="hard_any" then nonGateOnly=false;break end
        end
        if nonGateOnly then
            for _,e in ipairs(node.incoming) do
                for _,peerLink in ipairs(nodes[e.from].after) do
                    if peerLink.to~=id then node.sideLeaf=true;break end
                end
                if node.sideLeaf then break end
            end
        end
    end
    table.sort(roots)
    local seen={}
    for _,id in ipairs(roots) do
        local row=nodes[id]
        seen[id]=true
        for _,e in ipairs(row.after) do
            local child=nodes[e.to]
            child.depth=max(child.depth,row.depth+1)
            pending[e.to]=pending[e.to]-1
            if pending[e.to]==0 then roots[#roots+1]=e.to end
        end
    end
    for _,id in ipairs(all) do
        if not seen[id] then nodes[id].depth=nil;result.cycle=true end
    end
    table.sort(all,function(a,b)
        local d1,d2=nodes[a].depth or math.huge,nodes[b].depth or math.huge
        return d1==d2 and a<b or d1<d2
    end)
    local levels,numbers,active={},{},{}
    for _,id in ipairs(all) do
        local row=nodes[id]
        if row.depth then levels[row.depth]=(levels[row.depth] or 0)+1 end
    end
    for _,id in ipairs(all) do
        local row=nodes[id]
        result.rows[#result.rows+1]=row;result.index[id]=#result.rows
        if row.state=="in_progress" or row.state=="ready" then active[#active+1]=row end
        if row.depth then
            local d=row.depth
            numbers[d]=(numbers[d] or 0)+1
            row.step=tostring(d+1)..(levels[d]>1 and letter(numbers[d]) or "")
        end
    end
    result.edgeCount=#result.links
    local current=idOf(data.currentQuestID)
    local q=current and nodes[current]
    if q and (q.state=="in_progress" or q.state=="ready") then result.current=current end
    local coverage=tab(data.chainCoverage)
    result.tail=coverage and coverage.truncated==true or data.truncated==true or data.chainCoverage=="partial"
    result.cycle=result.cycle or data.hasCycle==true
    if not (result.cycle or result.current) then result.logQuests=concurrentLogSteps(active,nodes) end
    return result
end

local relationRank={hard_all=4,hard_any=3,sequence=2,breadcrumb=1}
-- Draw one deterministic visual spine, not a promise of exclusive quest
-- order. Every remaining verified node is held in a named branch. Selecting
-- a different quest recomputes the spine, but never its global step numbers.
local function arrangeTree(tree,selected)
    local main,groups,owner,byID={}, {}, {}, {}
    tree.spine,tree.groups,tree.groupFor,tree.groupByID=main,groups,owner,byID
    for _,q in ipairs(tree.rows) do byID[q.id]=q end
    local focus=byID[selected]
    if not focus then return end
    local function nextBest(cur,links,backward,remaining)
        local best,bestKey,bestEnd,bestDepth
        for _,e in ipairs(links) do
            local target=byID[backward and e.from or e.to]
            if target and target.depth and cur.depth and (backward and target.depth<cur.depth or not backward and target.depth>cur.depth) then
                local key=(e.kind=="breadcrumb" and 0 or 100)+(e.onPath and 50 or 0)
                local terminal=remaining and remaining[target.id] or target.depth
                local depth=relationRank[e.kind]
                if not best or key>bestKey or key==bestKey and (terminal>bestEnd
                    or terminal==bestEnd and (depth>bestDepth or depth==bestDepth and target.id<best.id)) then
                    best,bestKey,bestEnd,bestDepth=target,key,terminal,depth
                end
            end
        end
        return best
    end
    local backward,remaining={},{}
    for i=#tree.rows,1,-1 do
        local q=tree.rows[i]
        local reach=0
        for _,e in ipairs(q.after) do
            if remaining[e.to]~=nil then reach=max(reach,1+remaining[e.to]) end
        end
        remaining[q.id]=reach
    end
    local q=nextBest(focus,focus.incoming,true)
    while q do backward[#backward+1]=q;q=nextBest(q,q.incoming,true) end
    for i=#backward,1,-1 do main[#main+1]=backward[i] end
    main[#main+1]=focus
    q=nextBest(focus,focus.after,false,remaining)
    while q do main[#main+1]=q;q=nextBest(q,q.after,false,remaining) end
    local positions,spineEdge={},{}
    for i,row in ipairs(main) do row.main=true;positions[row.id]=i end
    for i=1,#main-1 do
        local from,to=main[i],main[i+1]
        local best
        for _,e in ipairs(from.after) do
            if e.to==to.id and (not best or (e.onPath and 10 or 0)+relationRank[e.kind]
                >(best.onPath and 10 or 0)+relationRank[best.kind]) then best=e end
        end
        if best then spineEdge[best]=true end
    end
    tree.spineEdges=spineEdge
    -- Nearest earlier and later spine boundaries are directional. A root
    -- that feeds the spine (e.g. another prerequisite at a join) belongs
    -- just before that merge, not at the unrelated beginning of the list.
    local earlier,later={},{}
    for _,row in ipairs(tree.rows) do
        local prev
        for _,e in ipairs(row.incoming) do
            local i=positions[e.from] or earlier[e.from]
            if i and (not prev or i>prev) then prev=i end
        end
        earlier[row.id]=prev
    end
    for i=#tree.rows,1,-1 do
        local row=tree.rows[i]
        local nextPos
        for _,e in ipairs(row.after) do
            local n=positions[e.to] or later[e.to]
            if n and (not nextPos or n<nextPos) then nextPos=n end
        end
        later[row.id]=nextPos
    end
    local groupIndex={}
    tree.groupByID=groupIndex
    for _,row in ipairs(tree.rows) do
        if not row.main then
            local incoming
            for _,e in ipairs(row.incoming) do
                local g=owner[e.from]
                if g and (not incoming or g.id<incoming.id) then incoming=g end
            end
            local after=earlier[row.id]
            local before=later[row.id]
            row.slot=after or before and max(0,before-1) or #main
            local group=incoming
            if not group then
                group={id=row.id,root=row,rows={},slot=row.slot,joins={},entrance=after and main[after].id or nil,alternatives={}}
                groups[#groups+1]=group;groupIndex[group.id]=group
            end
            -- All members appear under a stable per-root heading.
            -- If later choices have another real parent on the spine,
            -- their node can appear later, never ahead of that fact.
            row.slot=max(row.slot,group.slot)
            group.rows[#group.rows+1]=row
            owner[row.id]=group
        end
    end
    for _,e in ipairs(tree.links) do
        local origin,destination=owner[e.from],owner[e.to]
        if origin and origin~=destination then origin.joins[#origin.joins+1]=e end
        if destination and origin~=destination and e.to==destination.root.id then
            destination.alternatives[#destination.alternatives+1]=e
        end
    end
end

local function branchSummary(g)
    local count=#g.rows
    local text=("%d %s"):format(count,count==1 and "quest" or "quests")
    local seen,labels,proof={}, {}, nil
    for _,e in ipairs(g.joins) do
        local k=e.to..":"..e.kind
        if not seen[k] then
            seen[k]=true
            local action=e.kind=="hard_all" and "Required for " or e.kind=="hard_any" and "Option for "
                or e.kind=="breadcrumb" and "Optional lead to " or "Joins "
            labels[#labels+1]=action..e.toTitle
            if not proof or relationRank[e.kind]>relationRank[proof] then proof=e.kind end
        end
    end
    if #labels>0 then return text,labels,proof end
    local optional=g.root.sideLeaf
    for _,e in ipairs(g.alternatives) do optional=optional or e.kind=="breadcrumb" end
    return text,{optional and "Optional side branch" or "Separate branch"},"breadcrumb"
end

local function projectTree(tree,expanded)
    local view={rows={},index={},stubs={},links={},lanes=1}
    local buckets={}
    for i=0,#tree.spine do buckets[i]={} end
    -- A real join can be exposed from a different opened branch without
    -- cloning the quest card. The supplying branch heading still says how
    -- many of its own rows can be revealed.
    local joins={}
    for _,g in ipairs(tree.groups) do
        if expanded[g.id] then
            for _,e in ipairs(g.joins) do
                if tree.groupFor[e.to] then joins[e.to]=true end
            end
        end
    end
    for _,g in ipairs(tree.groups) do
        local visible=expanded[g.id]==true
        local count,labels,proof=branchSummary(g)
        local stub={stub=true,group=g,title=g.root.title,step=g.root.step,count=#g.rows,
            summary=count,labels=labels,proof=proof,open=visible,slot=g.slot,source=g.id}
        local place=buckets[g.slot]
        place[#place+1]=stub
        for _,q in ipairs(g.rows) do
            if visible or joins[q.id] then local b=buckets[q.slot];b[#b+1]=q end
        end
    end
    local function append(q)
        view.rows[#view.rows+1]=q
        if q.stub then view.stubs[q.group.id]=#view.rows else view.index[q.id]=#view.rows end
    end
    for i=0,#tree.spine do
        local list=buckets[i]
        table.sort(list,function(a,b)
            local x=tree.index[a.source or a.id]
            local y=tree.index[b.source or b.id]
            if x~=y then return x<y end
            return a.stub==true and b.stub~=true
        end)
        for _,entry in ipairs(list) do append(entry) end
        if tree.spine[i+1] then append(tree.spine[i+1]) end
    end
    local function nearest(id)
        local direct=view.index[id]
        if direct then return direct end
        local group=tree.groupFor[id]
        return group and view.stubs[group.id],group
    end
    local dedup={}
    for _,e in ipairs(tree.links) do
        local first,a=nearest(e.from)
        local last,b=nearest(e.to)
        local from,to=tree.rows[tree.index[e.from]],tree.rows[tree.index[e.to]]
        if first and last and first<last and from.depth and to.depth and from.depth<to.depth then
            local key=first..":"..last..":"..e.kind..":"..(e.group or "")
            if not dedup[key] then
                dedup[key]=true
                view.links[#view.links+1]={from=e.from,to=e.to,kind=e.kind,group=e.group,onPath=tree.spineEdges[e]==true,
                    first=first,last=last,fromStub=a~=nil,toStub=b~=nil,source=e}
            end
        end
    end
    -- A folded heading is a real endpoint when closed; when expanded it
    -- remains attached to the branch root via a UI-only connector.
    for _,g in ipairs(tree.groups) do
        local first,last=view.stubs[g.id],view.index[g.id]
        if first and last and first<last then
            view.links[#view.links+1]={from=g.id,to=g.id,kind="breadcrumb",header=true,
                first=first,last=last,fromStub=true}
        end
    end
    table.sort(view.links,function(a,b)
        if a.first~=b.first then return a.first<b.first end
        if (a.onPath==true)~=(b.onPath==true) then return a.onPath==true end
        if a.last~=b.last then return a.last<b.last end
        if a.kind~=b.kind then return a.kind<b.kind end
        if a.from~=b.from then return a.from<b.from end
        return a.to<b.to
    end)
    local occupied={}
    for _,e in ipairs(view.links) do
        local lane=e.onPath and 1 or 2
        if not e.onPath then
            while occupied[lane] and occupied[lane]>e.first do lane=lane+1 end
            occupied[lane]=e.last
        end
        e.lane=lane;view.lanes=max(view.lanes,lane)
    end
    return view
end

-- This lens answers "what is proven necessary for this quest?" Walk only
-- backwards through hard_all. An any-one group is a condition, not one
-- specified quest; do not display or walk any unchosen alternatives.
-- Native next pointers, breadcrumbs and downstream handoffs aren't gates.
local function requiredTree(tree,selected)
    local view={rows={},index={},stubs={},links={},lanes=1,isRequiredView=true,
        requiredCount=0,requiredDone=0,requiredUnknown=0,choiceCount=0,choicesDone=0,
        choicesActive=0,choicesUnknown=0,choicesForeign=0,unknownChoices=0,choiceGroups={}}
    local focus=tree.index[selected] and tree.rows[tree.index[selected]]
    if not focus then return view end
    local queue,visited={selected},{[selected]=true}
    local neededFor,incoming,anyGroup,edges,seenEdges={},{},{},{},{}
    local function groupFor(node,name,targetSide)
        local key="required-choice:"..node.id..":"..name
        local g=anyGroup[key]
        if not g then
            g={id=key,target=node.id,targetTitle=node.title,seen={},options={},scopes={},
                targetSide=targetSide,faction=tree.faction}
            anyGroup[key]=g
            view.choiceGroups[key]=g
            view.choiceCount=view.choiceCount+1
        elseif targetSide~=nil and g.targetSide~=nil and targetSide~=g.targetSide then
            g.scopeUnknown=true
        elseif g.targetSide==nil then g.targetSide=targetSide end
        return g
    end
    for _,id in ipairs(queue) do
        local node=tree.rows[tree.index[id]]
        local proof={}
        incoming[id]=proof
        for _,e in ipairs(node.incoming) do
            if e.kind=="hard_all" then
                if not visited[e.from] then
                    if #queue<512 then queue[#queue+1]=e.from;visited[e.from]=true
                    else view.partialRequirements=true end
                end
                if visited[e.from] then
                    proof[#proof+1]=e
                    local key=e.from..":"..id
                    if not seenEdges[key] then
                        seenEdges[key]=true
                        local list=neededFor[e.from]
                        if not list then list={};neededFor[e.from]=list end
                        list[#list+1]=node.title
                        edges[#edges+1]=e
                    end
                end
            elseif e.kind=="hard_any" then
                proof[#proof+1]=e
                if e.group then
                    local group=groupFor(node,e.group,e.targetSide)
                    group.scoped=group.scoped or e.optionSide~=nil or e.targetSide~=nil
                    if not group.seen[e.from] then
                        group.seen[e.from]=true
                        local option=tree.rows[tree.index[e.from]]
                        if option then
                            group.options[#group.options+1]=option
                            group.scopes[e.from]=e.optionSide
                        else group.unknown=true end
                    end
                else view.unknownChoices=view.unknownChoices+1 end
            end
        end
        for _,m in ipairs(tree.missingChoices[id] or {}) do
            local group=groupFor(node,m.group,m.targetSide)
            group.scoped=group.scoped or m.scoped==true
            group.missing=m.count
            group.missingBySide=tab(m.bySide) or {}
            view.partialRequirements=true
        end
    end
    local function append(raw,targets)
        local row={}
        for k,v in pairs(raw) do row[k]=v end
        row.main=true
        row.step=nil
        row.incoming=incoming[raw.id] or {}
        row.sideLeaf=nil
        row.requiredLens=true
        row.requirementLabel=targets and "Required" or "Selected quest"
        row.requirementTargets=targets
        view.rows[#view.rows+1]=row;view.index[row.id]=#view.rows
    end
    -- Establish display order independently of unrelated weak sequence
    -- or breadcrumb conflicts in the full story graph.
    local indegree,children={},{}
    for _,id in ipairs(queue) do indegree[id]=0;children[id]={} end
    for _,e in ipairs(edges) do
        indegree[e.to]=indegree[e.to]+1
        children[e.from][#children[e.from]+1]=e.to
    end
    local ready,ordered,placed={},{},{}
    local function add(id)
        local i=#ready+1
        while i>1 and tree.index[id]<tree.index[ready[i-1]] do ready[i]=ready[i-1];i=i-1 end
        ready[i]=id
    end
    for _,id in ipairs(queue) do if indegree[id]==0 then add(id) end end
    while #ready>0 do
        local id=table.remove(ready,1)
        ordered[#ordered+1]=id;placed[id]=true
        for _,child in ipairs(children[id]) do
            indegree[child]=indegree[child]-1
            if indegree[child]==0 then add(child) end
        end
    end
    if #ordered<#queue then
        view.partialRequirements=true
        for _,raw in ipairs(tree.rows) do
            if visited[raw.id] and not placed[raw.id] then ordered[#ordered+1]=raw.id end
        end
    end
    for _,id in ipairs(ordered) do
        if id~=selected then append(tree.rows[tree.index[id]],neededFor[id]) end
    end
    append(focus)
    view.requiredCount=#view.rows-1
    for _,row in ipairs(view.rows) do
        if row.id~=selected then
            if row.state=="completed" then view.requiredDone=view.requiredDone+1
            elseif row.state=="unknown" then view.requiredUnknown=view.requiredUnknown+1 end
        end
    end
    for _,group in pairs(view.choiceGroups) do
        local side=group.faction
        group.inScope={};group.available=0
        local missing=group.missingBySide or {}
        group.missingRelevant=group.scoped and side
            and ((missing[0] or 0)+(missing[side] or 0)) or group.missing or 0
        group.foreignTarget=group.targetSide and group.targetSide>0 and side and group.targetSide~=side or nil
        for _,option in ipairs(group.options) do
            local scope=group.scopes[option.id]
            local applicable=not group.scopeUnknown and (not group.scoped or side) and not group.foreignTarget
                and (not scope or scope==0 or scope==side)
            group.inScope[option.id]=applicable and true or false
            if applicable then
                group.available=group.available+1
                local state=option.state
                group.done=group.done or state=="completed" or nil
                group.active=group.active or state=="ready" or state=="in_progress" or nil
                group.unknown=group.unknown or state=="unknown" or nil
            end
        end
        group.unknown=group.unknown or group.scopeUnknown or group.scoped and not side or group.missingRelevant>0 or nil
        if group.foreignTarget then view.choicesForeign=view.choicesForeign+1
        elseif group.done then view.choicesDone=view.choicesDone+1
        elseif group.active then view.choicesActive=view.choicesActive+1
        elseif group.unknown then view.choicesUnknown=view.choicesUnknown+1 end
    end
    local occupied={}
    table.sort(edges,function(a,b)
        if view.index[a.from]~=view.index[b.from] then return view.index[a.from]<view.index[b.from] end
        return view.index[a.to]<view.index[b.to]
    end)
    for _,e in ipairs(edges) do
        local first,last=view.index[e.from],view.index[e.to]
        if placed[e.from] and placed[e.to] and first<last then
            local lane=1
            while occupied[lane] and occupied[lane]>first do lane=lane+1 end
            occupied[lane]=last
            view.links[#view.links+1]={from=e.from,to=e.to,kind=e.kind,first=first,last=last,lane=lane}
            view.lanes=max(view.lanes,lane)
        else view.partialRequirements=true end
    end
    return view
end

-- One optional lens for earlier recorded context. Never walk downstream,
-- or through hard_any (which would imply choosing every alternative).
-- Branches that cannot reach this selection do not appear here.
local function addEarlier(tree,view,selected,show)
    if not view.index[selected] then return end
    local mandatory,seen,queue={},{[selected]=true},{selected}
    local earlierCount=0
    for _,row in ipairs(view.rows) do mandatory[row.id]=row end
    for _,id in ipairs(queue) do
        local row=tree.rows[tree.index[id]]
        for _,e in ipairs(row.incoming) do
            if e.kind~="hard_any" and not seen[e.from] then
                if #queue<512 then
                    seen[e.from]=true;queue[#queue+1]=e.from
                    if not mandatory[e.from] then earlierCount=earlierCount+1 end
                else view.earlierPartial=true end
            end
        end
    end
    view.earlierCount=earlierCount
    if not show or earlierCount==0 then return end
    local list,index={},{}
    -- The full catalog order here is for context, never prerequisite gates.
    -- Preserve the focused view's already ordered required cards independently.
    local waiting,old={},1
    local function append(row)
        list[#list+1]=row;index[row.id]=#list
    end
    for _,row in ipairs(tree.rows) do
        if seen[row.id] and not mandatory[row.id] then
            local context={}
            for k,v in pairs(row) do context[k]=v end
            context.main=false;context.requiredLens=true;context.requirementLabel="Earlier quest"
            context.step=nil;context.sideLeaf=nil;context.contextEarlier=true;context.incoming={}
            for _,e in ipairs(row.incoming) do
                if seen[e.from] and e.kind~="hard_any" then context.incoming[#context.incoming+1]=e end
            end
            waiting[#waiting+1]=context
        elseif mandatory[row.id] then
            while view.rows[old] and index[view.rows[old].id] do old=old+1 end
            if view.rows[old] and row.id==view.rows[old].id then
                for _,context in ipairs(waiting) do append(context) end;waiting={}
                if row.id~=selected then append(view.rows[old]);old=old+1 end
            end
        end
    end
    for _,context in ipairs(waiting) do append(context) end
    for _,row in ipairs(view.rows) do
        if row.id~=selected and not index[row.id] then append(row) end
    end
    append(mandatory[selected])
    local links={}
    for _,e in ipairs(view.links) do
        links[#links+1]={from=e.from,to=e.to,kind=e.kind,first=index[e.from],last=index[e.to],lane=e.lane}
    end
    for _,e in ipairs(tree.links) do
        local from,to=index[e.from],index[e.to]
        if from and to and from<to and e.kind~="hard_any" and (not mandatory[e.from] or not mandatory[e.to]) then
            links[#links+1]={from=e.from,to=e.to,kind=e.kind,first=from,last=to,lane=2,contextEarlier=true}
        end
    end
    table.sort(links,function(x,y) return x.first~=y.first and x.first<y.first or x.first==y.first and x.last<y.last end)
    local occupied={}
    for _,e in ipairs(links) do
        local lane=e.contextEarlier and 2 or 1
        while occupied[lane] and occupied[lane]>e.first do lane=lane+1 end
        occupied[lane]=e.last;e.lane=lane
        view.lanes=max(view.lanes,lane)
    end
    view.rows,view.index,view.links=list,index,links
end

-- A grouped OR is itself a requirement, even if none of its members
-- is individually necessary. Use a distinct disclosure, not fake serial
-- steps or extra links to unrelated branches.
local function discloseRequirements(view,expanded)
    if not view.choiceCount or view.choiceCount==0 then return end
    local byTarget={}
    for _,group in pairs(view.choiceGroups) do
        local list=byTarget[group.target] or {}
        list[#list+1]=group;byTarget[group.target]=list
    end
    for _,list in pairs(byTarget) do table.sort(list,function(a,b)return a.id<b.id end) end
    local factionName={[1]="Alliance",[2]="Horde"}
    local rows,index={},{}
    for _,row in ipairs(view.rows) do
        for _,g in ipairs(byTarget[row.id] or {}) do
            local count=#g.options
            local opened=count>0 and expanded and expanded[g.id]==true
            local labels={("For: %s (#%d)"):format(g.targetTitle,g.target)}
            if (g.missing or 0)>0 then
                labels[#labels+1]=g.missing==1 and "One alternative is unavailable"
                    or ("%d alternatives unavailable"):format(g.missing)
            end
            for _,option in ipairs(g.options) do
                local state=tone[option.state or "unknown"][1]
                local where=factionName[g.scopes[option.id]]
                labels[#labels+1]=("%s (#%d) · %s%s"):format(option.title,option.id,where and (where.." · ") or "",state)
            end
            local side=factionName[g.faction]
            local line=g.foreignTarget and "Other faction" or g.done and "Choice met" or g.active and "In your log"
                or g.unknown and "Unknown" or "Choose one"
            local title=count==0 and "Options not listed"
                or g.foreignTarget and "Other faction's choices"
                or (g.missing or 0)>0 and ("%d listed option%s"):format(count,count==1 and "" or "s")
                or g.scoped and side and g.available<count and ("%d for %s"):format(g.available,side)
                or count==1 and "One known choice" or ("Any one of %d quests"):format(count)
            view.stubs[g.id]=#rows+1
            rows[#rows+1]={stub=true,choiceGroup=true,group=g,open=opened,proof="hard_any",main=true,
                canDisclose=count>0,title=title,summary=line,labels=labels}
            if opened then
                for _,option in ipairs(g.options) do
                    -- A separately proven mandatory row already owns its
                    -- canonical position; keep it listed in the choice
                    -- tooltip without duplicating or relabeling that row.
                    if not view.index[option.id] then
                        local copy={}
                        for k,v in pairs(option) do copy[k]=v end
                        copy.choiceOption=true;copy.main=false;copy.step=nil
                        copy.requiredLens=true;copy.onPath=false;copy.sideLeaf=nil
                        copy.requirementLabel="Option, not required";copy.requirementTargets=nil
                        copy.optionSide=factionName[g.scopes[option.id]]
                        copy.otherOption=not g.inScope[option.id] and g.faction and (g.foreignTarget
                            or g.scopes[option.id] and g.scopes[option.id]>0 and g.scopes[option.id]~=g.faction) or nil
                        copy.incoming={}
                        for _,e in ipairs(option.incoming) do
                            if e.kind=="hard_all" or e.kind=="hard_any" then copy.incoming[#copy.incoming+1]=e end
                        end
                        rows[#rows+1]=copy
                    end
                end
            end
        end
        rows[#rows+1]=row;index[row.id]=#rows
    end
    for _,e in ipairs(view.links) do e.first,e.last=index[e.from],index[e.to] end
    view.rows,view.index=rows,index
end

local connectorPaint={
    required={key="required",color={1,.82,.45},alpha=1,width=3.2,head=8},
    alternative={key="alternative",color={.76,.67,1},alpha=.95,width=2.6,head=8},
    story={key="earlier_recorded",color={.43,.76,.79},alpha=.90,width=2.3,head=7},
    optional={key="earlier_optional",color={.49,.65,.64},alpha=.67,width=1.7,head=6},
    later={key="later",color={.55,.56,.52},alpha=.55,width=1.6,head=6},
    other={key="side",color={.46,.51,.52},alpha=.49,width=1.35,head=5},
    sideHard={key="side_requirement",color={.59,.51,.34},alpha=.60,width=1.6,head=6},
    sideAny={key="side_alternative",color={.58,.51,.73},alpha=.66,width=1.6,head=6},
    branch={key="group_tab",color={.44,.49,.47},alpha=.36,width=1,head=0},
    folded={key="folded_branch",color={.44,.49,.47},alpha=.44,width=1.25,head=0},
}
-- Show which signed connectors actually lead to the selected quest. Only
-- all-of predecessors recurse: separate OR choices and later payouts are
-- never illuminated as mandatory work.
local function prepareConnectorEvidence(tree,view,selected)
    local hard,alternative,seen={}, {}, {[selected or 0]=true}
    local q={selected}
    for _,id in ipairs(q) do
        local row=tree.index[id] and tree.rows[tree.index[id]]
        for _,e in ipairs(row and row.incoming or {}) do
            if e.kind=="hard_all" then
                hard[e]=true
                if not seen[e.from] and #q<512 then q[#q+1]=e.from;seen[e.from]=true end
            elseif e.kind=="hard_any" then alternative[e]=true end
        end
    end
    local target=view.index[selected]
    local endArms,realArms={},0
    for _,e in ipairs(view.links) do
        local profile
        if e.header then profile=connectorPaint.branch
        elseif e.toStub or e.fromStub then profile=connectorPaint.folded
        elseif e.contextEarlier then profile=connectorPaint.optional
        elseif view.isRequiredView or hard[e.source] then profile=connectorPaint.required
        elseif alternative[e.source] then profile=connectorPaint.alternative
        elseif target and e.onPath and e.last<=target then
            profile=e.kind=="breadcrumb" and connectorPaint.optional or connectorPaint.story
        elseif e.onPath then profile=connectorPaint.later
        elseif e.kind=="hard_all" then profile=connectorPaint.sideHard
        elseif e.kind=="hard_any" then profile=connectorPaint.sideAny
        else profile=connectorPaint.other end
        e.profile=profile
        if profile.head>0 then
            realArms=realArms+1
            local list=endArms[e.last]
            if not list then list={};endArms[e.last]=list end
            list[#list+1]=e
        end
    end
    for _,list in pairs(endArms) do
        local n=#list
        local step=n>1 and min(7,17/(n-1)) or 0
        -- For a plain merge with one child, nest the longest (earliest)
        -- factual arm outside the shorter ones, and send it to the lowest
        -- tip. It reaches the same quest without touching another shaft.
        -- Disclosure links are not factual arms and cannot affect the fan.
        local simpleMerge=n>1 and n==realArms
        for i,e in ipairs(list) do
            local rank=simpleMerge and n+1-i or i
            if simpleMerge then e.visualLane=rank end
            e.endY=(rank-(n+1)/2)*step
            e.headHeight=n>1 and min(e.profile.head,max(.75,step-.75)) or e.profile.head
        end
    end
end

-- The authored Summon Felsteed referrals are optional, even where the
-- existing display topology uses witnessed chronological sequence edges.
-- Recognize only this complete recorded family; don't change any edge.
local function felsteedReferrals(tree)
    local at=tree and tree.index[4490]
    if not at or tree.cycle or #tree.rows~=5 or #tree.links~=4 then return end
    local destination=tree.rows[at]
    if destination.title~="Summon Felsteed" or destination.observedBuild~=false or #destination.incoming~=4 then return end
    local a,b,c,d=unpack(destination.incoming)
    if a.from~=3631 or b.from~=4487 or c.from~=4488 or d.from~=4489 then return end
    for _,e in ipairs(destination.incoming) do
        if e.kind~="sequence" or e.group~=false or e.to~=4490 or e.fromTitle~=destination.title
            or (e.from==4489 and e.witnessBuild~=71309)
            or (e.from~=4489 and e.witnessBuild~=false) then return end
        local referral=tree.rows[tree.index[e.from]]
        if not referral or referral.observedBuild~=(e.from==4489 and 71309 or false) then return end
    end
    return true
end

local function edgeCopy(row,verbose,optionalReferrals)
    if #row.incoming==0 then return row.depth==0 and "First quest" or "No confirmed earlier step" end
    local groups,ordered={},{}
    for _,e in ipairs(row.incoming) do
        local label=e.kind=="hard_all" and "Requires" or e.kind=="hard_any" and "Any of"
            or e.kind=="breadcrumb" and "Optional lead from" or "After"
        if optionalReferrals then
            label=e.witnessBuild and ("Optional referral (build "..e.witnessBuild.."):") or "Optional referrals:"
        elseif e.witnessBuild and e.kind=="sequence" then label="Build "..e.witnessBuild.." sequence after" end
        if e.kind=="hard_any" and not e.group then label="Alternative (grouping unknown):" end
        local k=e.kind..":"..(e.group or e.kind=="hard_any" and ("unverified:"..e.from) or e.witnessBuild or "")
        local g=groups[k]
        if not g then g={label=label,ids={},separate=e.kind=="hard_all"};groups[k]=g;ordered[#ordered+1]=g end
        local tag=verbose and ("%s (#%d)"):format(e.fromTitle,e.from)
            or (row.requiredLens and e.kind=="hard_any" and ("%s (#%d)"):format(e.fromTitle,e.from)
                or e.kind~="sequence" and e.fromTitle or "#"..e.from)
        if verbose and e.fromState=="completed" then tag=tag.." [completed]" end
        g.ids[#g.ids+1]=tag
    end
    local out={}
    for _,g in ipairs(ordered) do
        out[#out+1]=g.label.." "..table.concat(g.ids,g.label=="Any of" and " OR " or g.separate and " AND " or ", ")
    end
    return table.concat(out,verbose and "\n" or "  /  ")
end

local function branchState(row)
    if row.sideLeaf then return "Side quest · not required" end
    if row.main then return "On selected path" end
    return "Connected branch"
end

-- Only the selected quest owns these rows. The Guide provider preserves
-- recorded instructions for unheld steps and typed credits for held ones.
local function objectivePanel(pane,right,sheet,font,label)
    local panel=sheet(right,{.089,.078,.055,1})
    local title=font(panel,"Objectives",gold,"GameFontNormal")
    local tag=font(panel,"",muted)
    tag:SetJustifyH("RIGHT")
    local view=CreateFrame("ScrollFrame",nil,panel)
    local child=CreateFrame("Frame",nil,view)
    local body=label(child,"GameFontHighlightSmall","",ink)
    body:SetPoint("TOPLEFT",child,"TOPLEFT",0,0)
    body:SetJustifyV("TOP");body:SetWordWrap(true)
    if body.SetNonSpaceWrap then body:SetNonSpaceWrap(true) end
    child:SetSize(1,1);view:SetScrollChild(child)
    local bar=CreateFrame("Slider",nil,panel)
    bar:SetOrientation("VERTICAL");bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    local thumb=bar:GetThumbTexture()
    if thumb then thumb:SetSize(15,19) end
    bar:SetValueStep(1)
    local limit,offset,height,width=0,0,1,1
    local function scroll(y)
        offset=max(0,min(limit,y))
        view:SetVerticalScroll(offset)
    end
    bar:SetScript("OnValueChanged",function(_,value) scroll(limit-value) end)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel",function(_,delta)
        bar:SetValue(max(0,min(limit,limit-offset+delta*32)))
    end)
    local function fit()
        body:SetWidth(width)
        local content=max(height,math.ceil(body:GetStringHeight())+4)
        child:SetSize(width,content)
        local y=offset
        limit=content-height
        bar:SetMinMaxValues(0,max(1,limit))
        scroll(y);bar:SetValue(limit-offset);bar:SetShown(limit>0)
    end
    function panel:Layout(w,y,h)
        width,height=w-35,h-31
        place(self,right,0,y,w,h);place(self.rule,self,0,0,w,1)
        place(title,self,11,5,103,18);place(tag,self,116,5,w-128,18)
        place(view,self,11,26,width,height)
        place(bar,self,w-18,28,10,height-4)
        fit()
    end
    function panel:Refresh()
        local q=idOf(pane.selected)
        if not (q and pane.selectedRow and pane.selectedRow.id==q and pane.treeQuest==q) then q=nil end
        local tree=pane.tree
        if self.painted and self.tree==tree and self.quest==q and self.source==AT.GetLevelGuideObjectiveRows then return end
        self.painted=true
        self.tree,self.quest,self.source=tree,q,AT.GetLevelGuideObjectiveRows
        offset=0
        local lines={}
        if q then
            local rows,live=invoke(self.source,q)
            if self.tree~=tree or pane.tree~=tree or pane.selected~=q then return end
            local held=tab(C_QuestLog) and invoke(C_QuestLog.IsOnQuest,q)
            local current=payload(live,"boolean") and live and payload(held,"boolean") and held
            if tab(rows) and (current or payload(live,"boolean") and not live) then
                for _,row in ipairs(rows) do
                    local text=tab(row) and s(row.text)
                    if text and text:find("%S") then
                        if not current then text=text:gsub(": 0/(%d+)$"," x%1") end
                        local done=current and payload(row.done,"boolean") and row.done
                        lines[#lines+1]=(done and "|cff88d78a[+] " or "|cffe4bb67- |r")..text..(done and "|r" or "")
                    end
                end
            end
            if #lines==0 then
                local locale=invoke(GetLocale)
                local catalog=tab(AT.LevelGuideObjectiveSummaries)
                local summary=payload(locale,"string") and (locale=="enUS" or locale=="enGB") and catalog and s(catalog[q])
                if summary and summary:find("%S") then lines[1]=summary end
            end
        end
        if self.tree~=tree or pane.tree~=tree or self.quest~=q or q and pane.selected~=q then return end
        tag:SetText(q and ("#"..q) or "")
        body:SetText(#lines>0 and table.concat(lines,"\n") or q and "Objective details unavailable." or "Select a quest in the chain.")
        fit()
    end
    panel.body,panel.view,panel.bar=body,view,bar
    return panel
end

function AT.CreateLevelGuideQuestSearch(host,theme)
    local label,fill,button=theme.label,theme.fill,theme.button
    local pane=CreateFrame("Frame",nil,host)
    local function sheet(host,color)
        local f=CreateFrame("Frame",nil,host)
        fill(f,"BACKGROUND",color or {.074,.070,.058,1}):SetAllPoints()
        f.rule=fill(f,"BORDER",{.39,.32,.22,1})
        return f
    end
    local function font(host,value,c,template)
        local o=label(host,template or "GameFontHighlightSmall",value,c or ink)
        o:SetWordWrap(false)
        if o.SetMaxLines then o:SetMaxLines(1) end
        return o
    end
    local function field(host,limit)
        local f=CreateFrame("EditBox",nil,host,"InputBoxTemplate")
        f:SetAutoFocus(false);f:SetMaxLetters(limit)
        f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        f:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
        return f
    end
    local function command(host,caption,callback)
        local f=button(host,caption,30,20,0,0,callback)
        f.caption:SetWordWrap(false)
        return f
    end
    local function textAt(f,host,x,y,w,h,v)
        place(f,host,x,y,w,h)
        if v then f:SetText(v) end
    end
    local function available(f,yes)
        if yes then f:Enable() else f:Disable() end
        if f.SetAlpha then f:SetAlpha(yes and 1 or .43) end
    end
    local function absolute(f)
        return type(f.IsVisible)=="function" and f:IsVisible() or type(f.IsVisible)~="function" and pane:IsShown()
    end
    local left,right=sheet(pane,{.101,.088,.063,1}),sheet(pane,{.054,.052,.044,1})
    local bar=sheet(left,{.074,.070,.058,1})
    local tabs=sheet(pane,{.074,.070,.058,1})
    left:EnableMouse(true)
    pane.results,pane.chain,pane.searchBar=left,right,bar
    pane.objectives=objectivePanel(pane,right,sheet,font,label)
    pane.leftTabs,pane.leftMode,pane.mapCamera=tabs,"search",{zoom=1,x=.5,y=.5}
    pane.expandedBranches={}
    pane.fullChain=false
    local subtitle=font(pane,"Find quests, prerequisites and starting locations.",muted)
    local catalogStats=sheet(pane,{.102,.087,.060,1});pane.catalogStats=catalogStats
    pane.statsRule=fill(catalogStats,"BORDER",{.46,.33,.13,1})
    pane.statsTitle=font(catalogStats,"FILTER STATS",gold)
    pane.statsSeparator=fill(catalogStats,"BORDER",{.39,.29,.17,1})
    local resultTally=font(catalogStats,"",completedGreen);pane.resultTally=resultTally
    local resultEarned=font(catalogStats,"",completedGreen);pane.resultEarned=resultEarned
    local resultXP=font(catalogStats,"",gold);pane.resultXP=resultXP;resultXP:SetJustifyH("RIGHT")
    catalogStats:SetScript("OnEnter",function(self)
        tip(self,"Current quest filter",pane.resultXPFootnote or "Completed count and XP cover every match, not just this page.")
    end)
    catalogStats:SetScript("OnLeave",hideTip)
    catalogStats:EnableMouse(true)
    local searchTab=command(tabs,"Search",function() pane:ShowLeftTab("search") end)
    local mapTab=command(tabs,"Map",function() pane:ShowLeftTab("map") end)
    searchTab.rule=fill(searchTab,"ARTWORK",gold);mapTab.rule=fill(mapTab,"ARTWORK",gold)
    pane.searchTab,pane.mapTab,pane.browseResults=searchTab,mapTab,searchTab
    searchTab:SetScript("OnEnter",function(self) tip(self,"Quest list","Search by name or exact quest ID. Use Up and Down to highlight a visible result, then Enter to open it. Filter by zone.") end)
    searchTab:SetScript("OnLeave",hideTip)
    mapTab:SetScript("OnEnter",function(self) tip(self,"Quest giver map","Preview the quest giver. Click to pin the location.") end)
    mapTab:SetScript("OnLeave",hideTip)
    local search=field(bar,120);pane.search=search
    local searchHint=font(bar,"Search by name or #quest ID",muted)
    local zoneButton=command(bar,"All zones",function() pane:ToggleZones() end);pane.zoneButton=zoneButton
    zoneButton:SetScript("OnEnter",function(self) tip(self,pane.zoneLabel or "All zones","Search results only. Prerequisites may be in other zones.") end)
    zoneButton:SetScript("OnLeave",hideTip)
    local resultEmpty=font(left,"",muted);resultEmpty:SetWordWrap(true);if resultEmpty.SetMaxLines then resultEmpty:SetMaxLines(3) end
    local previous=command(left,"Prev",function() pane:StepResults(-1) end)
    local nextPage=command(left,"Next",function() pane:StepResults(1) end)
    pane.resultPrev,pane.resultNext=previous,nextPage
    local resultsNav=font(left,"",muted);resultsNav:SetJustifyH("CENTER")
    local rows,branches,zoneRows={},{},{}
    pane.resultRows,pane.branchRows,pane.zoneRows=rows,branches,zoneRows
    local hoveredRecordRow
    local function retireReboundTooltip(frame,before,after)
        -- A wheel repaint can reuse the widget under a stationary pointer.
        -- Do not keep explaining the previous quest or touch a foreign tip.
        if hoveredRecordRow~=frame or not (before and before.id) then return end
        if after and before.id==after.id and before.title==after.title and before.zoneLabel==after.zoneLabel
            and before.source==after.source and before.observedBuild==after.observedBuild then return end
        hoveredRecordRow=nil
        hideTip(frame)
    end
    local chainKicker=font(right,"QUEST CHAIN",gold)
    local proofKey=command(right,"Links",function() end)
    pane.linkLegend=proofKey
    proofKey:SetScript("OnEnter",function(self)
        tip(self,"Read the connectors","Gold: required quest. Violet: choose one. Teal: earlier story step. Gray: optional, later or separate branches.")
    end)
    proofKey:SetScript("OnLeave",hideTip)
    local chainTitle=font(right,"Select a quest",ink,"GameFontNormalLarge")
    local chainMeta=font(right,"",muted)
    local chainRewardBar=CreateFrame("Frame",nil,right)
    pane.chainRewardBar=chainRewardBar
    local chainEarned=font(chainRewardBar,"",completedGreen);pane.chainEarned=chainEarned
    local chainXP=font(chainRewardBar,"",gold);pane.chainXP=chainXP;chainXP:SetJustifyH("RIGHT")
    chainRewardBar:EnableMouse(true)
    chainRewardBar:SetScript("OnEnter",function(self)
        if pane.selected then tip(self,"Quest chain XP",pane.chainXPFootnote) end
    end)
    chainRewardBar:SetScript("OnLeave",hideTip)
    local chainLegend=font(right,"",muted)
    local chainStartLabel=font(right,"",muted);pane.chainStartLabel=chainStartLabel
    local chainEmpty=font(right,"",muted);chainEmpty:SetWordWrap(true);if chainEmpty.SetMaxLines then chainEmpty:SetMaxLines(3) end
    local chainStatus=font(right,"",muted);chainStatus:SetJustifyH("CENTER")
    local chainPrev=command(right,"Prev",function() pane:StepTree(-1) end)
    local chainNext=command(right,"Next",function() pane:StepTree(1) end)
    local chainMode=command(right,"Show full chain",function()
        pane:ToggleFullChain()
    end)
    pane.chainModeToggle=chainMode
    local earlierToggle=command(right,"Earlier steps",function() pane:ToggleEarlierSteps() end)
    pane.earlierStepsToggle=earlierToggle
    earlierToggle:SetScript("OnEnter",function(self)
        tip(self,pane.showEarlier and "Hide earlier quests" or "Show earlier quests",
            "Shows earlier story quests. These may not be required.")
    end)
    earlierToggle:SetScript("OnLeave",hideTip)
    chainMode:SetScript("OnEnter",function(self)
        tip(self,pane.fullChain and "Show required quests" or "Show full quest chain",
            "Story order and optional branches are not proofs of quest requirements.")
    end)
    chainMode:SetScript("OnLeave",hideTip)
    local jumpStart=command(right,"Start",function() pane.treeOffset=0;pane:PaintTree() end)
    local jumpMatch=command(right,"Jump to selected",function() pane:JumpTo(pane.selected) end)
    local jumpCurrent=command(right,"Current",function() pane:JumpCurrent() end)
    jumpCurrent:SetScript("OnMouseDown",function(self,mouse)
        if mouse=="LeftButton" then self.treePress=pane.tree or false end
    end)
    jumpCurrent:HookScript("OnHide",function(self)
        if self.treePress~=nil then self.treePress=false end
    end)
    jumpCurrent:SetScript("OnEnter",function(self)
        if pane.tree and pane.tree.logQuests then
            tip(self,"Jump between quests in your log","Reveals the next active branch without changing the selected quest or its map.")
        else tip(self,"Current quest","Jump to the active quest in this chain.") end
    end)
    jumpCurrent:SetScript("OnLeave",hideTip)
    local treeScroll=CreateFrame("Slider",nil,right);pane.treeScroll=treeScroll
    treeScroll:SetOrientation("VERTICAL")
    treeScroll:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    local thumb=treeScroll:GetThumbTexture()
    if thumb then thumb:SetSize(10,23) end
    treeScroll:SetValueStep(1);if treeScroll.SetObeyStepOnDrag then treeScroll:SetObeyStepOnDrag(true) end
    local track=fill(treeScroll,"BACKGROUND",{.21,.17,.12,1});track:SetPoint("TOP",0,2)
    track:SetPoint("BOTTOM",0,-2);track:SetWidth(2)
    treeScroll:SetScript("OnValueChanged",function(_,value)
        if pane.settingTreeScroll or not absolute(treeScroll) then return end
        local limit=max(0,(pane.treeCount or 0)-pane.treeCap)
        pane.treeOffset=max(0,min(limit,limit-floor(value+.5)));pane:PaintTree()
    end)

    local connectors={}
    pane.chainSegments=connectors
    local rail=CreateFrame("Frame",nil,right)
    pane.chainRail=rail
    pane.chainTitle,pane.chainMeta,pane.chainLegend,pane.chainEmpty=chainTitle,chainMeta,chainLegend,chainEmpty
    pane.chainPrev,pane.chainNext,pane.chainStart,pane.chainMatch,pane.chainCurrent=chainPrev,chainNext,jumpStart,jumpMatch,jumpCurrent
    local giverView=sheet(pane,{.071,.066,.054,1});pane.giverView=giverView
    local giverTitle=font(giverView,"QUEST GIVER MAP",gold)
    local mapMinus=command(giverView,"−",function() pane:ZoomGiverMap(-1,false) end)
    local mapPlus=command(giverView,"+",function() pane:ZoomGiverMap(1,false) end)
    local mapFit=command(giverView,"Fit",function() pane:ResetGiverMap() end)
    pane.mapMinus,pane.mapPlus,pane.mapFit=mapMinus,mapPlus,mapFit
    local chartLabel=font(giverView,"Select a quest",ink);chartLabel:SetJustifyH("CENTER")
    local mapCanvas=sheet(giverView,{.042,.049,.048,1});pane.giverCanvas=mapCanvas
    local mapEmpty=font(mapCanvas,"",muted);mapEmpty:SetJustifyH("CENTER");mapEmpty:SetWordWrap(true)
    if mapEmpty.SetMaxLines then mapEmpty:SetMaxLines(2) end
    local mapArtStatus=font(mapCanvas,"",muted);pane.mapArtStatus=mapArtStatus
    local markerPool,tiles={},{};pane.giverMarkers,pane.giverTiles=markerPool,tiles
    local location=font(giverView,"",muted);pane.giverLocation=location
    local objectNote=font(giverView,pickupAreaLabel,pickupAreaInk);pane.objectPickupNote=objectNote
    local recordedGiverNote=font(giverView,"",muted)
    if recordedGiverNote.SetMaxLines then recordedGiverNote:SetMaxLines(2) end
    recordedGiverNote:Hide()
    objectNote:Hide()
    -- Pure map art: unlike NPC ! markers this is not a button and never
    -- supplies choice, route, waypoint, inherited tooltip or click state.
    local objectMark=CreateFrame("Frame",nil,mapCanvas);pane.objectPickupMark=objectMark
    objectMark:EnableMouse(false);objectMark:Hide()
    for i=1,16 do
        local theta=2*math.pi*(i-1)/16
        local x,y=9*math.cos(theta),9*math.sin(theta)
        local dot=objectMark:CreateTexture(nil,"OVERLAY")
        dot:SetPoint("CENTER",objectMark,"CENTER",x,y);dot:SetSize(2.2,2.2)
        dot:SetColorTexture(.53,.91,.96,.96)
    end
    local core=objectMark:CreateTexture(nil,"OVERLAY")
    core:SetColorTexture(.55,.90,.94,1)
    core:SetPoint("CENTER",objectMark,"CENTER",0,0);core:SetSize(4,4)
    if core.SetRotation then core:SetRotation(math.pi*.25) end
    local chartPrev=command(giverView,"<",function() pane:MoveGiverChart(-1) end)
    local chartNext=command(giverView,">",function() pane:MoveGiverChart(1) end)
    local giverPrev=command(giverView,"<",function() pane:MoveGiverChoice(-1) end)
    local giverNext=command(giverView,">",function() pane:MoveGiverChoice(1) end)
    local pin=command(giverView,"Pin quest giver",function(self)
        if pane.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) then return end
        if not (absolute(self) and pane:IsShown() and pane.giverQuest==pane.selected and pane.giverChoice) then return end
        local outcome,confirmation=invoke(AT.PinLevelGuideQuestSearchGiver,pane.selected,pane.giverChoice,
            pane.owner,pane.character,pane.giverConfirm)
        pane.giverOutcome,pane.giverConfirm=outcome or "unavailable",confirmation
        if outcome=="stale" and pane.giverData and pane.giverData.currentRecordedContact then
            -- A failed click may never write a new point. Replace the stale
            -- marker with the newly observed choice or passive evidence.
            pane:LoadGiver()
        end
        pane:PaintGiver()
    end)
    local cancelPin=command(giverView,"Cancel",function(self)
        if absolute(self) then pane.giverConfirm=nil;pane.giverOutcome=nil;pane:PaintGiver() end
    end)
    pane.giverCancelPin=cancelPin
    pane.giverChartLabel,pane.giverPin=chartLabel,pin
    pane.giverChartPrev,pane.giverChartNext,pane.giverPrev,pane.giverNext=chartPrev,chartNext,giverPrev,giverNext
    local giverWhy={
        internal="Internal entry; no playable giver.", character="Character information unavailable.",
        restricted="Not for your race or class.", item="Starts from an item, not an NPC.",
        providedWinterfallLog="Donova Snowden supplies the log on acceptance.",
        providedLinkenSupplies="Eridan Bluewind supplies the bag on acceptance.",
        providedLinkenTotem="J.D. Collie supplies the Silver Totem on acceptance.",
        providedLinkenDonovaSword="Donova Snowden provides the tempered sword for this quest.",
        providedLinkenGaeriyanSword="Gaeriyan provides the tempered sword for this quest.",
        providedLinkenGravestone="Starts at the Conspicuous Gravestone; it supplies the sword.",
        providedLinkenFinalTotem="Linken provides the Silver Totem for this quest.",
        providedLinkenPackObject="Starts at the submerged A Small Pack object; the bag is supplied.",
        providedSanderClueObject="Starts at a world object; the treasure clue is supplied.",
        providedLowQuestObject="Starts at a world object; the quest item is supplied.",
        restrictedFaction="Horde quest.",
        restrictedAllianceFaction="Alliance quest.",
        object="Starts at a world object, not an NPC.", faction="No quest giver available for your faction.",
        chart="Quest map location unavailable.", missing="NPC location unavailable.",
        currentMapUnconfirmed="Pickup unconfirmed on this map.",
    }
    local pinWhy={
        replace="Replace active map pin…", switch="Use this map pin…", combat="Cannot pin in combat.",
        unsupported="This map does not support map pins.", unavailable="Waypoint status is unavailable.",
        failed="The game did not place the pin.", stale="Giver information changed. Select the quest again.",
        off="NQT is disabled.",
    }
    local function coordinate(v)
        return payload(v,"number") and v>=0 and v<=1
    end
    local function giverDetail(g)
        return ("%s  /  %.1f, %.1f\n%s"):format(g.area,g.x*100,g.y*100,
            g.source=="current" and "Confirmed on the game's offer map." or "Starting location; availability may vary.")
    end
    for _,ctrl in ipairs({chartLabel,location}) do
        -- Labels are not interactive; the adjacent map marker and pin
        -- offer the full area name and coordinates in their tooltips.
        ctrl:SetWordWrap(false)
    end
    local function giverControlHint(f,title,body)
        f:SetScript("OnEnter",function(self) tip(self,title,body) end)
        f:SetScript("OnLeave",hideTip)
    end
    giverControlHint(chartPrev,"Previous giver map","Preview this chart only. Does not change your map or waypoint.")
    giverControlHint(chartNext,"Next giver map","Preview this chart only. Does not change your map or waypoint.")
    giverControlHint(giverPrev,"Previous NPC","Choose a named quest giver on this map without placing a pin.")
    giverControlHint(giverNext,"Next NPC","Choose a named quest giver on this map without placing a pin.")
    giverControlHint(mapMinus,"Zoom out","Mouse wheel zooms around the cursor. Drag the map to pan when zoomed.")
    giverControlHint(mapPlus,"Zoom in","Mouse wheel zooms around the cursor. Drag the map to pan when zoomed.")
    giverControlHint(mapFit,"Fit map","Reset the view only. This does not move any waypoint.")
    pin:SetScript("OnEnter",function(self)
        local g=pane.giverChoice
        if g then
            local block=invoke(AT.GetLevelGuideQuestSearchPinBlock,g.map)
            local expl=block=="replace" and "The existing Blizzard pin is replaced only after confirmation."
                or block=="switch" and "This becomes active only after confirmation. Your other pin is not deleted."
                or "Click to place a standard map pin."
            tip(self,g.name,giverDetail(g).."\n"..expl)
        end
    end)
    pin:SetScript("OnLeave",hideTip)

    local function mapArt(map,art)
        if not idOf(map) or not C_Map then return end
        local layers=tab(invoke(C_Map.GetMapArtLayers,map))
        local layer=layers and tab(layers[1])
        if not layer then return end
        local w,h,tw,th=idOf(layer.layerWidth),idOf(layer.layerHeight),idOf(layer.tileWidth),idOf(layer.tileHeight)
        if not (w and h and tw and th) then return end
        local cols,rows=math.ceil(w/tw),math.ceil(h/th)
        if cols*rows>144 then return end
        local files=tab(invoke(C_Map.GetMapArtLayerTextures,map,1))
        if not files or #files~=cols*rows then return end
        local parts={}
        for i,file in ipairs(files) do
            if not idOf(file) then return end
            local x,y=((i-1)%cols)*tw,floor((i-1)/cols)*th
            parts[i]={file=file,x=x,y=y,w=min(tw,w-x),h=min(th,h-y),tw=tw,th=th}
        end
        -- The Guide ships verified exploration texture pieces indexed by
        -- exact art ID. Overlay those directly without asking for account
        -- exploration or touching any World Map/fog state.
        local version,build=GetBuildInfo()
        local reveal=version=="1.60.1" and tonumber(build)==71619 and idOf(art)
            and AT.LevelGuideMapReveal and AT.LevelGuideMapReveal[art]
        if reveal then
            local keys={}
            for k in pairs(reveal) do if type(k)=="string" then keys[#keys+1]=k end end
            table.sort(keys)
            local function padded(n)
                local p=1
                while p<n do p=p*2 end
                return p
            end
            for _,k in ipairs(keys) do
                local rw,rh,x,y=k:match("^(%d+):(%d+):(%d+):(%d+)$")
                rw,rh,x,y=tonumber(rw),tonumber(rh),tonumber(x),tonumber(y)
                local desc=reveal[k]
                if rw and rw>0 and rh>0 and x<w and y<h and type(desc)=="string" then
                    local c,n=math.ceil(rw/tw),math.ceil(rh/th)
                    local ids={}
                    for v in desc:gmatch("%d+") do ids[#ids+1]=tonumber(v) end
                    if #ids==c*n and #parts+#ids<=512 then
                        for i,file in ipairs(ids) do
                            local dx,dy=((i-1)%c)*tw,floor((i-1)/c)*th
                            local pw,ph=min(tw,rw-dx),min(th,rh-dy)
                            local cw,ch=min(pw,w-x-dx),min(ph,h-y-dy)
                            if cw>0 and ch>0 and idOf(file) then
                                parts[#parts+1]={file=file,x=x+dx,y=y+dy,w=cw,h=ch,tw=pw==tw and tw or padded(pw),th=ph==th and th or padded(ph),detail=true}
                            end
                        end
                    end
                end
            end
        end
        return {w=w,h=h,parts=parts,reveal=#parts>cols*rows}
    end
    local function newGiverMarker()
        local f=command(mapCanvas,"",function(self)
            if not (absolute(self) and pane.giverQuest==pane.selected and self.choice) then return end
            pane.giverChoice=self.choice;pane.giverOutcome=nil;pane.giverConfirm=nil;pane:PaintGiver()
        end)
        f.bg:SetColorTexture(0,0,0,0);f.wash:SetColorTexture(0,0,0,0)
        -- Match the other guide atlases: a transparent circular quest
        -- start badge with no rectangular button backdrop.
        f.circle=f:CreateTexture(nil,"ARTWORK",nil,1)
        f.circle:SetPoint("CENTER");f.circle:SetSize(28,28)
        f.circle:SetTexture("Interface\\AddOns\\NQT\\LevelGuideQuestCircle.tga")
        f.exclaim=font(f,"!",gold,"GameFontNormalLarge");f.exclaim:SetPoint("CENTER",f,"CENTER",0,0)
        f.exclaim:SetJustifyH("CENTER")
        if f.exclaim.SetShadowColor then f.exclaim:SetShadowColor(.17,.08,.015,1);f.exclaim:SetShadowOffset(1,-1) end
        if f.EnableMouseWheel then f:EnableMouseWheel(true) end
        f:SetScript("OnMouseWheel",function(_,delta) pane:ZoomGiverMap(delta,true) end)
        f:SetScript("OnEnter",function(self)
            local g=self.choice
            if g then tip(self,g.name,giverDetail(g)) end
        end)
        f:SetScript("OnLeave",hideTip)
        return f
    end
    local function drawChart(map,src,active,choice,cw,ch)
        for _,f in ipairs(tiles) do f:Hide() end
        for _,f in ipairs(markerPool) do
            if not active or f.choice and f.choice.map~=map then hideTip(f) end
            f.choice=nil;f:Hide()
        end
        pane.giverGeometry=nil
        objectMark:Hide()
        if not src then return end
        local inset=17
        local fit=min((cw-2*inset)/src.w,(ch-2*inset)/src.h)
        if fit<=0 then return end
        local camera=pane.mapCamera
        local scale=fit*camera.zoom
        local w,h=src.w*scale,src.h*scale
        local function axis(span,size,target)
            if size<=span-2*inset then return (span-size)*.5,.5 end
            local origin=max(span-inset-size,min(inset,span*.5-target*size))
            return origin,(span*.5-origin)/size
        end
        local x0,y0
        x0,camera.x=axis(cw,w,camera.x)
        y0,camera.y=axis(ch,h,camera.y)
        pane.giverGeometry={x=x0,y=y0,w=w,h=h,fit=fit,canvasW=cw,canvasH=ch}
        local drawn=0
        for _,t in ipairs(src.parts) do
            local x,y=x0+t.x*scale,y0+t.y*scale
            local x1,y1,x2,y2=max(0,x),max(0,y),min(cw,x+t.w*scale),min(ch,y+t.h*scale)
            if x2>x1 and y2>y1 then
                drawn=drawn+1
                local tex=tiles[drawn]
                if not tex then tex=mapCanvas:CreateTexture(nil,"ARTWORK");tiles[drawn]=tex end
                if tex.file~=t.file then tex:SetTexture(t.file);tex.file=t.file end
                if tex.SetDrawLayer then tex:SetDrawLayer("ARTWORK",t.detail and 1 or 0) end
                tex:SetTexCoord((x1-x)/(t.tw*scale),(x2-x)/(t.tw*scale),(y1-y)/(t.th*scale),(y2-y)/(t.th*scale))
                tex:ClearAllPoints();tex:SetPoint("TOPLEFT",mapCanvas,"TOPLEFT",x1,-y1)
                tex:SetSize(x2-x1,y2-y1);tex:Show()
            end
        end
        local object=active.objectPreview or active.npcOfferPreview
        if object then
            local x,y=x0+object.x*w,y0+object.y*h
            local size=24
            if x>=size*.5 and y>=size*.5 and x<=cw-size*.5 and y<=ch-size*.5 then
                place(objectMark,mapCanvas,x-size*.5,y-size*.5,size,size)
                objectMark:Show()
            end
        end
        for i,g in ipairs(active.options) do
            local x,y=x0+g.x*w,y0+g.y*h
            local size=28
            if x>=size*.5 and y>=size*.5 and x<=cw-size*.5 and y<=ch-size*.5 then
                local f=markerPool[i]
                if not f then f=newGiverMarker();markerPool[i]=f end
                local picked=g==choice
                f.choice=g
                if f.circle.SetVertexColor then f.circle:SetVertexColor(1,picked and 1 or .85,picked and 1 or .65,1) end
                if f.circle.SetAlpha then f.circle:SetAlpha(picked and 1 or .83) end
                f.exclaim:SetTextColor(1,picked and .87 or .78,picked and .34 or .2,1)
                place(f,mapCanvas,x-size*.5,y-size*.5,size,size)
                f:Show()
            end
        end
    end
    local function cursor(canvas)
        if type(GetCursorPosition)~="function" then return end
        local ok,px,py=pcall(GetCursorPosition)
        local scale=invoke(canvas.GetEffectiveScale,canvas)
        local left=invoke(canvas.GetLeft,canvas)
        local top=invoke(canvas.GetTop,canvas)
        local function finite(n) return payload(n,"number") and n==n and math.abs(n)<1e8 end
        if ok and finite(px) and finite(py) and finite(scale) and scale>0 and finite(left) and finite(top) then
            return px/scale-left,top-py/scale
        end
    end
    function pane:StopMapDrag()
        self.mapDrag=nil
        mapCanvas:SetScript("OnUpdate",nil)
    end
    function pane:ResetGiverMap()
        self:StopMapDrag()
        self.mapCamera={zoom=1,x=.5,y=.5}
        self:PaintGiver()
    end
    function pane:ZoomGiverMap(delta,mouse)
        local g=self.giverGeometry
        if not g or not payload(delta,"number") or delta~=delta or math.abs(delta)>20 then return end
        local zoom=max(1,min(6,self.mapCamera.zoom*1.3^delta))
        if zoom==self.mapCamera.zoom then return end
        if zoom==1 then self:ResetGiverMap();return end
        local ax,ay
        if mouse then ax,ay=cursor(mapCanvas) end
        ax=max(0,min(g.canvasW,ax or g.canvasW*.5));ay=max(0,min(g.canvasH,ay or g.canvasH*.5))
        local nx,ny=max(0,min(1,(ax-g.x)/g.w)),max(0,min(1,(ay-g.y)/g.h))
        local nextW,nextH=self.giverArt.w*g.fit*zoom,self.giverArt.h*g.fit*zoom
        self.mapCamera={zoom=zoom,x=nx+(g.canvasW*.5-ax)/nextW,y=ny+(g.canvasH*.5-ay)/nextH}
        self:PaintGiverMap()
    end
    local function dragMap()
        local drag,g=pane.mapDrag,pane.giverGeometry
        if not drag or not g or not absolute(mapCanvas) or drag.map~=pane.giverMap or drag.q~=pane.selected then
            pane:StopMapDrag();return
        end
        local x,y=cursor(mapCanvas)
        if not x or x==drag.x and y==drag.y then return end
        local c=pane.mapCamera
        c.x=c.x-(x-drag.x)/g.w;c.y=c.y-(y-drag.y)/g.h
        drag.x,drag.y=x,y
        pane:PaintGiverMap()
    end
    mapCanvas:EnableMouse(true)
    if mapCanvas.SetClipsChildren then mapCanvas:SetClipsChildren(true) end
    mapCanvas:RegisterForDrag("LeftButton")
    mapCanvas:SetScript("OnDragStart",function()
        if not absolute(mapCanvas) or not pane.giverGeometry or pane.mapCamera.zoom<=1 then return end
        local x,y=cursor(mapCanvas)
        if not x then return end
        pane.mapDrag={x=x,y=y,map=pane.giverMap,q=pane.selected}
        mapCanvas:SetScript("OnUpdate",dragMap)
    end)
    mapCanvas:SetScript("OnDragStop",function() dragMap();pane:StopMapDrag() end)
    mapCanvas:SetScript("OnMouseUp",function() if pane.mapDrag then dragMap();pane:StopMapDrag() end end)
    theme.wheel(mapCanvas,function(_,delta) pane:ZoomGiverMap(delta,true) end)
    function pane:MoveGiverChart(delta)
        local groups=self.giverCharts or {}
        if not absolute(giverView) or #groups<2 then return end
        self.giverChart=((self.giverChart or 1)-1+delta)%#groups+1
        self.giverChoice=nil
        self.giverOutcome=nil;self.giverConfirm=nil;self:ResetGiverMap()
    end
    function pane:MoveGiverChoice(delta)
        local active=self.giverCharts and self.giverCharts[self.giverChart]
        if not absolute(giverView) or not active or #active.options==0 then return end
        local i=delta<0 and (#active.options+1) or 0
        for j,g in ipairs(active.options) do if g==self.giverChoice then i=j;break end end
        self.giverChoice=active.options[(i-1+delta)%#active.options+1]
        self.giverOutcome=nil;self.giverConfirm=nil;self:PaintGiver()
    end
    local function currentObjectScope(object)
        if not object then return end
        if object.suppliedContact then
            local data=invoke(AT.GetLevelGuideQuestSearchGivers,object.quest,true)
            local proof=data and (object.object and data.objectPreview or data.npcOfferPreview)
            if not proof or not proof.suppliedContact or proof.quest~=object.quest or proof.map~=object.map or proof.area~=object.area
                or proof.x~=object.x or proof.y~=object.y or proof.actor~=object.actor or proof.object~=object.object
                or proof.owner~=object.owner or proof.side~=object.side or proof.name~=object.name
                or proof.recordedAuthoredContact~=object.recordedAuthoredContact
                or not rawequal(proof.character,object.character) or proof.item~=nil then return end
        elseif object.recordedDungeon or object.currentRecordedOffer or object.recordedPassiveOffer then
            local read=object.recordedDungeon and AT.GetDungeonRecordedOffer or object.recordedPassiveOffer
                and AT.GetCurrentQuestSearchPassiveOffer or AT.GetCurrentQuestSearchOfferPreview
            local proof=invoke(read,object.quest,object.recordedPassiveOffer and object.object~=nil or nil)
            if not proof or not proof.map or proof.map~=object.map or proof.area~=object.area
                or proof.x~=object.x or proof.y~=object.y or proof.actor~=object.actor
                or (object.currentRecordedOffer or object.recordedPassiveOffer)
                    and (proof.owner~=object.owner or proof.side~=object.side
                    or not rawequal(proof.character,object.character) or proof.item~=object.item
                    or object.recordedPassiveOffer and (not proof.unknownActorFaction or proof.object~=object.object
                    or proof.knownQuestFaction~=object.knownQuestFaction)) then return end
        end
        local side=s(invoke(UnitFactionGroup,"player"))
        local current=side=="Alliance" and 1 or side=="Horde" and 2
        return current==object.side and rawequal(AT.char,object.character)
            and s(invoke(UnitGUID,"player"))==object.owner and s(invoke(GetLocale))=="enUS"
    end
    function pane:LoadGiver()
        if self.giverQuest~=self.selected then
            self:StopMapDrag()
            self.giverOutcome=nil;self.giverConfirm=nil;self.mapCamera={zoom=1,x=.5,y=.5}
        end
        local prior=self.giverQuest==self.selected and self.giverChoice
        local shown=self.giverQuest==self.selected and self.giverCharts and self.giverCharts[self.giverChart]
        self.giverQuest=self.selected
        local data=self.selected and tab(invoke(AT.GetLevelGuideQuestSearchGivers,self.selected,true))
        local groups,byMap={},{}
        local chosen
        for _,g in ipairs(data and tab(data.options) or {}) do
            if idOf(g.map) and idOf(g.npc) and s(g.name) and s(g.area) and coordinate(g.x) and coordinate(g.y) then
                local group=byMap[g.map]
                if not group then
                    group={map=g.map,name=g.area,options={},index=#groups+1};groups[#groups+1]=group;byMap[g.map]=group
                end
                group.options[#group.options+1]=g
                if prior and prior.map==g.map and prior.npc==g.npc and prior.x==g.x and prior.y==g.y then chosen=g end
            end
        end
        local object=data and tab(data.objectPreview)
        if #groups==0 and object and object.quest==self.selected and object.owner==self.character
            and rawequal(object.character,self.owner) and idOf(object.object) and idOf(object.map)
            and s(object.name) and s(object.area) and coordinate(object.x) and coordinate(object.y) then
            groups[1]={map=object.map,name=object.area,options={},index=1,objectPreview=object}
        else
            local recorded=data and tab(data.npcOfferPreview)
            if #groups==0 and recorded and recorded.quest==self.selected and recorded.owner==self.character
                and rawequal(recorded.character,self.owner) and idOf(recorded.actor)
                and (idOf(recorded.item) or (recorded.recordedDungeon or recorded.currentRecordedOffer or recorded.recordedPassiveOffer or recorded.suppliedContact)
                    and recorded.item==nil and data.reason=="missing")
                and idOf(recorded.map) and s(recorded.name) and s(recorded.area)
                and coordinate(recorded.x) and coordinate(recorded.y) then
                groups[1]={map=recorded.map,name=recorded.area,options={},index=1,npcOfferPreview=recorded}
            elseif #groups==0 and data and idOf(data.previewMap) and s(data.previewName) then
                groups[1]={map=data.previewMap,name=data.previewName,options={},index=1}
            end
        end
        local active=byMap[chosen and chosen.map or shown and shown.map or data and data.previewMap or 0] or groups[1]
        self.giverCharts,self.giverChart,self.giverData=groups,active and active.index or nil,data
        self.giverChoice=chosen or active and data and #data.options==1 and active.options[1] or nil
    end
    local function guideValue(t,k)
        t=tab(t)
        if not t then return end
        local v=t[k]
        if not issecretvalue or not issecretvalue(v) then return v end
    end
    -- NPC offer identities observed on Forever 1.60.1.71427.
    -- Data from Efficient Games (https://efficient.games), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/ed9a5e5e5d873b602be3cbfc99d0892db0618c4c/data/wowf/1.60.1.71427/npcs.json
    -- Actor name and zone label only. This never creates a giver choice, location, offer or action.
    local recordedGiverNames={
        [1387]={"Centaur Bounty","Corporal Melkins","Desolace",1443,405,30,31},
        [94829]={"What We Lost","Farmer Elbrim","Riverglades",2548,16591,36,40},
    }
    -- The exact 71427 offer records also match the separate accept speaker.
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/ed9a5e5e5d873b602be3cbfc99d0892db0618c4c/data/wowf/1.60.1.71427/texts.enUS.json
    local recordedGiverNames71427={
        [1437]={"Vahlarriel's Search","Vahlarriel Demonslayer","Desolace",1443,405,30,33},
        [1454]={"The Karnitol Shipwreck","Kreldig Ungor","Desolace",1443,405,30,39,1453},
        [1458]={"Reagents for Reclaimers Inc.","Kreldig Ungor","Desolace",1443,405,30,33,1453},
    }
    local function recordedGiverName(self)
        local q=self.selected
        local exact=recordedGiverNames71427[q]
        local name=recordedGiverNames[q] or exact
        if not (name and self.leftMode=="map" and absolute(giverView) and self.giverQuest==q and self.treeQuest==q
            and guideValue(self.selectedRow,"id")==q and s(guideValue(self.selectedRow,"title"))==name[1]
            and not (self.giverChoice or self.giverConfirm)) then return end
        local g=self.giverData
        local groups=self.giverCharts
        if not (g and g.reason=="missing" and g.previewMap==name[4] and g.previewName==name[3]
            and tab(g.options) and next(g.options)==nil
            and not (g.recordedMissingContact or g.objectPreview or g.npcOfferPreview or g.nativePOIWitness)
            and groups and #groups==1 and groups[1].map==name[4]) then return end
        local d=tab(AT.ForeverLevelGuideQuests) and tab(AT.ForeverLevelGuideQuests[q])
        local r=self.guideXPSource
        local scope=guideValue(r,"levelingOfferIdentity")
        local level=idOf(guideValue(scope,"level"))
        if not (d and d[1]==name[6] and d[2]==name[7] and d[3]==name[5] and d[4]==0 and d[9]==name[1]
            and tab(self.owner) and rawequal(self.owner,AT.char)
            and rawequal(guideValue(scope,"owner"),self.owner) and s(self.character)
            and g.owner==self.character and guideValue(scope,"guid")==self.character
            and guideValue(scope,"faction")=="Alliance" and level and level>=name[6]
            and guideValue(r,"historyLoaded")==true and guideValue(guideValue(r,"completed"),q)==false
            and not guideValue(r,"pickupDialogue")) then return end
        -- The paid referral is a display guard only, not a claim that
        -- the server requires that referral to unlock either quest.
        if exact and (guideValue(scope,"recordedSearchGivers71427")~=true
            or exact[8] and (guideValue(scope,"recordedSearchPaidReferral1453")~=true
                or guideValue(guideValue(r,"completed"),exact[8])~=true)) then return end
        for _,k in ipairs({"listedQuestIDs","pendingAccepted","hiddenQuestIDs","retiredPending"}) do
            local t=tab(guideValue(r,k))
            if not t then return end
            local v=t[q]
            if issecretvalue and issecretvalue(v) or v~=nil then return end
            if exact and exact[8] then
                local referral=t[exact[8]]
                if issecretvalue and issecretvalue(referral) or referral~=nil then return end
            end
        end
        return name
    end
    -- Recorded catalogue object, not a world position or a current offer.
    -- Efficient Games (https://efficient.games), CC BY 4.0; exact 1.60.1.71542 enUS.
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/36a5c873a6f86e8fe1b2364fba199ce15a8357ad/data/wowf/1.60.1.71542/npcs.json
    local recordedCatalogueSource={
        [5063]="Cap of the Scarlet Savant",
        [5067]="Leggings of Arcana",
        [5068]="Breastplate of Bloodthirst",
    }
    -- A session's client build and locale are immutable. Check lazily, only
    -- once after one of these separately verified passive sources qualifies.
    local recordedSourceClient
    local function recordedSourceClientMatches()
        if recordedSourceClient==nil then
            local version,build=invoke(GetBuildInfo)
            recordedSourceClient=s(version)=="1.60.1" and s(build)=="71542" and s(invoke(GetLocale))=="enUS"
        end
        return recordedSourceClient
    end
    -- Current 71619 authored quest text is not a new giver or drop
    -- witness. Keep the earlier recorded-source notes build-scoped.
    local function currentAuthoredSource()
        local version,build=invoke(GetBuildInfo)
        return s(version)=="1.60.1" and (s(build)=="71619" or idOf(build)==71619)
            and s(invoke(GetLocale))=="enUS"
    end
    local authoredItemText71619={
        [5582]="Shed by a plagued dragon hatchling.",
        [92070]="Find the necklace's Blackmaw owner.",
    }
    -- Current publisher-recorded money and typed item slots for these
    -- three recipes, not a forecast, current offer, or NPC/object pin.
    local authoredRecipe71619={
        [5063]={{2,12731,1},{2,12735,5},{2,12363,8},{2,12734,5},{3,0,500000}},
        [5067]={{2,12731,1},{2,12735,5},{2,12360,5},{2,12736,5},{3,0,500000}},
        [5068]={{2,12731,1},{2,12735,10},{2,12360,5},{2,12753,5},{3,0,500000}},
    }
    -- Exact, independently corroborated Forever item/apparent-source pairs.
    -- The existing ItemStarterWitnesses and packed item facts must still agree.
    -- This is historical acquisition text only, never loot/offer or location authority.
    local itemSourceReferences={
        [5582]={13920,"Healthy Dragon Scale","Healthy Dragon Scale",55,58,2057,10678,"Plagued Hatchling","Scholomance"},
        [92070]={249698,"Feathered Charm Necklace","A Lost Memento",47,55,16554,nil,"enemies including Felfire Imp","Blackmaw Hold"},
    }
    local function staticItemSource(self,data)
        local q=idOf(self.selected)
        local e=q and itemSourceReferences[q]
        if not (e and self.leftMode=="map" and absolute(giverView) and self.giverQuest==q and self.treeQuest==q
            and guideValue(self.selectedRow,"id")==q and guideValue(self.selectedRow,"title")==e[3]
            and (not self.giverChoice and not self.giverConfirm) and data and data.reason=="item"
            and tab(data.options) and next(data.options)==nil
            and not (data.objectPreview or data.npcOfferPreview or data.recordedMissingContact or data.nativePOIWitness)) then return end
        local r=tab(self.guideXPSource)
        local scope=guideValue(r,"levelingOfferIdentity")
        local level=idOf(guideValue(scope,"level"))
        local faction=guideValue(scope,"faction")
        if not (rawequal(self.owner,AT.char) and rawequal(guideValue(scope,"owner"),self.owner)
            and tab(self.owner) and s(self.character) and data.owner==self.character
            and guideValue(scope,"guid")==self.character and (faction=="Alliance" or faction=="Horde")
            and level and level>=e[4] and guideValue(r,"historyLoaded")==true
            and guideValue(guideValue(r,"completed"),q)==false and not guideValue(r,"pickupDialogue")) then return end
        for _,k in ipairs({"listedQuestIDs","pendingAccepted","hiddenQuestIDs","retiredPending"}) do
            local t=tab(guideValue(r,k))
            if not t or not payload(t[q],"nil") then return end
        end
        local d=tab(guideValue(AT.ForeverLevelGuideQuests,q))
        local raw=tab(guideValue(AT.LevelGuideItemStarts,q))
        local db=guideValue(AT.NQTDB,"ItemStarterWitnesses")
        local w=tab(guideValue(db,q))
        local sources=tab(guideValue(raw,2))
        local goals=tab(guideValue(d,10))
        local goal=tab(guideValue(goals,1))
        if not (d and guideValue(d,1)==e[4] and guideValue(d,2)==e[5] and guideValue(d,3)==e[6]
            and guideValue(d,4)==81 and guideValue(d,5)=="ffffffffffffffff" and guideValue(d,9)==e[3]
            and goals and next(goals)==1 and next(goals,1)==nil
            and guideValue(goal,1)==2 and guideValue(goal,2)==e[1] and guideValue(goal,3)==1
            and raw and guideValue(raw,1)==e[1] and sources and next(sources)==nil and payload(raw[3],"nil")
            and w and guideValue(w,1)==e[1] and guideValue(w,2)==1 and guideValue(w,4)==e[8] and guideValue(w,5)==e[9]
            and (e[7] and guideValue(w,3)==e[7] or e[7]==nil and payload(w[3],"nil"))
            and guideValue(AT.ForeverQuestItemNames,e[1])==e[2]) then return end
        if recordedSourceClientMatches() then
            return e[2],e[7] and (e[8].." · "..e[9]) or (e[9].." enemies")
        end
        local text=authoredItemText71619[q]
        local snap=tab(self.treeXPSnapshot)
        if text and currentAuthoredSource() and guideValue(d,8)==0
            and self.treeRevision==self.progressRevision
            and rawequal(guideValue(snap,"owner"),self.owner) and guideValue(snap,"guid")==self.character
            and guideValue(snap,"typedOpenLog")==true and guideValue(snap,"historyAvailable")==true
            and guideValue(guideValue(snap,"status"),q)=="not_completed"
            and payload(guideValue(snap,"hiddenLogged"),"nil")
            and guideValue(self.selectedRow,"level")==e[5] then
            return e[2],text,"Quest text"
        end
    end
    local function recordedCatalogueSourceText(self)
        local q=self.selected
        local title=recordedCatalogueSource[q]
        local row=self.selectedRow
        if not (title and self.leftMode=="map" and absolute(giverView) and self.giverQuest==q
            and self.treeQuest==q and self.treeRevision==self.progressRevision
            and guideValue(row,"id")==q and guideValue(row,"title")==title and guideValue(row,"level")==60
            and guideValue(row,"source")=="catalog" and guideValue(row,"zoneLabel")=="Winterspring"
            and not (self.giverChoice or self.giverConfirm)) then return end
        local g=self.giverData
        if not (guideValue(g,"reason")=="missing" and guideValue(g,"owner")==self.character
            and tab(guideValue(g,"options")) and next(g.options)==nil) then return end
        for _,k in ipairs({"recordedMissingContact","objectPreview","npcOfferPreview","nativePOIWitness"}) do
            local v=g[k]
            if issecretvalue and issecretvalue(v) or v~=nil then return end
        end
        local r=self.guideXPSource
        local scope=guideValue(r,"levelingOfferIdentity")
        local playerLevel=idOf(guideValue(scope,"level"))
        local side=guideValue(scope,"faction")
        local snap=self.treeXPSnapshot
        if not (tab(self.owner) and rawequal(self.owner,AT.char)
            and rawequal(guideValue(scope,"owner"),self.owner) and s(self.character)
            and guideValue(scope,"guid")==self.character and (side=="Alliance" or side=="Horde")
            and playerLevel and playerLevel>=57 and playerLevel<=60
            and guideValue(r,"historyLoaded")==true and not guideValue(r,"pickupDialogue")
            and rawequal(guideValue(snap,"owner"),self.owner) and guideValue(snap,"guid")==self.character
            and guideValue(snap,"historyAvailable")==true and guideValue(snap,"typedOpenLog")==true
            and guideValue(guideValue(snap,"status"),q)=="not_completed") then return end
        for _,k in ipairs({"listedQuestIDs","pendingAccepted","hiddenQuestIDs","retiredPending"}) do
            local t=tab(guideValue(r,k))
            if not t then return end
            local v=t[q]
            if issecretvalue and issecretvalue(v) or v~=nil then return end
        end
        -- A complete uncollapsed packet creates no hidden table unless
        -- the native scan found a hidden row. Do not read nil as a missing log.
        local hidden=snap.hiddenLogged
        if issecretvalue and issecretvalue(hidden) or hidden~=nil then return end
        for _,k in ipairs({"logged","completed"}) do
            local t=tab(guideValue(snap,k))
            if not t then return end
            local v=t[q]
            if issecretvalue and issecretvalue(v) or v~=nil then return end
        end
        if recordedSourceClientMatches() then
            return "Listed object: Malyfous's Catalogue\nWinterspring · Current offer unavailable."
        end
        local facts=authoredRecipe71619[q]
        if facts and currentAuthoredSource() then
            local d=tab(guideValue(AT.ForeverCurrentHeldQuestDetails71619,q))
            local goals=tab(guideValue(d,10))
            -- Validate the complete captured definition. Merely displaying
            -- authored cost in Search does not admit it into an unheld plan.
            if not (d and guideValue(d,1)==57 and guideValue(d,2)==60 and guideValue(d,3)==618
                and guideValue(d,4)==1 and guideValue(d,5)=="ffffffffffffffff"
                and guideValue(d,8)==0 and guideValue(d,9)==title and goals and #goals==#facts) then return end
            local count=0
            for k in pairs(goals) do
                if not idOf(k) or k>#facts then return end
                count=count+1
            end
            if count~=#facts then return end
            for k,f in ipairs(facts) do
                local g=tab(guideValue(goals,k))
                if not (g and guideValue(g,1)==f[1] and guideValue(g,2)==f[2] and guideValue(g,3)==f[3]) then return end
            end
            return "Quest text: 50g + 4 types of material.\nMalyfous Darkhammer · Current offer unavailable."
        end
    end
    -- These item references coexist with actual NPC offer and accept-window
    -- observations on Forever 1.60.1.71542. This is passive provenance,
    -- not a current offer, alternate pickup test, waypoint, or item-role classifier.
    -- Efficient Games, CC BY 4.0:
    -- https://github.com/JIVESCORP/eg-link-output-wowf/tree/ebe76f0ddf54b82c08dbe45041d953bece0995ca/data/wowf/1.60.1.71542
    local recordedNPCItemOffers={
        [4771]={"Dawn's Gambit","Betina Bigglezink",11035,12368,57,60,2057,81,false,17045},
        [5235]={"Target: Gahrron's Withering","Shadow Priestess Vandis",11055,13189,50,58,28,0,"Horde",false,2},
        [5901]={"A Plague Upon Thee","Mickey Levine",11615,15042,48,55,85,0,"Horde",20274,1},
        [8977]={"Return to Deliana","Mux Manascrambler",16014,22115,58,60,1537,0,"Alliance",27616,1},
        [8929]={"In Search of Anthion","Deliana",230319,22115,58,60,139,0,"Alliance",27616},
    }
    local function recordedNPCItemOffer(self,data)
        local q=idOf(self.selected)
        local e=q and recordedNPCItemOffers[q]
        local row=self.selectedRow
        if not (e and not itemSourceReferences[q] and self.leftMode=="map" and absolute(giverView)
            and self.giverQuest==q and self.treeQuest==q and self.treeRevision==self.progressRevision
            and guideValue(row,"id")==q and guideValue(row,"title")==e[1] and guideValue(row,"level")==e[6]
            and not (self.giverChoice or self.giverConfirm)
            and guideValue(data,"reason")=="item" and tab(guideValue(data,"options")) and next(data.options)==nil) then return end
        for _,k in ipairs({"recordedMissingContact","objectPreview","npcOfferPreview","nativePOIWitness"}) do
            if not payload(data[k],"nil") then return end
        end
        local r=tab(self.guideXPSource)
        local scope=guideValue(r,"levelingOfferIdentity")
        local snap=tab(self.treeXPSnapshot)
        local side=guideValue(scope,"faction")
        local level=idOf(guideValue(scope,"level"))
        if not (tab(self.owner) and rawequal(self.owner,AT.char)
            and rawequal(guideValue(scope,"owner"),self.owner) and rawequal(guideValue(snap,"owner"),self.owner)
            and s(self.character) and guideValue(scope,"guid")==self.character and guideValue(snap,"guid")==self.character
            and guideValue(data,"owner")==self.character and (side=="Alliance" or side=="Horde") and (not e[9] or side==e[9])
            and level and level>=e[5] and guideValue(r,"historyLoaded")==true
            and guideValue(guideValue(r,"completed"),q)==false and not guideValue(r,"pickupDialogue")
            and guideValue(snap,"historyAvailable")==true and guideValue(snap,"typedOpenLog")==true
            and guideValue(guideValue(snap,"status"),q)=="not_completed" and payload(snap.hiddenLogged,"nil")) then return end
        for _,k in ipairs({"listedQuestIDs","pendingAccepted","hiddenQuestIDs","retiredPending"}) do
            local t=tab(guideValue(r,k))
            if not t or not payload(t[q],"nil") then return end
        end
        for _,k in ipairs({"logged","completed"}) do
            local t=tab(guideValue(snap,k))
            if not t or not payload(t[q],"nil") then return end
        end
        local d=tab(guideValue(AT.ForeverLevelGuideQuests,q))
        local item=tab(guideValue(AT.LevelGuideItemStarts,q))
        local sources=tab(guideValue(item,2))
        if not (d and guideValue(d,1)==e[5] and guideValue(d,2)==e[6] and guideValue(d,3)==e[7]
            and guideValue(d,4)==e[8] and guideValue(d,9)==e[1] and item and guideValue(item,1)==e[4]
            and sources and next(sources)==nil and payload(item[3],"nil")) then return end
        local db=tab(AT.NQTDB)
        for _,rows in ipairs({AT.LevelGuideQuestGivers or false,AT.LevelGuideMoreOffers or false,
            guideValue(db,"Starts") or false,AT.LevelGuideWorldStartAreas or false}) do
            if not tab(rows) or not payload(rows[q],"nil") then return end
        end
        local uses=guideValue(AT.ForeverProvidedQuestUses,q)
        if e[10] then
            local use=guideValue(uses,1)
            if not (tab(uses) and next(uses)==1 and next(uses,1)==nil
                and guideValue(use,1)==e[4] and guideValue(use,2)==e[10]) then return end
        end
        if e[11] then
            local goal=guideValue(guideValue(d,10),e[11])
            if not (guideValue(goal,1)==2 and guideValue(goal,2)==e[4] and guideValue(goal,3)==1) then return end
        end
        if recordedSourceClientMatches() then return e[2] end
    end
    -- Existing observed Search identity; only the current held quest may
    -- supply the separately signed manual text. No giver or pin authority.
    local heldManualSearchTitles={
        [98969]="The Eyes of the Spire",
        [98970]="The Eyes of the Spire",
        [98981]="The Weight of the World",
        [99015]="Blood Pact",
        [99019]="Heart of Flesh, Heart of Stone",
        [99027]="A Kingly Tribute",
        [99036]="The Path of Frost",
        [98979]="The Weight of the World",
        [99004]="The Weight of the World",
        [99008]="Blood Pact",
        [99020]="Heart of Flesh, Heart of Stone",
        [99033]="A Kingly Tribute",
        [99042]="The Path of Frost",
        [96919]="Field of Honor: Week 8",
        [96366]="Honorable Mentions",
        [97269]="The Darkened Glaive",
        [97272]="The Darkened Glaive",
        [97273]="The Darkened Glaive",
        [96351]="Skill Issue",
        [96915]="Field of Honor: Week 4",
        [96916]="Field of Honor: Week 5",
        [96917]="Field of Honor: Week 6",
        [96918]="Field of Honor: Week 7",
        [98916]="Take Full Control",
        [99600]="The Darkness Below",
        [99602]="The Wild King Must Die",
    }
    local function heldManualSearchNote(self)
        local q,detail,snap,data=self.selected,self.selectedRow,self.treeXPSnapshot,self.giverData
        local title=idOf(q) and heldManualSearchTitles[q]
        if not title or self.leftMode~="map" or not absolute(giverView)
            or self.giverQuest~=q or self.treeQuest~=q or self.treeRevision~=self.progressRevision
            or not (guideValue(detail,"id")==q and guideValue(detail,"title")==title
                and guideValue(detail,"level")==60 and guideValue(detail,"source")=="catalog")
            or not (tab(self.owner) and rawequal(self.owner,AT.char) and s(self.character)
                and s(invoke(UnitGUID,"player"))==self.character and rawequal(guideValue(snap,"owner"),self.owner)
                and guideValue(snap,"guid")==self.character and guideValue(guideValue(snap,"logged"),q)=="in_progress")
            or self.giverChoice or self.giverConfirm
            or not (guideValue(data,"reason")=="missing" and tab(guideValue(data,"options")) and next(data.options)==nil)
            then return end
        for _,k in ipairs({"recordedMissingContact","objectPreview","npcOfferPreview","nativePOIWitness","currentRecordedContact"}) do
            if not payload(data[k],"nil") then return end
        end
        local text=s(invoke(AT.GetCurrentHeldLevelGuideManualInstruction,q,invoke(C_QuestLog and C_QuestLog.GetQuestObjectives,q)))
        if text and rawequal(self.owner,AT.char) and s(invoke(UnitGUID,"player"))==self.character
            and self.selected==q and self.treeQuest==q and self.treeRevision==self.progressRevision
            and self.treeXPSnapshot==snap and self.giverData==data and self.selectedRow==detail then return text end
    end
    local wrappedManualNote
    local function paintRecordedGiverName(self,itemContact)
        if wrappedManualNote then recordedGiverNote:SetWordWrap(false);wrappedManualNote=nil end
        local name=recordedGiverName(self)
        if not name then
            local itemName,itemSource,sourceLabel=staticItemSource(self,self.giverData)
            if itemName then
                clipped(recordedGiverNote,("Starter item: %s\n%s: %s"):format(itemName,sourceLabel or "Quest location",itemSource),self.giverW-20)
                recordedGiverNote:Show()
                return
            end
        end
        local object=not name and recordedCatalogueSourceText(self)
        if name then
            recordedGiverNote:SetText(("Listed quest giver: %s\n%s · Current offer unavailable."):format(name[2],name[3]))
        elseif object then
            recordedGiverNote:SetText(object)
        elseif itemContact then
            recordedGiverNote:SetText("Quest availability varies.")
        else
            local instruction=heldManualSearchNote(self)
            if instruction and self.objectives.quest==self.selected
                and s(self.objectives.body:GetText(),""):find(instruction,1,true) then
                recordedGiverNote:Hide()
                return
            end
            if instruction then
                if self.selected==96919 then
                    recordedGiverNote:SetText("Quest objective:\n"..instruction)
                else
                    -- The longer signed instructions use both available lines.
                    recordedGiverNote:SetWordWrap(true);wrappedManualNote=true
                    recordedGiverNote:SetText("Quest objective: "..instruction)
                end
                recordedGiverNote:Show()
                return
            end
        end
        recordedGiverNote:SetShown(name~=nil or not not object or itemContact~=nil)
    end
    local function missingGiver(p)
        local group=p.giverCharts and p.giverCharts[p.giverChart or 0]
        local data=p.giverData
        if absolute(giverView) and p.leftMode=="map" and p.giverQuest==p.selected and p.treeQuest==p.selected
            and not p.giverChoice and not p.giverConfirm and group and #p.giverCharts==1 and #group.options==0
            and not group.objectPreview and (not group.npcOfferPreview or data and data.currentRecordedContact
                and group.npcOfferPreview.currentRecordedOffer and group.npcOfferPreview.actor==data.currentRecordedContact.actor
                and group.npcOfferPreview.quest==p.selected)
            and data and data.reason=="missing" and data.nativePOIWitness and data.previewMap==group.map then
            return data,group
        end
    end
    local function selectedNativeGiver(p)
        local group=p.giverCharts and p.giverCharts[p.giverChart or 0]
        local data,choice=p.giverData,p.giverChoice
        local witness=data and data.nativePOIWitness
        if absolute(giverView) and p.leftMode=="map" and p.giverQuest==p.selected and p.treeQuest==p.selected
            and choice and choice.source=="current" and group and #p.giverCharts==1 and #group.options==1
            and group.options[1]==choice and not (group.objectPreview or group.npcOfferPreview)
            and witness and not data.reason and #data.options==1 and data.options[1]==choice
            and data.previewMap==group.map and choice.map==group.map and choice.npc==witness[1]
            and choice.name==witness[4] then return data,group,choice end
    end
    function pane:CaptureMissingGiverPOI(before)
        local data,group=missingGiver(self)
        local choice
        if not data then data,group,choice=selectedNativeGiver(self) end
        local scope=guideValue(before,"levelingOfferIdentity")
        if not (data and self.guideXPSource==before and scope and scope.owner==self.owner and self.owner==AT.char
            and scope.guid==self.character and scope.guid==data.owner and scope.rawMapID==group.map
            and before.currentMap==group.map and idOf(scope.level)
            and (scope.faction=="Alliance" or scope.faction=="Horde")) then return end
        return {prior=before,data=data,group=group,tree=self.tree,rev=self.giverViewRevision,quest=self.selected,scope=scope,
            choice=choice,confirm=choice and self.giverConfirm or nil,outcome=choice and self.giverOutcome or nil}
    end
    function pane:RevealCapturedGiverPOI(token,before,fresh)
        local data,group,visible
        if token.choice then data,group,visible=selectedNativeGiver(self) else data,group=missingGiver(self) end
        local scope=guideValue(fresh,"levelingOfferIdentity")
        local prior=token.scope
        if not (data and data==token.data and group==token.group and token.prior==before and fresh~=before
            and self.guideXPSource==fresh and token.tree==self.tree and token.rev==self.giverViewRevision
            and token.quest==self.selected and scope and scope.owner==prior.owner and scope.owner==self.owner
            and self.owner==AT.char and scope.guid==prior.guid and scope.guid==self.character
            and scope.faction==prior.faction and scope.level==prior.level and scope.rawMapID==prior.rawMapID
            and fresh.currentMap==group.map and scope.rawMapID==group.map and fresh.historyLoaded==true
            and guideValue(fresh.completed,token.quest)==false
            and tab(fresh.listedQuestIDs) and tab(fresh.pendingAccepted) and tab(fresh.hiddenQuestIDs)
            and tab(fresh.retiredPending) and not (fresh.listedQuestIDs[token.quest] or fresh.pendingAccepted[token.quest]
                or fresh.hiddenQuestIDs[token.quest] or fresh.retiredPending[token.quest])) then return end
        local packet=invoke(fresh.capturedPOIs,group.map)
        if token.choice then
            if not (visible==token.choice and self.giverConfirm==token.confirm and self.giverOutcome==token.outcome
                and before.rawPlayerMap==group.map and fresh.rawPlayerMap==group.map
                and invoke(AT.IsLevelGuideCapturedQuestSearchGiverMissing,token.quest,data.nativePOIWitness,group.map,packet)==true) then return end
            -- Only this pane's live-looking marker and action are withdrawn.
            -- A previously placed native bookmark is the player's to keep.
            for _,marker in ipairs(markerPool) do if marker.choice==visible then hideTip(marker) end end
            hideTip(pin);hideTip(cancelPin)
            group.options[1],data.options[1],self.giverChoice=nil,nil,nil
            self.giverConfirm,self.giverOutcome=nil,nil
            if data.currentRecordedContact then
                local contact=tab(invoke(AT.GetCurrentQuestSearchOfferPreview,token.quest))
                if contact and contact.map==group.map and contact.actor==data.currentRecordedContact.actor then
                    data.reason="missing"
                    group.npcOfferPreview,data.npcOfferPreview=contact,contact
                else
                    data.reason="currentMapUnconfirmed"
                end
            else
                data.reason="currentMapUnconfirmed"
            end
            self:PaintGiver(group)
            return
        end
        local choice=tab(invoke(AT.GetLevelGuideCapturedQuestSearchGiver,token.quest,data.nativePOIWitness,group.map,packet))
        if not choice then return end
        choice.area=group.name
        -- Existing chart, art, camera and chain stay put; only expose its normal explicit Pin.
        group.options[1],data.options[1],self.giverChoice=choice,choice,choice
        data.reason=nil
        data.recordedMissingContact=nil
        if data.currentRecordedContact then group.npcOfferPreview,data.npcOfferPreview=nil,nil end
        self:PaintGiver(group)
    end
    function pane:PaintGiverMap()
        local active=self.giverCharts and self.giverCharts[self.giverChart]
        local map=active and active.map
        local src=map and self.giverArt
        local w,h=self.giverW,self.giverH
        if not w or not h then return end
        drawChart(map,src,active,self.giverChoice,w-14,h-100)
        local z=self.mapCamera.zoom
        available(mapMinus,src and z>1);available(mapPlus,src and z<6);available(mapFit,src and z>1)
        mapEmpty:SetText(not self.selected and "Select a quest to see its giver map."
            or active and "Map artwork unavailable" or "Zone map unavailable.")
        mapEmpty:SetShown(not self.giverGeometry)
        mapArtStatus:SetText(src and (src.reveal and "Exploration detail included" or "Base map · full detail unavailable") or "")
        mapArtStatus:SetShown(src~=nil)
    end
    function pane:PaintRequiredGiver()
        if self.fullChain or not self.rightW then return end
        local actor=self.giverChoice and s(self.giverChoice.name)
        local active=self.giverCharts and self.giverCharts[self.giverChart or 0]
        local npc=active and active.npcOfferPreview
        clipped(self.chainLegend,npc and npc.unknownActorFaction and (npc.knownQuestFaction and "NPC faction unknown. Quest availability varies." or "Quest faction and availability unknown.")
            or npc and not npc.item and "Quest availability varies."
            or npc and ("Item #%d · may start the quest."):format(npc.item)
            or active and active.objectPreview and pickupAreaLabel or actor and ("Quest giver: "..actor) or "",self.rightW-22)
    end
    local function foreignNativeDisplay(self,active,choice,old,empty,cold)
        if not (self.leftMode=="map" and absolute(pin) and self.tree and active and choice
            and choice.source=="recorded" and self.selected==self.giverQuest
            and self.selected==self.treeQuest and (empty or old and old.kind=="native")) then
            self.foreignNativeDisplay=nil
            return
        end
        local proof=self.foreignNativeDisplay
        local prior=proof and proof.old
        if proof and proof.active==active and proof.choice==choice and proof.tree==self.tree
            and proof.revision==self.giverViewRevision and proof.result==self.guideXPSource
            and proof.owner==self.owner and proof.guid==self.character and proof.empty==empty and proof.cold==cold
            and (old==prior or old and prior and old.map==prior.map and old.x==prior.x and old.y==prior.y) then return end
        self.foreignNativeDisplay={active=active,choice=choice,tree=self.tree,revision=self.giverViewRevision,
            result=self.guideXPSource,owner=self.owner,guid=self.character,old=old,empty=empty,cold=cold}
    end
    local function paintGiverPin(self,active,choice,w,h,arm,foreignForPaint)
        local options=active and active.options or {}
        local block,old,paintPinned,combat,cold
        local empty=foreignForPaint and foreignForPaint.kind=="stockEmpty"
        if empty then
            self.giverOutcome=nil
            paintPinned=false
        elseif foreignForPaint then
            block,old,paintPinned="replace",foreignForPaint,false
        elseif choice and type(AT.GetLevelGuideQuestSearchPinBlock)=="function" then
            local ok,a,b,c,d,e=pcall(AT.GetLevelGuideQuestSearchPinBlock,choice.map,
                self.giverOutcome=="pinned" and self.owner==AT.char and self.selected or nil,choice)
            if ok then block,old,paintPinned,combat,cold=a,b,c,d,e end
        end
        local confirm=self.giverConfirm
        if confirm and not (old and confirm.old and confirm.old.kind==old.kind and confirm.old.map==old.map
            and confirm.old.x==old.x and confirm.old.y==old.y and rawequal(confirm.old.owner,old.owner)) then
            confirm=nil;self.giverConfirm=nil
        end
        local outcome=self.giverOutcome
        if outcome=="pinned" then
            local stillPinned=paintPinned
            if stillPinned==nil then stillPinned=invoke(AT.IsLevelGuideQuestSearchGiverPinned,self.selected,choice) end
            if not stillPinned then self.giverOutcome=nil;outcome=nil end
        end
        local action=confirm and "Confirm pin" or block and pinWhy[block] or outcome=="pinned" and "Pinned on world map"
            or (outcome~="replace" and outcome~="switch") and pinWhy[outcome] or "Pin quest giver"
        -- A transient error remains legible, but can be retried directly.
        local pinW=w-12-(confirm and 66 or 0)
        place(pin,giverView,6,h-23,pinW,19);pin.caption:SetWidth(pinW-10)
        cancelPin:SetShown(confirm~=nil)
        pin.caption:SetText(action)
        pin:SetShown(#options>0)
        available(pin,choice~=nil and (not block or block=="replace" or block=="switch"))
        foreignNativeDisplay(self,active,choice,block=="replace" and old or nil,empty or cold,cold)

        -- The receipt belongs only to this already visible disabled control.
        -- It is not a pin capability and does not authorize a native action.
        self.giverCombatPin=nil
        if arm and combat==true and block=="combat" and active and choice
            and choice.source=="recorded" and self.leftMode=="map" and absolute(pin)
            and self.selected==self.giverQuest and self.selected==self.treeQuest then
            self.giverCombatPin={quest=self.selected,choice=choice,group=active,tree=self.tree,
                revision=self.giverViewRevision,result=self.guideXPSource,owner=self.owner,
                guid=self.character,map=active.map}
        end
    end

    function pane:RefreshReadableForeignNativePin(guide,result)
        local underway=self.foreignNativePaint
        if underway then underway.changed=true;return end
        local scope=tab(guideValue(result,"levelingOfferIdentity"))
        local character,owner=self.character,self.owner
        local side,rawMap=guideValue(scope,"faction"),guideValue(scope,"rawMapID")
        local revision,tree,q,row=self.giverViewRevision,self.tree,self.selected,self.selectedRow
        local groups=self.giverCharts
        local active=groups and groups[self.giverChart or 0]
        local choice=self.giverChoice
        local chart,npc,x,y=guideValue(choice,"map"),guideValue(choice,"npc"),guideValue(choice,"x"),guideValue(choice,"y")
        local caption=s(invoke(pin.caption.GetText,pin.caption))
        local read=AT.ReadLevelGuideSearchForeignNativeForPaint
        local display=self.foreignNativeDisplay
        local displayMode
        if display and display.active==active and display.choice==choice and display.tree==tree
            and display.result==result and display.revision==revision and display.owner==owner
            and display.guid==character then
            if display.empty and caption=="Pin quest giver" then displayMode=display.cold and "first" or "restore"
            elseif display.old and caption==pinWhy.replace then displayMode="retireOnly"
            elseif display.old and caption=="Confirm pin" then displayMode="retire" end
        end
        local retainedConfirm=self.giverConfirm
        local function sameView()
            return guide.mode=="questSearch" and rawequal(guide.questSearchPanel,self)
                and guide:IsVisible() and not (guide.batchView and guide.batchView:IsShown())
                and not guide:HasQueuedGuideCensus() and not self.mapFilterReopen
                and self.leftMode=="map" and absolute(pin) and rawequal(self.guideXPSource,result)
                and rawequal(guide.result,result) and rawequal(guideValue(result,"levelingOfferIdentity"),scope)
                and rawequal(AT.char,owner) and rawequal(self.owner,owner)
                and rawequal(guideValue(scope,"owner"),owner)
                and self.character==character and guideValue(scope,"guid")==character
                and guideValue(scope,"faction")==side and guideValue(scope,"rawMapID")==rawMap
                and guideValue(result,"rawPlayerMap")==rawMap and self.tree==tree
                and self.giverViewRevision==revision and self.treeRevision==self.progressRevision
                and self.selected==q and self.giverQuest==q and self.treeQuest==q
                and rawequal(self.selectedRow,row) and guideValue(row,"id")==q
                and rawequal(self.giverCharts,groups) and rawequal(groups[self.giverChart or 0],active)
                and self.giverMap==chart and active.map==chart and rawequal(self.giverChoice,choice)
                and guideValue(choice,"source")=="recorded"
                and (not issecretvalue or not issecretvalue(choice.capturedWitness)) and choice.capturedWitness==nil
                and guideValue(choice,"map")==chart and guideValue(choice,"npc")==npc
                and guideValue(choice,"x")==x and guideValue(choice,"y")==y
                and rawequal(AT.ReadLevelGuideSearchForeignNativeForPaint,read)
                and (not displayMode or rawequal(self.foreignNativeDisplay,display)
                    and rawequal(self.giverConfirm,retainedConfirm))
                and s(invoke(pin.caption.GetText,pin.caption))==caption
        end
        if not (scope and tab(owner) and s(character) and (side=="Alliance" or side=="Horde") and idOf(rawMap)
            and tree and idOf(q) and active and idOf(chart) and idOf(npc) and coordinate(x) and coordinate(y)
            and self.giverW and self.giverH and type(read)=="function"
            and (displayMode or caption=="Pinned on world map" or caption==pinWhy.unavailable or caption=="Confirm pin")
            and sameView()) then return end
        local options=tab(active.options)
        if not options or #options<1 or #options>8 then return end
        local matches=0
        for _,option in ipairs(options) do
            if guideValue(option,"map")==chart and guideValue(option,"npc")==npc
                and guideValue(option,"x")==x and guideValue(option,"y")==y then
                if not rawequal(option,choice) then return end
                matches=matches+1
            end
        end
        if matches~=1 then return end
        local once={}
        self.foreignNativePaint=once
        local old=tab(invoke(read,choice,owner,character,side,displayMode))
        self.foreignNativePaint=nil
        if not (old and not once.changed and sameView()) then return end
        local kind=guideValue(old,"kind")
        if kind=="stockEmpty" and (displayMode=="retire" or displayMode=="retireOnly") then
            hideTip(pin);hideTip(cancelPin)
            paintGiverPin(self,active,choice,self.giverW,self.giverH,false,old)
            return
        end
        if not (kind=="native" and idOf(guideValue(old,"map")) and coordinate(guideValue(old,"x"))
            and coordinate(guideValue(old,"y"))) then return end
        local confirm=self.giverConfirm
        local prior=confirm and confirm.old
        if caption=="Confirm pin" and prior and prior.kind==old.kind and prior.map==old.map
            and prior.x==old.x and prior.y==old.y and rawequal(prior.owner,old.owner) then return end
        if self.giverOutcome=="unavailable" then self.giverOutcome=nil end
        paintGiverPin(self,active,choice,self.giverW,self.giverH,false,old)
    end

    function pane:RefreshCombatBlockedGiverPin(result)
        local r=self.giverCombatPin
        if not r then return end
        self.giverCombatPin=nil
        local scope=guideValue(result,"levelingOfferIdentity")
        local groups=self.giverCharts
        local active=groups and groups[self.giverChart or 0]
        local choice=self.giverChoice
        local side=guideValue(scope,"faction")
        if not (absolute(pin) and self.leftMode=="map" and r.revision==self.giverViewRevision
            and self.tree==r.tree and self.selected==r.quest and self.giverQuest==r.quest and self.treeQuest==r.quest
            and self.guideXPSource==result and r.result==result and active==r.group
            and active.map==r.map and self.giverMap==r.map and choice==r.choice and choice.map==r.map
            and self.owner==r.owner and rawequal(r.owner,AT.char) and rawequal(r.owner,guideValue(scope,"owner"))
            and s(r.guid) and r.guid==self.character and r.guid==guideValue(scope,"guid")
            and (side=="Alliance" or side=="Horde") and self.giverW and self.giverH
            and pin.caption:GetText()==pinWhy.combat and s(invoke(UnitGUID,"player"))==r.guid
            and s(invoke(UnitFactionGroup,"player"))==side) then return end
        paintGiverPin(self,active,choice,self.giverW,self.giverH,false)
    end

    function pane:PaintGiver(capturedGroup)
        if self.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) then return end
        if not self.giverW then return end
        self:PaintRequiredGiver()
        local groups,data=self.giverCharts or {},self.giverData
        local active=groups[self.giverChart or 0]
        local object=active and active.objectPreview
        local npc=active and active.npcOfferPreview
        local current=data and data.currentRecordedContact
        if (object or npc or current) and not currentObjectScope(object or npc or current) then
            self:LoadGiver()
            groups,data=self.giverCharts or {},self.giverData
            active=groups[self.giverChart or 0]
            object=active and active.objectPreview
            npc=active and active.npcOfferPreview
        end
        local map,choice=active and active.map,self.giverChoice
        local w,h=self.giverW,self.giverH
        -- A scoped POI reveal is not a chart or artwork change. Keep the
        -- existing camera, even if art is not yet available; ordinary paints
        -- still run their normal native art check.
        if not (capturedGroup and capturedGroup==active and map==self.giverMap) then
            local art=map and C_Map and idOf(invoke(C_Map.GetMapArtID,map)) or nil
            if map~=self.giverMap or art~=self.giverArtID then
                self:StopMapDrag()
                self.mapCamera={zoom=1,x=.5,y=.5}
                self.giverMap,self.giverArtID,self.giverArt=map,art,mapArt(map,art)
            elseif map and not self.giverArt then self.giverArt=mapArt(map,art) end
        end
        chartLabel:SetText(active and (#groups>1 and ("%s  (%d/%d)"):format(active.name,active.index,#groups)
            or active.name) or self.selected and "No chart available" or "Select a quest")
        chartPrev:SetShown(#groups>1);chartNext:SetShown(#groups>1)
        self:PaintGiverMap()
        local options=active and active.options or {}
        local recorded=data and tab(data.recordedMissingContact)
        if recorded and not (self.leftMode=="map" and data.reason=="missing" and #options==0
            and not (choice or object or npc) and recorded.quest==self.selected
            and recorded.owner==self.character and rawequal(recorded.character,self.owner)
            and currentObjectScope(recorded)) then
            if self.leftMode=="map" then data.recordedMissingContact=nil end
            recorded=nil
        end
        giverTitle:SetText(object and "QUEST START MAP" or "QUEST GIVER MAP")
        if recorded then
            clipped(objectNote,("Pickup unconfirmed. Approx. %s (%.1f, %.1f)"):format(
                recorded.area,recorded.x*100,recorded.y*100),w-20)
        else objectNote:SetText(npc and (npc.unknownActorFaction and (npc.knownQuestFaction and "Recorded NPC location (approx.)" or "Quest · faction unknown") or npc.recordedAuthoredContact and "Recorded NPC location (approx.)" or npcOfferAreaLabel)
            or object and object.unknownActorFaction and "Quest object (approx.)" or pickupAreaLabel) end
        objectNote:SetShown(object~=nil or npc~=nil or recorded~=nil)
        local many=#options>1 or #options==1 and data and #data.options>1
        giverPrev:SetShown(many);giverNext:SetShown(many)
        location:SetWidth(many and w-67 or w-14)
        local itemContact=recordedNPCItemOffer(self,data)
        if object then
            clipped(location,"Object: "..object.name,w-20)
        elseif npc then
            clipped(location,"NPC: "..npc.name,w-20)
        elseif recorded then
            clipped(location,"Quest NPC: "..recorded.name,w-20)
        elseif itemContact then
            clipped(location,"Quest giver: "..itemContact,w-20)
        else
            location:SetText(choice and choice.name or (#options>0 and ("Choose a giver (%d)"):format(#options)
                or data and data.itemRoleUnknown and "Item listed. Pickup location unavailable."
                or self.selected and (giverWhy[data and data.reason] or giverWhy.missing) or "Select a quest"))
        end
        paintRecordedGiverName(self,itemContact)
        paintGiverPin(self,active,choice,w,h,true)
    end

    local zoneMenu=sheet(pane,{.101,.088,.063,1});pane.zoneMenu=zoneMenu
    if zoneMenu.SetFrameLevel and pane.GetFrameLevel then zoneMenu:SetFrameLevel(pane:GetFrameLevel()+32) end
    zoneMenu:EnableMouse(true)
    local zoneTitle=font(zoneMenu,"FILTER BY ZONE",gold)
    local zoneSearch=field(zoneMenu,64);pane.zoneSearch=zoneSearch
    local zoneClose=command(zoneMenu,"Close",function() pane:CloseZones() end)
    local zoneFooter=font(zoneMenu,"",muted);zoneFooter:SetJustifyH("CENTER")
    local zp=command(zoneMenu,"Prev",function() pane:StepZones(-1) end)
    local zn=command(zoneMenu,"Next",function() pane:StepZones(1) end)
    zoneMenu:Hide()
    pane.zone="all"
    pane.resultOffset,pane.treeOffset,pane.zoneOffset=0,0,0
    pane.resultCap,pane.treeCap,pane.zoneCap=1,1,1

    local keyboardRow,keyboardQuest,keyboardIndex,keyboardRing,keyboardRepaint
    local function clearKeyboardResult()
        keyboardRepaint=nil
        if not keyboardRow then return end
        keyboardRow,keyboardQuest,keyboardIndex=nil,nil,nil
        keyboardRing:Hide()
    end
    local function keyboardResultScope()
        return pane.leftMode=="search" and pane:IsShown() and absolute(pane) and absolute(search)
            and not zoneMenu:IsShown() and tab(pane.owner) and rawequal(pane.owner,AT.char)
    end
    local function showKeyboardResult(row,index)
        if not keyboardRing then
            keyboardRing=CreateFrame("Frame",nil,row)
            keyboardRing:EnableMouse(false)
            for _,e in ipairs({
                {"TOPLEFT","TOPRIGHT",true},{"BOTTOMLEFT","BOTTOMRIGHT",true},
                {"TOPLEFT","BOTTOMLEFT",false},{"TOPRIGHT","BOTTOMRIGHT",false},
            }) do
                local edge=fill(keyboardRing,"ARTWORK",pickupAreaInk)
                edge:SetPoint(e[1],keyboardRing,e[1],0,0)
                edge:SetPoint(e[2],keyboardRing,e[2],0,0)
                if e[3] then edge:SetHeight(1) else edge:SetWidth(1) end
            end
        else keyboardRing:SetParent(row) end
        if keyboardRing.SetFrameLevel and row.GetFrameLevel then keyboardRing:SetFrameLevel(row:GetFrameLevel()+1) end
        keyboardRing:ClearAllPoints()
        keyboardRing:SetAllPoints(row)
        keyboardRing:Show()
        keyboardRow,keyboardQuest,keyboardIndex=row,row.quest,index
    end

    local function keyboardReceiptScope(receipt,q)
        return receipt and keyboardResultScope() and search.HasFocus and search:HasFocus()==true
            and rawequal(pane.owner,receipt.owner) and pane.character==receipt.guid
            and q==receipt.query and pane.zone==receipt.zone
            and pane.resultOffset==receipt.offset and pane.resultCap==receipt.limit
    end
    local function keyboardSnapshotScope(progress,owner,guid)
        return tab(progress) and rawequal(progress.owner,owner) and progress.guid==guid
            and progress.logComplete==true and progress.typedOpenLog==true
    end
    function pane:ForgetSearchKeyboardResult() clearKeyboardResult() end
    function pane:CloseZones() zoneSearch:ClearFocus();zoneMenu:Hide() end
    function pane:ShowLeftTab(mode,skipRefresh)
        if (self.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed())) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        if mode~="search" and mode~="map" then return end
        local changed=self.leftMode~=mode
        if changed then
            clearKeyboardResult()
            self.foreignNativeDisplay=nil
            self.giverViewRevision=(self.giverViewRevision or 0)+1
        end
        self.leftMode=mode
        if mode~="search" then self.filterJob=nil end
        local searching=mode=="search"
        left:SetShown(searching)
        self.resultsOpen=searching
        giverView:SetShown(not searching)
        for _,f in ipairs({searchTab,mapTab}) do
            local active=searching and f==searchTab or not searching and f==mapTab
            f.bg:SetColorTexture(active and .19 or .085,active and .151 or .078,active and .097 or .064,1)
            f.caption:SetTextColor(unpack(active and gold or muted))
            f.rule:SetShown(active)
        end
        self:CloseZones()
        if searching then
            self.giverConfirm=nil
            self:StopMapDrag()
            hideTip(pin)
            for _,f in ipairs(markerPool) do hideTip(f) end
            if changed and not skipRefresh then self:RefreshResults() end
        else
            search:ClearFocus()
            if hoveredRecordRow and hoveredRecordRow.quest then hoveredRecordRow=nil end
            for _,f in ipairs(rows) do hideTip(f) end
            self:PaintGiver()
        end
    end
    function pane:ToggleZones()
        if self.leftMode~="search" then return end
        clearKeyboardResult()
        if zoneMenu:IsShown() then self:CloseZones();return end
        search:ClearFocus()
        zoneSearch:SetText("")
        self.zoneOffset=0
        zoneMenu:Show()
        self:PaintZones()
        if zoneSearch.SetFocus then zoneSearch:SetFocus() end
    end
    local function searchOrderModifier()
        local ctrl=invoke(IsControlKeyDown)
        if not payload(ctrl,"boolean") or ctrl~=true then return false end
        local shift,alt=invoke(IsShiftKeyDown),invoke(IsAltKeyDown)
        return (type(IsShiftKeyDown)~="function" or payload(shift,"boolean") and not shift)
           and (type(IsAltKeyDown)~="function" or payload(alt,"boolean") and not alt)
    end
    local function searchOrderOwner()
        return type(pane.owner)=="table" and rawequal(pane.owner,AT.char)
            and s(pane.character,nil) and s(invoke(UnitGUID,"player"),nil)==pane.character
    end
    local function newResult()
        local f=command(left,"",function(self,mouse)
            local receipt=self.orderPress
            self.orderPress=nil
            local shown=pane.leftMode=="search" and absolute(self) and pane:IsShown() and not zoneMenu:IsShown()
            if not (shown and self.quest) then return end
            if receipt or searchOrderModifier() then
                if mouse=="LeftButton" and receipt and searchOrderModifier() and searchOrderOwner()
                    and rawequal(receipt.owner,pane.owner) and receipt.guid==pane.character
                    and rawequal(receipt.quest,self.quest) and idOf(self.quest.id)
                    and type(AT.ChangeQuestTrackingOrderFromSearch)=="function" then
                    hideTip(self)
                    AT.ChangeQuestTrackingOrderFromSearch(self.quest.id,orderKey)
                end
                return
            end
            hideTip(self)
            pane:Select(self.quest)
        end)
        f:SetScript("OnMouseDown",function(self,mouse)
            self.orderPress=nil
            if mouse~="LeftButton" or not searchOrderModifier() then return end
            if pane.leftMode=="search" and absolute(self) and pane:IsShown() and not zoneMenu:IsShown()
                and searchOrderOwner() and self.quest and idOf(self.quest.id) then
                self.orderPress={quest=self.quest,owner=pane.owner,guid=pane.character}
            end
        end)
        f:SetScript("OnHide",function(self) self.orderPress=nil end)
        f.caption:SetJustifyH("LEFT")
        f.meta=font(f,"",muted)
        f.completedMark=font(f,"",completedGreen);f.completedMark:SetJustifyH("RIGHT")
        f.rule=fill(f,"BORDER",gold)
        f:SetScript("OnEnter",function(self)
            local q=self.quest
            if q and GameTooltip then
                local orderHint=type(AT.ChangeQuestTrackingOrderFromSearch)=="function"
                    and "\nCtrl-click to add or remove this chain in Tracking Order (must be active or have a known unfinished step)." or ""
                tip(self,q.title,(q.variantLabel and q.variantLabel.."  /  " or "")..q.zoneLabel..(q.recordedAlternateArea and ("  /  Also: "..q.recordedAlternateArea) or "").."  /  #"..q.id..witness(q)..orderHint)
                hoveredRecordRow=self
            end
        end)
        f:SetScript("OnLeave",function(self)
            if hoveredRecordRow==self then hoveredRecordRow=nil end
            hideTip(self)
        end)
        return f
    end
    function pane:HideSearchChainPaidTip()
        local f=self.searchChainPaidTip
        if not f then return end
        self.searchChainPaidTip=nil
        if hoveredRecordRow==f then hoveredRecordRow=nil end
        hideTip(f)
    end
    local function newBranch()
        local f=command(right,"",function(self)
            if not (absolute(self) and pane:IsShown() and self.row) then return end
            hideTip(self)
            if self.row.choiceGroup then pane:ToggleRequirementChoice(self.row.group.id)
            elseif self.row.stub then pane:ToggleBranch(self.row.group.id)
            elseif self.row.id then pane:Select(self.row,true) end
        end)
        f.caption:SetJustifyH("LEFT")
        f.status=font(f,"",muted);f.status:SetJustifyH("RIGHT")
        f.detail=font(f,"",muted)
        f.step=font(f,"",gold);f.step:SetJustifyH("CENTER")
        f.branchRule=fill(f,"BORDER",gold)
        f:SetScript("OnEnter",function(self)
            local q=self.row
            local referrals=q and pane.fullChain and felsteedReferrals(pane.tree)
            if q and q.choiceGroup then
                local hint=q.group.scoped and "Only an option for the applicable faction can count."
                    or "Any one applicable option can count. Availability can differ."
                local action=not q.canDisclose and "No available options."
                    or q.open and "Click to hide options." or "Click to see each listed option."
                tip(self,q.title,("%s %s.\n%s\n\n%s"):format(hint,q.summary,action,table.concat(q.labels,"\n")))
            elseif q and q.stub then
                local extra={}
                for i,link in ipairs(q.labels) do if i<=6 then extra[#extra+1]=link end end
                if #q.labels>#extra then extra[#extra+1]=("%d more linked exits"):format(#q.labels-#extra) end
                tip(self,q.title,("%s · %s\n%s"):format(q.summary,
                    q.open and "Click to collapse branch" or "Click to reveal branch",
                    referrals and "Optional referral to #4490" or table.concat(extra,"\n")))
            elseif q and q.id then
                local status=tone[q.state or "unknown"][1]
                local position=not referrals and q.step and ("Step "..q.step.."  ·  ") or ""
                local context=referrals and (q.id==4490 and "Destination" or "Optional referral")
                    or q.requiredLens and q.requirementLabel or branchState(q)
                local before=q.requirementTargets and ("Needed for: "..table.concat(q.requirementTargets,", ")..".") or ""
                local rules=q.contextEarlier and "Earlier story step; not necessarily required."
                    or q.choiceOption and ((q.optionSide and (q.optionSide..". ") or "")
                        ..(q.otherOption and "This branch does not count for your faction's requirement."
                            or "This is one option, not an individual requirement.")
                        ..(#q.incoming>0 and ("\nFor this option: "..edgeCopy(q,true)) or ""))
                    or referrals and (q.id==4490 and edgeCopy(q,true,true) or "Optional lead to #4490; not required.")
                    or (not q.requiredLens or #q.incoming>0) and edgeCopy(q,true)
                    or not q.requirementTargets and "No prerequisites available." or ""
                local proof=before..(before~="" and rules~="" and "\n" or "")..rules
                local body=("%s#%d  /  %s\n%s  ·  %s\n\n%s"):format(position,q.id,q.zoneLabel..witness(q),
                    status,context,proof)
                local cache,snapshot=pane.chainXPCache,pane.treeXPSnapshot
                local paid=cache and cache.earned and cache.earned.chainPaid
                if paid and q.state=="completed" and not q.otherOption and absolute(self)
                    and pane.tree and pane.tree.faction and not pane.tree.cycle and pane.tree.index[q.id]
                    and cache.tree==pane.tree and cache.source==pane.guideXPSource and cache.snapshot==snapshot
                    and pane.treeQuest==pane.selected and pane.treeRevision==pane.progressRevision
                    and snapshot.owner==pane.owner and pane.owner==AT.char and snapshot.guid==pane.character
                    and paid[q.id]~=nil then
                    body=body.."\n\n"..formattedXP(paid[q.id]).." XP earned"
                    pane.searchChainPaidTip=self
                end
                tip(self,q.title,body)
                if GameTooltip then hoveredRecordRow=self end
            end
        end)
        f:SetScript("OnLeave",function(self)
            if hoveredRecordRow==self then hoveredRecordRow=nil end
            if pane.searchChainPaidTip==self then pane.searchChainPaidTip=nil end
            hideTip(self)
        end)
        return f
    end
    local function newZone()
        local f=command(zoneMenu,"",function(self)
            if not (absolute(self) and zoneMenu:IsShown() and self.item) then return end
            pane.zone,pane.resultOffset=self.item.key,0
            pane:CloseZones();pane:RefreshResults()
        end)
        f.caption:SetJustifyH("LEFT")
        f:SetScript("OnEnter",function(self)
            if self.item then tip(self,self.item.label,self.item.count and (self.item.count.." listed quests") or nil) end
        end)
        f:SetScript("OnLeave",hideTip)
        return f
    end

    function pane:PaintZones()
        local needle=string.lower(trim(zoneSearch:GetText() or ""))
        local filtered={}
        for _,zone in ipairs(self.zones or {{key="all",label="All zones"}}) do
            if needle=="" or string.lower(zone.label):find(needle,1,true) then filtered[#filtered+1]=zone end
        end
        self.zoneMatched=#filtered
        self.zoneOffset=max(0,min(self.zoneOffset,max(0,#filtered-1)))
        for i=1,self.zoneCap do
            local row=zoneRows[i]
            if not row then row=newZone();zoneRows[i]=row end
            local item=filtered[i+self.zoneOffset]
            row.item=item;row:SetShown(item~=nil)
            if item then
                local prefix=item.key==self.zone and ">  " or "    "
                place(row,zoneMenu,8,60+(i-1)*23,self.zoneW-22,21)
                textAt(row.caption,row,5,2,self.zoneW-35,17,prefix..item.label..(item.count and ("  (%d)"):format(item.count) or ""))
            end
        end
        for i=self.zoneCap+1,#zoneRows do zoneRows[i]:Hide() end
        zoneFooter:SetText(#filtered==0 and "No zones match" or ("%d–%d of %d"):format(self.zoneOffset+1,min(#filtered,self.zoneOffset+self.zoneCap),#filtered))
        available(zp,self.zoneOffset>0);available(zn,self.zoneOffset+self.zoneCap<#filtered)
    end
    function pane:StepZones(dir)
        if not pane:IsShown() or not zoneMenu:IsShown() then return end
        local n=self.zoneOffset+dir*self.zoneCap
        if n<0 then n=0 elseif n>=self.zoneMatched then return end
        self.zoneOffset=n;self:PaintZones()
    end
    function pane:StepResults(dir)
        if pane.leftMode~="search" or not pane:IsShown() or zoneMenu:IsShown() then return end
        if self.filterJob or not payload(self.resultTotal,"number") then return end
        local n=self.resultOffset+dir*self.resultCap
        if n<0 then n=0 elseif n>=self.resultTotal then return end
        self.resultOffset=n;self:RefreshResults()
    end
    function pane:StepTree(dir,lines)
        if not pane:IsShown() or not self.tree or (self.treeCount or 0)==0 then return end
        self.treeOffset=max(0,min(max(0,self.treeCount-self.treeCap),self.treeOffset+dir*(lines or self.treeCap)))
        self:PaintTree()
    end
    function pane:ReadXPTotals(rows,edges,snapshot,filterStats,checkpoint)
        if type(rows)~="table" or not snapshot then return end
        if self.xpSnapshot~=snapshot or self.xpGuideSource~=self.guideXPSource then
            self.xpSnapshot,self.xpGuideSource=snapshot,self.guideXPSource
            self.xpEvidence=tab(invoke(AT.PrepareLevelGuideQuestSearchXP,self.guideXPSource,snapshot))
        end
        local data,raw
        if checkpoint and AT.SummarizeLevelGuideQuestSearchXP then
            data,raw=AT.SummarizeLevelGuideQuestSearchXP(rows,edges,self.xpEvidence,filterStats,checkpoint)
        else data,raw=invoke(AT.SummarizeLevelGuideQuestSearchXP,rows,edges,self.xpEvidence,filterStats) end
        data=tab(data)
        local e=self.xpEvidence
        if data and not data.unavailable and e and e.valid then
            local prior=self.lastRewardScope
            if not prior or prior.owner~=e.owner or prior.guid~=e.guid or prior.faction~=e.faction or prior.level~=e.level then
                self.lastRewardScope={owner=e.owner,guid=e.guid,faction=e.faction,level=e.level}
            end
        end
        return data,raw
    end
    function pane:PaintFilterStats(total,completed,complete,earned,xp)
        self.shownRewardFilter=total and {query=trim(search:GetText() or ""),zone=self.zone,earned=earned} or nil
        resultTally:SetText(total and (("%d/%d %s"):format(completed,total,
            complete and "Completed" or "confirmed complete")) or "Waiting")
        resultEarned:SetText(total and earnedHeadline(earned) or "")
        resultXP:SetText(total and xpHeadline(xp,true) or "")
        self.resultXPFootnote=xpFootnote(earned,xp,"All quests matching the current name and zone filters, across pages")
    end
    local function fuzzyReopenScene(result,owner,character)
        local scope=tab(result) and tab(result.levelingOfferIdentity)
        if scope and scope.recordedSearchGivers71427==true and scope.owner==owner
            and scope.guid==character and s(character,nil) and (scope.faction=="Alliance" or scope.faction=="Horde")
            and idOf(scope.level) and scope.level==result.level and idOf(scope.rawMapID)
            and scope.rawMapID==result.rawPlayerMap and scope.rawMapID==result.currentMap then return scope end
    end
    local function currentFilterScene(self)
        local result=self.guideXPSource
        local stamp=tab(result) and tab(result.levelingOfferIdentity)
        local version,build=invoke(GetBuildInfo)
        local buildID=(s(build)=="71542" or idOf(build)==71542) and 71542
            or (s(build)=="71619" or idOf(build)==71619) and 71619
        if s(version)=="1.60.1" and buildID
            and stamp and stamp.owner==self.owner and self.owner==AT.char and s(self.character)
            and stamp.guid==self.character and stamp.guid==s(invoke(UnitGUID,"player"))
            and (stamp.faction=="Alliance" or stamp.faction=="Horde") and stamp.faction==s(invoke(UnitFactionGroup,"player"))
            and idOf(stamp.level) and stamp.level==result.level and stamp.level==idOf(invoke(UnitLevel,"player"))
            and idOf(stamp.rawMapID) and stamp.rawMapID==result.rawPlayerMap
            and stamp.rawMapID==idOf(invoke(C_Map and C_Map.GetBestMapForUnit,"player"))
            and (buildID==71542 or idOf(stamp.race) and stamp.race==idOf(invoke(AT.ReadLevelGuideRaceIdentity))
                and idOf(stamp.class) and stamp.class==idOf(invoke(AT.ReadLevelGuideClassIdentity))) then
            return stamp,buildID
        end
    end
    local function sameHistoryScene(c,scene,build)
        return c and scene and build==c.build and scene.owner==c.scene.owner and scene.guid==c.scene.guid
            and scene.faction==c.scene.faction and scene.level==c.scene.level and scene.rawMapID==c.scene.rawMapID
            and (build==71542 or scene.race==c.race and scene.class==c.class)
    end
    function pane:RefreshResults(expectedID,checkpoint,currentTicket)
        if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        if self.leftMode~="search" or not self.leftW or not (pane:IsShown() and absolute(pane)) then return end
        local q=trim(search:GetText() or "")
        if not checkpoint then
            self.filterJob=nil
            local cached=self.cachedResults
            local narrow=cached and cached.q==q and cached.zone==self.zone and cached.data.total<=64
            if not expectedID and not narrow and not q:match("^#?%d+$") and AT.RunLevelGuideSlices then
                local owner,guid,revision,source=self.owner,self.character,self.progressRevision,self.guideXPSource
                local zone,offset,cap=self.zone,self.resultOffset,self.resultCap
                local ticket={}
                self.filterJob=ticket
                local function current()
                    return self.filterJob==ticket and absolute(self) and self.leftMode=="search"
                        and self.owner==owner and owner==AT.char and self.character==guid
                        and s(invoke(UnitGUID,"player"))==guid and self.progressRevision==revision
                        and source==self.guideXPSource and zone==self.zone and cap==self.resultCap
                        and offset==self.resultOffset and q==trim(search:GetText() or "")
                end
                if guid and current() and AT.RunLevelGuideSlices(current,function(step)
                    self:RefreshResults(nil,step,current)
                end,function() if self.filterJob==ticket then self.filterJob=nil end end,function(reason)
                    if self.filterJob==ticket then
                        self.filterJob=nil;resultEmpty:SetText("Quest list unavailable.");resultEmpty:Show()
                    end
                    error(reason)
                end,AT.GuideFlightSearch and AT.GuideFlightSearch() and AT.GuideFlightSearch or nil) then
                    -- No count or actionable result belongs to the next generation yet.
                    self.resultTotal=nil
                    clearKeyboardResult()
                    for _,row in ipairs(rows) do row.quest=nil;row:Hide() end
                    self:PaintFilterStats()
                    resultsNav:SetText("");available(previous,false);available(nextPage,false)
                    resultEmpty:SetText("Preparing quest list...");resultEmpty:Show()
                    return
                end
                self.filterJob=nil
            end
        end
        local resume=keyboardRepaint
        if not (keyboardRow and keyboardQuest and keyboardRow.quest==keyboardQuest
            and keyboardReceiptScope(resume,q) and keyboardIndex==resume.index
            and (resume.pending or self.cachedResults and self.cachedResults.data==resume.data)) then resume=nil end
        clearKeyboardResult()
        -- Keep a cancellable exact UI receipt, never an old result row.
        keyboardRepaint=resume
        local data
        if not self.resultProgress then
            self.resultProgress=tab(invoke(AT.GetLevelGuideQuestSearchSnapshot,nil,nil,nil,nil,true))
        end
        if self.cachedResults and self.cachedResults.q==q and self.cachedResults.zone==self.zone
            and self.cachedResults.offset==self.resultOffset and self.cachedResults.limit==self.resultCap then data=self.cachedResults.data
        elseif type(AT.QueryLevelGuideQuestSearch)=="function" then
            local function visible()return currentFilterScene(self)~=nil end
            if checkpoint then
                data=tab(AT.QueryLevelGuideQuestSearch(q,self.zone,self.resultOffset,self.resultCap,self.resultProgress,true,visible,checkpoint,true))
            else
                data=tab(invoke(AT.QueryLevelGuideQuestSearch,q,self.zone,self.resultOffset,self.resultCap,self.resultProgress,true,visible,nil,true))
            end
            if data then self.cachedResults={q=q,zone=self.zone,offset=self.resultOffset,limit=self.resultCap,data=data} end
        end
        -- A context-menu reveal has a second, current UI receipt. Reject an
        -- inconsistent packet before painting any other quest under its #ID.
        if expectedID and data then
            local hits=tab(data.rows)
            local hit=hits and tab(hits[1])
            local total=data.total
            if not (payload(total,"number") and hits
                and (total==1 and #hits==1 and idOf(data.exactMatchID)==expectedID
                    and hit and idOf(hit.id)==expectedID
                    or total==0 and #hits==0 and payload(data.exactMatchID,"nil"))) then
                self.cachedResults=nil;data=nil
            end
        end
        local validTotal=data and data.total
        if not payload(validTotal,"number") or validTotal<0 or validTotal>=2147483648 or floor(validTotal)~=validTotal then
            self.cachedResults,self.resultTotal=nil,nil
            for _,row in ipairs(rows) do row.quest=nil;row:Hide() end
            self:PaintFilterStats()
            resultsNav:SetText("");available(previous,false);available(nextPage,false)
            resultEmpty:SetText("Quest list unavailable.");resultEmpty:Show()
            return
        end
        local stagedTotal=validTotal
        if data and stagedTotal>0 and self.resultOffset>=stagedTotal then
            self.resultOffset=0;self.cachedResults=nil;self:RefreshResults();return
        end
        local picks={}
        for _,raw in ipairs(data and tab(data.rows) or {}) do
            if tab(raw) and idOf(raw.id) then
                local group=s(raw.zoneKey,nil) or (idOf(raw.zoneKey) and raw.zoneKey) or "unknown"
                picks[#picks+1]={id=raw.id,title=s(raw.title,("Quest #%d"):format(raw.id)),zoneKey=group,
                    source=s(raw.source,nil),observedBuild=idOf(raw.observedBuild),zoneLabel=s(raw.zoneLabel,"Unknown area"),level=idOf(raw.level),
                    factionLabel=s(raw.factionLabel,nil),branchFaction=s(raw.branchFaction,nil), variantLabel=s(raw.variantLabel,nil),
                    completed=raw.completed==true,currentPaidRepeat=raw.currentPaidRepeat==true or nil}
            end
            if #picks>=self.resultCap then break end
        end
        self.zones={{key="all",label="All zones"}}
        local zoneKeys={all=true}
        for _,raw in ipairs(data and tab(data.zones) or {}) do
            if tab(raw) then
                local key=s(raw.key,nil) or idOf(raw.key)
                local name=s(raw.label,nil)
                if key and name and not zoneKeys[key] then
                    zoneKeys[key]=true
                    self.zones[#self.zones+1]={key=key,label=name,count=idOf(raw.count)}
                end
            end
        end
        if self.zone~="all" then
            for _,menu in ipairs(self.zones) do
                if menu.key==self.zone then self.zoneLabel=menu.label;break end
            end
        else self.zoneLabel=nil end
        zoneButton.caption:SetText(self.zoneLabel or "All zones")
        local completed=data and data.completedCount
        if not payload(completed,"number") or completed<0 or completed>stagedTotal then completed=0 end
        local progress=self.resultProgress
        local lateCandidates
        if data and data.completionComplete==true and stagedTotal<=64 and progress
            and progress.historyAvailable==true and progress.logComplete==true then
            for i=1,min(8,#picks) do
                local row=picks[i]
                if not (row.completed or row.currentPaidRepeat) and row.source~="archive" and row.source~="internal" then
                    lateCandidates=lateCandidates or {};lateCandidates[row.id]=true
                end
            end
        end
        local captureHistory=data and data.completionComplete==true and currentFilterScene(self)
        local filterStats=data and (data.paidCandidates or lateCandidates or captureHistory)
            and {candidates=data.paidCandidates,lateCandidates=lateCandidates,captureHistory=not not captureHistory}
        local xp,raw
        if data then xp,raw=self:ReadXPTotals(data.matchedXPRows or data.matchedIDs,data.matchedEdges,self.resultProgress,filterStats,checkpoint) end
        local levelReward=self.levelReward
        if levelReward and xp and not xp.unavailable then
            self:RepaintSettledChainReward(levelReward,self.xpEvidence,raw)
        end
        local earned
        if data then
            local cache=self.earnedFilter
            if not cache or cache.query~=q or cache.zone~=self.zone or cache.snapshot~=self.resultProgress then
                cache={query=q,zone=self.zone,snapshot=self.resultProgress,
                    value=checkpoint and AT.SummarizeLevelGuideQuestSearchEarned
                        and AT.SummarizeLevelGuideQuestSearchEarned(data.matchedIDs,self.resultProgress,nil,nil,checkpoint)
                        or invoke(AT.SummarizeLevelGuideQuestSearchEarned,data.matchedIDs,self.resultProgress)}
                self.earnedFilter=cache
            end
            earned=cache.value
        end
        -- Publish the count with its rows only after the last yielding scan.
        if currentTicket and not currentTicket() then return end
        self.resultTotal=stagedTotal
        local complete=data and data.completionComplete==true
        self:PaintFilterStats(data and self.resultTotal,completed,complete,earned,xp)
        if filterStats and filterStats.rows and (next(filterStats.rows) or filterStats.lateRows and next(filterStats.lateRows))
            and earned and xp then
            filterStats.candidates,filterStats.lateCandidates=nil,nil
            filterStats.query,filterStats.zone,filterStats.character=q,self.zone,self.character
            filterStats.total,filterStats.completed,filterStats.complete=self.resultTotal,completed,complete
            filterStats.earned,filterStats.xp=earned,xp
            self.paidFilterStats=filterStats
        else self.paidFilterStats=nil end
        if data and idOf(data.catalogCount) then subtitle:SetText(("Search %s quests, prerequisites and starting locations."):format(data.catalogCount))
        else subtitle:SetText("Find quests, prerequisites and starting locations.") end
        resultEmpty:SetText("No quests found. Try another name, ID, or zone.")
        resultEmpty:SetShown(#picks==0)
        local indexed,visibleIndex
        -- The same typed native log sample already supplies exact ID and
        -- title evidence for the result page. Ordinary filters can display
        -- held/ready/failed status without another quest query or scan.
        if progress and tab(self.owner) and rawequal(self.owner,AT.char) and rawequal(progress.owner,self.owner)
            and s(self.character,nil) and progress.guid==self.character
            and self.character==s(invoke(UnitGUID,"player")) then
            if progress.typedOpenLog==true and progress.historyAvailable==true then
                visibleIndex=tab(progress.indexedSearchRows)
            else visibleIndex=tab(progress.indexedSearchHeld) end
        end
        local total=self.resultTotal
        local first=picks[1]
        local ids=data and tab(data.matchedIDs)
        if complete and total>=2 and total<=8 and self.resultOffset==0 and #picks==total and first
            and q~="" and string.lower(q)==string.lower(first.title) and ids and #ids==total
            and progress and progress.typedOpenLog==true and progress.historyAvailable==true
            and tab(self.owner) and rawequal(self.owner,AT.char) and rawequal(progress.owner,self.owner)
            and s(self.character,nil) and progress.guid==self.character then
            local native=visibleIndex
            if native then
                local members,whole={},true
                for _,id in ipairs(ids) do
                    if not idOf(id) or members[id] then whole=false;break end
                    members[id]=true
                end
                for _,hit in ipairs(picks) do
                    if not members[hit.id] or hit.title~=first.title then whole=false;break end
                    members[hit.id]=nil
                end
                if whole then indexed=native end
            end
        end
        local priorZone
        for i=1,self.resultCap do
            local r=rows[i]
            if not r then r=newResult();rows[i]=r end
            local hit=picks[i]
            if hoveredRecordRow==r then retireReboundTooltip(r,r.quest,hit) end
            r.quest=hit;r:SetShown(hit~=nil)
            if hit then
                local width,h=self.leftW-18,40
                place(r,left,9,46+(i-1)*43,width,h)
                local selected=self.selected==hit.id
                r.bg:SetColorTexture(selected and .21 or .095,selected and .167 or .087,selected and .106 or .068,1)
                r.rule:SetShown(selected)
                place(r.rule,r,0,0,3,h)
                r.caption:SetTextColor(unpack(hit.completed and completedGreen or selected and gold or ink))
                local phase
                if visibleIndex and hit.source=="catalog" and not (hit.completed or hit.currentPaidRepeat)
                    and visibleIndex[hit.id]==hit.title then
                    local native=progress.logged[hit.id]
                    local saved=tab(self.owner.levelGuideTurnIns)
                    if (native=="in_progress" or native=="ready" or native=="failed" or native=="unavailable")
                        and progress.completed[hit.id]~=true and not (saved and saved[hit.id]==true) then
                        phase=native
                    end
                end
                local zoneText=priorZone~=hit.zoneKey and hit.zoneLabel.."  /  " or ""
                local identity="#"..hit.id..(hit.level and ("  /  Lv %d"):format(hit.level) or "")..(hit.observedBuild and "  /  Older" or "")
                local meta=(hit.factionLabel and hit.factionLabel.."  /  " or "")..zoneText..identity
                if hit.variantLabel then
                    -- Put the distinguishing label and ID first at narrow widths.
                    meta=hit.variantLabel.."  /  "..identity..(priorZone~=hit.zoneKey and "  /  "..hit.zoneLabel or "")
                end
                -- Preserve the exact duplicate-title row's compact badge
                -- where its identity line can spare the space. Otherwise
                -- use the same top-right slot as the Completed badge, so
                -- every verified held phase retains its full area/ID line.
                local held=phase=="in_progress" and indexed and #meta*12<=width-17-70 or false
                local mark=hit.completed and "completed" or phase
                local badge=mark and not held and 94 or 0
                textAt(r.caption,r,9,3,width-17-badge,17,hit.title)
                if mark~=r.resultBadgeState then
                    r.completedMark:SetTextColor(unpack(mark and mark~="completed" and tone[mark][2] or completedGreen))
                    r.resultBadgeState=mark
                end
                if held then textAt(r.completedMark,r,width-71,21,63,15,"In log")
                else
                    local caption=mark=="completed" and "- Completed" or mark=="in_progress" and "In log"
                        or mark=="ready" and "Turn in" or mark=="failed" and "Failed"
                        or mark=="unavailable" and "Unavailable" or ""
                    textAt(r.completedMark,r,width-99,3,91,17,caption)
                end
                r.completedMark:SetShown(mark~=nil)
                local metaWidth=width-17-(held and 70 or 0)
                local side=hit.branchFaction
                if not hit.factionLabel and (side=="Alliance" or side=="Horde") then
                    local tagged=side.."  /  "..meta
                    local pixels=invoke(r.meta.GetUnboundedStringWidthForText,r.meta,tagged)
                    if payload(pixels,"number") and pixels>0 and pixels+6<=metaWidth then meta=tagged end
                end
                textAt(r.meta,r,9,21,metaWidth,15,meta)
                priorZone=hit.zoneKey
            end
        end
        for i=self.resultCap+1,#rows do
            local r=rows[i]
            if hoveredRecordRow==r then retireReboundTooltip(r,r.quest,nil) end
            r.quest=nil;r:Hide()
        end
        local repaintCurrent=keyboardRepaint==resume
        if repaintCurrent then keyboardRepaint=nil end
        if repaintCurrent and keyboardReceiptScope(resume,q) and complete and self.resultTotal==resume.total
            and keyboardSnapshotScope(progress,resume.owner,resume.guid) then
            local row=rows[resume.index]
            local hit=row and row.quest
            if hit and hit.id==resume.id and hit.title==resume.title and hit.source==resume.source
                and hit.zoneKey==resume.rowZone and absolute(row) and row:IsEnabled() then
                local single=true
                for i,peer in ipairs(picks) do
                    if i~=resume.index and peer.id==resume.id then single=false;break end
                end
                if single then
                    showKeyboardResult(row,resume.index)
                    resume.pending,resume.data=nil,data
                    keyboardRepaint=resume
                end
            end
        end
        resultsNav:SetText(#picks>0 and ("%d–%d of %d"):format(self.resultOffset+1,self.resultOffset+#picks,self.resultTotal) or "0 results")
        available(previous,self.resultOffset>0);available(nextPage,self.resultOffset+self.resultCap<self.resultTotal)
        if zoneMenu:IsShown() then self:PaintZones() end
        -- Bind the shared header to exactly the rows the player could see.
        local shown=self.shownRewardFilter
        local historyReceipt=filterStats and filterStats.historyRows
        if shown and q~="" and total>0 and total<=8 and total==#picks and self.resultOffset==0
            and progress and progress.typedOpenLog and (not self.paidFilterStats or historyReceipt) then
            local scene,build=currentFilterScene(self)
            if scene then
                shown.compact={scene=scene,build=build,race=scene.race,class=scene.class,rows=picks,count=completed,confirmed={},
                    xp=xp and not xp.unavailable and xp or nil,historyRows=filterStats and filterStats.historyRows,
                    edges=data.matchedEdges}
            end
        end
        -- The exact deliberate query already counted every match, across
        -- all pages. Retain the original rendered page and its aggregate,
        -- plus the existing query's unpaid catalog membership index.
        -- Later visible chain rows may prove completion off that page;
        -- do not issue a hidden query or check unrelated catalog IDs.
        if shown and not shown.compact and (not self.paidFilterStats or historyReceipt) and complete
            and total>0 and #picks>0 and earned and earned.total==total and earned.completed==completed
            and progress and progress.owner==self.owner and progress.guid==self.character
            and progress.typedOpenLog==true and progress.historyAvailable==true then
            local scene,build=currentFilterScene(self)
            if scene then
                shown.broad={scene=scene,build=build,race=scene.race,class=scene.class,rows=picks,offset=self.resultOffset,limit=self.resultCap,
                    total=total,count=completed,confirmed={},unpaid=tab(data.unpaidCatalog),
                    xp=xp and not xp.unavailable and xp or nil,historyRows=filterStats and filterStats.historyRows}
            end
        end
        -- The visible filter, not the catalogue, is the receipt. Every
        -- match must have been both sampled by Search and drawn here.
        local total=self.resultTotal
        if total>=1 and total<=8 and #picks==total and self.resultOffset==0 and complete
            and q~="" and not q:match("^#?%d+$") and earned and earned.total==total
            and progress and progress.owner==self.owner and progress.guid==self.character
            and progress.typedOpenLog==true and progress.historyAvailable==true then
            local scene=fuzzyReopenScene(self.guideXPSource,self.owner,self.character)
            local ids=scene and tab(data.matchedIDs)
            if ids and #ids==total then
                local match,done,visible,count={},{},{},0
                for i=1,total do
                    local id=idOf(ids[i])
                    if not id or match[id] then return end
                    match[id]=true
                end
                for i=1,total do
                    local row=picks[i]
                    if not match[row.id] or row.currentPaidRepeat or row.source=="internal" then return end
                    match[row.id]=nil
                    visible[i],done[i]=row.id,row.completed
                    if row.completed then count=count+1 end
                end
                if count==completed then
                    self.shownRewardFilter.fuzzy={ids=visible,done=done,completed=count,scene=scene}
                end
            end
        end
    end
    function pane:Select(quest,branch,keyboardRead)
        if (self.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed())) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        if not pane:IsShown() or not idOf(quest.id) then return end
        clearKeyboardResult()
        self.giverConfirm=nil
        self.showEarlier=false
        self.expandedRequirementChoices=nil
        self.selected,self.selectedRow=quest.id,quest
        if not branch then self.treeOffset=0;self.expandedBranches={};self.fullChain=false
        elseif not self.fullChain then self.treeOffset=0 end
        self:RefreshTree(true,branch and self.fullChain,keyboardRead)
        -- A catalog result shows the beginning of its connected chain.
        -- A full-chain row keeps its viewport unless it moves out of view.
        if not branch then self:ShowLeftTab("map") else self:RefreshResults() end
        self:RefreshMapCompletion()
    end
    -- Explicit context-menu navigation is exact-ID, not a text/title search.
    -- Open connected branches without changing their dependency classification.
    function pane:RevealExactQuest(id)
        if (self.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed())) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        if not idOf(id) or not self:IsShown() or self.owner~=AT.char
            or not s(self.character,nil) or invoke(UnitGUID,"player")~=self.character then return end
        clearKeyboardResult()
        self.zone,self.zoneLabel,self.resultOffset,self.zoneOffset="all",nil,0,0
        self.cachedResults,self.resultProgress,self.earnedFilter=nil,nil,nil
        self.paidFilterStats,self.shownRewardFilter,self.mapFilterReopen=nil,nil,nil
        self.rebinding=true;search:SetText("#"..id);self.rebinding=nil
        self:ShowLeftTab("search",true)
        self:RefreshResults(id)
        local data=self.cachedResults and self.cachedResults.data
        local result=rows[1] and rows[1].quest
        if not (data and payload(data.total,"number") and data.total==1
            and idOf(data.exactMatchID)==id and result and result.id==id) then
            -- The visible filter already changed, so an old chain/map is
            -- no longer a truthful selection. Use the normal empty tree
            -- renderer; a later fresh result can be selected explicitly.
            self.selected,self.selectedRow,self.chainXPCache=nil,nil,nil
            self.treeOffset,self.expandedBranches,self.fullChain,self.showEarlier=0,{},false,false
            self.expandedRequirementChoices=nil
            self.giverConfirm,self.giverCombatPin,self.foreignNativeDisplay=nil,nil,nil
            self:RefreshTree(true)
            self:PaintGiver()
            return
        end
        self:Select(result,false)
        if not self.tree or self.selected~=id then return end
        self.fullChain=(self.tree.edgeCount or 0)>0
        for _,group in ipairs(self.tree.groups or {}) do self.expandedBranches[group.id]=true end
        self:UpdateChainView()
        return self:JumpTo(id)
    end
    function pane:UpdateChainView()
        self.chainView=self.fullChain and projectTree(self.tree,self.expandedBranches) or requiredTree(self.tree,self.selected)
        if not self.fullChain then
            addEarlier(self.tree,self.chainView,self.selected,self.showEarlier)
            discloseRequirements(self.chainView,self.expandedRequirementChoices)
        end
        prepareConnectorEvidence(self.tree,self.chainView,self.selected)
        self.treeCount=#self.chainView.rows
        self.treeOffset=max(0,min(self.treeOffset,max(0,self.treeCount-self.treeCap)))
    end
    function pane:ToggleFullChain()
        if not (self:IsShown() and self.selected and self.tree and (self.tree.edgeCount or 0)>0) then return end
        self.fullChain=not self.fullChain
        self.showEarlier=false
        self.expandedRequirementChoices=nil
        self.treeOffset=0
        self:UpdateChainView()
        self:PaintTree()
    end
    function pane:ToggleEarlierSteps()
        if not (not self.fullChain and self:IsShown() and self.chainView and (self.chainView.earlierCount or 0)>0) then return end
        self.showEarlier=not self.showEarlier
        self.treeOffset=0;self:UpdateChainView();self:PaintTree()
    end
    function pane:ToggleRequirementChoice(id)
        local view=self.chainView
        if self.fullChain or not self:IsShown() or not (view and view.choiceGroups[id] and view.stubs[id]
            and #view.choiceGroups[id].options>0) then return end
        local choices=self.expandedRequirementChoices or {}
        self.expandedRequirementChoices=choices
        local opening=not choices[id]
        choices[id]=opening and true or nil
        self:UpdateChainView()
        local at=self.chainView.stubs[id]
        if at and (at<self.treeOffset+1 or opening and at>=self.treeOffset+self.treeCap-1) then
            self.treeOffset=max(0,min(at-1,max(0,self.treeCount-self.treeCap)))
        end
        self:PaintTree()
    end
    function pane:ToggleBranch(id)
        if not (self.fullChain and self:IsShown() and self.tree and self.tree.groupByID[id]) then return end
        local opening=not self.expandedBranches[id]
        self.expandedBranches[id]=opening and true or nil
        local old=self.chainView
        local anchor=old and old.rows[self.treeOffset+1]
        self:UpdateChainView()
        if anchor then
            local newAnchor=anchor.stub and self.chainView.stubs[anchor.group.id] or self.chainView.index[anchor.id]
            if newAnchor then self.treeOffset=min(newAnchor-1,max(0,self.treeCount-self.treeCap)) end
        end
        local at=self.chainView.stubs[id]
        if at and (at<self.treeOffset+1 or opening and at>=self.treeOffset+self.treeCap-1) then
            self.treeOffset=max(0,min(at-1,max(0,self.treeCount-self.treeCap)))
        end
        self:PaintTree()
    end
    function pane:JumpCurrent()
        local button=self.chainCurrent
        local press=button.treePress
        button.treePress=nil
        local tree=self.tree
        if not (button:IsVisible() and tree and self.fullChain and self.owner==AT.char
            and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and (press==nil or press==tree)) then return end
        if tree.current then self:JumpTo(tree.current);return end
        local logs=tree.logQuests
        if not logs then return end
        local n
        if self.logJumpTree==tree then
            for i,id in ipairs(logs) do if id==self.logJumpID then n=i%#logs+1;break end end
        else
            -- Find a branch or step that isn't already in view first.
            local first,last=self.treeOffset+1,self.treeOffset+self.treeCap
            for i,id in ipairs(logs) do
                local at=self.chainView.index[id]
                if not at or at<first or at>last then n=i;break end
            end
        end
        local id=logs[n or 1]
        if self:JumpTo(id,true) then self.logJumpTree,self.logJumpID=tree,id end
    end
    function pane:JumpTo(id,treeOnly)
        if not (id and self.tree and self.chainView and self:IsShown()) then return end
        local found=self.chainView.index[id]
        local group=self.fullChain and not found and self.tree.groupFor[id]
        if group then
            self.expandedBranches[group.id]=true
            self:UpdateChainView()
            found=self.chainView.index[id]
        end
        if not found then return end
        self.treeOffset=max(0,min(max(0,self.treeCount-self.treeCap),found-1-floor(self.treeCap/2)))
        self:PaintTree(treeOnly)
        return true
    end
    function pane:RefreshTree(force,keepSelectedInView,keyboardRead,reopened)
        if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        if not self.rightW or not pane:IsShown() then return end
        local provider,path=AT.GetLevelGuideQuestSearchChain,AT.GetLevelGuideQuestSearchPath
        if self.tree and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and self.chainProvider==provider and self.pathProvider==path and not force then return end
        local snapshot
        if keyboardRead then snapshot=keyboardRead.snapshot
        elseif self.selected then
            if reopened then snapshot=invoke(AT.GetLevelGuideQuestSearchSnapshot,nil,nil,nil,reopened)
            else snapshot=invoke(AT.GetLevelGuideQuestSearchSnapshot) end
        end
        local data,focused
        if reopened and (reopened.paid or reopened.aggregate) then
            data=tab(invoke(provider,self.selected,snapshot,reopened))
            focused=data and tab(invoke(path,self.selected,snapshot,reopened))
        else
            data=self.selected and tab(invoke(provider,self.selected,snapshot))
            focused=data and tab(invoke(path,self.selected,snapshot))
        end
        self.treeQuest,self.treeRevision,self.chainProvider,self.pathProvider=self.selected,self.progressRevision,provider,path
        self.tree=readTree(data,focused,self.selected)
        self.logJumpTree,self.logJumpID=nil,nil
        self.levelReward=nil
        self.treeXPRows,self.treeXPEdges,self.treeXPSnapshot=data and data.nodes,data and data.edges,snapshot
        self:LoadGiver()
        if self.selected and #self.tree.rows==0 and self.selectedRow then
            local row=self.selectedRow
            self.tree.rows[1]={id=row.id,title=row.title,zoneLabel=row.zoneLabel,state="unknown",incoming={},after={},onPath=true}
            self.tree.index[row.id]=1
        end
        arrangeTree(self.tree,self.selected)
        self:UpdateChainView()
        if keepSelectedInView then
            local at=self.chainView.index[self.selected]
            -- The clicked quest may move when it becomes the new spine.
            -- Keep it visible with the smallest possible scroll adjustment.
            if at and at<=self.treeOffset then self.treeOffset=at-1
            elseif at and at>self.treeOffset+self.treeCap then self.treeOffset=at-self.treeCap end
        end
        self:PaintTree()
    end

    local cardTop,rowPitch,rowHeight=158,47,44
    function pane:PaintChainConnectors(view,width,numRows)
        -- Card and main spine positions do not jump when a branch opens.
        local railW=floor(max(44,min(74,width*.18)))
        local cascade=12
        local span=numRows*rowPitch
        place(rail,right,9,cardTop,railW,max(1,span))
        local used=0
        local mainDot=railW-cascade-5
        local function dotX(row) return row.main and mainDot or railW-5 end
        local function draw(x,y,w,h,color,alpha,label)
            if w<=0 or h<=0 then return end
            used=used+1
            local f=connectors[used]
            if not f then f=fill(rail,"ARTWORK",color);connectors[used]=f end
            f:SetColorTexture(color[1],color[2],color[3],alpha)
            f.connector=label
            place(f,rail,x,y,w,h);f:Show()
        end
        local function yAt(i) return (i-self.treeOffset-1)*rowPitch+rowHeight/2 end
        for pass=1,2 do
            for _,e in ipairs(view.links) do
                local profile=e.profile
                local salient=profile and (profile.key=="required" or profile.key=="alternative" or profile.key=="earlier_recorded")
                if e.lane and profile and salient==(pass==2) then
                    local first=yAt(e.first)
                    local last=yAt(e.last)+(e.endY or 0)
                    if last>=0 and first<span then
                        local color,alpha,thick=profile.color,profile.alpha,profile.width
                        local spread=max(1,(mainDot-12)/max(1,view.lanes-1))
                        local lane=e.visualLane or e.lane
                        local x=lane==1 and mainDot-6 or mainDot-9-(lane-1)*spread
                        local x0,y0=max(0,x-thick/2),max(0,first-thick/2)
                        local h=min(span,last+thick/2)-y0
                        local function link(role,part)
                            return {from=e.from,to=e.to,kind=e.kind,onPath=e.onPath,role=role,lane=e.lane,
                                header=e.header,fromStub=e.fromStub,toStub=e.toStub,phase=profile.key,
                                color=color,opacity=alpha,thickness=thick,part=part}
                        end
                        draw(x0,y0,thick,h,color,alpha,link("vertical"))
                        if first>=0 and first<span then
                            local y=max(0,first-thick/2)
                            draw(x0,y,dotX(view.rows[e.first])-x0,min(thick,span-y),color,alpha,link("from"))
                        end
                        -- A continuation at either scroll seam is only a
                        -- clipped shaft, never a fake visible arrow. Draw a
                        -- filled chevron into the actual child card.
                        if e.last>self.treeOffset and e.last<=self.treeOffset+numRows then
                            local dest=dotX(view.rows[e.last])
                            local center=(e.endY or 0)==0
                            local point=dest+(center and -1 or 4)
                            local arrowW=profile.head>0 and min(9,point-x0-1) or 0
                            if arrowW<4 then arrowW=0 end
                            local base=point-arrowW
                            local head=e.headHeight or profile.head
                            local arm=arrowW>0 and min(thick,head*.5) or thick
                            local y=max(0,last-arm/2)
                            draw(x0,y,(arrowW>0 and base+1 or dest)-x0,min(arm,span-y),color,alpha,link("to"))
                            if arrowW>0 then
                                local pW=arrowW/4
                                for k=1,4 do
                                    local height=head*(5-k)/4
                                    local top=max(0,last-height/2)
                                    draw(base+(k-1)*pW,top,pW,min(height,span-top),color,alpha,link("arrow",k))
                                end
                            end
                        end
                    end
                end
            end
        end
        for i=1,numRows do
            local row=view.rows[self.treeOffset+i]
            local color=row.stub and (edgeTone[row.proof] or gold)
                or self.selected==row.id and gold or row.main and tone[row.state or "unknown"][2] or muted
            local y=(i-1)*rowPitch+rowHeight/2
            local x=dotX(row)
            draw(x-1,y-1,6,2,color,row.main and 1 or .63,{role="node_bridge",id=row.id,stub=row.stub,onPath=row.main})
            draw(x-3,y-3,6,6,color,row.main and 1 or .63,{role="node",id=row.id,stub=row.stub,onPath=row.main})
        end
        for i=used+1,#connectors do connectors[i].connector=nil;connectors[i]:Hide() end
        rail:SetShown(numRows>0)
        return railW,cascade
    end
    function pane:FitChainNavigation(multi)
        local w=self.rightW
        if self.chainNavWidth==w and self.chainNavMulti==multi then return end
        self.chainNavWidth,self.chainNavMulti=w,multi
        if multi and w<330 then
            local space=w-22-15
            local toggle=floor(space*.41)
            local start,match=36,floor(space*.24)
            local log=space-toggle-start-match
            place(chainMode,right,11,131,toggle,24);chainMode.caption:SetWidth(toggle-8)
            place(jumpStart,right,16+toggle,133,start,20)
            place(jumpMatch,right,21+toggle+start,133,match,20)
            place(jumpCurrent,right,26+toggle+start+match,133,log,20)
            jumpMatch.caption:SetText("Match")
        else
            place(chainMode,right,11,131,119,24);chainMode.caption:SetWidth(112)
            place(jumpStart,right,137,133,43,20)
            place(jumpMatch,right,186,133,w>=380 and 102 or 62,20)
            place(jumpCurrent,right,w>=380 and 294 or 255,133,multi and 65 or 59,20)
            jumpMatch.caption:SetText(w>=380 and "Jump to selected" or "Selected")
        end
    end
    function pane:PaintTree(treeOnly)
        self.objectives:Refresh()
        local tree,detail,view=self.tree,self.selectedRow,self.chainView
        if not tree or not self.rightW or not view then return end
        self:HideSearchChainPaidTip()
        local rows=tree.rows
        local width=self.rightW
        local full=self.fullChain
        local referrals=full and felsteedReferrals(tree)
        local current=full and tree.current and tree.rows[tree.index[tree.current]]
        local logCount=full and tree.logQuests and #tree.logQuests
        self:FitChainNavigation(not not logCount)
        local focus=detail and tree.index[detail.id] and rows[tree.index[detail.id]]
        clipped(chainTitle,focus and focus.title or detail and detail.title or "Select a quest",width-22)
        local xp,earned
        if detail and self.treeXPRows then
            local cache=self.chainXPCache
            if not cache or cache.tree~=tree or cache.source~=self.guideXPSource then
                cache={tree=tree,source=self.guideXPSource,snapshot=self.treeXPSnapshot,
                    xp=self:ReadXPTotals(self.treeXPRows,self.treeXPEdges,self.treeXPSnapshot),
                    earned=invoke(AT.SummarizeLevelGuideQuestSearchEarned,self.treeXPRows,self.treeXPSnapshot,nil,true)}
                self.chainXPCache=cache
            end
            xp,earned=cache.xp,cache.earned
        end
        chainEarned:SetText(detail and earnedHeadline(earned) or "")
        self.shownChainEarned=earned
        self:PaintRemainingChainReward(detail,xp,earned)
        chainMode:SetShown(focus~=nil and (tree.edgeCount or 0)>0)
        self.linkLegend:SetShown(#view.links>0 and width>=300)
        chainMode.caption:SetText(full and "Required only" or "Show full chain")
        local earlier=not full and (view.earlierCount or 0)>0
        earlierToggle:SetShown(earlier)
        if earlier then
            earlierToggle.caption:SetText(self.showEarlier and (width>=355 and "Hide earlier steps" or "Hide earlier")
                or ("%s (%d)"):format(width>=355 and "Earlier steps" or "Earlier",view.earlierCount))
        end
        chainKicker:SetText(full and "QUEST CHAIN" or self.showEarlier and earlier and "REQUIRED & EARLIER QUESTS"
            or "REQUIRED FOR THIS QUEST")
        if full then
            local count=#rows
            local visibleStatus
            if current then visibleStatus=("Current: #%d %s"):format(current.id,current.title)
            elseif logCount then visibleStatus=("%d in log; jump between active branches"):format(logCount)
            elseif detail then
                local held=0
                for _,row in ipairs(rows) do if row.state=="ready" or row.state=="in_progress" or row.state=="unavailable" or row.state=="failed" then held=held+1 end end
                visibleStatus=held==0 and "No active step" or (held.." in log; multiple active steps")
            end
            local coverage=not detail and "Choose a quest in the Search tab."
                or (tree.edgeCount or 0)>0 and ("%d connected quests  /  %d links"):format(count,tree.edgeCount)
                or "No linked quests available."
            if tree.cycle then coverage=coverage.."  /  Order conflict" elseif tree.tail then coverage=coverage.."  /  Partial chain" end
            clipped(chainMeta,coverage,width-22)
            local roots,first=0
            if (tree.edgeCount or 0)>0 and not tree.cycle then
                for _,row in ipairs(rows) do
                    if row.depth==0 then roots=roots+1;first=first or row end
                end
            end
            local lead=referrals and "4 optional referrals" or roots==1 and ("First known: #%d %s"):format(first.id,first.title)
                or roots>1 and ("%d starting branches"):format(roots) or "Select any step to preview its giver map."
            clipped(chainStartLabel,lead,width-22)
            local legend=detail and (#tree.groups>0 and ("%d branches · click + to reveal"):format(#tree.groups)
                or "Story order is not a requirement") or "Some links may be missing."
            clipped(chainLegend,visibleStatus and (visibleStatus.."  ·  "..legend) or legend,width-22)
            chainLegend:SetTextColor(unpack(current and tone[current.state][2] or muted))
        else
            local phase=focus and tone[focus.state or "unknown"]
            local parts={}
            if view.requiredCount>0 then
                parts[#parts+1]=("%d/%d required complete"):format(view.requiredDone,view.requiredCount)
                if view.requiredUnknown>0 then parts[#parts+1]="Progress partial" end
            end
            local choiceCount=view.choiceCount-view.choicesForeign
            if choiceCount==1 then
                parts[#parts+1]=view.choicesDone==1 and "Alternative completed"
                    or view.choicesActive==1 and "Finish one alternative"
                    or view.choicesUnknown==1 and "Choice progress unknown" or "Choose one alternative"
            elseif choiceCount>1 then
                parts[#parts+1]=("%d/%d choices met"):format(view.choicesDone,choiceCount)
            elseif view.choicesForeign>0 then
                parts[#parts+1]="For a different faction"
            end
            if view.unknownChoices>0 then parts[#parts+1]="Alternative grouping unknown" end
            if view.partialRequirements then parts[#parts+1]="Some prerequisites unavailable" end
            local coverage=not detail and "Choose a quest in the Search tab."
                or detail.source=="internal" and "Not a playable quest."
                or #parts>0 and table.concat(parts,"  ·  ")
                or (tree.tail or view.earlierPartial or tree.cycle) and "Prerequisites unavailable"
                or earlier and "Earlier story steps may not be required"
                or (tree.edgeCount or 0)>0 and "No earlier requirements found in these records"
                or "No linked quests available"
            clipped(chainMeta,phase and ("Status: "..phase[1]) or "",width-22)
            chainMeta:SetTextColor(unpack(phase and phase[2] or muted))
            clipped(chainStartLabel,coverage,width-22)
            self:PaintRequiredGiver()
            chainLegend:SetTextColor(unpack(muted))
        end
        if full then chainMeta:SetTextColor(unpack(muted)) end
        chainEmpty:SetText("Select a quest to view prerequisites and starting location.")
        chainEmpty:SetShown(not detail)
        jumpStart:SetShown(full and detail~=nil);jumpMatch:SetShown(full and detail~=nil)
        jumpCurrent:SetShown(full and (logCount or current and width>=330) and true or false)
        jumpCurrent.caption:SetText(logCount and (width<330 and ("Log %d"):format(logCount)
            or ("In log (%d)"):format(logCount)) or "Current")
        local visibleCount=self.treeCount or 0
        self.treeOffset=max(0,min(self.treeOffset,max(0,visibleCount-self.treeCap)))
        if self.leftMode=="map" and not treeOnly then self:PaintGiver() end
        local scrollLimit=max(0,visibleCount-self.treeCap)
        self.settingTreeScroll=true
        treeScroll:SetMinMaxValues(0,max(1,scrollLimit))
        treeScroll:SetValue(scrollLimit-self.treeOffset);treeScroll:SetShown(scrollLimit>0)
        self.settingTreeScroll=nil
        local visible=max(0,min(self.treeCap,visibleCount-self.treeOffset))
        local railW,cascade=self:PaintChainConnectors(view,width,visible)
        local cardEnd=width-(scrollLimit>0 and 22 or 11)
        for i=1,self.treeCap do
            local f=branches[i]
            if not f then f=newBranch();branches[i]=f end
            local row=view.rows[i+self.treeOffset]
            if hoveredRecordRow==f then retireReboundTooltip(f,f.row,row) end
            f.row=row;f:SetShown(row~=nil)
            if row then
                f:Enable()
                local y=cardTop+(i-1)*rowPitch
                local cardLeft=9+railW-(row.main and cascade or 0)
                local paintW=cardEnd-cardLeft
                place(f,right,cardLeft,y,paintW,rowHeight)
                if row.stub then
                    f.bg:SetColorTexture(row.open and .112 or .085,row.open and .104 or .080,.069,1)
                    f.branchRule:SetColorTexture(unpack(edgeTone[row.proof] or gold))
                    place(f.branchRule,f,0,0,2,rowHeight)
                    textAt(f.step,f,5,4,26,17,row.choiceGroup and not row.canDisclose and "·" or row.open and "−" or "+")
                    f.step:SetTextColor(unpack(gold))
                    textAt(f.status,f,max(70,paintW-89),4,82,16,row.summary)
                    f.status:SetTextColor(unpack(row.choiceGroup and (row.group.done and completedGreen
                        or row.group.active and gold) or muted))
                    textAt(f.caption,f,35,4,paintW-128,17,(not referrals and row.step and row.step.."  " or "")..row.title)
                    f.caption:SetTextColor(unpack(ink))
                    textAt(f.detail,f,10,23,paintW-17,16,referrals and "Optional referral to #4490" or table.concat(row.labels,"  /  "))
                else
                    local state=tone[row.state or "unknown"]
                    local selected=self.selected==row.id
                    local live=self.fullChain and tree.current==row.id
                    f.bg:SetColorTexture(selected and .21 or row.main and .109 or .079,
                        selected and .166 or row.main and .095 or .077,selected and .105 or row.main and .077 or .066,1)
                    f.branchRule:SetColorTexture(unpack(selected and gold
                        or row.contextEarlier and {.43,.63,.61,1} or row.main and {.58,.49,.31,1} or {.24,.23,.19,1}))
                    place(f.branchRule,f,0,0,2,rowHeight)
                    f.caption:SetTextColor(unpack(row.otherOption and muted or state[2]))
                    local status=row.otherOption and "Other faction" or live and "Current" or state[1]
                    f.status:SetText(status)
                    local measured=invoke(f.status.GetUnboundedStringWidth,f.status)
                    local statusW=min(floor(paintW*.46),max(72,payload(measured,"number") and measured>0
                        and math.ceil(measured)+4 or 132))
                    textAt(f.status,f,paintW-statusW-7,4,statusW,16)
                    f.status:SetTextColor(unpack(row.otherOption and muted or state[2]))
                    local badgeW=row.requiredLens and 18 or 34
                    textAt(f.step,f,5,4,badgeW,17,(row.requiredLens or referrals) and (selected and "›" or "•") or row.step or "—")
                    f.step:SetTextColor(unpack(row.onPath and gold or muted))
                    local textX=badgeW+10
                    local titleW=paintW-textX-statusW-13
                    textAt(f.caption,f,textX,4,titleW,17,row.title)
                    local desc=(live and state[1].." · " or "")..(row.requiredLens and (row.requirementLabel.." · "..row.zoneLabel)
                        or row.sideLeaf and "Side branch" or row.zoneLabel)..("  /  #%d"):format(row.id)
                    if referrals and row.id~=4490 then desc="Optional referral · "..desc end
                    if row.sideLeaf then desc=desc.."  /  Not required" end
                    -- Relationship text can be long; exact titles and each AND/
                    -- OR/optional/sequence distinction remain in the tooltip.
                    if row.choiceOption then
                        desc=(row.optionSide and (row.optionSide.." · ") or "")
                            ..(#row.incoming>0 and (edgeCopy(row,false).."  /  ") or "")..desc
                    elseif #row.incoming>0 then desc=desc.."  /  "..edgeCopy(row,false,referrals and row.id==4490) end
                    textAt(f.detail,f,10,23,paintW-17,16,desc..witness(row))
                end
            else f:Disable() end
        end
        for i=self.treeCap+1,#branches do
            local f=branches[i]
            if hoveredRecordRow==f then retireReboundTooltip(f,f.row,nil) end
            f.row=nil;f:Hide()
        end
        chainStatus:SetText(visibleCount>0 and ("%d–%d of %d rows"):format(self.treeOffset+1,min(self.treeOffset+self.treeCap,visibleCount),visibleCount)
            or "Select a quest")
        available(chainPrev,self.treeOffset>0);available(chainNext,self.treeOffset+self.treeCap<visibleCount)
        if self.leftMode=="map" and self.shownRewardFilter and self.shownRewardFilter.broad
            and self.RefreshVisibleBroadMapCompletion then
            self:RefreshVisibleBroadMapCompletion(self.shownRewardFilter)
        end
    end

    function pane:ExactMapFilter()
        if self.leftMode~="map" or self.owner~=AT.char or not s(self.character,nil)
            or self.resultTotal~=1 or self.resultOffset~=0 or not absolute(catalogStats) then return end
        local filter=self.shownRewardFilter
        local row=rows[1] and rows[1].quest
        if not (row and row==self.selectedRow and row.id==self.selected and row.source~="archive"
            and row.source~="internal" and filter and filter.zone==self.zone) then return end
        local query=trim(search:GetText() or "")
        local id=idOf(tonumber(query:match("^#?(%d+)$")))
        if id and id==row.id and filter.query==query then return id,filter end
    end
    local function exactPayoutScene(result,owner,guid)
        local stamp=tab(result) and tab(result.levelingOfferIdentity)
        if stamp and stamp.recordedSearchGivers71427==true and stamp.owner==owner and stamp.guid==guid
            and (stamp.faction=="Alliance" or stamp.faction=="Horde")
            and idOf(stamp.level) and stamp.level==result.level and idOf(stamp.rawMapID)
            and stamp.rawMapID==result.rawPlayerMap then return stamp end
    end
    function pane:CaptureExactMapPayout(q,result)
        if self.paidFilterStats or self.leftMode~="map"
            or self.guideXPSource~=result or not idOf(q) then return end
        local scene=exactPayoutScene(result,self.owner,self.character)
        if not scene then return end
        local prior=self.treeQuest==q and self.treeXPSnapshot
        local native=prior and tab(prior.logged) and prior.logged[q]
        if not (prior and prior.owner==self.owner and prior.guid==self.character
            and prior.historyAvailable==true and prior.logComplete==true
            and (native=="ready" or native=="in_progress") and
            not (tab(prior.completed) and prior.completed[q]==true) and not (tab(prior.hiddenLogged) and prior.hiddenLogged[q]==true)) then return end
        local exact,filter=self:ExactMapFilter()
        if exact~=q then return end
        return {id=q,source=result,scene=scene,tree=self.tree,filter=filter,view=self.giverViewRevision}
    end

    function pane:CurrentPaidFilterStats()
        local stats=self.paidFilterStats
        if stats and self.leftMode=="map" and absolute(catalogStats) and self.owner==stats.owner
            and self.character==stats.character and stats.zone==self.zone
            and stats.query==trim(search:GetText() or "") then return stats end
    end
    local function sameLatePaymentScope(stats,result)
        local scope=tab(result) and tab(result.levelingOfferIdentity)
        return scope and not stats.levelHistoryOnly and stats.owner==scope.owner and stats.guid==scope.guid
            and stats.level==scope.level and stats.level==result.level and stats.faction==scope.faction
            and stats.raw==scope.rawMapID and stats.raw==result.rawPlayerMap
    end
    function pane:InvalidateProgress(paid,event,accepted)
        self:HideSearchChainPaidTip()
        if event then self.rejectedPhaseReceipt=nil end
        -- Carry only deliberate existing keyboard input across this stock log
        -- repaint. A changed filter or an untyped/recycled row cannot inherit it.
        if event=="QUEST_LOG_UPDATE" and keyboardRow and keyboardQuest and keyboardRow.quest==keyboardQuest
            and absolute(keyboardRow) and keyboardResultScope() and search.HasFocus and search:HasFocus()==true then
            local q=trim(search:GetText() or "")
            local cached,prior=self.cachedResults,keyboardRepaint
            local row,index=keyboardQuest,keyboardIndex
            if cached and cached.q==q and cached.zone==self.zone and cached.offset==self.resultOffset
                and cached.limit==self.resultCap and cached.data.completionComplete==true
                and s(self.character,nil) and keyboardSnapshotScope(self.resultProgress,self.owner,self.character)
                and idOf(row.id) and index and rows[index]==keyboardRow
                and (row.source=="catalog" or row.source=="archive") then
                keyboardRepaint={owner=self.owner,guid=self.character,query=q,zone=self.zone,offset=self.resultOffset,
                    limit=self.resultCap,index=index,total=self.resultTotal,id=row.id,title=row.title,
                    source=row.source,rowZone=row.zoneKey,pending=true}
            elseif not (keyboardReceiptScope(prior,q) and prior.pending and prior.index==index and prior.id==row.id) then
                keyboardRepaint=nil
            end
        else keyboardRepaint=nil end
        self.progressRevision=(self.progressRevision or 0)+1
        self.cachedResults,self.resultProgress,self.earnedFilter=nil,nil,nil
        if event=="PLAYER_ENTERING_WORLD" then self.paidFilterStats=nil;return end
        local stats=self:CurrentPaidFilterStats()
        if not stats then return end
        if paid and (stats.rows[paid] or stats.historySettled and stats.historySettled[paid]) then
            stats.pending=stats.pending or {};stats.pending[paid]=true
        end
        if stats.lateRows and sameLatePaymentScope(stats,self.guideXPSource) then
            if idOf(accepted) and stats.lateRows[accepted] then
                stats.late=stats.late or {}
                -- Keep only receipts from this rendered small filter, with
                -- one nonrenewing lifetime in existing progress revisions.
                if not stats.late[accepted] then stats.late[accepted]={untilRevision=self.progressRevision+48} end
            end
            local receipt=paid and stats.late and stats.late[paid]
            if receipt and receipt.held then receipt.paid=true end
        end
    end
    local function explicitFalse(fn,id)
        local answer=invoke(fn,id)
        return payload(answer,"boolean") and answer==false
    end
    local function permitsHistoryFilter(self,c)
        local stats=self.paidFilterStats
        return not stats or stats.build==c.build and c.historyRows~=nil and stats.historyRows==c.historyRows
            and (c.build==71542 or stats.currentRace==c.race and stats.currentClass==c.class)
            and stats.owner==c.scene.owner and stats.guid==c.scene.guid and stats.raw==c.scene.rawMapID
            and stats.faction==c.scene.faction and stats.level==c.scene.level and stats.completed==c.count
    end
    local function syncHistoryFilter(self,c,earned,ids)
        local stats=self.paidFilterStats
        if not stats or stats.build~=c.build or stats.historyRows~=c.historyRows
            or c.build==71619 and (stats.currentRace~=c.race or stats.currentClass~=c.class) then return end
        stats.completed,stats.earned,stats.xp=c.count,earned,c.xp
        if not c.xp then stats.levelHistoryOnly=true end
        stats.historySettled=stats.historySettled or {}
        for _,q in ipairs(ids) do
            stats.historySettled[q]=true
            stats.rows[q]=nil
            if stats.lateRows then stats.lateRows[q]=nil end
            if stats.late then stats.late[q]=nil end
        end
    end
    function pane:RefreshVisibleBroadMapCompletion(shown)
        local c=shown and shown.broad
        local progress=self.treeXPSnapshot
        local scene,build=currentFilterScene(self)
        if not (c and sameHistoryScene(c,scene,build) and self.leftMode=="map" and permitsHistoryFilter(self,c) and absolute(catalogStats)
            and self.resultOffset==c.offset and self.resultCap==c.limit and self.resultTotal==c.total
            and shown.query==trim(search:GetText() or "") and shown.zone==self.zone
            and self.tree and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and progress and progress.typedOpenLog and progress.historyAvailable==true
            and progress.owner==self.owner and progress.guid==self.character
            and (progress~=c.last or self.chainView~=c.lastView or self.treeOffset~=c.lastOffset
                or self.treeCap~=c.lastCap)
            and shown.earned and shown.earned.total==c.total and shown.earned.completed==c.count) then return end
        -- Verify every prior rendered page binding before adding any
        -- completion. The original filter membership is independent of the
        -- currently selected chain, which may cross zones and pages.
        for i,row in ipairs(c.rows) do
            if not (rows[i] and rows[i].quest==row) then return end
        end
        local pending,seen={},{}
        local api=C_QuestLog
        local function observe(qid,title,node)
            if seen[qid] then return end
            seen[qid]=true
            if not c.confirmed[qid]
                and node and node.id==qid and node.title==title and node.state=="completed"
                and (progress.completed[qid]==true or progress.status[qid]=="completed")
                and not progress.logged[qid]
                and not (tab(progress.hiddenLogged) and progress.hiddenLogged[qid])
                and api and explicitFalse(api.IsOnQuest,qid) and explicitFalse(api.IsFailed,qid)
                and invoke(api.IsQuestFlaggedCompleted,qid)==true and explicitFalse(api.IsRepeatableQuest,qid)
                and (not api.IsQuestReplayable or explicitFalse(api.IsQuestReplayable,qid)) then
                -- A direct selected-chain read can already know the
                -- native flag without a bulk entry. Preserve that exact
                -- one-time receipt so returning to Search cannot roll
                -- the observed completion back.
                if progress.completed[qid]==true
                    or invoke(AT.ConfirmVisibleQuestSearchCompletion,qid,title,progress,true,true)==true then
                    pending[#pending+1]=qid
                end
            end
        end
        for _,row in ipairs(c.rows) do
            if row.source=="catalog" and not row.completed and not row.currentPaidRepeat then
                observe(row.id,row.title,self.tree.rows[self.tree.index[row.id]])
            end
        end
        -- A connected quest from any page may now be genuinely visible
        -- on the right. Check only those painted cards (at most treeCap),
        -- not every chain node or filter member. Exact ID and title must
        -- be in the initial unpaid membership; unmatched or already-paid
        -- branches never affect this filter's count.
        local view=self.chainView
        if c.unpaid and view then
            for i=1,min(self.treeCap,#branches) do
                local card=branches[i]
                local row=card and card.row
                if row and row==view.rows[self.treeOffset+i] and not row.stub and idOf(row.id)
                    and absolute(card) and c.unpaid[row.id]==row.title then
                    observe(row.id,row.title,self.tree.rows[self.tree.index[row.id]])
                end
            end
        end
        c.last,c.lastView,c.lastOffset,c.lastCap=progress,view,self.treeOffset,self.treeCap
        local finalScene,finalBuild=currentFilterScene(self)
        if #pending==0 or c.count+#pending>c.total or self.shownRewardFilter~=shown or api~=C_QuestLog
            or finalScene~=scene or not sameHistoryScene(c,finalScene,finalBuild) then return end
        local earned={}
        for k,v in pairs(shown.earned) do earned[k]=v end
        for _,id in ipairs(pending) do c.confirmed[id]=true end
        c.count=c.count+#pending
        -- One-time history confirms completion only. The existing exact
        -- filtered contribution receipt may retire that quest's remaining
        -- amount, but no earned XP or hidden future reward is inferred.
        earned.completed=c.count
        c.xp=tab(invoke(AT.ReconcileLevelGuideQuestSearchHistoryXP,c.xp,c.historyRows,pending))
        syncHistoryFilter(self,c,earned,pending)
        self:PaintFilterStats(c.total,c.count,true,earned,c.xp)
        self.shownRewardFilter.broad=c
        -- The original filter cache preceded this new history receipt.
        -- Discard only those cached results; the Map keeps its existing
        -- aggregate and never launches a hidden replacement query.
        self.cachedResults,self.resultProgress,self.earnedFilter=nil,nil,nil
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
            tip(catalogStats,"Current quest filter",self.resultXPFootnote)
        end
    end
    function pane:RefreshMapCompletion()
        if self.outdoorPaused or not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) then return end
        if self.shownRewardFilter and self.shownRewardFilter.broad then
            self:RefreshVisibleBroadMapCompletion(self.shownRewardFilter)
            return
        end
        -- No hidden list refresh or second census. The selected chain must
        -- independently cover every drawn ID in this exact filter.
        local shown=self.shownRewardFilter
        local c=shown and shown.compact
        local progress=self.treeXPSnapshot
        if not (c and self.leftMode=="map" and permitsHistoryFilter(self,c) and absolute(catalogStats)
            and self.resultOffset==0 and #c.rows==self.resultTotal and self.resultTotal<=self.resultCap
            and shown.query==trim(search:GetText() or "") and shown.zone==self.zone
            and self.tree and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and progress and progress.typedOpenLog
            and progress.owner==self.owner and progress.guid==self.character and progress~=c.last) then return end
        local scene,build=currentFilterScene(self)
        if not sameHistoryScene(c,scene,build) then return end
        local selected,complete,count=false,true,0
        local pending={}
        for i,row in ipairs(c.rows) do
            local node=self.tree.rows[self.tree.index[row.id]]
            if not (rows[i] and rows[i].quest==row and row.source=="catalog" and not row.currentPaidRepeat
                and node and node.title==row.title and node.id==row.id) then return end
            if row==self.selectedRow and row.id==self.selected then selected=true end
            if node.state=="completed" then
                if progress.logged[row.id] then return end
                if not (progress.completed[row.id] or tab(self.owner.levelGuideTurnIns) and self.owner.levelGuideTurnIns[row.id]==true) then
                    local api=C_QuestLog
                    if progress.status[row.id]~="completed" or not api or not explicitFalse(api.IsOnQuest,row.id)
                        or not explicitFalse(api.IsRepeatableQuest,row.id)
                        or api.IsQuestReplayable and not explicitFalse(api.IsQuestReplayable,row.id) then return end
                end
                count=count+1
                if not (row.completed or c.confirmed[row.id]) then pending[#pending+1]=row.id end
            elseif node.state=="unknown" then complete=false end
        end
        if not selected then return end
        local earned=invoke(AT.SummarizeLevelGuideQuestSearchEarned,c.rows,progress)
        local finalScene,finalBuild=currentFilterScene(self)
        if not (earned and earned.total==#c.rows and earned.completed==count)
            or finalScene~=scene or not sameHistoryScene(c,finalScene,finalBuild) then return end
        c.last=progress
        if c.xp then
            if count==c.count+#pending then
                c.xp=tab(invoke(AT.ReconcileLevelGuideQuestSearchHistoryXP,c.xp,c.historyRows,pending))
            else c.xp=nil end
        end
        for _,id in ipairs(pending) do c.confirmed[id]=true end
        c.count=count
        if self.paidFilterStats and self.paidFilterStats.historyRows==c.historyRows then
            -- The paid-filter path owns the native earned-XP receipt.
            -- Advance completion only so a later real payout can add its
            -- actual earned amount once, without a second debit.
            local prior={}
            for k,v in pairs(self.paidFilterStats.earned) do prior[k]=v end
            prior.completed=count
            earned=prior
            syncHistoryFilter(self,c,earned,pending)
        end
        -- No extra catalogue query: retire only previously evaluated
        -- exact filter rows, never claim payment from a completion flag.
        self:PaintFilterStats(#c.rows,count,complete,earned,c.xp)
        self.shownRewardFilter.compact=c
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
            tip(catalogStats,"Current quest filter",self.resultXPFootnote)
        end
    end
    function pane:RefreshPaidFilterStats()
        local stats=self:CurrentPaidFilterStats()
        if not stats then return end
        local pending,changed=stats.pending,false
        local settled={}
        stats.pending=nil
        local progress=self.treeRevision==self.progressRevision and self.treeXPSnapshot
        for q in pairs(pending or {}) do
            if invoke(AT.ApplyLevelGuideQuestSearchFilterPayment,q,stats,stats.levelHistoryOnly and progress or nil)==true then changed=true;settled[q]=true end
        end
        if stats.lateRows and not sameLatePaymentScope(stats,self.guideXPSource) then
            stats.lateRows,stats.late=nil,nil
        elseif stats.late and progress and progress.owner==stats.owner and progress.guid==stats.guid and progress.logComplete==true then
            for q,receipt in pairs(stats.late) do
                if self.progressRevision>receipt.untilRevision then
                    stats.late[q],stats.lateRows[q]=nil,nil
                elseif receipt.paid then
                    if invoke(AT.ApplyRenderedLevelGuideQuestSearchPayment,q,stats,progress)==true then
                        stats.late[q]=nil;changed=true;settled[q]=true
                    end
                elseif progress.logged[q]=="ready" or progress.logged[q]=="in_progress" then
                    receipt.held=true
                end
            end
        end
        if not changed then return end
        -- Only these three labels belong to the whole filter. Do not
        -- refresh the hidden result list or move the selected giver.
        local shown=self.shownRewardFilter
        local compact,broad=shown and shown.compact,shown and shown.broad
        local history=compact or broad
        if history and history.historyRows and history.historyRows==stats.historyRows then
            for q in pairs(settled) do history.confirmed[q]=true;history.historyRows[q]=nil end
            history.count,history.xp=stats.completed,stats.xp
        else compact,broad=nil,nil end
        self:PaintFilterStats(stats.total,stats.completed,stats.complete,stats.earned,stats.xp)
        self.shownRewardFilter.compact,self.shownRewardFilter.broad=compact,broad
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
            tip(catalogStats,"Current quest filter",self.resultXPFootnote)
        end
    end
    function pane:PaintRemainingChainReward(detail,xp,earned)
        chainXP:SetText(detail and xpHeadline(xp) or "")
        self.chainXPFootnote=xpFootnote(earned,xp,"All linked quests, including collapsed branches")
    end
    function pane:RepaintSettledChainReward(change,e,raw)
        if self.levelReward~=change or self.tree~=change.tree or self.treeRevision~=self.progressRevision
            or self.guideXPSource~=change.source or self.owner~=change.owner or self.character~=change.guid
            or not (self:IsShown() and absolute(chainRewardBar)) then return end
        if e and e.build==71619 and (e.race~=change.race or e.class~=change.class) then e=nil end
        local xp=change.capped and {levelOnlyCap=true}
            or e and tab(invoke(AT.ReuseLevelGuideQuestSearchLevelXP,
                self.treeXPRows,self.treeXPEdges,e,self.treeXPSnapshot,change.source,raw))
        self:PaintRemainingChainReward(self.selectedRow,xp,self.shownChainEarned)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(chainRewardBar) then
            tip(chainRewardBar,"Quest chain XP",self.chainXPFootnote)
        end
        if xp then
            self.levelReward=nil
            if e and e.valid and e.owner==change.owner and e.guid==change.guid and e.level==change.level then
                self.lastRewardScope={owner=e.owner,guid=e.guid,faction=e.faction,level=e.level}
            end
            -- Keep an existing exact earned projection; do not recompute
            -- payout history just to change a remaining-reward label.
            if not change.capped then
                self.chainXPCache={tree=self.tree,source=self.guideXPSource,snapshot=self.treeXPSnapshot,
                    xp=xp,earned=self.shownChainEarned}
            end
        end
    end
    -- Reprice only an unchanged, fully drawn, small filter on a verified
    -- current-build level transition. Reuse the stored deliberate query
    -- membership/edges and one fresh bounded native log snapshot; never
    -- issue a new hidden list query or promote a chain reward to the filter.
    function pane:RepriceCompactLevelFilter(change,progress,e,raw)
        local shown=self.shownRewardFilter
        local c=shown and shown.compact
        local old=self.treeXPSnapshot
        local scene,build=currentFilterScene(self)
        local prior=self:CurrentPaidFilterStats()
        if not (c and build==71619 and c.build==build and not change.capped and not change.outstandingPayment
            and tab(c.edges) and #c.edges<=192 and #c.rows>0 and #c.rows<=8
            and self.leftMode=="map" and absolute(catalogStats) and self.resultOffset==0
            and self.resultTotal==#c.rows and self.resultTotal<=self.resultCap
            and shown.query==trim(search:GetText() or "") and self.zone==shown.zone
            and self.tree==change.tree and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and e and e.valid==true and e.build==build and e.owner==self.owner and e.guid==self.character
            and e.level==change.level and e.raw==raw and raw==scene.rawMapID
            and scene.owner==c.scene.owner and scene.guid==c.scene.guid and scene.faction==c.scene.faction
            and scene.race==c.race and scene.class==c.class and scene.level==change.level
            and c.scene.level==change.priorLevel and c.scene.rawMapID==raw
            and progress and progress.typedOpenLog==true and progress.historyAvailable==true
            and old and old.typedOpenLog==true and old.historyAvailable==true
            and progress.owner==self.owner and progress.guid==self.character
            and old.owner==self.owner and old.guid==self.character
            and shown.earned and shown.earned.total==#c.rows and shown.earned.completed==c.count) then return end
        -- A payout or an acceptance receipt crossing the level boundary
        -- keeps its existing history owner. Do not discard it to reprice.
        if prior and (not prior.levelHistoryOnly or prior.level~=change.level or prior.completed~=c.count
            or prior.historyRows~=c.historyRows or prior.pending and next(prior.pending)
            or prior.historySettled and next(prior.historySettled) or prior.late and next(prior.late)) then return end
        local rewardRows,candidates,lateCandidates,confirmed={}, {}, {}, {}
        local count,selected=0,false
        for i,row in ipairs(c.rows) do
            local q=row.id
            local node=self.tree.rows[self.tree.index[q]]
            if not (idOf(q) and rows[i] and rows[i].quest==row and row.source=="catalog"
                and not row.currentPaidRepeat and node and node.id==q and node.title==row.title
                and not (tab(progress.hiddenLogged) and progress.hiddenLogged[q])
                and old.logged[q]==progress.logged[q]
                and (old.completed[q]==true)==(progress.completed[q]==true)) then return end
            if row==self.selectedRow and q==self.selected then selected=true end
            local state=node.state
            local paid=progress.completed[q]==true or tab(self.owner.levelGuideTurnIns) and self.owner.levelGuideTurnIns[q]==true
            if state=="completed" then
                if not paid or progress.logged[q] then return end
                count=count+1;confirmed[q]=true
            elseif paid then return
            elseif state=="ready" or state=="in_progress" then
                if progress.logged[q]~=state or invoke(C_QuestLog and C_QuestLog.IsOnQuest,q)~=true then return end
                candidates[q]=true
            elseif state=="failed" or state=="unavailable" then
                if progress.logged[q]~=state then return end
            elseif state=="not_completed" then
                if progress.logged[q] or progress.status[q]=="unknown" or progress.status[q]=="completed"
                    or not explicitFalse(C_QuestLog and C_QuestLog.IsOnQuest,q)
                    or not explicitFalse(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,q) then return end
                lateCandidates[q]=true
            else return end
            rewardRows[i]={id=q,title=row.title,level=row.level,source=row.source,status=state}
        end
        if not selected or count~=c.count then return end
        local earned=invoke(AT.SummarizeLevelGuideQuestSearchEarned,c.rows,progress)
        if not (earned and earned.total==#c.rows and earned.completed==count
            and earned.recorded==shown.earned.recorded and earned.xp==shown.earned.xp
            and earned.partial==shown.earned.partial) then return end
        local stats={candidates=candidates,lateCandidates=lateCandidates,captureHistory=true}
        local xp=tab(invoke(AT.SummarizeLevelGuideQuestSearchXP,rewardRows,c.edges,e,stats))
        if not xp or xp.unavailable or not stats.historyRows or self.shownRewardFilter~=shown
            or currentFilterScene(self)~=scene then return end
        c.scene,c.race,c.class,c.last,c.confirmed=scene,scene.race,scene.class,progress,confirmed
        c.xp,c.historyRows=xp,stats.historyRows
        stats.candidates,stats.lateCandidates=nil,nil
        stats.query,stats.zone,stats.character=shown.query,shown.zone,self.character
        stats.total,stats.completed,stats.complete=#c.rows,count,true
        stats.earned,stats.xp=earned,xp
        self.paidFilterStats=stats.rows and (next(stats.rows) or stats.lateRows and next(stats.lateRows)) and stats or nil
        self:PaintFilterStats(#c.rows,count,true,earned,xp)
        self.shownRewardFilter.compact=c
        if self.lastRewardScope and self.lastRewardScope.level~=e.level then
            self.lastRewardScope={owner=e.owner,guid=e.guid,faction=e.faction,level=e.level}
        end
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
            tip(catalogStats,"Current quest filter",self.resultXPFootnote)
        end
        return true
    end
    function pane:FindSettledRewardLevelChange(owner,guid,previous,result)
        local witness=self.lastRewardScope
        local a=tab(previous) and tab(previous.levelingOfferIdentity)
        local b=tab(result) and tab(result.levelingOfferIdentity)
        if previous==result or not (self:IsShown() and absolute(catalogStats) and tab(witness)
            and owner==self.owner and guid==self.character and owner==witness.owner and guid==witness.guid
            and a and b and a.owner==owner and b.owner==owner and a.guid==guid and b.guid==guid
            and a.faction==b.faction and b.faction==witness.faction and a.rawMapID==b.rawMapID and idOf(b.rawMapID)
            and idOf(a.level) and idOf(b.level) and a.level==previous.level and b.level==result.level
            and a.level==witness.level and b.level>a.level and b.level<=60) then return end
        return {owner=owner,guid=guid,source=result,tree=self.tree,capped=b.level==60,
            level=b.level,priorLevel=a.level,faction=b.faction,raw=b.rawMapID,race=a.race,class=a.class}
    end
    pane:SetScript("OnShow",function()
        pane.paidFilterStats=nil;pane.levelReward=nil;pane:InvalidateProgress()
        pane.mapFilterReopen=pane.leftMode=="map" and pane.progressRevision or nil
    end)
    function pane:Refresh(owner,character,guideResult,searchMapPayout,exactQuest)
        if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) and not (AT.GuideFlightSearch and AT.GuideFlightSearch()) then return end
        self.outdoorPaused=AT.GuideFlightSearch and AT.GuideFlightSearch() or nil
        local reopen=self.mapFilterReopen
        self.mapFilterReopen=nil
        local levelChange=self:FindSettledRewardLevelChange(owner,character,self.guideXPSource,guideResult)
        if self.guideXPSource~=guideResult then
            local pending=self.levelReward
            local scope=tab(guideResult) and tab(guideResult.levelingOfferIdentity)
            if not levelChange and pending and scope and pending.owner==owner and pending.guid==character
                and pending.owner==scope.owner and pending.guid==scope.guid and pending.raw==scope.rawMapID
                and pending.level==scope.level and pending.faction==scope.faction then
                pending.source=guideResult
            else self.levelReward=levelChange end
            self.guideXPSource=guideResult
            self.xpEvidence,self.chainXPCache=nil,nil
        end
        if self.owner~=owner or self.character~=character then
            clearKeyboardResult()
            self.owner,self.character=owner,character
            self.selected,self.selectedRow,self.tree,self.cachedResults,self.resultProgress=nil,nil,nil,nil,nil
            self.paidFilterStats,self.lastRewardScope,self.shownRewardFilter=nil,nil,nil
            self.levelReward=nil
            self.zone,self.resultOffset,self.treeOffset,self.zoneOffset="all",0,0,0
            self.giverQuest,self.giverChoice,self.giverMap,self.giverArt,self.giverOutcome,self.giverConfirm=nil,nil,nil,nil,nil,nil
            self.giverArtID,self.giverCharts,self.giverChart,self.giverData=nil,nil,nil,nil
            self.expandedBranches,self.chainView,self.fullChain,self.showEarlier={},nil,false,false
            self.mapCamera={zoom=1,x=.5,y=.5}
            -- Identity changes discard cached marker bindings even when the
            -- map tab won't repaint until the new character asks for it.
            drawChart()
            objectNote:Hide()
            pin:Hide();cancelPin:Hide()
            self:ShowLeftTab("search",exactQuest~=nil)
            self.rebinding=true;search:SetText("");self.rebinding=nil
        end
        local paidFilter=self:CurrentPaidFilterStats()
        if levelChange and paidFilter then
            levelChange.outstandingPayment=paidFilter.pending and next(paidFilter.pending)~=nil
                or paidFilter.historySettled and next(paidFilter.historySettled)~=nil
                or paidFilter.late and next(paidFilter.late)~=nil
        end
        if paidFilter and levelChange and paidFilter.owner==levelChange.owner and paidFilter.guid==levelChange.guid
            and paidFilter.faction==levelChange.faction and paidFilter.raw==levelChange.raw
            and paidFilter.level==levelChange.priorLevel then
            -- Completing a held quest is level-independent. Its cached
            -- remaining reward is not. Retain just this filter's one-time
            -- payment candidates, completion count and earned history.
            paidFilter.level=levelChange.level
            paidFilter.levelHistoryOnly=true
            paidFilter.xp=levelChange.capped and {levelOnlyCap=true} or nil
        elseif paidFilter and paidFilter.levelHistoryOnly then
            local scope=tab(guideResult) and tab(guideResult.levelingOfferIdentity)
            if not scope or scope.owner~=paidFilter.owner or scope.guid~=paidFilter.guid
                or scope.faction~=paidFilter.faction or scope.rawMapID~=paidFilter.raw
                or scope.level~=paidFilter.level then self.paidFilterStats=nil end
        end
        if exactQuest then return self:RevealExactQuest(exactQuest) end
        local exact,exactRevision,warm
        if reopen and reopen==self.progressRevision and not levelChange then
            local filter=self.shownRewardFilter
            if not (filter and filter.fuzzy) then
                local id=self:ExactMapFilter()
                if id then exact,exactRevision={id=id},reopen end
            elseif self.leftMode=="map"
                and self.owner==AT.char and self.resultOffset==0 and absolute(catalogStats) then
                local filter=self.shownRewardFilter
                local fuzzy=filter and filter.fuzzy
                local current=fuzzy and fuzzyReopenScene(guideResult,self.owner,self.character)
                local previous=fuzzy and fuzzy.scene
                if current and current.owner==previous.owner and current.guid==previous.guid
                    and current.faction==previous.faction and current.rawMapID==previous.rawMapID
                    and current.level==previous.level and #fuzzy.ids==self.resultTotal and #fuzzy.ids<=self.resultCap
                    and filter.zone==self.zone and filter.query==trim(search:GetText() or "") then
                    local selected
                    for i,q in ipairs(fuzzy.ids) do
                        local row=rows[i] and rows[i].quest
                        if not row or row.id~=q then selected=nil;break end
                        if row==self.selectedRow and q==self.selected and row.source~="archive" then selected=q end
                    end
                    if selected then exact,exactRevision={id=selected,fuzzy=fuzzy},reopen end
                end
            end
        elseif searchMapPayout and not levelChange and not self.paidFilterStats
            and self.giverViewRevision==searchMapPayout.view and self.tree==searchMapPayout.tree
            and self.shownRewardFilter==searchMapPayout.filter then
            local prior=searchMapPayout.scene
            local scene=exactPayoutScene(guideResult,owner,character)
            if scene and scene.owner==prior.owner and scene.guid==prior.guid and scene.faction==prior.faction
                and scene.level==prior.level and scene.rawMapID==prior.rawMapID
                and self:ExactMapFilter()==searchMapPayout.id then
                exact,exactRevision,warm={id=searchMapPayout.id},self.progressRevision,true
            end
        end
        -- An actual level transition can make more catalogue rows fit;
        -- the visible list's old level-scoped metadata must not be reused.
        if levelChange and self.leftMode=="search" then
            self.cachedResults,self.resultProgress,self.earnedFilter=nil,nil,nil
        end
        self:RefreshResults();self:RefreshTree(false,nil,nil,exact);self:RefreshPaidFilterStats()
        self:RefreshMapCompletion()
        if exact and (exact.paid or exact.aggregate) and exact.unheld==2 and self.treeRevision==exactRevision then
            local snapshot=self.treeXPSnapshot
            local tree=self.tree
            local node=tree and tree.rows[tree.index[exact.id]]
            if snapshot and snapshot.owner==self.owner and snapshot.guid==self.character
                and self.treeQuest==exact.id and node and (exact.paid and node.state=="completed"
                    or not exact.paid and exact.fuzzy and exact.aggregate and node.state=="not_completed") then
                -- Share only the fresh phase and whether this XP scope is
                -- readable. The chain's amounts never belong to this filter.
                local receipt=self.chainXPCache
                local chain=receipt and receipt.tree==tree and receipt.source==self.guideXPSource and receipt.xp
                local xp=not warm and chain and not chain.unavailable and {capped=chain.capped} or nil
                local updated=false
                if exact.fuzzy then
                    local projected=exact.aggregate
                    if projected then
                        local fuzzy=exact.fuzzy
                        fuzzy.done,fuzzy.completed=projected.done,projected.earned.completed
                        self:PaintFilterStats(#fuzzy.ids,fuzzy.completed,true,projected.earned,nil)
                        self.shownRewardFilter.fuzzy=fuzzy
                        updated=true
                    end
                else
                    local earned={completed=1,recorded=exact.earned and 1 or 0,xp=exact.earned or 0}
                    self:PaintFilterStats(1,1,true,earned,xp)
                    updated=true
                end
                if updated and GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
                    tip(catalogStats,"Current quest filter",self.resultXPFootnote)
                end
            end
        end
        if levelChange then
            local filter=self.shownRewardFilter
            local e,raw,progress,repriced
            if self.leftMode=="map" and not levelChange.capped and self.selected
                and self.tree==levelChange.tree then
                local scene,build=currentFilterScene(self)
                if scene and build==71619 and scene.race==levelChange.race and scene.class==levelChange.class then
                    progress=tab(invoke(AT.GetLevelGuideQuestSearchSnapshot))
                    if progress and progress.typedOpenLog==true and progress.historyAvailable==true then
                        e=tab(invoke(AT.PrepareLevelGuideQuestSearchXP,self.guideXPSource,progress))
                        raw=scene.rawMapID
                        repriced=self:RepriceCompactLevelFilter(levelChange,progress,e,raw)
                    end
                end
            end
            if self.leftMode=="map" and not repriced and filter and filter.zone==self.zone
                and filter.query==trim(search:GetText() or "") and absolute(catalogStats) then
                -- Broad or changing filters still require their own visible
                -- census. Never retain old-level numbers on the map header.
                local xp=levelChange.capped and {levelOnlyCap=true}
                resultXP:SetText(xpHeadline(xp))
                self.resultXPFootnote=xpFootnote(filter.earned,xp,"All quests matching the current name and zone filters, across pages")
                if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(catalogStats) then
                    tip(catalogStats,"Current quest filter",self.resultXPFootnote)
                end
            end
            if self.tree==levelChange.tree and self.selected then self:RepaintSettledChainReward(levelChange,e,raw) end
        end
        local active=self.giverCharts and self.giverCharts[self.giverChart or 0]
        local recorded=active and (active.objectPreview or active.npcOfferPreview)
        if recorded and not currentObjectScope(recorded) then self:PaintGiver() end
        local contact=self.leftMode=="map" and self.giverData and self.giverData.recordedMissingContact
        if contact and not currentObjectScope(contact) then self:PaintGiver() end
        paintRecordedGiverName(self)
    end
    function pane:Layout(w,h,resultsAfterLayout)
        local oldCap=self.resultCap
        local pad,header,gap=17,94,12
        local pw,ph=floor(w-pad*2),floor(h-header-14)
        if pw<500 or ph<205 then return end
        local mapW=floor(pw*(pw>=1000 and .545 or .49))
        local rightW=pw-mapW-gap
        local listW=mapW
        local sheetTop=86
        local innerH=ph-sheetTop
        local listH=innerH
        self.leftW,self.rightW=listW,rightW
        place(pane,host,pad,header,pw,ph)
        textAt(subtitle,pane,0,1,pw,17)
        place(tabs,pane,0,56,mapW,29)
        place(tabs.rule,tabs,0,28,mapW,1)
        for index,f in ipairs({searchTab,mapTab}) do
            local tabW=floor((mapW-11)/2)
            place(f,tabs,4+(index-1)*(tabW+3),3,tabW,24)
            place(f.rule,f,0,22,tabW,2)
        end
        place(left,pane,0,sheetTop,listW,listH)
        place(bar,left,9,12,listW-18,29)
        place(bar.rule,bar,0,28,listW-18,1)
        local zoneW=min(224,max(103,floor(listW*.34)))
        local searchW=listW-zoneW-38
        place(search,bar,5,3,searchW,22)
        textAt(searchHint,bar,11,5,searchW-14,18)
        place(zoneButton,bar,searchW+12,3,zoneW,22)
        textAt(zoneButton.caption,zoneButton,6,2,zoneW-12,18)
        place(right,pane,mapW+gap,sheetTop,rightW,innerH)
        place(giverView,pane,0,sheetTop,mapW,innerH)
        self.giverW,self.giverH=mapW,innerH
        place(giverView.rule,giverView,0,0,mapW,1)
        textAt(giverTitle,giverView,11,7,mapW-190,16)
        place(mapMinus,giverView,mapW-105,7,21,21)
        place(mapPlus,giverView,mapW-80,7,21,21)
        place(mapFit,giverView,mapW-54,7,44,21)
        place(chartPrev,giverView,7,29,24,19);place(chartNext,giverView,mapW-31,29,24,19)
        textAt(chartLabel,giverView,35,29,mapW-70,19)
        place(mapCanvas,giverView,7,52,mapW-14,innerH-100)
        place(mapCanvas.rule,mapCanvas,0,0,mapW-14,1)
        textAt(mapEmpty,mapCanvas,7,max(0,floor((innerH-100-34)*.5)),mapW-28,34)
        textAt(mapArtStatus,mapCanvas,7,1,mapW-28,15)
        textAt(location,giverView,10,innerH-43,mapW-20,18)
        textAt(objectNote,giverView,10,innerH-23,mapW-20,18)
        textAt(recordedGiverNote,giverView,10,innerH-25,mapW-20,23)
        place(giverPrev,giverView,mapW-51,innerH-43,20,17);place(giverNext,giverView,mapW-28,innerH-43,21,17)
        place(pin,giverView,6,innerH-23,mapW-12,19)
        place(cancelPin,giverView,mapW-69,innerH-23,63,19)
        place(left.rule,left,0,0,listW,1);place(right.rule,right,0,0,rightW,1)
        place(self.catalogStats,pane,0,23,pw,26)
        place(self.statsRule,self.catalogStats,0,25,pw,1)
        local tallyW=min(168,max(104,floor(pw*.20)))
        textAt(self.statsTitle,self.catalogStats,9,4,78,17)
        textAt(self.resultTally,self.catalogStats,91,4,tallyW,17)
        local statsX=104+tallyW
        place(self.statsSeparator,self.catalogStats,statsX-8,5,1,16)
        local amountW=floor((pw-statsX-21)*.52)
        textAt(self.resultEarned,self.catalogStats,statsX,4,amountW,17)
        textAt(self.resultXP,self.catalogStats,statsX+amountW+6,4,pw-statsX-amountW-16,17)
        textAt(resultEmpty,left,10,53,listW-19,55)
        local objectiveH=min(174,max(68,floor(innerH*.245)),innerH-235)
        local chainH=innerH-objectiveH
        self.objectives:Layout(rightW,chainH,objectiveH)
        local footer=chainH-30
        local listFooter=listH-30
        place(previous,left,9,listFooter,43,22);place(nextPage,left,listW-52,listFooter,43,22)
        textAt(resultsNav,left,56,listFooter+3,listW-112,16)
        textAt(chainKicker,right,11,7,rightW-(rightW>=300 and 72 or 22),16)
        place(self.linkLegend,right,rightW-55,5,44,20)
        textAt(chainTitle,right,11,27,rightW-22,25)
        textAt(chainMeta,right,11,54,rightW-22,18)
        textAt(chainStartLabel,right,11,73,rightW-22,18)
        textAt(chainLegend,right,11,92,rightW-22,18)
        place(self.chainRewardBar,right,11,108,rightW-22,20)
        local earnedW=floor((rightW-28)*.53)
        textAt(self.chainEarned,self.chainRewardBar,0,1,earnedW,17)
        textAt(self.chainXP,self.chainRewardBar,earnedW+6,1,rightW-28-earnedW,17)
        local buttonBase=11
        place(self.earlierStepsToggle,right,buttonBase+126,131,min(144,rightW-148),24)
        self.earlierStepsToggle.caption:SetWidth(min(138,rightW-154))
        self:FitChainNavigation(self.fullChain and self.tree and self.tree.logQuests~=nil or false)
        textAt(chainEmpty,right,11,161,rightW-22,min(54,footer-161))
        place(chainPrev,right,11,footer,43,22);place(chainNext,right,rightW-54,footer,43,22)
        textAt(chainStatus,right,58,footer+3,rightW-116,16)
        place(treeScroll,right,rightW-18,140,10,max(18,footer-143))
        self.resultCap=max(1,min(32,floor((listH-79)/43)))
        self.treeCap=max(1,min(30,floor((chainH-188)/47)))
        local zW,zH=min(350,listW-18),min(innerH-69,340)
        self.zoneW=zW
        place(zoneMenu,pane,listW-zW-9,sheetTop+60,zW,zH)
        place(zoneMenu.rule,zoneMenu,0,0,zW,1)
        textAt(zoneTitle,zoneMenu,8,8,zW-67,17)
        place(zoneClose,zoneMenu,zW-49,4,42,21)
        place(zoneSearch,zoneMenu,11,30,zW-23,21)
        place(zp,zoneMenu,7,zH-28,42,20);place(zn,zoneMenu,zW-49,zH-28,42,20)
        textAt(zoneFooter,zoneMenu,51,zH-25,zW-102,16)
        self.zoneCap=max(1,min(32,floor((zH-87)/23)))
        -- Direct layout and the Map/tree retain their normal paints. Only
        -- the host's immediate fresh render may own a changed Results page.
        if self:IsShown() then
            local progress=self.resultProgress
            local defer=resultsAfterLayout==true and self.leftMode=="search" and oldCap~=self.resultCap
                and not self.filterJob and payload(self.resultTotal,"number") and self.resultTotal>64 and progress and progress.historyAvailable==true and progress.logComplete==true
                and not (self.paidFilterStats or self.levelReward) and self.owner==AT.char
                and progress.owner==self.owner and progress.guid==self.character
                and self.character==invoke(UnitGUID,"player")
            if not defer then self:RefreshResults() end
            self:PaintTree()
        end
    end
    search:SetScript("OnTextChanged",function(self)
        clearKeyboardResult()
        searchHint:SetShown(self:GetText()=="" and not (self.HasFocus and self:HasFocus()))
        local stats=pane.paidFilterStats
        if stats and stats.query~=trim(search:GetText() or "") then stats.lateRows,stats.late=nil,nil end
        if pane.rebinding or pane.leftMode~="search" then return end
        pane.resultOffset=0
        pane:RefreshResults()
    end)
    search:SetScript("OnArrowPressed",function(self,key)
        if key~="UP" and key~="DOWN" then return end
        if not (self.HasFocus and self:HasFocus()==true and keyboardResultScope()) then return end
        local second=rows[2]
        if not (second and absolute(second) and second.quest) then return end
        -- Enter already represents the first visible row with no deliberate
        -- cursor. Down moves one row lower; Up can explicitly choose row one.
        local index=max(1,(keyboardIndex or 1)+(key=="DOWN" and 1 or -1))
        local row=rows[index]
        if row~=keyboardRow and row and absolute(row) and row.quest then showKeyboardResult(row,index) end
    end)
    search:SetScript("OnEnterPressed",function(self)
        local row,quest=keyboardRow,keyboardQuest
        local explicit=row and self.HasFocus and self:HasFocus()==true and keyboardResultScope()
        self:ClearFocus()
        clearKeyboardResult()
        if row then
            if explicit and keyboardResultScope() and absolute(row) and row.quest==quest then pane:Select(quest) end
            return
        end
        local first=pane.resultRows[1]
        if not (pane.leftMode=="search" and pane:IsShown() and first and absolute(first) and first.quest) then return end
        local a=first.quest
        local second=pane.resultRows[2]
        local b=second and absolute(second) and second.quest
        local cached=pane.cachedResults
        local searchText=trim(s(self:GetText(),""))
        local choice,read=a,nil
        if b and idOf(a.id) and idOf(b.id) and a.id~=b.id and s(a.title) and b.title==a.title
            and string.lower(searchText)==string.lower(a.title)
            and pane.resultTotal==2 and pane.resultOffset==0 and pane.rightW
            and cached and cached.q==searchText and cached.zone==pane.zone
            and cached.offset==0 and cached.limit==pane.resultCap and not zoneMenu:IsShown() then
            -- Move the normal selection's one snapshot to the head of this
            -- click. Only fresh, uniquely logged exact-name variants can win.
            local snapshot,current=invoke(AT.GetLevelGuideQuestSearchSnapshot,a.id,b.id,a.title)
            read={snapshot=snapshot}
            if pane.leftMode~="search" or not absolute(first) or first.quest~=a or pane.cachedResults~=cached then return end
            if current==b.id and absolute(second) and second.quest==b and tab(snapshot)
                and tab(snapshot.owner) and rawequal(snapshot.owner,AT.char) and rawequal(snapshot.owner,pane.owner)
                and s(snapshot.guid) and snapshot.guid==pane.character then choice=b end
        end
        pane:Select(choice,false,read)
    end)
    search:SetScript("OnEditFocusGained",function() searchHint:Hide() end)
    search:SetScript("OnEscapePressed",function(self)
        clearKeyboardResult()
        self:ClearFocus()
    end)
    search:SetScript("OnEditFocusLost",function()
        clearKeyboardResult()
        searchHint:SetShown(search:GetText()=="")
    end)
    zoneSearch:SetScript("OnTextChanged",function()
        if not zoneMenu:IsShown() then return end
        pane.zoneOffset=0;pane:PaintZones()
    end)
    zoneSearch:SetScript("OnEscapePressed",function() pane:CloseZones() end)
    theme.wheel(left,function(_,d) pane:StepResults(d>0 and -1 or 1) end)
    theme.wheel(right,function(_,d) pane:StepTree(d>0 and -1 or 1,1) end)
    theme.wheel(zoneMenu,function(_,d) pane:StepZones(d>0 and -1 or 1) end)
    -- Only an already visible held row or the existing focused catalog
    -- candidates can supply precise new native evidence.
    -- Rotate through result/chain cards at most once per 1.25 seconds;
    -- no full log/history query unless its exact new native phase differs.
    function pane:PauseOutdoorCalculations()
        self.outdoorPaused=true
        if self.filterJob then
            self.filterJob=nil
            resultEmpty:SetText("Outdoor guide calculations paused in instances or while traveling.")
        end
        self.phaseProbeElapsed=0
    end
    pane:SetScript("OnUpdate",function(self,dt)
        if self.outdoorPaused then return end
        if not payload(dt,"number") or dt<0 then return end
        self.phaseProbeElapsed=(self.phaseProbeElapsed or 0)+dt
        if self.phaseProbeElapsed<1.25 then return end
        self.phaseProbeElapsed=0
        if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) then
            if AT.RefreshLevelGuideTerrainLifecycle then AT.RefreshLevelGuideTerrainLifecycle() end
            return
        end
        if not absolute(self) or self.owner~=AT.char or self.character~=s(invoke(UnitGUID,"player"))
            or invoke(InCombatLockdown)~=false or zoneMenu:IsShown()
            or search.HasFocus and search:HasFocus()==true then return end
        local probe=AT.ReadVisibleQuestSearchHeldPhase
        if type(probe)~="function" then return end
        local candidates,seen={},{}
        local selection
        local function add(row,snapshot,allowAcquire)
            local id=row and idOf(row.id)
            local title=row and s(row.title,nil)
            local old=snapshot and tab(snapshot.logged) and snapshot.logged[id]
            if id and not seen[id] and title and invoke(AT.IsVisibleQuestSearchCatalogIdentity,id,title)==true
                and snapshot and snapshot.owner==self.owner
                and snapshot.guid==self.character then
                local acquire=allowAcquire and not old and not row.completed and row.state~="completed"
                    and not (tab(snapshot.completed) and snapshot.completed[id]
                        or tab(snapshot.status) and snapshot.status[id]=="completed")
                if acquire or old=="in_progress" or old=="ready" or old=="failed" or old=="unavailable" then
                    local candidate={id=id,title=title,snapshot=snapshot,phase=old or "not_held",acquire=acquire==true}
                    seen[id]=true;candidates[#candidates+1]=candidate
                    if id==self.selected then selection=candidate end
                end
            end
        end
        if self.leftMode=="search" then
            -- A small deliberate filter or its selected row can also gain
            -- an exact hold. Do not poll every unheld catalog row.
            local small=not self.filterJob and payload(self.resultTotal,"number") and self.resultOffset==0 and self.resultTotal>0 and self.resultTotal<=8 and trim(search:GetText() or "")~=""
            for _,f in ipairs(rows) do
                if absolute(f) and f.quest then add(f.quest,self.resultProgress,small or f.quest.id==self.selected) end
            end
        end
        for _,f in ipairs(branches) do
            if absolute(f) and f.row and not f.row.stub then add(f.row,self.treeXPSnapshot,true) end
        end
        if #candidates==0 then self.phaseProbeCursor,self.phaseProbeSelection=0,nil;return end
        local candidate
        if selection and not self.phaseProbeSelection then
            candidate=selection;self.phaseProbeSelection=true
        else
            self.phaseProbeCursor=(self.phaseProbeCursor or 0)%#candidates+1
            candidate=candidates[self.phaseProbeCursor];self.phaseProbeSelection=nil
        end
        local phase=invoke(probe,candidate.id,candidate.title,candidate.snapshot,candidate.acquire)
        local rejected=self.rejectedPhaseReceipt
        if rejected and (rejected.owner~=self.owner or rejected.guid~=self.character) then rejected=nil;self.rejectedPhaseReceipt=nil end
        if phase and rejected and rejected[candidate.id] and rejected[candidate.id]~=phase then rejected[candidate.id]=nil end
        local rejectedCount=0
        if rejected then for id in pairs(rejected) do if idOf(id) then rejectedCount=rejectedCount+1 end end end
        if phase and phase~=candidate.phase and rejectedCount<64 and not (rejected and rejected[candidate.id]==phase)
            and self.owner==AT.char and self.character==s(invoke(UnitGUID,"player")) then
            if phase=="completed" and invoke(AT.ConfirmVisibleQuestSearchCompletion,candidate.id,candidate.title,candidate.snapshot,candidate.acquire)~=true then return end
            self:InvalidateProgress()
            self:Refresh(self.owner,self.character,self.guideXPSource)
            -- A fresh bounded census still owns the actual displayed
            -- log. If it contradicts the witness, await a real event or
            -- a different native phase, not repeated full snapshots.
            local now=self.leftMode=="search" and self.resultProgress or self.treeXPSnapshot
            local held=now and tab(now.logged) and now.logged[candidate.id]
            local confirmed=now and now.owner==self.owner and now.guid==self.character
                and (phase=="completed" and not held and tab(now.completed) and now.completed[candidate.id]==true
                    or phase=="not_completed" and not held or held==phase)
            if not confirmed then
                rejected=rejected or {owner=self.owner,guid=self.character}
                local count=0;for id in pairs(rejected) do if idOf(id) then count=count+1 end end
                if count<64 or rejected[candidate.id] then rejected[candidate.id]=phase end
                self.rejectedPhaseReceipt=rejected
            end
        end
    end)
    pane:SetScript("OnHide",function()
        pane.filterJob=nil
        pane.phaseProbeElapsed,pane.phaseProbeCursor,pane.phaseProbeSelection,pane.rejectedPhaseReceipt=nil,nil,nil,nil
        pane:HideSearchChainPaidTip()
        hoveredRecordRow=nil
        pane.mapFilterReopen=nil
        pane.foreignNativeDisplay=nil
        clearKeyboardResult()
        pane.giverViewRevision=(pane.giverViewRevision or 0)+1
        pane.giverCombatPin=nil
        search:ClearFocus()
        pane:CloseZones()
        pane.giverConfirm=nil
        pane:StopMapDrag()
        hideTip(pin);hideTip(searchTab);hideTip(mapTab);hideTip(chainMode);hideTip(pane.linkLegend)
        for _,f in ipairs(markerPool) do hideTip(f) end
        for _,pool in ipairs({rows,branches,zoneRows}) do for _,row in ipairs(pool) do hideTip(row) end end
    end)
    pane:ShowLeftTab("search")
    pane:Hide()
    return pane
end
