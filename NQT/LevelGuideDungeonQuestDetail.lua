-- Read-only Dungeon Browse evidence. Use the same source, progression
-- and XP providers as Quest Search, without granting a new Pin action.
local _,AT=...
local floor,abs=math.floor,math.abs
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function get(t,k) if plain(t) and type(t)=="table" and plain(t[k]) then return t[k] end end
local function call(f,...)
    if type(f)=="function" then
        local ok,v=pcall(f,...)
        if ok and plain(v) then return v end
    end
end
local function id(n) return plain(n) and type(n)=="number" and n>0 and n<2147483648 and n%1==0 and n end
local function text(v) return plain(v) and type(v)=="string" and #v<=280 and v:find("%S") and v or nil end
local function xy(v) return plain(v) and type(v)=="number" and v>0 and v<1 end
local function showXP(n)
    return tostring(floor(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
end
local stateText={completed="Completed",ready="Ready to turn in",failed="Failed",
    in_progress="Accepted · In progress",not_completed="Not completed",unknown="Progress unknown"}
local paths={hard_all="Required",hard_any="One of these",sequence="Recorded order",breadcrumb="Breadcrumb"}
local importance={hard_all=1,hard_any=2,sequence=3,breadcrumb=4}
local function chart(n) return id(n) and text(get(call(C_Map and C_Map.GetMapInfo,n),"name")) end
local priority={current=1,recorded=2,area=3,lead=4}
local function addPickup(out,x)
    if not x then return end
    for _,g in ipairs(out) do
        if g.map==x.map and g.x and x.x and (g.npc and g.npc==x.npc or g.name==x.name) and abs(g.x-x.x)+abs(g.y-x.y)<.004 then return end
    end
    out[#out+1]=x
end
function AT.GetDungeonDossierPickups(quest,live)
    local locations={}
    if not id(quest) then return locations,"missing" end
    local map,kind=get(live,"map"),get(live,"kind")
    local area=chart(map)
    local name=text(get(live,"actor"))
    if area and kind=="point" and name and xy(get(live,"x")) and xy(get(live,"y")) then
        addPickup(locations,{map=map,name=name,area=area,x=live.x,y=live.y,source="current"})
    elseif area and (kind=="area" or kind=="lead") then
        addPickup(locations,{map=map,name=name,area=area,source=kind})
    end
    local proof=call(AT.GetLevelGuideQuestSearchGivers,quest)
    local current=call(UnitGUID,"player")
    if current and get(proof,"owner")==current then
        for _,g in ipairs(get(proof,"options") or {}) do
            local gm,gn,x,y=get(g,"map"),text(get(g,"name")),get(g,"x"),get(g,"y")
            local title=chart(gm)
            if title and gn and id(get(g,"npc")) and xy(x) and xy(y) then
                addPickup(locations,{map=gm,name=gn,area=title,npc=g.npc,x=x,y=y,
                    source=get(g,"source")=="current" and "current" or "recorded"})
            end
        end
    end
    table.sort(locations,function(a,b)
        if a.source~=b.source then return priority[a.source]<priority[b.source] end
        if a.area~=b.area then return a.area<b.area end
        if a.name~=b.name then return (a.name or "")<(b.name or "") end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return (a.x or 0)<(b.x or 0) end
        return (a.y or 0)<(b.y or 0)
    end)
    return locations,get(proof,"reason") or "missing"
end
function AT.GetDungeonDossierPickupText(g,reason)
    if g and g.x then
        return ("%s: %s\n%s (%.1f, %.1f)"):format(g.source=="current" and "Current pickup" or "Recorded pickup",
            g.name,g.area,100*g.x,100*g.y)
    elseif g then
        return (g.source=="lead" and "Recorded pickup lead: " or "Pickup area: ")..g.area
            ..(g.name and (" · "..g.name) or "").."\nExact location not verified"
    elseif reason=="item" then return "Item starts this quest. No fixed NPC pickup verified."
    elseif reason=="object" then return "This quest starts at an object. No exact location verified."
    elseif reason=="faction" or reason=="restricted" then return "No pickup verified for this character."
    else return "No verified pickup location." end
end
local function prepare(cache,result,who)
    if cache.result~=result or cache.owner~=AT.char or cache.guid~=who then
        cache.result,cache.owner,cache.guid=result,AT.char,who
        cache.snapshot=call(AT.GetLevelGuideQuestSearchSnapshot)
        cache.xp=call(AT.PrepareLevelGuideQuestSearchXP,result,cache.snapshot)
        cache.root,cache.chain,cache.picked=nil,nil,nil
    end
end
local function buildChain(q,cache)
    if cache.root==q and cache.chain then return cache.chain end
    local chain=call(AT.GetLevelGuideQuestSearchChain,q,cache.snapshot)
    local filtered={list={},byID={},incoming={},coverage=get(chain,"chainCoverage"),cycle=get(chain,"hasCycle")}
    for _,row in ipairs(get(chain,"nodes") or {}) do
        local n=id(get(row,"id"))
        if n and get(row,"source")~="internal" then
            local t={id=n,title=text(row.title) or ("Quest #"..n),status=stateText[row.status] and row.status or "unknown",
                depth=id(get(row,"depth")) or 0,zone=text(get(row,"zoneLabel")),source=get(row,"source")}
            filtered.byID[n]=t;filtered.list[#filtered.list+1]=t
        end
    end
    for _,edge in ipairs(get(chain,"edges") or {}) do
        if paths[edge.kind] and filtered.byID[edge.from] and filtered.byID[edge.to] then
            local t=filtered.incoming[edge.to] or {};filtered.incoming[edge.to]=t
            t[#t+1]={from=edge.from,kind=edge.kind,group=edge.group}
        end
    end
    for _,t in pairs(filtered.incoming) do
        table.sort(t,function(a,b) if a.kind~=b.kind then return importance[a.kind]<importance[b.kind] end;return a.from<b.from end)
    end
    cache.root,cache.chain=q,filtered
    return filtered
end
function AT.GetDungeonDossierXP(row,cache)
    local picked=call(AT.SummarizeLevelGuideQuestSearchXP,{row},nil,cache.xp)
    local paid=call(AT.SummarizeLevelGuideQuestSearchEarned,{row},cache.snapshot)
    if get(paid,"recorded")==1 and type(get(paid,"xp"))=="number" then return showXP(paid.xp).." XP earned" end
    if row.status=="completed" then return "Earned XP unrecorded" end
    if get(picked,"reportedCount")==1 then return showXP(picked.reportedXP).." XP · game reported" end
    if get(picked,"estimatedCount")==1 then return "~"..showXP(picked.estimatedXP).." XP · estimate" end
    if get(picked,"referenceCount")==1 then return "~"..showXP(picked.referenceXP).." XP · same-level reference" end
    if get(picked,"completedCount")==1 then return "Earned XP unrecorded" end
    if get(picked,"capped")==true then return "No leveling XP at cap" end
    return "XP not verified"
end
function AT.GetLevelGuideDungeonQuestDossier(cache,q,place,result,live,focus)
    local who=call(UnitGUID,"player")
    local quest=id(get(q,"id"))
    if not (who and quest and get(place,"kind")=="dungeon" and get(place,"id")) then return end
    prepare(cache,result,who)
    local chain=buildChain(quest,cache)
    local root=chain.byID[quest] or {id=quest,title=text(get(q,"name")) or ("Quest #"..quest),status="unknown"}
    local node=chain.byID[focus] or root
    local liveKey=node.id==quest and live and table.concat({live.kind or "",live.map or "",live.actor or "",live.x or "",live.y or ""},":")
    if cache.picked~=node.id or cache.liveKey~=liveKey or cache.giverRoot~=quest then
        cache.picked,cache.liveKey,cache.giverRoot=node.id,liveKey,quest
        cache.places,cache.reason=AT.GetDungeonDossierPickups(node.id,node.id==quest and live or nil)
    end
    local status=stateText[node.status]
    if node.id==quest then
        -- Quest Search knows character completion, not dungeon-specific
        -- reward gates, scope restrictions and party preparation status.
        -- The selected row and detail must report the same dungeon phase;
        -- other chain nodes continue to show their own generic progress.
        local scoped=text(get(q,"dungeonCatalogText"))
        if scoped then status=scoped=="In progress" and get(q,"held")==true and "Accepted · In progress" or scoped
        elseif node.status=="unknown" or node.status=="not_completed" then
            status=(q.journeyFailed and "Failed") or (q.status=="Turn in" and q.held and "Ready to turn in")
                or (q.status=="In log" and q.held and "Accepted · In progress")
                or (get(live,"kind")=="point" and "Pickup shown by the game") or status
        end
    end
    -- Keep the root's chain caption aligned even when inspecting a peer.
    root.dungeonScopeStatus=text(get(q,"dungeonCatalogText"))
    return {id=quest,focus=node.id,node=node,root=root,chain=chain,places=cache.places,reason=cache.reason,
        status=status,xp=AT.GetDungeonDossierXP(node,cache)}
end
function AT.GetDungeonDossierChainText(chain,node)
    if not (chain and node) then return end
    local context={}
    local alternative={}
    for _,e in ipairs(chain.incoming[node.id] or {}) do
        local name=("#%d %s"):format(e.from,chain.byID[e.from].title)
        if e.kind=="hard_any" then
            local key=e.group or tostring(node.id)
            local list=alternative[key] or {};alternative[key]=list;list[#list+1]=name
        else context[#context+1]=paths[e.kind]..": "..name end
    end
    local keys={}
    for k in pairs(alternative) do keys[#keys+1]=k end
    table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
    for _,k in ipairs(keys) do context[#context+1]="One of these: "..table.concat(alternative[k]," / ") end
    return node.dungeonScopeStatus or stateText[node.status] or stateText.unknown, #context>0 and table.concat(context,"\n") or nil
end
