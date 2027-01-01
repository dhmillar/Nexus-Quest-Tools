-- Read-only index of the controls constructed by the main Settings window.
-- No native gameplay queries, control clicks, settings writes or OnUpdate.
local _,AT=...
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function read(f,...)
    if not plain(f) or type(f)~="function" then return end
    local ok,v=pcall(f,...)
    if ok and plain(v) then return v end
end
local function clean(s)
    if not plain(s) or type(s)~="string" then return "" end
    return s:gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("[%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
end
local function norm(s)
    return clean(s):gsub("(%l)(%u)","%1 %2"):lower():gsub("[%p%s]+"," "):match("^%s*(.-)%s*$")
end
local function tokens(s)
    local a={}
    for word in s:gmatch("%S+")do a[#a+1]=word end
    return a
end
local function finite(v) return plain(v) and type(v)=="number" and v==v and math.abs(v)<math.huge end
local function shown(o) return o and read(o.IsVisible,o)==true end
function AT.CreateSettingsSearch(window,surface,shellText,navigate)
    local self={pages={},sections={},bounds={},entries={},byControl={},results={},offset=1,selected=1,serial=0}
    local input=CreateFrame("EditBox","NQTSettingsSearchBox",window,"BackdropTemplate")
    self.input=input
    input:SetSize(245,30);input:SetPoint("TOPRIGHT",window,"TOPRIGHT",-62,-16)
    surface(input,.073,.062,.046)
    input:SetFont(STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",12,"")
    input:SetAutoFocus(false);input:SetMaxLetters(96);input:SetTextInsets(10,10,0,0)
    input:SetFrameLevel(window:GetFrameLevel()+5)
    local hint=shellText(input,"Search settings...",10,-8,14,{.68,.61,.49})
    local popup=CreateFrame("Frame",nil,window,"BackdropTemplate")
    self.popup=popup
    popup:SetPoint("TOPRIGHT",input,"BOTTOMRIGHT",0,-5);popup:SetWidth(355);popup:SetHeight(260)
    popup:SetFrameLevel(window:GetFrameLevel()+30);popup:EnableMouse(true);popup:EnableMouseWheel(true)
    surface(popup,.048,.043,.035)
    popup:SetBackdropBorderColor(.70,.53,.28,1)
    local summary=shellText(popup,"",12,-8,13,{.96,.79,.46});summary:SetWidth(331)
    local empty=shellText(popup,"No matching settings.",12,-36,14,{.81,.74,.62});empty:SetWidth(331)
    self.summary,self.empty=summary,empty
    local limit=5
    self.rows={}
    function self:AddPage(page,index,category,reveal,classIndex,className)
        self.pages[page]={page=page,index=index,category=category,reveal=reveal,classIndex=classIndex,className=className}
    end
    function self:AddSection(frame,label)
        if frame then self.sections[frame]=clean(label) end
    end
    -- Actual visual-card definitions, not inferred meanings. Settings
    -- controls are anchored to those pages at construction in local units.
    function self:AddBounds(page,label,x,y,w,h)
        if not page or not (finite(x) and finite(y) and finite(w) and finite(h)) then return end
        local list=self.bounds[page] or {};self.bounds[page]=list
        list[#list+1]={label=clean(label),x=x,y=y,w=w,h=h}
    end
    local function boundedSection(control,page)
        local list=self.bounds[page]
        if not list or not control or type(control.GetPoint)~="function" then return end
        local ok,point,relative,relativePoint,x,y=pcall(control.GetPoint,control,1)
        if not ok or point~="TOPLEFT" or relativePoint~="TOPLEFT" or not finite(x) or not finite(y)
            or not plain(relative) or not rawequal(relative or read(control.GetParent,control),page) then return end
        local best
        for _,b in ipairs(list)do
            if x>=b.x and x<=b.x+b.w and y<=b.y and y>=b.y-b.h then
                if best then return end -- overlapping/ambiguous card; don't invent a section
                best=b.label
            end
        end
        return best
    end
    local function locate(control)
        local cursor,section=control,nil
        for _=1,10 do
            if not cursor then return end
            section=section or self.sections[cursor]
            local page=self.pages[cursor]
            if page then
                if page.index==6 and not page.classIndex then return end -- tab navigation, not a setting
                return page,section or boundedSection(control,cursor)
            end
            cursor=read(cursor.GetParent,cursor)
        end
    end
    local function prepare(e)
        e.labelNorm=norm(e.title)
        e.pathNorm=norm(e.crumb)
        e.helpNorm=norm(e.help)
        e.keyNorm=norm(e.key)
        e.hay=table.concat({e.labelNorm,e.pathNorm,e.helpNorm,e.keyNorm}," ")
    end
    function self:Register(control,label,help,region,regionPosition,key)
        if not control then return end
        local page,section=locate(control)
        label=clean(label);help=clean(help)
        if not page or label=="" then return end
        local old=self.byControl[control]
        if old then
            if help~="" then old.help=help end
            if key then old.key=key end
            if region then old.region,old.regionPosition=region,regionPosition end
            -- Explicit registration (e.g. checkbox and slider labels)
            -- supersedes any tooltip-only metadata for the same control.
            if key or region then old.title=label end
            prepare(old)
            return
        end
        local breadcrumb=page.category..(page.className and "  ›  "..page.className or "")..(section and "  ›  "..section or "")
        local e={control=control,title=label,help=help,region=region,regionPosition=regionPosition,key=key,
            crumb=breadcrumb,page=page,index=#self.entries+1}
        prepare(e)
        self.entries[#self.entries+1]=e;self.byControl[control]=e
    end
    function self:AddUnavailable(page,title,help,key,section)
        local p=self.pages[page]
        if not p then return end
        local e={title=clean(title),help=clean(help),key=key,crumb=p.category..(p.className and "  ›  "..p.className or "")..(section and "  ›  "..clean(section) or ""),
            page=p,index=#self.entries+1,unavailable=true}
        prepare(e);self.entries[#self.entries+1]=e
    end
    local function match(entry,q,words)
        local points=0
        for _,word in ipairs(words) do
            if entry.labelNorm:find(word,1,true) then points=points+18
            elseif entry.keyNorm:find(word,1,true) then points=points+10
            elseif entry.pathNorm:find(word,1,true) then points=points+7
            elseif entry.helpNorm:find(word,1,true) then points=points+3
            else return end
        end
        if entry.labelNorm==q then points=points+80
        elseif entry.labelNorm:find(q,1,true)==1 then points=points+35
        elseif entry.labelNorm:find(q,1,true) then points=points+22 end
        if entry.pathNorm:find(q,1,true) then points=points+12 end
        if entry.unavailable then points=points-1 end
        return points
    end
    function self:ClearHighlight()
        self.serial=self.serial+1
        if self.highlight then self.highlight:Hide() end
        self.highlighted=nil
    end
    local function highlight(entry)
        if not self.highlight then
            self.highlight=CreateFrame("Frame",nil,window,"BackdropTemplate")
            self.highlight:EnableMouse(false)
            surface(self.highlight,.93,.68,.20)
            self.highlight:SetBackdropColor(.95,.68,.15,.13)
            self.highlight:SetBackdropBorderColor(1,.76,.25,1)
        end
        local h=self.highlight
        h:SetParent(entry.control);h:SetFrameLevel(entry.control:GetFrameLevel()+8)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT",entry.regionPosition=="above" and entry.region or entry.control,"TOPLEFT",-4,4)
        h:SetPoint("BOTTOMRIGHT",entry.regionPosition=="right" and entry.region or entry.control,"BOTTOMRIGHT",4,-4)
        h:Show();self.highlighted=entry
    end
    function self:Clear()
        self:ClearHighlight()
        self.clearing=true;input:SetText("");input:ClearFocus();self.clearing=false
        self.results={};self.offset=1;self.selected=1;hint:Show();popup:Hide()
    end
    function self:Resize()
        local e=self.highlighted
        if e and window:IsShown() and shown(e.control) then
            e.page.reveal(e.control,e.region,e.regionPosition)
        end
    end
    function self:Navigation()
        if self.jumping then return end
        self:ClearHighlight();popup:Hide()
    end
    function self:Jump(entry)
        if not entry or entry.unavailable or not entry.control or not window:IsShown() then return end
        self:ClearHighlight();local ticket=self.serial
        self.jumping=true
        local ok=pcall(navigate,entry.page.index,entry.page.classIndex)
        self.jumping=false;popup:Hide();input:ClearFocus()
        if not ok then return end
        local function reveal()
            if ticket~=self.serial or not window:IsShown() or not shown(entry.control) then return false end
            if entry.page.reveal(entry.control,entry.region,entry.regionPosition)~=true then return false end
            highlight(entry);return true
        end
        if not reveal() and C_Timer and type(C_Timer.After)=="function" then pcall(C_Timer.After,0,reveal) end
    end
    local function updateRows()
        local n=#self.results
        self.offset=math.max(1,math.min(math.max(1,n-limit+1),self.offset))
        local count=math.min(limit,n-self.offset+1)
        if count<0 then count=0 end
        if n>0 then self.selected=math.max(self.offset,math.min(self.offset+count-1,self.selected)) end
        popup:SetHeight(31+math.max(1,count)*43+6)
        summary:SetText(n==0 and "0 matches" or ("%d matching settings  •  %d–%d"):format(n,self.offset,self.offset+count-1))
        empty:SetShown(n==0)
        for i,row in ipairs(self.rows) do
            local item=self.results[self.offset+i-1]
            local replacement=item and item.entry or nil
            if row.entry~=replacement then
                if row.press~=nil then row.press=false end
                if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
            end
            row.entry=replacement
            if item then
                local e=item.entry
                row.title:SetText(e.title..(e.unavailable and " — unavailable" or ""))
                row.detail:SetText(e.crumb..(e.help~="" and "  ·  "..e.help or ""))
                row:SetBackdropColor(self.selected==self.offset+i-1 and .21 or .085,self.selected==self.offset+i-1 and .15 or .073,.052,1)
                row:SetBackdropBorderColor(self.selected==self.offset+i-1 and .72 or .31,self.selected==self.offset+i-1 and .54 or .25,.14,1)
                row:Show()
            else row:Hide() end
        end
    end
    function self:Filter()
        if self.clearing then return end
        local q=norm(input:GetText())
        hint:SetShown(q=="")
        self:ClearHighlight()
        if q=="" or not window:IsShown() then self.results={};popup:Hide();return end
        local words=tokens(q);local results={}
        for _,e in ipairs(self.entries) do
            local score=match(e,q,words)
            if score then results[#results+1]={entry=e,score=score} end
        end
        table.sort(results,function(a,b)
            if a.score~=b.score then return a.score>b.score end
            return a.entry.index<b.entry.index
        end)
        self.results=results;self.offset=1;self.selected=1
        updateRows();popup:Show()
    end
    local function move(delta)
        if not popup:IsShown() or #self.results==0 then return end
        self.selected=math.max(1,math.min(#self.results,self.selected+delta))
        if self.selected<self.offset then self.offset=self.selected
        elseif self.selected>self.offset+limit-1 then self.offset=self.selected-limit+1 end
        updateRows()
    end
    local function wheel(_,delta)
        if not finite(delta) or delta==0 then return end
        self.offset=self.offset+(delta>0 and -1 or 1)
        updateRows()
    end
    popup:SetScript("OnMouseWheel",wheel)
    for i=1,limit do
        local row=CreateFrame("Button",nil,popup,"BackdropTemplate")
        row:SetSize(337,39);row:SetPoint("TOPLEFT",popup,"TOPLEFT",9,-30-(i-1)*43)
        surface(row,.085,.073,.052)
        row.title=shellText(row,"",9,-4,15);row.title:SetWidth(317);row.title:SetWordWrap(false)
        row.detail=shellText(row,"",9,-22,12,{.76,.69,.56});row.detail:SetWidth(317);row.detail:SetWordWrap(false)
        row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",wheel)
        row:RegisterForClicks("LeftButtonUp")
        row:SetScript("OnMouseDown",function(r,mouse)
            if mouse=="LeftButton" then r.press=r.entry or false end
        end)
        row:SetScript("OnClick",function(r,mouse)
            local pressed=r.press;r.press=nil
            if (mouse==nil or mouse=="LeftButton") and (pressed==nil or pressed==r.entry) then self:Jump(r.entry) end
        end)
        row:SetScript("OnEnter",function(r)
            local e=r.entry
            if not e or not GameTooltip then return end
            GameTooltip:SetOwner(r,"ANCHOR_LEFT");GameTooltip:SetText(e.title)
            GameTooltip:AddLine(e.crumb,.90,.77,.48,true)
            if e.help~="" then GameTooltip:AddLine(e.help,1,1,1,true) end
            GameTooltip:Show()
        end)
        local function hideTip(r)if GameTooltip and GameTooltip:IsOwned(r) then GameTooltip:Hide() end end
        row:SetScript("OnLeave",hideTip);row:SetScript("OnHide",function(r)if r.press~=nil then r.press=false end;hideTip(r)end)
        self.rows[i]=row;row:Hide()
    end
    input:SetScript("OnTextChanged",function() self:Filter() end)
    input:SetScript("OnEditFocusGained",function() if norm(input:GetText())~="" then self:Filter() end end)
    input:SetScript("OnEscapePressed",function() self:Clear() end)
    input:SetScript("OnEnterPressed",function()
        if not popup:IsShown() then self:Filter() end
        local item=self.results[self.selected]
        if item then self:Jump(item.entry) end
    end)
    input:SetScript("OnArrowPressed",function(_,key)if key=="UP" then move(-1) elseif key=="DOWN" then move(1) end end)
    if input.SetAltArrowKeyMode then input:SetAltArrowKeyMode(false) end
    popup:HookScript("OnHide",function()
        if GameTooltip then
            for _,row in ipairs(self.rows)do if GameTooltip:IsOwned(row) then GameTooltip:Hide();break end end
        end
    end)
    popup:Hide()
    window:HookScript("OnHide",function() self:Clear() end)
    return self
end
