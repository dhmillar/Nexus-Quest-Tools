-- Data from Efficient Games (https://efficient.games), CC BY 4.0; corroborated by NQT actor/zone records.
local _,AT=...
local profiles={{["id"]="horde-tirisfal-deathknell-scarlet",["map"]=1420,["faction"]="Horde",["nodes"]={{["id"]=380,["min"]=2,["level"]=4,["title"]="Night Web's Hollow",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["handIn"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["objectives"]={{["criterion"]=380388,["entity"]=1504,["count"]=10,["kind"]="monster"},{["criterion"]=380389,["entity"]=1505,["count"]=8,["kind"]="monster"}}},{["id"]=381,["min"]=2,["level"]=4,["title"]="The Scarlet Crusade",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["handIn"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["objectives"]={{["criterion"]=380334,["entity"]=3266,["count"]=12,["kind"]="item"}}},{["id"]=382,["min"]=2,["level"]=5,["title"]="The Red Messenger",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["handIn"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["objectives"]={{["criterion"]=380335,["entity"]=2885,["count"]=1,["kind"]="item"}}},{["id"]=383,["min"]=2,["level"]=5,["title"]="Vital Intelligence",["kind"]="delivery_of_held_item",["requires"]=false,["giver"]={["actor"]=1570,["x"]=0.3213,["y"]=0.6606},["handIn"]={["actor"]=1515,["x"]=0.6063,["y"]=0.5183},["objectives"]={{["criterion"]=380246,["entity"]=2885,["count"]=1,["kind"]="item"}}}}},{["id"]="horde-durotar-valley-of-trials",["map"]=1411,["faction"]="Horde",["nodes"]={{["id"]=788,["min"]=1,["level"]=2,["title"]="Cutting Teeth",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=3143,["x"]=0.421,["y"]=0.684},["handIn"]={["actor"]=3143,["x"]=0.421,["y"]=0.684},["objectives"]={{["criterion"]=380882,["entity"]=3098,["count"]=10,["kind"]="monster"}}},{["id"]=789,["min"]=1,["level"]=3,["title"]="Sting of the Scorpid",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=3143,["x"]=0.421,["y"]=0.684},["handIn"]={["actor"]=3143,["x"]=0.421,["y"]=0.684},["objectives"]={{["criterion"]=380649,["entity"]=4862,["count"]=10,["kind"]="item"}}}}},{["id"]="alliance-riverglades-farholde",["map"]=2548,["faction"]="Alliance",["nodes"]={{["id"]=95603,["min"]=36,["level"]=38,["title"]="Bats in the Belfry",["kind"]="outdoor_objectives",["requires"]=false,["giver"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["handIn"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["objectives"]={{["criterion"]=471025,["entity"]=262037,["count"]=5,["kind"]="monster"}}},{["id"]=95613,["min"]=36,["level"]=38,["title"]="Keeping the Light On",["kind"]="outdoor_objectives",["requires"]=95603,["giver"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["handIn"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["objectives"]={{["criterion"]=471049,["entity"]=17028,["count"]=5,["kind"]="item"}}},{["id"]=95615,["min"]=36,["level"]=38,["title"]="In Memoriam",["kind"]="tracked_item_use",["requires"]=95613,["giver"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["handIn"]={["actor"]=262031,["x"]=0.6178,["y"]=0.8318},["objectives"]={{["criterion"]=471055,["entity"]=642517,["count"]=3,["kind"]="gameObject"},{["criterion"]=472117,["entity"]=269997,["count"]=1,["kind"]="item"}}}}}}
local M={}
local function integer(x,max)
    return type(x)=="number" and x>=1 and x<=max and x%1==0
end
local function clone(v)
    if type(v)~="table" then return v end
    local r={}
    for k,x in pairs(v) do r[k]=clone(x) end
    return r
end
function M.GetProfile(map,faction,level)
    if not integer(map,2147483647) or not integer(level,255) then return end
    for _,p in ipairs(profiles) do
        if p.map==map and p.faction==faction and level>=p.nodes[1].min then
            -- Allow preview outside intended quest range; do not recommend
            -- overlevelled profiles over the live generic planner.
            if level>p.nodes[#p.nodes].level+5 then return end
            local q=clone(p);q.characterLevel=level;return q
        end
    end
end
local function observation(live,id)
    local o=live[id]
    return type(o)=="table" and o or {}
end
function M.BuildPlan(profile,live,genericIDs,env)
    if type(live)~="table" then live={} end
    if type(env)~="table" then env={} end
    if type(genericIDs)~="table" then genericIDs={} end
    local ids,seen,preview={}, {}, {}
    local function add(q)
        if integer(q,2147483647) and not seen[q] and #ids<50 then
            seen[q]=true;ids[#ids+1]=q
        end
    end
    local chosen
    if type(profile)=="table" then
        chosen=M.GetProfile(env.map,env.faction,env.level)
        if not chosen or chosen.id~=profile.id then chosen=nil end
    end
    -- Profiles organize confirmed local actions and honest follow-up previews;
    -- they must not create a plan by themselves, fabricate availability,
    -- or relabel profile points as live actionable coordinates.
    local positive=false
    if chosen then
        for _,n in ipairs(chosen.nodes) do
            local o=observation(live,n.id)
            local prerequisiteMet=not n.requires or observation(live,n.requires).turnedIn==true
            if n.min<=env.level and o.turnedIn~=true and
                (o.held==true or (o.eligible==true and o.prerequisite==true and prerequisiteMet)) then
                positive=true;break
            end
        end
    end
    if positive then
        for _,n in ipairs(chosen.nodes) do
            local o=observation(live,n.id)
            if n.min<=env.level and o.turnedIn~=true and o.eligible~=false then
                add(n.id)
                preview[n.id]={
                    provenance="historical_profile_reference",
                    role=n.kind,title=n.title, hardPrerequisite=n.requires or nil,
                    -- No coordinate in descriptor may become a waypoint without
                    -- independently confirmed live, exact route evidence.
                    startActor=n.giver.actor, turnInActor=n.handIn.actor,
                    objectives=clone(n.objectives),
                }
            end
        end
    end
    for i=1,math.min(#genericIDs,50) do add(genericIDs[i]) end
    return ids,preview,positive and chosen.id or nil
end
function M.DescribeStep(map,faction,level,id,status)
    local p=M.GetProfile(map,faction,level)
    if not p then return end
    for _,node in ipairs(p.nodes) do
        if node.id==id then
            local r={id=id,title=node.title,status=status,provenance="historical_profile_reference"}
            if status=="pick_up" then r.actor=node.giver.actor
            elseif status=="turn_in" then r.actor=node.handIn.actor
            elseif status=="objectives" then r.objectives=clone(node.objectives);r.role=node.kind
            else r.previewOnly=true end
            return r
        end
    end
end
if type(AT)=="table" then AT.GuidedSequence=M end
return M
