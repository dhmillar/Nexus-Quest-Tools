
local _,AT=...
local floor,abs=math.floor,math.abs
local Q=C_QuestLog
local world,driver,coords
local worldButtons={}
local dirty=true
local requestedLines={}
local ticker=.35
local worldTemplates={"QuestPinTemplate","QuestOfferPinTemplate","QuestBonusObjectivePinTemplate",
    "TaskPOIPinTemplate","WorldMap_WorldQuestPinTemplate"}
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function is(v,t) return plain(v) and type(v)==t end
local function num(x) return is(x,"number") and x==x and abs(x)<math.huge end
local function id(x) return num(x) and x>0 and floor(x)==x end
local function coord(x,y) return num(x) and num(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0) end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,...)
    if ok then return plain(a) and a or nil,plain(b) and b or nil,plain(c) and c or nil end
end
local function field(t,k)
    if is(t,"table") then local v=t[k];if plain(v) then return v end end
end
-- Explicit false matters for the game's quest-start/in-progress flags.
local function exact(fn,...)
    if type(fn)~="function" then return end
    local ok,a=pcall(fn,...);if ok and plain(a) then return a end
end
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.showQuestMapPins~=false
end
local function title(q)
    local label=read(Q and Q.GetTitleForQuestID,q)
    return is(label,"string") and label~="" and label or ("Quest #"..q)
end
local function startPoints(map,includeKnown)
    local points,seen={},{}
    if not id(map) then return points end
    local function eligible(q)
        return id(q) and exact(Q and Q.IsOnQuest,q)~=true and exact(Q and Q.IsQuestFlaggedCompleted,q)~=true
    end
    local function add(q,x,y,known,name)
        if not eligible(q) or not coord(x,y) or seen[q] then return end
        seen[q]=true
        points[#points+1]={kind="start",x=x,y=y,title=is(name,"string") and name~="" and name or title(q),quest=q,known=known}
    end
    local mapQuests=read(Q and Q.GetQuestsOnMap,map)
    if is(mapQuests,"table") then
        for _,p in ipairs(mapQuests) do
            if field(p,"isQuestStart")==true then add(field(p,"questID"),field(p,"x"),field(p,"y")) end
        end
    end
    local lines=C_QuestLine
    if lines then
        local t=read(GetTime)
        if not requestedLines[map] or num(t) and num(requestedLines[map]) and t-requestedLines[map]>=30 then
            requestedLines[map]=t or true
            read(lines.RequestQuestLinesForMap,map)
        end
        local available=read(lines.GetAvailableQuestLines,map)
        for _,p in ipairs(is(available,"table") and available or {}) do
            local actual=field(p,"startMapID")
            if field(p,"isQuestStart")==true and field(p,"isHidden")~=true and field(p,"inProgress")~=true
                and (not id(actual) or actual==map) then
                add(field(p,"questID"),field(p,"x"),field(p,"y"),false,field(p,"questName"))
            end
        end
    end
    if includeKnown then
        local faction=read(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
        local level=read(UnitLevel,"player")
        local _,_,race=read(UnitRace,"player")
        local catalog,allows=AT.ForeverLevelGuideQuests,AT.QuestCatalogRaceAllows
        for _,p in ipairs(AT.ObservedQuestStarts and AT.ObservedQuestStarts[map] or {}) do
            local q,x,y,access=unpack(p)
            local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[q]
            local eligibleLevel=not facts or facts[1]==0 or not id(level) or level>=facts[1]
            local row=catalog and catalog[q]
            local eligibleRace=not row or not allows or allows(row[5],race,side)
            -- These are recorded NPC/object offers, not blanket quest-giver markers.
            -- Keep the native pins authoritative. Historical locations alone
            -- cannot prove that a known follow-up is unlocked.
            if not seen[q] and eligibleLevel and eligibleRace and (access==0 or access==side)
                and exact(Q and Q.IsOnQuest,q)==false and exact(Q and Q.IsQuestFlaggedCompleted,q)==false
                and (not AT.RecordedQuestPrerequisitesMet or AT.RecordedQuestPrerequisitesMet(q,Q and Q.IsQuestFlaggedCompleted))
                then add(q,x,y,true) end
        end
    end
    return points
end

AT.GetStandaloneMapPins=function(map) return startPoints(map,true) end

local function hidePool(pool)
    for _,b in ipairs(pool) do b:Hide();b.atPin=nil end
end
local function makeButton(overlay,pool,i,mouse)
    local b=pool[i]
    if not b then
        b=CreateFrame("Frame",nil,overlay)
        b:SetSize(mouse and 18 or 14,mouse and 18 or 14)
        local base=b:CreateTexture(nil,"BACKGROUND");base:SetAllPoints();base:SetColorTexture(.1,.07,.05,.98)
        local rim=b:CreateTexture(nil,"ARTWORK")
        rim:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1);rim:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-1,1)
        b.rim=rim
        local center=b:CreateTexture(nil,"ARTWORK",nil,1)
        center:SetPoint("TOPLEFT",b,"TOPLEFT",2,-2);center:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
        center:SetColorTexture(.10,.083,.067,.98)
        b.glyph=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        b.glyph:SetPoint("CENTER",b,"CENTER",0,0)
        b:EnableMouse(mouse)
        if mouse then
            b:SetScript("OnEnter",function(self)
                local p=self.atPin
                if not p or not GameTooltip then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(p.title)
                GameTooltip:AddLine("Available quest",.87,.79,.64)
                GameTooltip:AddLine(("%.1f, %.1f"):format(p.x*100,p.y*100),.82,.85,.9)
                if p.known then
                    GameTooltip:AddLine("Recorded quest start. Eligibility may vary.",.82,.85,.9,true)
                end
                GameTooltip:Show()
            end)
            local function dismiss(self)
                if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end
            b:SetScript("OnLeave",dismiss); b:SetScript("OnHide",dismiss)
        end
        pool[i]=b
    end
    return b
