-- Gather Level: presentation for *actually hovered*, readable gathering objects.
-- Native Minimap tracking blip names may be secret; never enumerate blips,
-- move a cursor, call SetMinimapMouseover, or change tracking to probe nodes.
-- API witness: Blizzard UI 1.60.1.71542, d3c9f5a2632e742b0314bd01ac547abf30d4b8f5,
-- MinimapDocumentation, MinimapFrameAPIDocumentation, TooltipInfoSharedDocumentation,
-- SkillInfoDocumentation and Blizzard_Minimap/Mainline/Minimap.lua.
local _, AT = ...
local function plain(v)
    if type(issecretvalue) ~= "function" then return true end
    local ok, secret = pcall(issecretvalue,v)
    return ok and not secret
end
local function read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok then return nil end
    if not (plain(a) and plain(b) and plain(c) and plain(d)) then return nil end
    return a,b,c,d
end
local function field(a,k)
    if not plain(a) or type(a)~="table" then return nil end
    local ok,v=pcall(function() return a[k] end)
    if ok and plain(v) then return v end
end
local function integer(v,lo,hi)
    return plain(v) and type(v)=="number" and v==v and v>=lo and v<=hi and v%1==0
end
local function text(v)
    if not plain(v) or type(v)~="string" or #v==0 or #v>180 then return nil end
    -- No secret-to-string conversion, pattern probing, hidden tooltip, or
    -- fallback through the FontString that the native tooltip draws.
    return v
end
local skillIDs={
    {id=182,child=2944,track=2383,name="Herbalism"},
    {id=186,child=2946,track=2580,name="Mining"},
}
-- Exact-name standard resource facts. Minimums independently crosschecked
-- against 71542 Lock.csv skill lock classes 2 and 3. The per-name thresholds
-- are current Forever player-observed color boundaries (not server API):
-- https://www.wowhead.com/forever/guide/professions/herbalism/overview-leveling
-- Starlynk's direct observations, cross-checked against the current guides'
-- changed yellow-to-green behavior. Do not use Classic's 50-point green offset.
-- No fallback to a default skill for an unknown name; variants/ambiguous
-- names remain unknown unless the native requirement is readable.
local nodes={}
local function add(kind,need,names)
    for name in names:gmatch("[^;]+") do nodes[name]={kind=kind,need=need} end
end
add(1,1,"Peacebloom;Silverleaf")
add(1,15,"Earthroot")
add(1,50,"Mageroyal")
add(1,70,"Briarthorn")
add(1,85,"Stranglekelp")
add(1,100,"Bruiseweed")
add(1,115,"Wild Steelbloom")
add(1,120,"Grave Moss")
add(1,125,"Kingsblood")
add(1,150,"Liferoot")
add(1,160,"Fadeleaf")
add(1,170,"Goldthorn")
add(1,185,"Khadgar's Whisker")
add(1,195,"Wintersbite")
add(1,205,"Firebloom")
add(1,210,"Purple Lotus")
add(1,220,"Arthas' Tears")
add(1,230,"Sungrass")
add(1,235,"Blindweed")
add(1,245,"Ghost Mushroom")
add(1,250,"Gromsblood")
add(1,260,"Golden Sansam")
add(1,270,"Dreamfoil")
add(1,280,"Mountain Silversage")
add(1,285,"Plaguebloom")
add(1,290,"Icecap")
add(1,300,"Black Lotus")
add(2,1,"Copper Vein")
add(2,65,"Tin Vein;Incendicite Mineral Vein")
add(2,75,"Silver Vein;Ooze Covered Silver Vein;Lesser Bloodstone Deposit")
add(2,125,"Iron Deposit")
add(2,150,"Indurium Mineral Vein")
add(2,155,"Gold Vein;Ooze Covered Gold Vein")
add(2,175,"Mithril Deposit;Ooze Covered Mithril Deposit")
add(2,230,"Dark Iron Deposit;Truesilver Deposit;Ooze Covered Truesilver Deposit")
add(2,245,"Small Thorium Vein;Ooze Covered Thorium Vein")
-- Hakkari Thorium has conflicting public requirements; do not assume.
add(2,275,"Rich Thorium Vein;Ooze Covered Rich Thorium Vein")
add(2,305,"Small Obsidian Chunk;Large Obsidian Chunk")
local colors={
    red={1,.20,.20,"X","Skill too low"},
    orange={1,.50,.15,"↑","Guaranteed tier"},
    yellow={1,.84,.12,"↑","Good skill-up chance"},
    green={.32,.96,.30,"↑","Low skill-up chance"},
    gray={.62,.65,.65,"–","No skill-up"},
}
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.gatherLevelEnabled==true
end
local function currentBuild()
    local version,build=read(GetBuildInfo)
    return version=="1.60.1" and (build=="71542" or build=="71619")
