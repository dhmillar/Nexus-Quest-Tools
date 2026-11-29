-- Pure Level Guide prerequisite catch-up planner. No game API, state mutation or navigation.
local _, AT = ...
local function keyID(v)
    return type(v)=="number" and v>0 and v%1==0
end
local function edgeList(t)
    if type(t)~="table" then return false end
    local n=#t
    if n>6 then return false end
    for k,v in pairs(t) do if not keyID(k) or k>n or not keyID(v) then return false end end
    for i=1,n do if not keyID(t[i]) then return false end end
    return true
end
local function pointOK(g)
    return type(g)=="table" and keyID(g.map) and keyID(g.entity)
        and g.kind=="npc" and g.certainty=="verified_fixed"
        and type(g.x)=="number" and g.x>0 and g.x<1
        and type(g.y)=="number" and g.y>0 and g.y<1
end
-- ctx.strict: exact AND prerequisites only; ctx.state(q): complete/held/absent/unknown.
-- ctx.eligible(q): positive level/race/faction/class/campaign eligibility; nil is unknown.
-- ctx.nativeOffer(q): true only for a current usable native offer (optional; never superseded).
-- ctx.start(q): strictly verified, immutable evidence from caller; nil means no verified start.
-- Returns a candidate only for an absent, otherwise-eligible goal with a strict chain.
-- No native/held override, no cut-through based on approximate or historical sequence.
function AT.PlanGuidePrerequisiteCatchup(goal,ctx)
    if not keyID(goal) or type(ctx)~="table" or type(ctx.strict)~="table"
        or type(ctx.state)~="function" or type(ctx.eligible)~="function" or type(ctx.start)~="function" then
        return nil,"invalid"
    end
    if type(ctx.nativeOffer)=="function" and ctx.nativeOffer(goal)==true then return nil,"native_offer" end
    if ctx.eligible(goal)~=true then return nil,"goal_ineligible" end
    if ctx.state(goal)~="absent" then return nil,"goal_not_absent" end
    if type(ctx.strict[goal])~="table" or #ctx.strict[goal]==0 then return nil,"no_strict_chain" end
    local visiting, visited, steps, actionable={}, {}, {}, {}
    local visits=0
    local function visit(q,depth)
        if not keyID(q) then return "invalid_edge" end
        if visiting[q] then return "cycle" end
        if visited[q] then return end
        visits=visits+1
        if depth>4 or visits>12 then return "bounded" end
        local state=ctx.state(q)
        if state=="complete" then visited[q]="complete"; return end
        if state~="held" and state~="absent" then return "unknown_completion" end
        if ctx.eligible(q)~=true then return "prerequisite_ineligible" end
        visiting[q]=true
        local blocked=false
        if state=="absent" then
            local parents=ctx.strict[q]
            if parents and (not edgeList(parents)) then return "bounded" end
            for _,p in ipairs(parents or {}) do
                local reason=visit(p,depth+1)
                if reason then return reason end
                if visited[p]~="complete" then blocked=true end
            end
            if blocked then
                local allDone=true
                for _,p in ipairs(parents) do if ctx.state(p)~="complete" then allDone=false;break end end
                blocked=not allDone
            end
        end
        visiting[q]=nil
        visited[q]=state
        local action=state=="held" and "continue_held" or blocked and "locked" or "pick_up"
        if action=="pick_up" then
            local g=ctx.start(q)
            if not pointOK(g) then return "unverified_start" end
            actionable[#actionable+1]={id=q,action=action,start={map=g.map,x=g.x,y=g.y,entity=g.entity}}
        elseif action=="continue_held" then
            actionable[#actionable+1]={id=q,action=action}
        end
        steps[#steps+1]={id=q,action=action}
    end
    visiting[goal]=true
    local list=ctx.strict[goal]
    if not edgeList(list) then return nil,"bounded" end
    for _,p in ipairs(list) do
        local why=visit(p,1)
        if why then return nil,why end
    end
    if #steps==0 then return nil,"already_unlocked" end
    if #actionable==0 then return nil,"no_actionable_step" end
    return {goal=goal,steps=steps,next=actionable[1],available=actionable}
end
