-- Portable contract tests (Lua 5.1). No game API or saved-variable I/O.
-- Expected state precedence for the guided UI; no production module dependency.
local function stage(quest,progress,plan)
    if progress.turnedIn==true then return "turned_in" end
    if plan.skipped and plan.skipped[quest.id] then return "skipped" end
    if quest.dungeon and not plan.dungeons then return "dungeon_opt_in" end
    if progress.held==true then
        if progress.ready==true then return "turn_in" end
        return progress.ready==false and "objectives" or "unknown"
    end
    if progress.held~=false or progress.turnedIn~=false or progress.eligible~=true then return "unknown" end
    if progress.prerequisite~=true then return "prerequisite" end
    if plan.logFull==true then return "waiting_for_space" end
    return "pick_up"
end
local function canReleaseOwnedRoute(owned,current)
    return type(owned)=="table" and type(current)=="table"
        and owned.id~=nil and owned.generation~=nil and owned.map~=nil
        and owned.x~=nil and owned.y~=nil
        and owned.id==current.id and owned.generation==current.generation
        and owned.map==current.map and owned.x==current.x and owned.y==current.y
        and current.userPin~=true
end
local function resume(records,key)
    if not key or type(records)~="table" or type(records[key])~="table" then return nil end
    local record=records[key]
    if record.version~=1 or type(record.ids)~="table" or #record.ids<1 or #record.ids>50 then return nil end
    local seen={}
    for _,id in ipairs(record.ids)do
        if type(id)~="number" or id~=id or id<1 or id%1~=0 or seen[id] then return nil end
        seen[id]=true
    end
    return record
end
local q={id=27}
local log={logFull=true,skipped={}}
assert(stage(q,{held=false,turnedIn=false,eligible=true,prerequisite=true},log)=="waiting_for_space")
assert(stage(q,{held=true,ready=false},log)=="objectives")
assert(stage(q,{held=true,ready=true},log)=="turn_in")
assert(stage(q,{held=true},log)=="unknown")
assert(stage(q,{held=false,eligible=true,prerequisite=true},log)=="unknown")
log.logFull=false;log.skipped[q.id]=true
assert(stage(q,{held=true,ready=true},log)=="skipped")
assert(stage(q,{turnedIn=true},log)=="turned_in")
log.skipped[q.id]=nil
assert(stage(q,{held=false,turnedIn=false,eligible=true,prerequisite=false},log)=="prerequisite")
assert(stage(q,{held=false,turnedIn=false,eligible=true,prerequisite=true},log)=="pick_up")
q.dungeon=true
assert(stage(q,{held=true,ready=true},log)=="dungeon_opt_in")
log.dungeons=true;assert(stage(q,{held=true,ready=true},log)=="turn_in")
local records={A={version=1,ids={27,28},skipped={[27]=true}},B={version=2,ids={27}},D={version=1,ids={27,27}}}
local a=assert(resume(records,"A"));assert(a.ids[2]==28 and a.skipped[27])
assert(not resume(records,"B") and not resume(records,"C") and not resume(records,"D") and not resume(records,nil))
local owned={id=27,generation=1,map=1436,x=.5,y=.6}
assert(canReleaseOwnedRoute(owned,{id=27,generation=1,map=1436,x=.5,y=.6}))
assert(not canReleaseOwnedRoute(owned,{id=27,generation=2,map=1436,x=.5,y=.6}))
assert(not canReleaseOwnedRoute(owned,{id=27,generation=1,map=1436,x=.5,y=.6,userPin=true}))
assert(not canReleaseOwnedRoute(owned,{id=27,generation=1,map=1436,x=.5,y=.600001}))
assert(not canReleaseOwnedRoute({},{}))
print("PASS guided-batch contract: state precedence, capacity, explicit completion, dungeon opt-in, character resume and route ownership")