end
local function activeTracking()
    local out={}
    local api=C_Minimap
    local count=read(api and api.GetNumTrackingTypes)
    if not integer(count,0,128) then return out end
    for i=1,count do
        local info=read(api.GetTrackingInfo,i)
        local spelling=field(info,"spellID")
        local active=field(info,"active")
        if active==true then
            for index,profession in ipairs(skillIDs) do
                if spelling==profession.track then out[index]=true end
            end
        end
    end
    return out
end
local function skill(kind)
    local line=skillIDs[kind]
    local api=C_SkillInfo
    local get=api and api.GetSkillLineInfoByID
    if type(get)~="function" then return nil end
    local ok,first=pcall(get,line.id)
    if not ok or not plain(first) then return nil end
    local ok2,second=pcall(get,line.child)
    if not ok2 or not plain(second) then return nil end
    for _,info in pairs({first=first,second=second}) do
        if type(info)=="table" then
            for _,key in ipairs({"rank","maxRank","modifier","name","skillID","isHeader"}) do
                local success,value=pcall(function()return info[key]end)
                if not success or not plain(value) then return nil end
            end
        end
    end
    local function valid(info,expected)
        local rank,cap,bonus=field(info,"rank"),field(info,"maxRank"),field(info,"modifier")
        local name=field(info,"name")
        if field(info,"skillID")~=expected or field(info,"isHeader")~=false
            or not text(name) or not integer(rank,1,1000) or not integer(cap,math.max(2,rank),1000)
            or not integer(bonus,-1000,1000) then return nil end
        return {rank=rank,cap=cap,effective=rank+bonus,name=name}
    end
    local a,b=valid(first,line.id),valid(second,line.child)
    -- The 71542 native SkillsFrame displays the parent skill summary.
    -- Exact SkillLineAbility progression points to 2944/2946 (children)
    -- for gathering and the corresponding profession rank abilities.
    -- Prefer the actual skill-up line's rank and cap; preserve the
    -- parent's independently reported effective skill solely to detect
    -- any disagreement on the required-skill boundary. Never add them.
    if a and b then
        if not currentBuild() then
            -- No child-progression source proof for a different build.
            if a.rank~=b.rank or a.cap~=b.cap or a.effective~=b.effective then return nil end
            return a
        end
        b.parentEffective=a.effective
        return b
    end
    return b or a
end
local function nativeRequirement(lines,profession)
    local lineCount=#lines
    if lineCount>24 then return nil,nil,true end
    -- Accept only the exact localized client format, not a substring or
    -- someone's unrelated tooltip augmentation. Native red requirement
    -- wins even if the recorded numbers appear to allow gathering.
    local format=text(ITEM_MIN_SKILL)
    if not format then return nil,nil end
    local requirement,red
    local prefix=read(string.format,format,profession,123456)
    if not prefix then return nil,nil end
    local left,right=prefix:match("^(.-)123456(.-)$")
    if not left then return nil,nil end
    local function escape(s)return (s:gsub("(%W)","%%%1")) end
    local pattern="^"..escape(left).."(%d+)"..escape(right).."$"
    for i=2,lineCount do
        local ok,raw=pcall(function()return lines[i]end)
        if not ok or not plain(raw) then return nil,nil,true end
        local line=field(lines,i)
        if type(line)=="table" then
            local success,leftText=pcall(function()return line.leftText end)
            if not success or not plain(leftText) then return nil,nil,true end
        end
        local value=text(field(line,"leftText"))
        if value then
            local match=value:match(pattern)
            local need=match and tonumber(match)
            if integer(need,1,1000) then
                if requirement and requirement~=need then return nil,nil,true end
                requirement=need
                local ok,rawColor=pcall(function()return line.leftColor end)
                if not ok or not plain(rawColor) then return nil,nil,true end
                local color=field(line,"leftColor")
                local r,g,b=field(color,"r"),field(color,"g"),field(color,"b")
                if type(r)=="number" and type(g)=="number" and type(b)=="number"
                    and r>=.85 and g<=.35 and b<=.35 then red=true end
            end
        end
    end
    return requirement,red
