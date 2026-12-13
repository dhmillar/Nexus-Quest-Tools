local _,AT=...
local floor,min,max=math.floor,math.min,math.max
local ink,gold,muted={.94,.91,.84,1},{1,.80,.49,1},{.70,.67,.61,1}
local cold={.64,.65,.67,1}
local tone={
    completed={"Completed",cold},
    in_progress={"In progress",{.40,.82,.92,1}},
    failed={"Failed",{.96,.53,.45,1}},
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
local function readTree(data,selected)
    local result={rows={},index={},related={},current=nil,tail=false}
    if not data then return result end
    local nodes={}
    for _,node in ipairs(tab(data.nodes) or {}) do
        if tab(node) and idOf(node.id) and not nodes[node.id] then
            local state=s(node.status,"unknown")
            nodes[node.id]={id=node.id,title=s(node.title,("Quest #%d"):format(node.id)),
                observedBuild=idOf(node.observedBuild),zoneLabel=s(node.zoneLabel,"Unknown area"),state=tone[state] and state or "unknown",incoming={},after={}}
        end
    end
    local dedup,joinCount={},0
    for _,e in ipairs(tab(data.edges) or {}) do
        if tab(e) and idOf(e.from) and idOf(e.to) and e.from~=e.to and nodes[e.from] and nodes[e.to]
            and edgeTone[s(e.kind,"")] then
            local group=s(e.group,nil) or (idOf(e.group) and tostring(e.group))
            local sig=e.from..":"..e.to..":"..e.kind..":"..(group or "")
            if not dedup[sig] then
                dedup[sig]=true
                local link={from=e.from,to=e.to,kind=e.kind,group=group,witnessBuild=idOf(e.witnessBuild)}
                local child,parent=nodes[e.to],nodes[e.from]
                child.incoming[#child.incoming+1]=link
                parent.after[#parent.after+1]=link
                joinCount=joinCount+1
            end
        end
    end
    for _,e in ipairs(tab(data.externalRequirements) or {}) do
        local child=tab(e) and idOf(e.to) and nodes[e.to]
        if child and idOf(e.from) and (e.kind=="hard_all" or e.kind=="hard_any") then
            child.external=child.external or {}
            child.external[#child.external+1]={from=e.from,title=s(e.title,("Quest #%d"):format(e.from)),
                kind=e.kind,group=s(e.group,nil) or idOf(e.group),status=s(e.status,"unknown")}
        end
    end
    local order,roots={},{}
    for id,node in pairs(nodes) do
        order[#order+1]=id
        if #node.incoming==0 then roots[#roots+1]=id end
        table.sort(node.after,function(a,b)
            if a.to~=b.to then return a.to<b.to end
            return a.kind<b.kind
        end)
        table.sort(node.incoming,function(a,b)
            if a.from~=b.from then return a.from<b.from end
            return a.kind<b.kind
        end)
    end
    table.sort(roots);table.sort(order)
    local pending,queue,built={},{},{}
    for id,node in pairs(nodes) do pending[id]=#node.incoming end
    for _,id in ipairs(roots) do queue[#queue+1]=id end
    local function show(id,link)
        local row=nodes[id]
        local parent=link and nodes[link.from]
        row.relation,row.depth=link,parent and parent.depth+1 or 0
        row.parents,row.last={},true
        if parent then
            for j=1,5 do row.parents[j]=parent.parents[j] end
            if parent.depth>0 and parent.depth<=5 then row.parents[parent.depth]=not parent.last end
            for _,sibling in ipairs(parent.after) do
                if sibling.to~=id and not built[sibling.to] then row.last=false;break end
            end
        end
        built[id]=true
        result.rows[#result.rows+1]=row
        result.index[id]=#result.rows
    end
    local cursor=1
    while cursor<=#queue do
        local id=queue[cursor];cursor=cursor+1
        local best
        for _,e in ipairs(nodes[id].incoming) do
            if not best or result.index[e.from]>result.index[best.from] then best=e end
        end
        show(id,best)
        for _,e in ipairs(nodes[id].after) do
            pending[e.to]=pending[e.to]-1
            if pending[e.to]==0 then queue[#queue+1]=e.to end
        end
    end
    -- Cycle/contradictory ordering: retain exact IDs and evidence references,
    -- but don't draw a directional branch or suggest a valid start path.
    for _,id in ipairs(order) do
        if not built[id] then result.cycle=true;show(id,nil) end
    end
    local current=idOf(data.currentQuestID)
    local currentNode=current and nodes[current]
    if currentNode and (currentNode.state=="in_progress" or currentNode.state=="ready") then result.current=current end
    local seen={}
    for _,row in ipairs(tab(data.related) or {}) do
        if tab(row) and idOf(row.id) and row.id~=selected and not nodes[row.id] and not seen[row.id] then
            seen[row.id]=true
            result.related[#result.related+1]={id=row.id,title=s(row.title,("Quest #%d"):format(row.id)),zoneLabel=s(row.zoneLabel,"Unknown area")}
        end
    end
    result.edgeCount=joinCount
    local coverage=tab(data.chainCoverage)
    result.tail=coverage and coverage.truncated==true or data.truncated==true or data.chainCoverage=="partial"
    result.cycle=result.cycle or data.hasCycle==true
    return result
end

local function edgeCopy(row)
    if #row.incoming==0 and not row.external then return "Earliest linked step on this path" end
    local groups,ordered={},{}
    local function add(k,label,n,outside)
        local g=groups[k]
        if not g then g={label=label,ids={}};groups[k]=g;ordered[#ordered+1]=g end
        g.ids[#g.ids+1]="#"..n..(outside and " (off path)" or "")
    end
    for _,e in ipairs(row.incoming) do
        local label=e.kind=="hard_all" and "Requires" or e.kind=="hard_any" and "Any of"
            or e.kind=="breadcrumb" and "Optional lead from" or "Recorded after"
        if e.witnessBuild and e.kind=="sequence" then label="Build "..e.witnessBuild.." after" end
        add(e.kind..":"..(e.group or e.witnessBuild or ""),label,e.from)
    end
    local separately=0
    for _,e in ipairs(row.external or {}) do
        if e.kind=="hard_any" then add("hard_any:"..tostring(e.group or ""), "Any of",e.from,true)
        else separately=separately+1 end
    end
    local out={}
    for _,g in ipairs(ordered) do out[#out+1]=g.label.." "..table.concat(g.ids,g.label=="Any of" and " OR " or ", ") end
    if separately>0 then out[#out+1]=separately==1 and "1 separate requirement off this path"
        or (separately.." separate requirements off this path") end
    return table.concat(out,"  /  ")
end

local function externalCopy(row)
    if not row.external then return "" end
    local lines={}
    for i,e in ipairs(row.external) do
        if i>10 then lines[#lines+1]=("…and %d more."):format(#row.external-i+1);break end
        local status=tone[e.status] and (" · "..tone[e.status][1]) or ""
        lines[#lines+1]=("%s: %s (#%d)%s"):format(e.kind=="hard_any" and "Alternative prerequisite"
            or "Required separately",e.title,e.from,status)
    end
    return "\n\nPrerequisites outside this displayed path:\n"..table.concat(lines,"\n")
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
    pane.leftTabs,pane.leftMode,pane.mapCamera=tabs,"search",{zoom=1,x=.5,y=.5}
    local title=font(pane,"Quest Search",gold,"GameFontNormalLarge")
    local subtitle=font(pane,"Search the quest catalog and follow the recorded path through any selected quest.",muted)
    local searchTab=command(tabs,"Search",function() pane:ShowLeftTab("search") end)
    local mapTab=command(tabs,"Map",function() pane:ShowLeftTab("map") end)
    searchTab.rule=fill(searchTab,"ARTWORK",gold);mapTab.rule=fill(mapTab,"ARTWORK",gold)
    pane.searchTab,pane.mapTab,pane.browseResults=searchTab,mapTab,searchTab
    searchTab:SetScript("OnEnter",function(self) tip(self,"Quest catalog","Search by name or exact quest ID. Filter results by zone.") end)
    searchTab:SetScript("OnLeave",hideTip)
    mapTab:SetScript("OnEnter",function(self) tip(self,"Quest giver map","Preview the selected quest’s verified giver. Pin only if you choose.") end)
    mapTab:SetScript("OnLeave",hideTip)
    local search=field(bar,120);pane.search=search
    local searchHint=font(bar,"Search by name or #quest ID",muted)
    local zoneButton=command(bar,"All zones",function() pane:ToggleZones() end);pane.zoneButton=zoneButton
    zoneButton:SetScript("OnEnter",function(self) tip(self,pane.zoneLabel or "All zones","Filter search results only. The selected path still includes linked steps from other zones.") end)
    zoneButton:SetScript("OnLeave",hideTip)
    local resultsTitle=font(left,"QUEST CATALOG",gold)
    local resultTally=font(left,"",muted)
    local resultEmpty=font(left,"",muted);resultEmpty:SetWordWrap(true);if resultEmpty.SetMaxLines then resultEmpty:SetMaxLines(3) end
    local previous=command(left,"Prev",function() pane:StepResults(-1) end)
    local nextPage=command(left,"Next",function() pane:StepResults(1) end)
    pane.resultPrev,pane.resultNext=previous,nextPage
    local resultsNav=font(left,"",muted);resultsNav:SetJustifyH("CENTER")
    local rows,branches,zoneRows={},{},{}
    pane.resultRows,pane.branchRows,pane.zoneRows=rows,branches,zoneRows
    local chainKicker=font(right,"SELECTED QUEST PATH",gold)
    local chainTitle=font(right,"Select a quest",ink,"GameFontNormalLarge")
    local chainMeta=font(right,"",muted)
    local chainLegend=font(right,"",muted)
    local chainStartLabel=font(right,"",muted);pane.chainStartLabel=chainStartLabel
    local chainEmpty=font(right,"",muted);chainEmpty:SetWordWrap(true);if chainEmpty.SetMaxLines then chainEmpty:SetMaxLines(3) end
    local chainStatus=font(right,"",muted);chainStatus:SetJustifyH("CENTER")
    local chainPrev=command(right,"Prev",function() pane:StepTree(-1) end)
    local chainNext=command(right,"Next",function() pane:StepTree(1) end)
    local jumpStart=command(right,"Start",function() pane.treeOffset=0;pane:PaintTree() end)
    local jumpMatch=command(right,"Match",function() pane:JumpTo(pane.selected) end)
    local jumpCurrent=command(right,"Current",function() pane:JumpTo(pane.tree and pane.tree.current) end)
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
    local chartPrev=command(giverView,"<",function() pane:MoveGiverChart(-1) end)
    local chartNext=command(giverView,">",function() pane:MoveGiverChart(1) end)
    local giverPrev=command(giverView,"<",function() pane:MoveGiverChoice(-1) end)
    local giverNext=command(giverView,">",function() pane:MoveGiverChoice(1) end)
    local pin=command(giverView,"Pin quest giver",function(self)
        if not (absolute(self) and pane:IsShown() and pane.giverQuest==pane.selected and pane.giverChoice) then return end
        local outcome,confirmation=invoke(AT.PinLevelGuideQuestSearchGiver,pane.selected,pane.giverChoice,
            pane.owner,pane.character,pane.giverConfirm)
        pane.giverOutcome,pane.giverConfirm=outcome or "unavailable",confirmation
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
        object="Starts at a world object, not an NPC.", faction="No recorded giver for your faction.",
        chart="No verified giver map or floor.", missing="No verified NPC location.",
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
            g.source=="current" and "Confirmed on the game's offer map." or "Recorded starter location; availability may vary.")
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
        local reveal=idOf(art) and AT.LevelGuideMapReveal and AT.LevelGuideMapReveal[art]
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
        f.glow,f.ring={},{}
        -- Geometry, not a blinking animation. The gold ring remains the
        -- same physical UI size at every map zoom level.
        for i=1,24 do
            local theta=2*math.pi*(i-1)/24
            local x,y=11*math.cos(theta),11*math.sin(theta)
            local haze=f:CreateTexture(nil,"ARTWORK",nil,1)
            haze:SetPoint("CENTER",f,"CENTER",x,y);haze:SetSize(5,5);f.glow[i]=haze
            local core=f:CreateTexture(nil,"ARTWORK",nil,2)
            core:SetPoint("CENTER",f,"CENTER",x,y);core:SetSize(2.95,2.95);f.ring[i]=core
        end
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
        for i,g in ipairs(active.options) do
            local x,y=x0+g.x*w,y0+g.y*h
            local size=28
            if x>=size*.5 and y>=size*.5 and x<=cw-size*.5 and y<=ch-size*.5 then
                local f=markerPool[i]
                if not f then f=newGiverMarker();markerPool[i]=f end
                local picked=g==choice
                f.choice=g
                f.glowAlpha=picked and .34 or .23
                for j=1,#f.glow do
                    f.glow[j]:SetColorTexture(1, .61, .11, f.glowAlpha)
                    f.ring[j]:SetColorTexture(1, picked and .88 or .76, picked and .39 or .24, picked and 1 or .88)
                end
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
    function pane:LoadGiver()
        if self.giverQuest~=self.selected then
            self:StopMapDrag()
            self.giverOutcome=nil;self.giverConfirm=nil;self.mapCamera={zoom=1,x=.5,y=.5}
        end
        local prior=self.giverQuest==self.selected and self.giverChoice
        local shown=self.giverQuest==self.selected and self.giverCharts and self.giverCharts[self.giverChart]
        self.giverQuest=self.selected
        local data=self.selected and tab(invoke(AT.GetLevelGuideQuestSearchGivers,self.selected))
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
        if #groups==0 and data and idOf(data.previewMap) and s(data.previewName) then
            groups[1]={map=data.previewMap,name=data.previewName,options={},index=1}
        end
        local active=byMap[chosen and chosen.map or shown and shown.map or data and data.previewMap or 0] or groups[1]
        self.giverCharts,self.giverChart,self.giverData=groups,active and active.index or nil,data
        self.giverChoice=chosen or active and data and #data.options==1 and active.options[1] or nil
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
            or active and "Map artwork unavailable" or "No verified zone chart.")
        mapEmpty:SetShown(not self.giverGeometry)
        mapArtStatus:SetText(src and (src.reveal and "Exploration detail included" or "Base map · full detail unavailable") or "")
        mapArtStatus:SetShown(src~=nil)
    end
    function pane:PaintGiver()
        if not self.giverW then return end
        local groups,data=self.giverCharts or {},self.giverData
        local active=groups[self.giverChart or 0]
        local map,choice=active and active.map,self.giverChoice
        local w,h=self.giverW,self.giverH
        local art=map and C_Map and idOf(invoke(C_Map.GetMapArtID,map)) or nil
        if map~=self.giverMap or art~=self.giverArtID then
            self:StopMapDrag()
            self.mapCamera={zoom=1,x=.5,y=.5}
            self.giverMap,self.giverArtID,self.giverArt=map,art,mapArt(map,art)
        elseif map and not self.giverArt then self.giverArt=mapArt(map,art) end
        chartLabel:SetText(active and (#groups>1 and ("%s  (%d/%d)"):format(active.name,active.index,#groups)
            or active.name) or self.selected and "No chart available" or "Select a quest")
        chartPrev:SetShown(#groups>1);chartNext:SetShown(#groups>1)
        self:PaintGiverMap()
        local options=active and active.options or {}
        local many=#options>1 or #options==1 and data and #data.options>1
        giverPrev:SetShown(many);giverNext:SetShown(many)
        location:SetWidth(many and w-67 or w-14)
        location:SetText(choice and choice.name or (#options>0 and ("Choose a giver (%d)"):format(#options)
            or self.selected and (giverWhy[data and data.reason] or giverWhy.missing) or "Select a quest"))
        local block,old
        if choice then block,old=invoke(AT.GetLevelGuideQuestSearchPinBlock,choice.map) end
        local confirm=self.giverConfirm
        if confirm and not (old and confirm.old and confirm.old.kind==old.kind and confirm.old.map==old.map
            and confirm.old.x==old.x and confirm.old.y==old.y and rawequal(confirm.old.owner,old.owner)) then
            confirm=nil;self.giverConfirm=nil
        end
        local outcome=self.giverOutcome
        if outcome=="pinned" and not invoke(AT.IsLevelGuideQuestSearchGiverPinned,self.selected,choice) then
            self.giverOutcome=nil;outcome=nil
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

    function pane:CloseZones() zoneSearch:ClearFocus();zoneMenu:Hide() end
    function pane:ShowLeftTab(mode)
        if mode~="search" and mode~="map" then return end
        local changed=self.leftMode~=mode
        self.leftMode=mode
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
            if changed then self:RefreshResults() end
        else
            search:ClearFocus()
            for _,f in ipairs(rows) do hideTip(f) end
            self:PaintGiver()
        end
    end
    function pane:ToggleZones()
        if self.leftMode~="search" then return end
        if zoneMenu:IsShown() then self:CloseZones();return end
        search:ClearFocus()
        zoneSearch:SetText("")
        self.zoneOffset=0
        zoneMenu:Show()
        self:PaintZones()
        if zoneSearch.SetFocus then zoneSearch:SetFocus() end
    end
    local function newResult()
        local f=command(left,"",function(self)
            if not (pane.leftMode=="search" and absolute(self) and pane:IsShown() and not zoneMenu:IsShown() and self.quest) then return end
            hideTip(self)
            pane:Select(self.quest)
        end)
        f.caption:SetJustifyH("LEFT")
        f.meta=font(f,"",muted)
        f.rule=fill(f,"BORDER",gold)
        f:SetScript("OnEnter",function(self)
            local q=self.quest
            if q then tip(self,q.title,q.zoneLabel.."  /  #"..q.id..witness(q)) end
        end)
        f:SetScript("OnLeave",hideTip)
        return f
    end
    local function newBranch()
        local f=command(right,"",function(self)
            if absolute(self) and pane:IsShown() and self.row and self.row.id then
                hideTip(self);pane:Select(self.row,true)
            end
        end)
        f.caption:SetJustifyH("LEFT")
        f.status=font(f,"",muted);f.status:SetJustifyH("RIGHT")
        f.detail=font(f,"",muted)
        f.posts={}
        for i=1,5 do f.posts[i]=fill(f,"ARTWORK",{.29,.27,.24,1}) end
        f.fork=fill(f,"ARTWORK",gold)
        f.stem=fill(f,"ARTWORK",gold)
        f.dot=fill(f,"ARTWORK",gold)
        f:SetScript("OnEnter",function(self)
            local q=self.row
            if q and q.id then
                local status=q.state and tone[q.state][1] or "Related; chain link not verified"
                tip(self,q.title,("#%d  /  %s\n%s\n%s"):format(q.id,q.zoneLabel..witness(q),status,
                    q.state and edgeCopy(q)..externalCopy(q) or "Different eligibility or conflicting order. Not a verified continuation."))
            end
        end)
        f:SetScript("OnLeave",hideTip)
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
            if self.item then tip(self,self.item.label,self.item.count and (self.item.count.." cataloged quests") or nil) end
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
        local n=self.resultOffset+dir*self.resultCap
        if n<0 then n=0 elseif n>=self.resultTotal then return end
        self.resultOffset=n;self:RefreshResults()
    end
    function pane:StepTree(dir,lines)
        if not pane:IsShown() or not self.tree or (self.treeCount or 0)==0 then return end
        self.treeOffset=max(0,min(max(0,self.treeCount-self.treeCap),self.treeOffset+dir*(lines or self.treeCap)))
        self:PaintTree()
    end
    function pane:RefreshResults()
        if self.leftMode~="search" or not self.leftW or not (pane:IsShown() and absolute(pane)) then return end
        local q=trim(search:GetText() or "")
        local data,err
        if self.cachedResults and self.cachedResults.q==q and self.cachedResults.zone==self.zone
            and self.cachedResults.offset==self.resultOffset and self.cachedResults.limit==self.resultCap then data=self.cachedResults.data
        elseif type(AT.QueryLevelGuideQuestSearch)=="function" then
            data=tab(invoke(AT.QueryLevelGuideQuestSearch,q,self.zone,self.resultOffset,self.resultCap))
            if data then self.cachedResults={q=q,zone=self.zone,offset=self.resultOffset,limit=self.resultCap,data=data} end
        end
        if not data then err="Quest catalog not available yet." end
        local validTotal=data and data.total
        self.resultTotal=payload(validTotal,"number") and validTotal>=0 and validTotal<2147483648 and floor(validTotal)==validTotal and validTotal or 0
        if data and self.resultTotal>0 and self.resultOffset>=self.resultTotal then
            self.resultOffset=0;self.cachedResults=nil;self:RefreshResults();return
        end
        local picks={}
        for _,raw in ipairs(data and tab(data.rows) or {}) do
            if tab(raw) and idOf(raw.id) then
                local group=s(raw.zoneKey,nil) or (idOf(raw.zoneKey) and raw.zoneKey) or "unknown"
                picks[#picks+1]={id=raw.id,title=s(raw.title,("Quest #%d"):format(raw.id)),zoneKey=group,
                    source=s(raw.source,nil),observedBuild=idOf(raw.observedBuild),zoneLabel=s(raw.zoneLabel,"Unknown area"),level=idOf(raw.level)}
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
        resultTally:SetText(data and ("%d quests"):format(self.resultTotal) or "Waiting")
        if data and idOf(data.catalogCount) then subtitle:SetText(("Search %s cataloged quests. Follow the recorded path through a selected quest."):format(data.catalogCount))
        else subtitle:SetText("Search the quest catalog and follow the recorded path through any selected quest.") end
        resultEmpty:SetText(err or "No quests found. Try another name, ID, or zone.")
        resultEmpty:SetShown(#picks==0)
        local priorZone
        for i=1,self.resultCap do
            local r=rows[i]
            if not r then r=newResult();rows[i]=r end
            local hit=picks[i]
            r.quest=hit;r:SetShown(hit~=nil)
            if hit then
                local width,h=self.leftW-18,40
                place(r,left,9,63+(i-1)*43,width,h)
                local selected=self.selected==hit.id
                r.bg:SetColorTexture(selected and .21 or .095,selected and .167 or .087,selected and .106 or .068,1)
                r.rule:SetShown(selected)
                place(r.rule,r,0,0,3,h)
                r.caption:SetTextColor(unpack(selected and gold or ink))
                textAt(r.caption,r,9,3,width-17,17,hit.title)
                local zoneText=priorZone~=hit.zoneKey and hit.zoneLabel.."  /  " or ""
                textAt(r.meta,r,9,21,width-17,15,zoneText.."#"..hit.id..(hit.level and ("  /  Lv %d"):format(hit.level) or "")..(hit.observedBuild and "  /  Older" or ""))
                priorZone=hit.zoneKey
            end
        end
        for i=self.resultCap+1,#rows do rows[i].quest=nil;rows[i]:Hide() end
        resultsNav:SetText(#picks>0 and ("%d–%d of %d"):format(self.resultOffset+1,self.resultOffset+#picks,self.resultTotal) or "0 results")
        available(previous,self.resultOffset>0);available(nextPage,self.resultOffset+self.resultCap<self.resultTotal)
        if zoneMenu:IsShown() then self:PaintZones() end
    end
    function pane:Select(quest,branch)
        if not pane:IsShown() or not idOf(quest.id) then return end
        self.giverConfirm=nil
        self.selected,self.selectedRow=quest.id,quest
        if not branch then self.treeOffset=0 end
        self:RefreshTree(true)
        -- Catalog selection previews the map. Choosing a different path
        -- row changes the selected quest without closing a user's Search.
        if not branch then self:ShowLeftTab("map") else self:RefreshResults() end
    end
    function pane:JumpTo(id)
        local found=id and self.tree and self.tree.index[id]
        if not found or not pane:IsShown() then return end
        self.treeOffset=max(0,min(max(0,self.treeCount-self.treeCap),found-1-floor(self.treeCap/2)))
        self:PaintTree()
    end
    function pane:RefreshTree(focusMatch,keepScroll)
        if not self.rightW or not pane:IsShown() then return end
        local provider=AT.GetLevelGuideQuestSearchPath or AT.GetLevelGuideQuestSearchChain
        if self.tree and self.treeQuest==self.selected and self.treeRevision==self.progressRevision
            and self.chainProvider==provider and not focusMatch then return end
        local snapshot=self.selected and invoke(AT.GetLevelGuideQuestSearchSnapshot)
        local data=self.selected and tab(invoke(provider,self.selected,snapshot))
        self.treeQuest,self.treeRevision,self.chainProvider=self.selected,self.progressRevision,provider
        self.tree=readTree(data,self.selected)
        self:LoadGiver()
        if self.selected and #self.tree.rows==0 and self.selectedRow then
            local row=self.selectedRow
            self.tree.rows[1]={id=row.id,title=row.title,zoneLabel=row.zoneLabel,state="unknown",incoming={},depth=0,parents={}}
            self.tree.index[row.id]=1
        end
        local count=#self.tree.rows+#self.tree.related+(#self.tree.related>0 and 1 or 0)
        self.treeCount=count
        self.treeOffset=max(0,min(self.treeOffset,max(0,count-self.treeCap)))
        if focusMatch and self.selected and not keepScroll then self:JumpTo(self.selected) else self:PaintTree() end
    end
    function pane:PaintTree()
        local tree,detail=self.tree,self.selectedRow
        if not tree or not self.rightW then return end
        local rows,extra=tree.rows,tree.related
        local width=self.rightW
        local current=tree.current and tree.rows[tree.index[tree.current]]
        local focus=detail and tree.index[detail.id] and rows[tree.index[detail.id]]
        clipped(chainTitle,focus and focus.title or detail and detail.title or "Select a quest",width-22)
        local count=#rows
        local visibleStatus
        if current then visibleStatus=("Current: #%d %s"):format(current.id,current.title)
        elseif detail then
            local held=0
            for _,row in ipairs(rows) do if row.state=="ready" or row.state=="in_progress" then held=held+1 end end
            visibleStatus=held==0 and "No current step verified" or (held.." in log; no single current step verified")
        end
        local coverage=not detail and "Choose a quest in the Search tab."
            or (tree.edgeCount or 0)>0 and ("%d quests on this path  /  %d recorded links"):format(count,tree.edgeCount)
            or detail.source=="internal" and "Internal catalog entry. Not a playable quest recommendation."
            or "No verified chain links for this quest."
        if tree.cycle then coverage=coverage.."  /  Order conflict" elseif tree.tail then coverage=coverage.."  /  Partial evidence" end
        clipped(chainMeta,coverage,width-22)
        local roots,first=0
        if (tree.edgeCount or 0)>0 and not tree.cycle then
            for _,row in ipairs(rows) do
                if #(row.incoming or {})==0 then roots=roots+1;first=first or row end
            end
        end
        local lead=roots==1 and ("First known: #%d %s"):format(first.id,first.title)
            or roots>1 and ("%d recorded starting branches"):format(roots)
            or "Select any step to preview its giver map."
        clipped(chainStartLabel,lead,width-22)
        clipped(chainLegend,visibleStatus or "A name match is not proof of a prerequisite.",width-22)
        chainLegend:SetTextColor(unpack(current and tone[current.state][2] or muted))
        chainEmpty:SetText("Pick a result to see the recorded steps leading to and continuing from that quest.")
        chainEmpty:SetShown(not detail)
        jumpStart:SetShown(detail~=nil);jumpMatch:SetShown(detail~=nil);jumpCurrent:SetShown(current~=nil)
        local visibleCount=self.treeCount or 0
        self.treeOffset=max(0,min(self.treeOffset,max(0,visibleCount-self.treeCap)))
        if self.leftMode=="map" then self:PaintGiver() end
        local scrollLimit=max(0,visibleCount-self.treeCap)
        self.settingTreeScroll=true
        treeScroll:SetMinMaxValues(0,max(1,scrollLimit))
        treeScroll:SetValue(scrollLimit-self.treeOffset);treeScroll:SetShown(scrollLimit>0)
        self.settingTreeScroll=nil
        for i=1,self.treeCap do
            local f=branches[i]
            if not f then f=newBranch();branches[i]=f end
            local index=i+self.treeOffset
            local relatedIndex=index-count-1
            local section=(#extra>0 and index==count+1)
            local row=rows[index] or extra[relatedIndex]
            f.row=row;f:SetShown(row~=nil or section)
            if row then f:Enable() else f:Disable() end
            if row or section then
                local y=140+(i-1)*47
                local indent=row and min(row.depth or 0,5) or 0
                local spacer=indent*12
                local paintW=width-(scrollLimit>0 and 33 or 22)
                -- Keep the entire indentation lane per card, so continued
                -- sibling posts and edge angles never extend beyond hit rects.
                place(f,right,11,y,paintW,44)
                local state=row and row.state and tone[row.state]
                local selected=row and self.selected==row.id
                local live=row and tree.current==row.id
                f.bg:SetColorTexture(section and .085 or selected and .21 or .083,section and .075 or selected and .164 or .077,
                    section and .061 or selected and .103 or .065,1)
                local textColor=state and state[2] or muted
                f.caption:SetTextColor(unpack(textColor))
                local status=live and "Current" or state and state[1] or ""
                f.status:SetText(status)
                local measured=invoke(f.status.GetUnboundedStringWidth,f.status)
                local statusW=min(floor(paintW*.49),max(88,payload(measured,"number") and measured>0
                    and math.ceil(measured)+4 or 147))
                textAt(f.status,f,paintW-statusW-7,4,statusW,16)
                f.status:SetTextColor(unpack(textColor))
                local textX=19+spacer
                local titleW=paintW-textX-(status~="" and statusW+13 or 10)
                textAt(f.caption,f,textX,4,titleW,17,section and "RELATED ONLY  •  NOT REQUIRED" or row.title)
                local link=row and row.state and (tree.edgeCount or 0)>0 and edgeCopy(row)
                local key=row and ("#%d · %s"):format(row.id,row.zoneLabel) or ""
                if link then key=key.."  /  "..link end
                if row then key=key..witness(row) end
                if live then key=state[1].."  /  "..key end
                textAt(f.detail,f,textX,23,paintW-textX-7,16,key)
                for p,post in ipairs(f.posts) do
                    local show=row and row.parents and row.parents[p] and p<=indent
                    post:SetShown(not not show)
                    if show then place(post,f,8+(p-1)*12,0,1,44) end
                end
                local linkColor=row and row.relation and edgeTone[row.relation.kind]
                local nested=linkColor~=nil and indent>0
                f.fork:SetShown(nested);f.stem:SetShown(nested);f.dot:SetShown(row~=nil)
                if nested then
                    f.fork:SetColorTexture(unpack(linkColor));f.stem:SetColorTexture(unpack(linkColor))
                    place(f.fork,f,8+(indent-1)*12,12,12,1)
                    place(f.stem,f,8+(indent-1)*12,0,1,row.last and 13 or 44)
                end
                if row then
                    f.dot:SetColorTexture(unpack(textColor))
                    place(f.dot,f,8+spacer,9,6,6)
                end
            end
        end
        for i=self.treeCap+1,#branches do branches[i].row=nil;branches[i]:Hide() end
        chainStatus:SetText(visibleCount>0 and ("%d–%d of %d rows"):format(self.treeOffset+1,min(self.treeOffset+self.treeCap,visibleCount),visibleCount)
            or "Select a quest")
        available(chainPrev,self.treeOffset>0);available(chainNext,self.treeOffset+self.treeCap<visibleCount)
    end

    function pane:InvalidateProgress()
        self.progressRevision=(self.progressRevision or 0)+1
    end
    pane:SetScript("OnShow",function() pane:InvalidateProgress() end)
    function pane:Refresh(owner,character)
        if self.owner~=owner or self.character~=character then
            self.owner,self.character=owner,character
            self.selected,self.selectedRow,self.tree,self.cachedResults=nil,nil,nil,nil
            self.zone,self.resultOffset,self.treeOffset,self.zoneOffset="all",0,0,0
            self.giverQuest,self.giverChoice,self.giverMap,self.giverArt,self.giverOutcome,self.giverConfirm=nil,nil,nil,nil,nil,nil
            self.giverArtID,self.giverCharts,self.giverChart,self.giverData=nil,nil,nil,nil
            self.mapCamera={zoom=1,x=.5,y=.5}
            -- Identity changes discard cached marker bindings even when the
            -- map tab won't repaint until the new character asks for it.
            drawChart()
            pin:Hide();cancelPin:Hide()
            self:ShowLeftTab("search")
            self.rebinding=true;search:SetText("");self.rebinding=nil
        end
        self:RefreshResults();self:RefreshTree(false)
    end
    function pane:Layout(w,h)
        local pad,header,gap=17,94,12
        local pw,ph=floor(w-pad*2),floor(h-header-14)
        if pw<500 or ph<205 then return end
        local mapW=floor(pw*(pw>=1000 and .545 or .49))
        local rightW=pw-mapW-gap
        local listW=mapW
        local sheetTop=77
        local innerH=ph-sheetTop
        local listH=innerH
        self.leftW,self.rightW=listW,rightW
        place(pane,host,pad,header,pw,ph)
        textAt(title,pane,0,0,pw,22)
        textAt(subtitle,pane,0,23,pw,17)
        place(tabs,pane,0,47,mapW,29)
        place(tabs.rule,tabs,0,28,mapW,1)
        for index,f in ipairs({searchTab,mapTab}) do
            local tabW=floor((mapW-11)/2)
            place(f,tabs,4+(index-1)*(tabW+3),3,tabW,24)
            place(f.rule,f,0,22,tabW,2)
        end
        place(left,pane,0,sheetTop,listW,listH)
        place(bar,left,9,29,listW-18,29)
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
        place(giverPrev,giverView,mapW-51,innerH-43,20,17);place(giverNext,giverView,mapW-28,innerH-43,21,17)
        place(pin,giverView,6,innerH-23,mapW-12,19)
        place(cancelPin,giverView,mapW-69,innerH-23,63,19)
        place(left.rule,left,0,0,listW,1);place(right.rule,right,0,0,rightW,1)
        textAt(resultsTitle,left,10,7,listW-130,17)
        textAt(resultTally,left,listW-99,7,89,17);resultTally:SetJustifyH("RIGHT")
        textAt(resultEmpty,left,10,69,listW-19,55)
        local footer=innerH-30
        local listFooter=listH-30
        place(previous,left,9,listFooter,43,22);place(nextPage,left,listW-52,listFooter,43,22)
        textAt(resultsNav,left,56,listFooter+3,listW-112,16)
        textAt(chainKicker,right,11,7,rightW-22,16)
        textAt(chainTitle,right,11,27,rightW-22,25)
        textAt(chainMeta,right,11,54,rightW-22,18)
        textAt(chainStartLabel,right,11,73,rightW-22,18)
        textAt(chainLegend,right,11,92,rightW-22,18)
        place(jumpStart,right,11,115,63,20)
        place(jumpMatch,right,79,115,64,20)
        place(jumpCurrent,right,148,115,75,20)
        textAt(chainEmpty,right,11,142,rightW-22,54)
        place(chainPrev,right,11,footer,43,22);place(chainNext,right,rightW-54,footer,43,22)
        textAt(chainStatus,right,58,footer+3,rightW-116,16)
        place(treeScroll,right,rightW-18,140,10,max(18,footer-143))
        self.resultCap=max(1,min(32,floor((listH-96)/43)))
        self.treeCap=max(1,min(30,floor((innerH-170)/47)))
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
        -- Resizing never changes the search or the selected character state.
        if self:IsShown() then self:RefreshResults();self:PaintTree() end
    end
    search:SetScript("OnTextChanged",function(self)
        searchHint:SetShown(self:GetText()=="" and not (self.HasFocus and self:HasFocus()))
        if pane.rebinding or pane.leftMode~="search" then return end
        pane.resultOffset=0
        pane:RefreshResults()
    end)
    search:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        local first=pane.resultRows[1]
        if pane.leftMode=="search" and pane:IsShown() and first and absolute(first) and first.quest then pane:Select(first.quest) end
    end)
    search:SetScript("OnEditFocusGained",function() searchHint:Hide() end)
    search:SetScript("OnEscapePressed",function(self)
        self:ClearFocus()
    end)
    search:SetScript("OnEditFocusLost",function() searchHint:SetShown(search:GetText()=="") end)
    zoneSearch:SetScript("OnTextChanged",function()
        if not zoneMenu:IsShown() then return end
        pane.zoneOffset=0;pane:PaintZones()
    end)
    zoneSearch:SetScript("OnEscapePressed",function() pane:CloseZones() end)
    theme.wheel(left,function(_,d) pane:StepResults(d>0 and -1 or 1) end)
    theme.wheel(right,function(_,d) pane:StepTree(d>0 and -1 or 1,1) end)
    theme.wheel(zoneMenu,function(_,d) pane:StepZones(d>0 and -1 or 1) end)
    pane:SetScript("OnHide",function()
        search:ClearFocus()
        pane:CloseZones()
        pane.giverConfirm=nil
        pane:StopMapDrag()
        hideTip(pin);hideTip(searchTab);hideTip(mapTab)
        for _,f in ipairs(markerPool) do hideTip(f) end
        for _,pool in ipairs({rows,branches,zoneRows}) do for _,row in ipairs(pool) do hideTip(row) end end
    end)
    pane:ShowLeftTab("search")
    pane:Hide()
    return pane
end
