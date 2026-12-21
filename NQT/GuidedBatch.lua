-- Guided batch persistence and selection. Pure Lua 5.1, no game APIs.
-- Caller supplies independently validated live observations and owns UI/navigation.
local _,AT=...
local M={VERSION=1,MAX_ROWS=50}
local strategies={balanced=true,quick=true,experience=true}
local function strategyKey(v) return type(v)=="string" and strategies[v]==true end
local function integer(v,limit)
    return type(v)=="number" and v>=1 and v<=limit and v%1==0
end
local function id(v) return integer(v,2147483647) end
local function label(v)
    return type(v)=="string" and #v>0 and #v<=96 and not v:find("[%z\1-\31\127]")
end
local function dense(rows)
    if type(rows)~="table" or getmetatable(rows)~=nil then return end
    local count,maxIndex=0,0
    for k in pairs(rows) do
        if not integer(k,M.MAX_ROWS) then return end
        count=count+1
        if k>maxIndex then maxIndex=k end
    end
    if count>0 and count==maxIndex then return count end
end
local function clean(r,character)
    if type(r)~="table" or getmetatable(r)~=nil or not label(character) or
        r.version~=M.VERSION or r.character~=character or not label(r.batch) or
        not id(r.map) or type(r.dungeons)~="boolean" then return nil,"invalid_record" end
    local count=dense(r.ids)
    if not count or type(r.skipped)~="table" or getmetatable(r.skipped)~=nil then return nil,"invalid_rows" end
    local order,seen,skipped={},{},{}
    for i=1,count do
        local q=r.ids[i]
        if not id(q) or seen[q] then return nil,"invalid_quest" end
        order[i],seen[q]=q,true
    end
    for q,v in pairs(r.skipped) do
        if not seen[q] or v~=true then return nil,"invalid_skip" end
        skipped[q]=true
    end
    if r.last~=nil and not seen[r.last] then return nil,"invalid_selection" end
    if r.strategy~=nil and not strategyKey(r.strategy) then return nil,"invalid_strategy" end
    return {version=M.VERSION,character=character,batch=r.batch,map=r.map,
        dungeons=r.dungeons,ids=order,skipped=skipped,last=r.last,strategy=r.strategy or "balanced"}
end
function M.Create(character,batch,map,ids,dungeons,strategy)
    local r,err=clean({version=M.VERSION,character=character,batch=batch,map=map,
        dungeons=dungeons,ids=ids,skipped={},strategy=strategy},character)
    if not r then return nil,err end
    return {record=r,active=true}
end
function M.Restore(character,saved)
    local r,err=clean(saved,character)
    if not r then return nil,err end
    return {record=r,active=false}
end
function M.Save(session)
    if type(session)~="table" or type(session.record)~="table" then return nil,"invalid_session" end
    return clean(session.record,session.record.character)
end
function M.SetStrategy(session,strategy)
    local r,err=M.Save(session)
    if not r then return nil,err end
    if not strategyKey(strategy) then return nil,"invalid_strategy" end
    r.strategy=strategy
    return {record=r,active=session.active==true}
end
function M.SetDungeons(session,dungeons)
    local r,err=M.Save(session)
    if not r then return nil,err end
    if type(dungeons)~="boolean" then return nil,"invalid_dungeons" end
    r.dungeons=dungeons
    return {record=r,active=session.active==true}
end
function M.Rebuild(session,batch,map,ids,dungeons)
    local prior,why=M.Save(session)
    if not prior then return nil,why end
    local updated,err=M.Create(prior.character,batch,map,ids,dungeons,prior.strategy)
    if not updated then return nil,err end
    local r=updated.record
    for _,q in ipairs(r.ids) do
        if prior.skipped[q] then r.skipped[q]=true end
        if prior.last==q then r.last=q end
    end
    return updated
end
local function state(r,q,o,env,slots)
    if type(o)~="table" then o={} end
    if o.turnedIn==true then return "turned_in" end
    if r.skipped[q] then return "skipped" end
    if o.dungeon==true and (not r.dungeons or env.dungeons==false) then return "dungeon_opt_in" end
    if o.eligible==false then return "ineligible" end
    if o.held==true then
        if o.failed==true then return "failed" end
        if o.waitingForMaterials==true then return "waiting_for_materials" end
        if o.ready==true then return "turn_in" end
        if o.ready==false then return "objectives" end
        return "unknown"
    end
    if o.held~=false or o.turnedIn~=false then return "unknown" end
    if o.eligible~=true or type(o.dungeon)~="boolean" then return "unknown" end
    if o.prerequisite==false then return "prerequisite" end
    if o.prerequisite~=true then return "unknown" end
    if slots==0 or env.logFull==true then return "waiting_for_space" end
    if slots==nil and env.logFull~=false then return "capacity_unknown" end
    return "pick_up"
end
-- Each newly ranked ID must already belong to the saved plan. Retain order
-- for unavailable, unknown, skipped or off-area steps; ranking cannot add
-- or delete a quest and is not persisted on routine refreshes.
local function ordered(ids,wanted)
    if not dense(wanted) then return ids end
    local remaining,order={},{}
    for _,q in ipairs(ids) do remaining[q]=true end
    for _,q in ipairs(wanted) do
        if id(q) and remaining[q] then order[#order+1]=q;remaining[q]=nil end
    end
    for _,q in ipairs(ids) do if remaining[q] then order[#order+1]=q end end
    return order
end
function M.Reconcile(session,live,env)
    local r,err=M.Save(session)
    if not r then return nil,err end
    if type(live)~="table" then live={} end
    if type(env)~="table" then env={} end
    local view={active=session.active==true,rows={},counts={},nextQuest=nil}
    local slots=env.freeSlots
    if slots~=0 and not integer(slots,512) then slots=nil end
    -- A readable "not full" without a usable count proves only one slot.
    -- Do not schedule multiple pickups against the same partial observation.
    if slots==nil and env.logFull==false then slots=1 end
    for i,q in ipairs(ordered(r.ids,env.order)) do
        local o=live[q]
        local status=state(r,q,o,env,slots)
        -- Allocate only verified pickup steps, in this plan's current order.
        -- Held quests, waits, unavailable candidates and saved skips cost no slot.
        if status=="pick_up" and slots~=nil then slots=slots-1 end
        local actionable=status=="pick_up" or status=="objectives" or status=="turn_in"
        local route=type(o)=="table" and o.verifiedRoute==true
        view.rows[i]={id=q,status=status,actionable=actionable,trackable=actionable and route or false}
        view.counts[status]=(view.counts[status] or 0)+1
        if view.active and not view.nextQuest and actionable then view.nextQuest=q end
    end
    return view
end
function M.Resume(session,live,env)
    local r,err=M.Save(session)
    if not r then return nil,err end
    local nextSession={record=r,active=true}
    return nextSession,M.Reconcile(nextSession,live,env)
end
local function setFlag(session,q,skip,observation)
    local r,err=M.Save(session)
    if not r then return nil,err end
    if session.active~=true then return nil,"resume_required" end
    local found
    for _,v in ipairs(r.ids) do if v==q then found=true;break end end
    if not found then return nil,"quest_not_in_batch" end
    if skip and type(observation)=="table" and observation.turnedIn==true then return nil,"already_turned_in" end
    r.skipped[q]=skip or nil
    return {record=r,active=true}
end
function M.Skip(session,q,observation) return setFlag(session,q,true,observation) end
function M.UndoSkip(session,q) return setFlag(session,q,false) end
if type(AT)=="table" then AT.GuidedBatchModel=M end
return M