end
local function evaluate(data,kindType)
    if not enabled() or not plain(data) or type(data)~="table" then return nil end
    local types=Enum and Enum.TooltipDataType
    local t=field(data,"type")
    if not types or t~=kindType or (t~=types.Object and t~=types.MinimapMouseover) then return nil end
    local lines=field(data,"lines")
    if type(lines)~="table" or #lines<1 or #lines>24 then return nil end
    -- A minimap hover can include more than one object. Never put one
    -- object's status beside another overlapping anonymous native dot.
    if t==types.MinimapMouseover and #lines~=1 then return nil end
    local name=text(field(field(lines,1),"leftText"))
    if not name then return nil end
    local tracking=activeTracking()
    local record=currentBuild() and nodes[name] or nil
    local found
    for kind=1,2 do
        if tracking[kind] and (not record or record.kind==kind) then
            local s=skill(kind)
            if s then
                local native,red,conflict=nativeRequirement(lines,s.name)
                if conflict then return nil end
                local need=native or record and record.need
                if need then
                    if found then return nil end
                    found={name=name,skill=s,kind=kind,need=need,native=native,red=red,
                        modeled=record~=nil and (not native or native==record.need)}
                end
            end
        end
    end
    if not found then return nil end
    local f=found
    local s=f.skill
    local boundaryConflict=s.parentEffective~=nil and
        ((s.effective>=f.need)~=(s.parentEffective>=f.need))
    if f.red then f.tier="red";f.estimated=false
    elseif boundaryConflict then
        -- Client data proves the child is the skill-up source, not
        -- which conflicting effective value the server uses for locks.
        -- Only an explicit native red requirement resolves that case.
        return nil
    elseif f.native and s.effective<f.need then f.tier="red";f.estimated=false
    elseif not f.modeled then
        -- Native threshold without a matching current-build color model:
        -- exact minimum/skill cap only; do not guess a skill-up tier.
        if s.rank>=s.cap and f.native and s.effective>=f.need then f.tier="gray";f.estimated=false
        else return nil end
    elseif s.effective<f.need then
        -- The public table indicates too low, not a guarantee against
        -- specialized tool exceptions. Mark as an estimate unless native.
        f.tier="red";f.estimated=not f.native
    elseif s.rank>=s.cap then f.tier="gray";f.estimated=false
    else
        local base=f.need==1 and 0 or f.need
        local rank=s.rank
        if rank>=base+100 then f.tier="gray"
        elseif rank>=base+65 then f.tier="green"
        elseif rank>=base+25 then f.tier="yellow"
        else f.tier="orange" end
        f.estimated=true
    end
    if f.tier=="red" and f.native and not f.red and s.effective>=f.need then return nil end
    return f
end

local widget,activeType
local function hide()
    activeType=nil
    if widget then widget:Hide() end
end
local function ensureWidget()
    if widget then return widget end
    if not CreateFrame or not UIParent then return nil end
    widget=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    widget:SetFrameStrata("TOOLTIP")
    widget:EnableMouse(false)
    widget:SetSize(182,38)
    widget.fill=widget:CreateTexture(nil,"BACKGROUND")
    widget.fill:SetAllPoints(widget)
    widget.fill:SetColorTexture(.06,.06,.05,.94)
    widget.icon=widget:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    widget.icon:SetPoint("LEFT",widget,"LEFT",4,0)
    widget.icon:SetSize(23,25)
    widget.icon:SetJustifyH("CENTER")
    widget.caption=widget:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    widget.caption:SetPoint("TOPLEFT",widget,"TOPLEFT",30,-4)
    widget.caption:SetWidth(148)
    widget.caption:SetJustifyH("LEFT")
    widget.details=widget:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    widget.details:SetPoint("TOPLEFT",widget,"TOPLEFT",30,-18)
    widget.details:SetWidth(148)
    widget.details:SetJustifyH("LEFT")
    widget:Hide()
    return widget
