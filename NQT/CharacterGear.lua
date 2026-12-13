local _,AT=...
local driver,watching,paper
local displays,items,requested={},{},{}
local revision,queued=0,false
local supportedBuilds={ [71139]=true,[71309]=true,[71346]=true }
-- Names, positions and native inventory IDs are checked against the active
-- stock paper doll. Cosmetic/stack counters (shirt/tabard/ammo) are not gear.
local slots={
    {"HeadSlot","left"},{"NeckSlot","left"},{"ShoulderSlot","left"},{"BackSlot","left"},
    {"ChestSlot","left"},{"WristSlot","left"},
    {"HandsSlot","right"},{"WaistSlot","right"},{"LegsSlot","right"},{"FeetSlot","right"},
    {"Finger0Slot","right"},{"Finger1Slot","right"},{"Trinket0Slot","right"},{"Trinket1Slot","right"},
    {"MainHandSlot","bottom"},{"SecondaryHandSlot","bottom"},{"RangedSlot","bottom"},
}
-- Exact item equipLoc, not merely the physical slot. These ordinary armor
-- categories have permanent Forever recipes: 7771/7748/7457/13887/7863.
local armorTargets={
    BackSlot={INVTYPE_CLOAK=true},
    ChestSlot={INVTYPE_CHEST=true,INVTYPE_ROBE=true},
    WristSlot={INVTYPE_WRIST=true}, HandsSlot={INVTYPE_HAND=true}, FeetSlot={INVTYPE_FEET=true},
}
-- Axes, maces, swords, polearms, staves, daggers: ordinary melee only.
-- Prospecting/fishing, wands, thrown, shields and held-in-offhand are not
-- assumed to use a melee enchant. Shield 13378 has its own exact target.
local melee={ [0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[10]=true,[15]=true }
-- Blizzard ItemWeaponSubclass: Bows, Guns, Crossbow. Ranged inventory
-- positions alone also include wands and cannot prove scope eligibility.
local scopeSubclasses={ [2]=true,[3]=true,[18]=true }
-- Blizzard Forever Camelot PaperDollFrameStats.lua (b71346).
-- Fist weapons earn Unarmed (162), not the proficiency ID 473.
local weaponSkillLines={ [0]=44,[1]=172,[2]=45,[3]=46,[4]=54,[5]=160,[6]=229,[7]=43,[8]=55,
    [10]=136,[13]=162,[15]=173,[16]=176,[18]=226,[19]=228 }
local rangedSkillTypes={ [2]=true,[3]=true,[16]=true,[18]=true,[19]=true }
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function own(v) if plain(v) then return v end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g=pcall(fn,...)
    if ok then return own(a),own(b),own(c),own(d),own(e),own(f),own(g) end
end
local function field(t,k) if plain(t) and type(t)=="table" then return own(t[k]) end end
local function integer(v,hi) return type(v)=="number" and v>=1 and v<=hi and v%1==0 end
local function text(v) return type(v)=="string" and v~="" and #v<=1024 end
local function shown(f) return f and safe(f.IsVisible,f)==true end
local function combat() return safe(InCombatLockdown)==true end
local function toggles()
    local d=AT.db
    return d and d.enabled==true and d.characterGearILVL==true,
           d and d.enabled==true and d.characterShowEnchants==true,
           d and d.enabled==true and d.characterWeaponSkill==true
end
local function knownRules()
    local version,build=safe(GetBuildInfo)
    return version=="1.60.1" and supportedBuilds[tonumber(build)]==true
end
local function itemPayload(link)
    if not text(link) then return end
    local payload=link:match("|Hitem:([^|]+)|h")
    if not payload then return end
    local id=tonumber(payload:match("^(%d+)"))
    if not integer(id,2147483647) then return end
    -- Require a real payload field delimiter after enchant. Bare preview
    -- links and malformed fields are not evidence of an absent enchant.
    local raw=payload:match("^%d+:([^:]*):")
    local enchant=raw=="" and 0 or raw and raw:match("^%d+$") and tonumber(raw) or nil
    return id,enchant
end
local function norm(s)
    if not text(s) then return end
    local out=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$","")
    if out~="" then return out end
end
local function points(key,default,lo,hi)
    local value=field(AT.db,key)
    if type(value)~="number" or value~=value then return default end
    return math.floor(math.max(lo,math.min(hi,value))+.5)
end
local function sizeFont(label,sz)
    local file=safe(label.GetFont,label)
    if type(file)=="string" and label.SetFont then label:SetFont(file,sz,"OUTLINE") end
end
local function noteFont(parent)
    local label=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    return label
end
local function widthOf(label,s)
    label:SetText(s)
    local width=safe(label.GetUnboundedStringWidth,label)
    return type(width)=="number" and width or 0
end
local function countRows(label,caption,width)
    local count=0
    for para in (caption.."\n"):gmatch("(.-)\n") do
        local line
        for word in para:gmatch("%S+") do
            local nextText=line and line.." "..word or word
            if widthOf(label,nextText)>width-1 then
                if not line or widthOf(label,word)>width-1 then return math.huge end
                count=count+1;line=word
            else line=nextText end
        end
        count=count+1
    end
    return count
end
local function fit(label,caption,size,width,lines)
    local font=size
    if caption~="" then
        for i=size,9,-1 do
            sizeFont(label,i);font=i
            if countRows(label,caption,width)<=lines then break end
        end
    else sizeFont(label,size) end
    label:SetText(caption)
    if label.SetMaxLines then label:SetMaxLines(lines) end
    return font
end
local function warningCaption(caption)
    -- Native weapon slots are close together. Break at the word boundary
    -- instead of showing the old ambiguous "Miss..." on the first line.
    if caption:match("^Missing ") then return (caption:gsub("^Missing ","Missing\n",1)) end
    return caption
end
local function make(slot)
    local overlay=CreateFrame("Frame",nil,UIParent)
    overlay:EnableMouse(false)
    overlay:SetFrameStrata("DIALOG")
    overlay:SetFrameLevel(1)
    overlay:SetPoint("TOPLEFT",slot,"TOPLEFT",0,0)
    overlay:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",0,0)
    local badge=overlay:CreateTexture(nil,"ARTWORK")
    badge:SetColorTexture(.018,.020,.026,.91)
    badge:SetSize(28,13);badge:SetPoint("BOTTOM",overlay,"BOTTOM",0,2)
    local value=noteFont(overlay)
    value:SetPoint("CENTER",badge,"CENTER",0,.5);value:SetTextColor(1,.86,.55)
    local detail=noteFont(overlay)
    local secondary=noteFont(overlay)
    detail:SetWordWrap(true);secondary:SetWordWrap(true)
    local skill=noteFont(overlay)
    skill:SetJustifyH("CENTER");skill:SetWordWrap(false);skill:SetTextColor(.70,.85,1)
    skill:SetPoint("TOP",overlay,"BOTTOM",0,-4)
    skill:Hide()
    overlay:Hide()
    return {frame=overlay,value=value,badge=badge,detail=detail,secondary=secondary,skill=skill,slot=slot}
end
local function hide()
    for _,ui in pairs(displays) do ui.frame:Hide() end
end
local function visibleSlot(token)
    local slot=_G["Character"..token]
    if not shown(slot) then return end
    local id=safe(slot.GetID,slot)
    local native=safe(GetInventorySlotInfo,token)
    if integer(id,40) and (native==nil or native==id) then return slot,id end
end
local function scaleFor(slot)
    local source=safe(slot.GetEffectiveScale,slot)
    local dest=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    local ratio=type(source)=="number" and type(dest)=="number" and dest>0 and source/dest
    if ratio and ratio>=.3 and ratio<=3 then return ratio end
    return 1
end
local function setup(ui,side,levelText,primary,gemText,missing,ilvlSize,noteSize)
    local f=ui.frame
    f:SetScale(scaleFor(ui.slot))
    ui.detail:ClearAllPoints();ui.secondary:ClearAllPoints()
    ui.detail:SetWordWrap(true);ui.secondary:SetWordWrap(true)
    local slotWidth=safe(ui.slot.GetWidth,ui.slot)
    if type(slotWidth)~="number" or slotWidth<26 or slotWidth>70 then slotWidth=40 end
    local badgeWidth=math.min(slotWidth-2,math.max(23,math.ceil(ilvlSize*2.30)))
    local badgeFont=fit(ui.value,levelText,ilvlSize,badgeWidth-4,1)
    ui.badge:SetSize(badgeWidth,badgeFont+3)

    local dual=primary~="" and gemText~=""
    if side=="bottom" then
        -- Stay within each button's individual lane. The first seven units
        -- above the button belong to Blizzard's native socket display.
        local width=math.min(73,slotWidth+3)
        local caption=primary~="" and primary or gemText
        if missing or primary=="" then caption=warningCaption(caption) end
        local rows=(missing or primary=="") and 2 or 3
        local mainFont=fit(ui.detail,caption,noteSize,width,rows)
        local gemFont=fit(ui.secondary,dual and warningCaption(gemText) or "",noteSize,width,2)
        local bottom=9
        local gemHeight=2*(gemFont+2)
        ui.detail:SetSize(width,rows*(mainFont+2))
        ui.secondary:SetSize(width,gemHeight)
        ui.detail:SetJustifyH("CENTER");ui.secondary:SetJustifyH("CENTER")
        ui.detail:SetPoint("BOTTOM",f,"TOP",0,dual and (bottom+gemHeight+2) or bottom)
        ui.secondary:SetPoint("BOTTOM",f,"TOP",0,bottom)
    else
        local left=side=="left"
        local a,b,x=left and "LEFT" or "RIGHT",left and "RIGHT" or "LEFT",left and 15 or -15
        local head,hand=CharacterHeadSlot,CharacterHandsSlot
        local insideL=safe(head and head.GetRight,head)
        local insideR=safe(hand and hand.GetLeft,hand)
        local available=type(insideL)=="number" and type(insideR)=="number" and insideR>insideL and math.floor((insideR-insideL)/2-17)
        local width=available and math.max(25,math.min(125,available)) or 105
        local caption=primary~="" and primary or gemText
        -- In dual alerts keep each full phrase on its own line whenever
        -- possible. Trimming the font to fit keeps neighboring slots clear.
        local mainRows=dual and 1 or 2
        local aSize=fit(ui.detail,caption,noteSize,width,mainRows)
        local bSize=fit(ui.secondary,dual and gemText or "",noteSize,width,1)
        local mainHeight=mainRows*(aSize+2)
        local gemHeight=bSize+2
        ui.detail:SetSize(width,mainHeight);ui.secondary:SetSize(width,gemHeight)
        ui.detail:SetJustifyH(a);ui.secondary:SetJustifyH(a)
        ui.detail:SetPoint(a,f,b,x,dual and (gemHeight/2+1) or 0)
        ui.secondary:SetPoint(a,f,b,x,-mainHeight/2-1)
    end
end

-- Character frames can have different effective scales. Pack the notes
-- in one UIParent coordinate space, then translate back to each slot.
local function bounds(frame)
    if not frame then return end
    local l,r,b,t=safe(frame.GetLeft,frame),safe(frame.GetRight,frame),
        safe(frame.GetBottom,frame),safe(frame.GetTop,frame)
    if type(l)=="number" and type(r)=="number" and type(b)=="number" and type(t)=="number"
        and r>l and t>b and math.abs(l)+math.abs(r)+math.abs(b)+math.abs(t)<100000 then
        local s=scaleFor(frame)
        return {l=l*s,r=r*s,b=b*s,t=t*s,s=s}
    end
end
local function wrapNote(font,caption,width,size)
    sizeFont(font,size)
    local lines,used={},0
    local function measure(line)
        return math.ceil(widthOf(font,line))+4 -- native outline and a 1px gutter on each edge
    end
    local function emit(line)
        if line~="" then lines[#lines+1]=line;used=math.max(used,measure(line)) end
    end
    for para in (caption.."\n"):gmatch("(.-)\n") do
        local line=""
        for word in para:gmatch("%S+") do
            local joined=line=="" and word or line.." "..word
            if measure(joined)<=width then line=joined
            else
                emit(line);line=""
                if measure(word)<=width then line=word
                else
                    -- One unbroken localized word may exceed the rail.
                    -- Split only between UTF-8 characters, never bytes.
                    for glyph in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
                        local nextLine=line..glyph
                        if line~="" and measure(nextLine)>width then emit(line);line=glyph
                        else line=nextLine end
                    end
                end
            end
        end
        emit(line)
    end
    return {caption=table.concat(lines,"\n"),width=used,height=#lines*(size+3),lines=#lines}
end
local function blockIntersects(left,right,bottom,top,r)
    return left<r.r+2 and right>r.l-2 and bottom<r.t+2 and top>r.b-2
end
local function notesY(left,right,height,ideal,wall,blocked,upOnly)
    local best,cost
    local function try(y)
        if y<wall.b+3 or y+height>wall.t-3 or upOnly and y<ideal then return end
        for _,r in ipairs(blocked) do
            if blockIntersects(left,right,y,y+height,r) then return end
        end
        local d=math.abs(y-ideal)
        if not cost or d<cost or d==cost and y>best then best,cost=y,d end
    end
    try(math.max(wall.b+3,math.min(ideal,wall.t-3-height)))
    for _,r in ipairs(blocked) do
        if left<r.r+2 and right>r.l-2 then
            try(r.t+2)
            if not upOnly then try(r.b-height-2) end
        end
    end
    return best
end
local function notesPlace(x,w,h,natural,wall,blocked,bottom,scale)
    local bestX,bestY,score
    local preferred=math.max(wall.l+3,math.min(x,wall.r-3-w))
    local function try(x)
        x=math.max(wall.l+3,math.min(x,wall.r-3-w))
        local drift=math.abs(x-preferred)
        -- A label can move sideways to use a real gap, but never so far
        -- that it appears to belong to another set of gear slots.
        if drift>(bottom and 15 or 50)*scale then return end
        local y=notesY(x,x+w,h,natural,wall,blocked,bottom)
        local cost=y and math.abs(y-natural)+drift*2.1
        if cost and (not score or cost<score) then bestX,bestY,score=x,y,cost end
    end
    try(preferred)
    if score~=0 then
        for _,r in ipairs(blocked) do try(r.l-w-2);try(r.r+2) end
    end
    if bestY then return bestX,bestY end
    -- On an exceptionally crowded replacement panel an upper track is
    -- safer than clipping a name or drawing across another slot.
    local high=math.max(wall.b+3,natural)
    for _,r in ipairs(blocked) do
        if preferred<r.r+2 and preferred+w>r.l-2 then high=math.max(high,r.t+2) end
    end
    return preferred,high,true
end
local lastNoteLayout
local function packNotes(notes,native,wall,size)
    local key={tostring(size)}
    for _,r in ipairs(native) do
        key[#key+1]=("%s:%.2f:%.2f:%.2f:%.2f:%.4f"):format(r.side,r.l-wall.l,r.r-wall.l,r.b-wall.b,r.t-wall.b,r.s)
    end
    for _,e in ipairs(notes) do
        key[#key+1]=table.concat({e.token,e.primary,e.gems,e.missing and "1" or "0"},"\030")
    end
    key[#key+1]=("%.2f:%.2f"):format(wall.r-wall.l,wall.t-wall.b)
    key=table.concat(key,"\031")
    if key==lastNoteLayout then return end
    lastNoteLayout=key
    local blocked={}
    for _,r in ipairs(native) do blocked[#blocked+1]=r end
    -- Reserve the weapon cluster first, then pair body notes by height
    -- rather than letting one side claim the whole middle of the panel.
    local order={}
    for _,e in ipairs(notes) do order[#order+1]=e end
    table.sort(order,function(a,b)
        local x,y=a.rect,b.rect
        if (x.side=="bottom")~=(y.side=="bottom") then return x.side=="bottom" end
        if x.side=="bottom" and y.side=="bottom" then return x.l<y.l end
        if x.t~=y.t then return x.t>y.t end
        return a.token<b.token
    end)
    for _,e in ipairs(order) do
            local r=e.rect
            local side=r.side
            local s,ui,leftSide,bottom=r.s,e.ui,side=="left",side=="bottom"
            local gap=bottom and 9*s or 10*s
            local span=bottom and (wall.r-wall.l-6)/s
                or (leftSide and wall.r-r.r-gap-3 or r.l-wall.l-gap-3)/s
            local limit=math.max(47,math.min(bottom and 133 or 150,span))
            local primary=e.primary~="" and e.primary or e.gems
            local gem=e.primary~="" and e.gems~="" and e.gems
            if bottom and (e.missing or e.primary=="") then primary=warningCaption(primary) end
            if bottom and gem then gem=warningCaption(gem) end
            local mid=(r.l+r.r)/2
            local x,y,w,h,a,g
            local score,seen
            seen={}
            -- Try reflowing width as well as moving. The font size never
            -- changes between candidates; prefer fewer lines near the slot.
            for _,b in ipairs({limit,math.min(limit,111),math.min(limit,85),math.min(limit,62)}) do
                if not seen[b] then
                    seen[b]=true
                    local pa=wrapNote(ui.detail,primary,b,size)
                    local pg=gem and wrapNote(ui.secondary,gem,b,size)
                    local pw=math.max(pa.width,pg and pg.width or 0)*s
                    local ph=(pa.height+(pg and pg.height+2 or 0))*s
                    local px=bottom and mid-pw/2 or leftSide and r.r+gap or r.l-pw-gap
                    local ny=bottom and r.t+gap or (r.b+r.t-ph)/2
                    local bx,by,overflow=notesPlace(px,pw,ph,ny,wall,blocked,bottom,s)
                    local cost=(overflow and 10000 or 0)+math.abs(by-ny)+math.abs(bx-px)*2.1+ph*.6
                    if not score or cost<score then score,x,y,w,h,a,g=cost,bx,by,pw,ph,pa,pg end
                    if not overflow and by==ny and bx==px then break end
                end
            end
            blocked[#blocked+1]={l=x,r=x+w,b=y,t=y+h}
            local function draw(font,layout,base)
                font:ClearAllPoints()
                font:SetSize(w/s,layout.height)
                font:SetWordWrap(false)
                if font.SetMaxLines then font:SetMaxLines(layout.lines) end
                font:SetText(layout.caption)
                if bottom then
                    font:SetJustifyH("CENTER")
                    font:SetPoint("BOTTOM",ui.frame,"TOP",(x+w/2-mid)/s,(base-r.t)/s)
                else
                    font:SetJustifyH(leftSide and "LEFT" or "RIGHT")
                    local sideAnchor=leftSide and "LEFT" or "RIGHT"
                    local slotAnchor=leftSide and "RIGHT" or "LEFT"
                    font:SetPoint(sideAnchor,ui.frame,slotAnchor,
                        (leftSide and x-r.r or x+w-r.l)/s,(base+layout.height*s/2-(r.b+r.t)/2)/s)
                end
            end
            if g then draw(ui.secondary,g,y) end
            draw(ui.detail,a,y+(g and (g.height+2)*s or 0))
    end
end
local function eligible(token,link,iLevel)
    if not iLevel then return false end -- native item metadata is not ready
    local _,_,_,inventory,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    local bucket=armorTargets[token]
    if bucket and bucket[inventory] and class==4 then
        if token=="BackSlot" then return sub==0 or sub==1 end
        return sub==1 or sub==2 or sub==3 or sub==4
    end
    if token=="SecondaryHandSlot" and inventory=="INVTYPE_SHIELD" then return class==4 and sub==6 end
    if class==2 and melee[sub] then
        if token=="MainHandSlot" then return inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_2HWEAPON" or inventory=="INVTYPE_WEAPONMAINHAND" end
        if token=="SecondaryHandSlot" then return inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_WEAPONOFFHAND" end
    end
    return false
end
local function weaponSkill(token,link,id,memo)
    if token~="MainHandSlot" and token~="SecondaryHandSlot" and token~="RangedSlot" then return end
    local reported,_,_,loc,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    local line=weaponSkillLines[sub]
    if reported~=id or class~=2 or not line then return end
    if token=="RangedSlot" then
        if not rangedSkillTypes[sub] or (loc~="INVTYPE_RANGED" and loc~="INVTYPE_RANGEDRIGHT"
            and (sub~=16 or loc~="INVTYPE_THROWN")) then return end
    elseif rangedSkillTypes[sub] or (loc~="INVTYPE_WEAPON" and (token=="MainHandSlot"
        and loc~="INVTYPE_2HWEAPON" and loc~="INVTYPE_WEAPONMAINHAND"
        or token=="SecondaryHandSlot" and loc~="INVTYPE_WEAPONOFFHAND")) then return end
    if memo[line]~=nil then return memo[line] or nil end
    memo[line]=false
    local skill=safe(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,line)
    local rank,cap,modifier=field(skill,"rank"),field(skill,"maxRank"),field(skill,"modifier")
    if field(skill,"skillID")~=line or field(skill,"isHeader")~=false or not norm(field(skill,"name"))
        or not integer(cap,9999) or type(rank)~="number" or rank<0 or rank>cap or rank%1~=0 then return end
    local sign=type(modifier)=="number" and modifier~=0 and math.abs(modifier)<1000 and modifier%1==0
        and (" %+d"):format(modifier) or ""
    local value=("Skill%s\n%d/%d"):format(sign,rank,cap)
    memo[line]=value
    return value
end
local function setupSkill(ui,caption)
    if not caption then return end
    local font=ui.skill
    local w=safe(ui.slot.GetWidth,ui.slot)
    w=type(w)=="number" and w>=26 and w<=70 and (w-1) or 38
    local size=10
    for i=10,7,-1 do
        sizeFont(font,i);size=i
        local yes=true
        for line in caption:gmatch("[^\n]+") do
            if widthOf(font,line)>w-2 then yes=false;break end
        end
        if yes then break end
    end
    font:SetSize(w,2*(size+3))
    if font.SetMaxLines then font:SetMaxLines(2) end
    font:SetText(caption)
end
local function scopeTarget(link,id,iLevel)
    if not iLevel then return false end
    local reported,_,_,inventory,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    return reported==id and class==2 and scopeSubclasses[sub]==true
        and (inventory=="INVTYPE_RANGED" or inventory=="INVTYPE_RANGEDRIGHT")
end
local function scopeCaption(label)
    -- Keep a verified native scope legible within the ranged slot.
    -- Leave other permanent effects/localized text as the client reports.
    local damage=label and label:match("^[Ss]cope %(%+(%d+) Damage%)$")
    if damage and #damage<=3 then return "Scope\n+"..damage.." Dmg" end
    return label
end
local socketTypes={"RED","YELLOW","BLUE","META","PRISMATIC","COGWHEEL","HYDRAULIC"}
local function emptySocket(caption)
    for _,kind in ipairs(socketTypes) do
        if caption==own(_G["EMPTY_SOCKET_"..kind]) then return true end
    end
    return false
end
local function enchantData(slot,id)
    -- Pull the real equipped item's structured data; never touch a visible
    -- or hidden GameTooltip or compare arbitrary green text.
    local info=safe(C_TooltipInfo and C_TooltipInfo.GetInventoryItem,"player",slot)
    local lines,reported=field(info,"lines"),field(info,"id")
    -- A competing tooltip witness may be stale during a gear swap.
    if not plain(info) or type(info)=="table" and not plain(info.id)
        or reported~=nil and reported~=id then return nil,nil,true end
    if type(lines)~="table" then return end
    local kinds=Enum and Enum.TooltipDataLineType
    local ench,gem=field(kinds,"ItemEnchantmentPermanent"),field(kinds,"GemSocket")
    local label,n,permanent
    for i=1,math.min(#lines,64) do
        local line=field(lines,i)
        local kind=field(line,"type")
        local value=norm(field(line,"leftText"))
        if ench~=nil and kind==ench then
            -- A typed permanent line with unreadable text is not absence.
            label,permanent=label or value,true
        elseif value and gem~=nil and kind==gem and emptySocket(value) then
            n=(n or 0)+1
        end
    end
    return label,(n and n<=4) and n or nil,permanent
end
local function liveItemLevel(slot,link)
    local level
    local at=safe(ItemLocation and ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot)
    if at then level=safe(C_Item and C_Item.GetCurrentItemLevel,at) end
    if not integer(level,9999) then level=safe(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,link) end
    if integer(level,9999) then return level end
end
local function paint()
    local checkLevel,checkDetail,checkSkill=toggles()
    if not (checkLevel or checkDetail or checkSkill) or not shown(paper) or combat() then hide();return end
    local supported=(checkDetail or checkSkill) and knownRules()
    local rules=checkDetail and supported
    local skills=checkSkill and supported and {}
    local ilvlSize=points("characterGearILVLTextSize",12,9,16)
    local noteSize=points("characterEnhancementTextSize",11,9,15)
    local oldItems=items
    items={}
    local wall
    local native,geometry,notes,visible={},{},{},{}
    if checkDetail then
        local l,r,b,t,complete
        complete=true
        for _,known in ipairs(slots) do
            local name,side=known[1],known[2]
            local button,slot=visibleSlot(name)
            if button then
                visible[name]={button,slot}
                local rect=bounds(button)
                if rect then
                    rect.side=side;native[#native+1]=rect;geometry[name]=rect
                    l,r,b,t=math.min(l or rect.l,rect.l),math.max(r or rect.r,rect.r),
                        math.min(b or rect.b,rect.b),math.max(t or rect.t,rect.t)
                else complete=false end
            end
        end
        local function holds(a)
            return a and a.l<=l+5 and a.r>=r-5 and a.b<=b+5 and a.t>=t-5
        end
        if complete and l then
            local host,body=bounds(CharacterFrameLeftPaneHost),bounds(paper)
            -- The left host can omit the ranged row on a replacement
            -- Character frame. Retain measured slots, not its stale width.
            wall=holds(host) and host or holds(body) and body
                or {l=l-6,r=r+6,b=b-6,t=t+6}
        end
    end
    if not wall then lastNoteLayout=nil end
    for _,known in ipairs(slots) do
        local token,side=known[1],known[2]
        local button,slot
        if checkDetail then
            local info=visible[token]
            if info then button,slot=info[1],info[2] end
        else button,slot=visibleSlot(token) end
        local ui=displays[token]
        if ui and ui.slot~=button then ui.frame:Hide();ui=nil;displays[token]=nil end
        local link=slot and safe(GetInventoryItemLink,"player",slot)
        local id,enchant=itemPayload(link)
        local iLevel,label,gems,missing,skillText
        if id then
            if skills then skillText=weaponSkill(token,link,id,skills) end
            items[id]=true
            if checkLevel or rules then iLevel=liveItemLevel(slot,link) end
            if checkDetail then
                local tooltipUncertain
                label,gems,tooltipUncertain=enchantData(slot,id)
                local ranged=token=="RangedSlot"
                local scope=rules and ranged and scopeTarget(link,id,iLevel)
                if scope then label=scopeCaption(label) end
                if not label and enchant and enchant>0 then label=("Enchant #%d"):format(enchant) end
                if not label and enchant==0 and rules then
                    if scope and not tooltipUncertain then label,missing="Missing Scope",true
                    elseif not ranged and eligible(token,link,iLevel) then label,missing="Missing Enchant",true end
                end
            end
            local c=C_Item
            if not iLevel and (checkLevel or rules) and not requested[id]
                and safe(c and c.IsItemDataCachedByID,id)==false and c and type(c.RequestLoadItemDataByID)=="function" then
                requested[id]=true
                safe(c.RequestLoadItemDataByID,id)
            end
        end
        local badge=checkLevel and iLevel
        if badge or label or gems or skillText then
            if not ui then ui=make(button);displays[token]=ui end
            local gemText=gems and (gems==1 and "Missing Gem" or ("Missing Gem x%d"):format(gems))
            local dual=label~=nil and gemText~=nil
            local levelText=badge and tostring(badge) or ""
            local hostWidth=safe(CharacterFrameLeftPaneHost and CharacterFrameLeftPaneHost.GetWidth,CharacterFrameLeftPaneHost)
            local signature=table.concat({side,tostring(scaleFor(button)),tostring(hostWidth),ilvlSize,noteSize,
                levelText,label or "",gemText or "",skillText or "",
                missing and "missing" or "known",wall and "packed" or "local"},"\031")
            if ui.layout~=signature then
                setup(ui,side,levelText,label or "",gemText or "",missing,ilvlSize,noteSize)
                setupSkill(ui,skillText)
                ui.layout=signature
                lastNoteLayout=nil
            end
            if wall and (label or gemText) and geometry[token] then
                notes[#notes+1]={ui=ui,token=token,rect=geometry[token],primary=label or "",gems=gemText or "",missing=missing}
            end
            ui.badge:SetShown(not not badge);ui.value:SetShown(not not badge)
            ui.skill:SetShown(skillText~=nil)
            if missing or not label then ui.detail:SetTextColor(1,.39,.44)
            else ui.detail:SetTextColor(.50,.96,.58) end
            ui.detail:SetShown(not not (label or gemText))
            ui.secondary:SetTextColor(1,.39,.44);ui.secondary:SetShown(dual)
            ui.frame:Show()
        elseif ui then ui.frame:Hide() end
    end
    if wall then packNotes(notes,native,wall,noteSize) end
    for id in pairs(oldItems) do if not items[id] then requested[id]=nil end end
end
local function queue()
    if not watching or not shown(paper) or queued then return end
    if not (C_Timer and C_Timer.After) then paint();return end
    local rev=revision
    queued=true
    C_Timer.After(0,function()
        if rev~=revision then return end
        queued=false;paint()
    end)
end
local hooked=setmetatable({},{__mode="k"})
local function watchSkills()
    if not driver then return end
    local _,_,skill=toggles()
    if skill and watching and shown(paper) then safe(driver.RegisterEvent,driver,"SKILL_LINES_CHANGED")
    else safe(driver.UnregisterEvent,driver,"SKILL_LINES_CHANGED") end
end
local function attach()
    local panel=PaperDollFrame
    if panel~=paper then paper=panel;lastNoteLayout=nil;hide() end
    if panel and not hooked[panel] and type(panel.HookScript)=="function" then
        panel:HookScript("OnShow",function()
            if paper==panel then watchSkills();queue() end
        end)
        panel:HookScript("OnSizeChanged",queue)
        panel:HookScript("OnHide",function()
            if paper==panel and watching then
                watchSkills();revision=revision+1;queued=false;hide()
            end
        end)
        hooked[panel]=true
    end
end
function AT.RefreshCharacterGear()
    local checkLevel,checkDetail,checkSkill=toggles()
    if not checkLevel and not checkDetail and not checkSkill then
        if watching then
            watching=false;revision=revision+1;queued=false
            driver:UnregisterAllEvents();hide();items,requested={},{}
        end
        return
    end
    if not driver then
        driver=CreateFrame("Frame")
        driver:SetScript("OnEvent",function(_,event,itemID,ok)
            if event=="ADDON_LOADED" then
                if PaperDollFrame~=paper then attach();watchSkills();queue() end
                return
            end
            if event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED" then
                if not (plain(itemID) and plain(ok) and items[itemID] and ok~=false) then return end
            elseif event=="UNIT_INVENTORY_CHANGED" then
                -- Applying a permanent scope can change the link without
                -- replacing the equipment. Only active player notes need it.
                local _,detail=toggles()
                if not plain(itemID) or itemID~="player" or not detail then return end
            elseif event=="PLAYER_REGEN_DISABLED" then hide();return end
            queue()
        end)
    end
    if not watching then
        watching=true
        for _,event in ipairs({"ADDON_LOADED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","ITEM_DATA_LOAD_RESULT","GET_ITEM_INFO_RECEIVED",
            "PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
            pcall(driver.RegisterEvent,driver,event)
        end
    end
    attach()
    watchSkills()
    paint()
end