end
local function put(overlay,pool,i,p,anchor,dx,dy,mouse)
    local b=makeButton(overlay,pool,i,mouse)
    local r,g,a=1,.77,.2
    b.atPin=p
    b.glyph:SetText("!");b.glyph:SetTextColor(r,g,a)
    b.rim:SetColorTexture(r*.68,g*.68,a*.68,.95)
    b:ClearAllPoints();b:SetPoint("CENTER",overlay,anchor,dx,dy);b:Show()
end
local function mapCoordinates(map)
    local view=map and map.ScrollContainer
    if not view or exact(view.IsMouseOver,view)~=true then if coords then coords:Hide() end;return end
    local x,y=read(view.GetNormalizedCursorPosition,view)
    if not coord(x,y) then if coords then coords:Hide() end;return end
    if not coords then
        coords=CreateFrame("Frame",nil,view)
        coords:SetSize(112,19);coords:EnableMouse(false)
        coords:SetPoint("BOTTOM",view,"BOTTOM",0,5)
        coords:SetFrameLevel(view:GetFrameLevel()+35)
        local b=coords:CreateTexture(nil,"BACKGROUND");b:SetAllPoints();b:SetColorTexture(.08,.056,.036,.88)
        coords.label=coords:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        coords.label:SetPoint("CENTER")
    end
    coords.label:SetText(("Cursor: %.1f, %.1f"):format(x*100,y*100))
    coords:Show()
end
local function worldMapTick()
    local map=WorldMapFrame
    if not (enabled() and map and exact(map.IsVisible,map)==true) then
        if world then world:Hide() end
        if coords then coords:Hide() end
        return
    end
    local mapID=read(map.GetMapID,map)
    local canvas=read(map.GetCanvas,map)
    local w,h=canvas and read(canvas.GetWidth,canvas),canvas and read(canvas.GetHeight,canvas)
    local stitch=OpenMapAPI
    if not (id(mapID) and canvas and num(w) and num(h) and w>0 and h>0)
        or stitch and exact(stitch.IsStitched)==true then
        if world then world:Hide() end
        if coords then coords:Hide() end
        return
    end
    mapCoordinates(map)
    local now=read(GetTime)
    local refresh=world and num(now) and num(world.atRefresh) and now-world.atRefresh>=5
    if world and not dirty and not refresh and world.mapID==mapID and world.canvas==canvas and world.w==w and world.h==h and world:IsShown() then return end
    if not world then world=CreateFrame("Frame",nil,canvas);world:EnableMouse(false) end
    world:SetParent(canvas);world:ClearAllPoints();world:SetAllPoints(canvas)
    world:SetFrameLevel(canvas:GetFrameLevel()+17)
    world.mapID,world.canvas,world.w,world.h,world.atRefresh=mapID,canvas,w,h,now
    hidePool(worldButtons)
    local native={}
    if type(map.EnumeratePinsByTemplate)=="function" then
        pcall(function()
            for _,template in ipairs(worldTemplates) do
                local iter,state,first=map:EnumeratePinsByTemplate(template)
                if type(iter)=="function" then
                    for pin in iter,state,first do
                        local q=pin and (read(pin.GetQuestID,pin) or pin.questID)
                        if id(q) and exact(pin.IsShown,pin)==true then native[q]=true end
                    end
                end
            end
        end)
    end
    local n=0
    for _,p in ipairs(AT.GetStandaloneMapPins(mapID)) do
        if not native[p.quest] then
            n=n+1;put(world,worldButtons,n,p,"TOPLEFT",p.x*w,-p.y*h,true)
        end
    end
    world:Show()
end
function AT.RefreshQuestMapPins()
    dirty=true
end
function AT.InitQuestMapPins()
    if driver or not CreateFrame then return end
    driver=CreateFrame("Frame")
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_TURNED_IN","QUEST_REMOVED","QUESTLINE_UPDATE","PLAYER_LEVEL_UP","ADDON_LOADED","TAXIMAP_OPENED"}) do
        pcall(driver.RegisterEvent,driver,e)
    end
    driver:SetScript("OnEvent",AT.RefreshQuestMapPins)
    local elapsed=0
    driver:SetScript("OnUpdate",function(_,t)
        elapsed=elapsed+t
        if elapsed<ticker then return end
        elapsed=0
        worldMapTick();dirty=false
    end)
end