end
local function paint(data,kindType)
    local types=Enum and Enum.TooltipDataType
    local mini=types and kindType==types.MinimapMouseover
    -- A chip follows the physical hover only if the game supplied a
    -- readable, unique native tracking tooltip. No synthetic position.
    if mini and not (Minimap and read(Minimap.IsMouseOver,Minimap)==true
        and read(Minimap.IsVisible,Minimap)==true) then hide();return end
    local f=evaluate(data,kindType)
    if not f then hide();return end
    local b=ensureWidget()
    if not b then return end
    local c=colors[f.tier]
    b.icon:SetText(c[4]);b.icon:SetTextColor(c[1],c[2],c[3],1)
    b.caption:SetText(c[5]..(f.estimated and " (est.)" or ""))
    b.caption:SetTextColor(c[1],c[2],c[3],1)
    if f.tier=="gray" and f.skill.rank>=f.skill.cap then b.caption:SetText("Profession cap reached") end
    local bonus=f.skill.effective-f.skill.rank
    b.details:SetText(bonus~=0 and ("%d (%+d) skill · Req %d"):format(f.skill.rank,bonus,f.need)
        or ("%d/%d skill · Req %d"):format(f.skill.rank,f.skill.cap,f.need))
    b:ClearAllPoints()
    if mini then
        local x,y=read(GetCursorPosition)
        local scale=read(UIParent.GetEffectiveScale,UIParent)
        if type(x)~="number" or type(y)~="number" or type(scale)~="number" or scale<=0
            or x~=x or y~=y or x<0 or y<0 then hide();return end
        -- Compact arrow is adjacent to the real pointer. The node's
        -- coordinates are not provided by Blizzard, so do not cache it.
        b:SetSize(25,25)
        b.caption:Hide();b.details:Hide()
        b.icon:ClearAllPoints();b.icon:SetPoint("CENTER",b,"CENTER",0,0)
        b:SetPoint("RIGHT",UIParent,"BOTTOMLEFT",x/scale-8,y/scale)
    else
        b:SetSize(182,38);b.caption:Show();b.details:Show()
        b.icon:ClearAllPoints();b.icon:SetPoint("LEFT",b,"LEFT",4,0)
        b:SetPoint("TOPLEFT",GameTooltip,"BOTTOMLEFT",0,-2)
    end
    activeType=kindType
    b:Show()
end
local function onTooltip(tooltip,data)
    if tooltip~=GameTooltip then return end
    if not enabled() or not plain(data) then hide();return end
    local t=field(data,"type")
    local types=Enum and Enum.TooltipDataType
    if not types or (t~=types.Object and t~=types.MinimapMouseover) then hide();return end
    paint(data,t)
end
local attached=false
function AT.RefreshGatherLevel()
    hide()
    if attached or not (enabled() and GameTooltip and TooltipDataProcessor
        and type(TooltipDataProcessor.AddTooltipPostCall)=="function"
        and Enum and Enum.TooltipDataType) then return end
    local types=Enum.TooltipDataType
    -- AllTypes handles immediate invalidation when the tooltip changes to
    -- an item/player etc. No scanning the world or minimap.
    local all=TooltipDataProcessor.AllTypes
    if all~=nil then
        local ok=pcall(TooltipDataProcessor.AddTooltipPostCall,all,onTooltip)
        if not ok then return end
    else
        if not integer(types.Object,0,128) then return end
        if not pcall(TooltipDataProcessor.AddTooltipPostCall,types.Object,onTooltip) then return end
        if integer(types.MinimapMouseover,0,128) then
            pcall(TooltipDataProcessor.AddTooltipPostCall,types.MinimapMouseover,onTooltip)
        end
    end
    attached=true
    if GameTooltip.HookScript then
        GameTooltip:HookScript("OnHide",hide)
        pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipCleared",hide)
    end
    if Minimap and Minimap.HookScript then Minimap:HookScript("OnLeave",hide) end
    local b=ensureWidget()
    if b then
        local elapsed=0
        b:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed<.15 then return end
            elapsed=0
            if not (enabled() and activeType and read(GameTooltip.IsShown,GameTooltip)==true) then hide();return end
            local data=read(GameTooltip.GetTooltipData,GameTooltip)
            if not data then hide();return end
            paint(data,activeType)
        end)
    end
end
if CreateFrame then
    local events=CreateFrame("Frame")
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","SKILL_LINES_CHANGED","MINIMAP_UPDATE_TRACKING"}) do
        pcall(events.RegisterEvent,events,event)
    end
    events:SetScript("OnEvent",function()
        AT.RefreshGatherLevel()
    end)
end
