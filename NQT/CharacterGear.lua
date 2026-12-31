local _,AT=...
local driver,watching,paper
local combatEvent,renderReceipt,combatReopen,combatItemWake
local displays,items,requested={},{},{}
local revision,queued,queueFallbackAt=0,false,nil
local supportedBuilds={ [71139]=true,[71309]=true,[71346]=true }
-- Forever b71427 exports identical stock PaperDoll weapon-skill and
-- inventory/tooltip contracts. Admit these separately; other capabilities
-- do not inherit either witness.
-- b71619 native SkillInfo/Item documentation and Camelot PaperDollFrameStats
-- verified against Gethe/wow-ui-source 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac.
local equippedWeaponSkillBuilds={ [71427]=true,[71542]=true,[71619]=true }
local weaponSkillRetryBuilds={ [71542]=true,[71619]=true }
-- Verified stock 71619 layout and positive tooltip/item receipts.
-- No additional missing-enhancement eligibility is conferred.
local gearCombatReceiptBuilds={ [71427]=true,[71542]=true,[71619]=true }
local missingEnhancementBuilds={ [71427]=true }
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
local melee={ [0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[10]=true,[13]=true,[15]=true }
-- Recipe 20034 is a permanent weapon enchant and supports Fists as
-- well as one-handed axes/maces/swords/daggers. Exclude inconsistent
-- two-hand subclass/equip-location responses from shared ownership.
local oneHandMelee={ [0]=true,[4]=true,[7]=true,[13]=true,[15]=true }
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
local function accepted(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and plain(result) and result~=false
end
local function nativeTime()
    local now=safe(GetTime)
    if type(now)=="number" and now>=0 and now<math.huge then return now end
end
local function requestGearData(c,id)
    local previous=requested[id]
    local now=nativeTime()
    local tries=previous and previous.acceptedTries or 0
    if tries>=3 then return end
    if previous then
        if not now then return end
        if previous.accepted and not previous.retryAt then previous.retryAt=now+3;return end
        if previous.retryAt and now<previous.retryAt then return end
    end
    if not (c and type(c.RequestLoadItemDataByID)=="function" and safe(c.IsItemDataCachedByID,id)==false) then return end
    local ok=accepted(c.RequestLoadItemDataByID,id)
    -- Current exact equipped item and an ordinary uncached receipt only;
    -- a lost accepted request may retry on a later actual observation.
    -- No timer or extra polls, and at most three accepted requests for the
    -- visible item generation. Explicit rejection remains rate-limited.
    requested[id]={accepted=ok,acceptedTries=tries+(ok and 1 or 0),retryAt=now and now+(ok and 3 or .5) or nil}
end
local function integer(v,hi) return type(v)=="number" and v>=1 and v<=hi and v%1==0 end
local function text(v) return type(v)=="string" and v~="" and #v<=1024 end
local function shown(f) return f and safe(f.IsVisible,f)==true end
local function combat() return combatEvent==true or safe(InCombatLockdown)~=false end
local function toggles()
    local d=AT.db
    return d and d.enabled==true and d.characterGearILVL==true,
           d and d.enabled==true and d.characterShowEnchants==true
end
local function knownRules(extension)
    local version,build=safe(GetBuildInfo)
    if version~="1.60.1" then return false end
    local n=tonumber(build)
    if supportedBuilds[n] then return true end
    if extension and extension[n] then return true,true,n end
    return false,nil,n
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
local function completeEmptyEnchantLink(link)
    local payload=text(link) and link:match("|Hitem:([^|]+)|h")
    -- Reject truncated placeholder links: enough readable item fields
    -- must be present to carry the enchant and four socket positions.
    return payload and payload:match("^%d+:0*:%d*:%d*:%d*:%d*:")~=nil
end
local function norm(s)
    if not text(s) then return end
    local out=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$","")
    if out~="" then return out end
end
-- Forever 71542: new absence authority only. Ordinary equipped items
-- must supply a real link with its fixed item fields, not a chat preview.
local function empty71542Payload(link)
    if not plain(link) or not text(link) then return end
    local payload,name=link:match("^|c%x%x%x%x%x%x%x%x|Hitem:([^|]+)|h%[([^|]+)%]|h|r$")
    if not payload then payload,name=link:match("^|cnIQ%d+:?|Hitem:([^|]+)|h%[([^|]+)%]|h|r$") end
    if not payload then payload,name=link:match("^|Hitem:([^|]+)|h%[([^|]+)%]|h$") end
    if not payload or #payload>512 then return end
    local fields={}
    for v in (payload..":"):gmatch("([^:]*):") do
        if #fields>=64 or #v>11 or v~="" and not v:match("^%-?%d+$") then return end
        fields[#fields+1]=v
    end
    if #fields<13 or not integer(tonumber(fields[1]),2147483647)
        or fields[2]~="" and fields[2]~="0" or not integer(tonumber(fields[9]),255) then return end
    for i=3,6 do if fields[i]~="" and not fields[i]:match("^%d+$") then return end end
    for i=10,13 do if fields[i]~="" and not fields[i]:match("^%d+$") then return end end
    local bonuses=fields[13]=="" and 0 or tonumber(fields[13])
    if bonuses>32 or #fields<13+bonuses then return end
    for i=14,13+bonuses do if not integer(tonumber(fields[i]),2147483647) then return end end
    -- Do not claim an unusual modification or extra-enchant suffix is empty.
    for i=14+bonuses,#fields do if fields[i]~="" and fields[i]~="0" then return end end
    return payload,norm(name)
end
local function named71542Tooltip(info,id,name)
    local kinds,item=Enum and Enum.TooltipDataLineType,Enum and Enum.TooltipDataType
    if not name or field(item,"Item")~=0 or field(info,"type")~=0 or field(info,"id")~=id
        or field(kinds,"ItemName")~=22 or field(kinds,"ItemEnchantmentPermanent")~=15
        or field(kinds,"EquipSlot")~=21 or field(kinds,"ItemLevel")~=31
        or field(kinds,"ErrorLine")~=41 or field(kinds,"DisabledLine")~=42 then return end
    local lines=field(info,"lines")
    if type(lines)~="table" then return end
    local count=#lines
    if count<2 or count>64 then return end
    local dense=0
    for k,v in pairs(lines) do
        if not plain(k) or not integer(k,count) or not plain(v) or type(v)~="table" then return end
        dense=dense+1
    end
    if dense~=count then return end
    local body
    for i=1,count do
        local line=lines[i]
        local kind=field(line,"type")
        if type(kind)~="number" or kind<0 or kind>51 or kind%1~=0
            or not plain(line.leftText) or not plain(line.rightText)
            or kind==15 or kind==19 or kind==41 or kind==42 then return end
        local left,right=norm(field(line,"leftText")),norm(field(line,"rightText"))
        if i==1 and (kind~=22 or left~=name) or i>1 and kind==22 then return end
        if (kind==21 or kind==31) and (left or right) then body=true end
    end
    return body
end
local function current71542Enchant(token,link,id,info,requireHyperlink)
    local weapon=token=="MainHandSlot" or token=="SecondaryHandSlot"
    local ranged=token=="RangedSlot"
    local bucket=armorTargets[token]
    if not (weapon or ranged or bucket) then return end
    local payload,name=empty71542Payload(link)
    if not payload or not named71542Tooltip(info,id,name) then return end
    if not plain(info.hyperlink) or not plain(info.guid) then return end
    local witness,guid=info.hyperlink,info.guid
    -- A present hyperlink may not be bypassed by guessing from another field.
    if witness~=nil then
        if empty71542Payload(witness)~=payload then return end
    elseif requireHyperlink or not text(guid) or #guid>64 or not guid:match("^Item%-%d+%-%d+%-%x+$") then return end
    local c=C_Item
    local reported,_,_,inventory,_,class,sub=safe(c and c.GetItemInfoInstant,link)
    if reported~=id then return end
    local one=weapon and class==2 and oneHandMelee[sub]==true
        and (inventory=="INVTYPE_WEAPON" or token=="MainHandSlot" and inventory=="INVTYPE_WEAPONMAINHAND"
            or token=="SecondaryHandSlot" and inventory=="INVTYPE_WEAPONOFFHAND")
    -- Superior Impact (20030) is a permanent two-handed melee enchant.
    -- Do not infer a two-handed off hand or treat tools, shields or wands as melee.
    local two=token=="MainHandSlot" and class==2 and melee[sub]==true and not oneHandMelee[sub]
        and inventory=="INVTYPE_2HWEAPON"
    local scope=ranged and class==2 and (sub==2 or sub==3)
        and (inventory=="INVTYPE_RANGED" or inventory=="INVTYPE_RANGEDRIGHT")
    local armor=bucket and bucket[inventory] and class==4 and
        (token=="BackSlot" and (sub==0 or sub==1) or token~="BackSlot" and integer(sub,4))
    if not (one or two or scope or armor) then return end
    if witness==nil then
        -- Stock TooltipUtil resolves the equipped item's GUID when supplied.
        -- Compare the whole resulting payload; a same-base item does not suffice.
        if empty71542Payload(safe(c and c.GetItemLinkByGUID,guid))~=payload then return end
    end
    return scope and "Missing Scope" or "Missing Enchant",one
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
local function lineHeight(font,size)
    local measured=safe(font.GetStringHeight,font)
    if type(measured)~="number" or measured<=0 or measured>size*2 then measured=size end
    return math.max(size+4,math.ceil(measured)+3)
end

local hover
local function stopHover(only)
    if not hover or only and hover.hit~=only and hover.ui~=only and hover.peer~=only then return end
    local ui,peer=hover.ui,hover.peer
    hover=nil
    if driver then driver:SetScript("OnUpdate",nil) end
    if ui.glow then ui.glow:Hide() end
    if peer and peer.glow then peer.glow:Hide() end
    if ui.bridge then ui.bridge:SetAlpha(1) end
end
local function focused(hit)
    if safe(hit.IsMouseOver,hit)~=true then return false end
    -- A modal or lost input focus can leave cursor coordinates inside
    -- the note even when it no longer receives motion.
    local owns=safe(hit.IsMouseMotionFocus,hit)
    if type(owns)=="boolean" then return owns end
    local foci=safe(GetMouseFoci)
    if type(foci)=="table" then
        for i=1,math.min(#foci,12) do if field(foci,i)==hit then return true end end
        return false
    end
    local first=safe(GetMouseFocus)
    return first==nil or first==hit
end
local function sameEquipped(ui)
    return _G["Character"..ui.token]==ui.slot and shown(ui.frame) and shown(ui.slot) and ui.link and ui.slotID
        and safe(ui.slot.GetID,ui.slot)==ui.slotID
        and safe(GetInventoryItemLink,"player",ui.slotID)==ui.link
end
local function hoverValid(ui,hit,peer)
    local _,detail=toggles()
    return watching and detail and not combat() and shown(paper) and paper==PaperDollFrame
        and shown(hit) and sameEquipped(ui) and hit.peer==peer and focused(hit)
        and (not peer or sameEquipped(peer))
end
local function advanceHover(_,elapsed)
    local active=hover
    if not active then return end
    active.dt=active.dt+(plain(elapsed) and type(elapsed)=="number" and math.min(.4,math.max(0,elapsed)) or 0)
    if active.dt<.08 then return end
    if not hoverValid(active.ui,active.hit,active.peer) then stopHover();return end
    active.phase=(active.phase+active.dt)%1.15
    active.dt=0
    local wave=.22+.70*(.5+.5*math.cos(active.phase*2*math.pi/1.15))
    active.ui.glow:SetAlpha(wave)
    if active.peer then active.peer.glow:SetAlpha(wave) end
    if active.ui.bridge then active.ui.bridge:SetAlpha(.65+wave*.35) end
end
local function showGlow(ui)
    if not ui.glow then
        local t=ui.frame:CreateTexture(nil,"OVERLAY")
        t:SetAllPoints(ui.frame)
        t:SetColorTexture(1,.82,.33,.6)
        if t.SetBlendMode then t:SetBlendMode("ADD") end
        ui.glow=t
    end
    ui.glow:SetAlpha(.92)
    ui.glow:Show()
end
local function startHover(ui,hit)
    local peer=hit.peer
    if not driver or not hoverValid(ui,hit,peer) then return end
    if hover and hover.hit==hit and hover.peer==peer then return end
    if hover and hover.ui==ui and hover.peer==peer then hover.hit=hit;return end
    stopHover()
    showGlow(ui)
    if peer then showGlow(peer) end
    hover={ui=ui,peer=peer,hit=hit,phase=0,dt=0}
    driver:SetScript("OnUpdate",advanceHover)
end
local function noteHit(ui,font,point,width,height,peer)
    ui.hits=ui.hits or {}
    local hit=ui.hits[font]
    if hit==false then return end
    if not hit then
        hit=CreateFrame("Frame",nil,ui.frame)
        hit:Hide()
        -- Only motion is enabled. Do not fall back to click-hungry
        -- EnableMouse or alter the protected Blizzard item button.
        if type(hit.SetMouseClickEnabled)~="function" or type(hit.SetMouseMotionEnabled)~="function"
            or not pcall(hit.SetMouseClickEnabled,hit,false) or not pcall(hit.SetMouseMotionEnabled,hit,true)
            or safe(hit.IsMouseClickEnabled,hit)==true then
            if hit.EnableMouse then hit:EnableMouse(false) end
            ui.hits[font]=false
            return
        end
        if hit.SetPropagateMouseMotion then safe(hit.SetPropagateMouseMotion,hit,true) end
        hit:SetScript("OnEnter",function(self) startHover(ui,self) end)
        hit:SetScript("OnLeave",stopHover)
        hit:SetScript("OnHide",stopHover)
        ui.hits[font]=hit
    end
    if hit.peer~=peer then stopHover(hit);hit.peer=peer end
    hit:ClearAllPoints()
    local anchor=point=="BOTTOM" and "CENTER" or point
    hit:SetPoint(anchor,font,anchor,0,0)
    hit:SetSize(math.max(1,width),height)
    hit:Show()
end
local function hideHit(ui,font)
    local hit=ui.hits and ui.hits[font]
    if hit then stopHover(hit);hit.peer=nil;hit:Hide() end
end
local function make(slot)
    local overlay=CreateFrame("Frame",nil,UIParent)
    if overlay.SetClipsChildren then overlay:SetClipsChildren(false) end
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
    overlay:Hide()
    return {frame=overlay,value=value,badge=badge,detail=detail,secondary=secondary,slot=slot,
        detailRows={detail},gemRows={secondary}}
end
local function hide()
    stopHover()
    for _,ui in pairs(displays) do ui.frame:Hide() end
end
local function visibleSlot(token)
    local slot=_G["Character"..token]
    if not shown(slot) then return end
    local id=safe(slot.GetID,slot)
    local native=safe(GetInventorySlotInfo,token)
    if integer(id,40) and (native==nil or native==id) then return slot,id,native==id end
end
local function scaleFor(slot)
    local source=safe(slot.GetEffectiveScale,slot)
    local dest=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    local ratio=type(source)=="number" and type(dest)=="number" and dest>0 and source/dest
    if ratio and ratio>=.3 and ratio<=3 then return ratio end
    return 1
end
local wrapNote,drawTrack
local function setup(ui,side,levelText,primary,gemText,missing,ilvlSize,noteSize,peer)
    local f=ui.frame
    stopHover(ui)
    if ui.bridge then ui.bridge:Hide() end
    f:SetScale(scaleFor(ui.slot))
    local slotWidth=safe(ui.slot.GetWidth,ui.slot)
    if type(slotWidth)~="number" or slotWidth<26 or slotWidth>70 then slotWidth=40 end
    local badgeWidth=math.min(slotWidth-2,math.max(23,math.ceil(ilvlSize*2.30)))
    local badgeFont=fit(ui.value,levelText,ilvlSize,badgeWidth-4,1)
    ui.badge:SetSize(badgeWidth,badgeFont+3)

    -- A frame can be visible while coordinates are unreadable. Its
    -- fallback also uses one font region per line, not native multiline.
    local bottom,left=side=="bottom",side=="left"
    local limit=bottom and math.max(64,slotWidth+22) or 116
    local caption=primary~="" and primary or gemText
    local gem=primary~="" and gemText~="" and gemText or ""
    if bottom and (missing or primary=="") then caption=warningCaption(caption) end
    if bottom then gem=warningCaption(gem) end
    local a=wrapNote(ui.detail,caption,limit,noteSize)
    local g=wrapNote(ui.secondary,gem,limit,noteSize)
    local gh=g.height>0 and g.height+2 or 0
    local width=math.max(a.width,g.width,1)
    local y=bottom and 9 or -(a.height+gh)*.5
    local point=bottom and "BOTTOM" or left and "LEFT" or "RIGHT"
    local target=bottom and "TOP" or left and "RIGHT" or "LEFT"
    local dx=bottom and 0 or left and 15 or -15
    local closest=bottom and missing and gh>0
    drawTrack(ui,ui.detailRows,a,noteSize,width,point,target,dx,y+(closest and 0 or gh),missing or primary=="",peer)
    drawTrack(ui,ui.gemRows,g,noteSize,width,point,target,dx,y+(closest and a.height+2 or 0),true)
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
wrapNote=function(font,caption,width,size)
    sizeFont(font,size)
    local lines,used,height,fractured={},0,size+4,false
    local function measure(line)
        return math.ceil(widthOf(font,line))+6 -- outline and fractional scale rounding
    end
    local function emit(line)
        if line~="" then
            lines[#lines+1]=line
            used=math.max(used,measure(line))
            height=math.max(height,lineHeight(font,size))
        end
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
                    -- Narrow fallbacks can split only at a glyph.
                    -- Prefer an unbroken native word in the pack score.
                    fractured=true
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
    return {width=used,height=#lines*height,rows=lines,lineHeight=height,fractured=fractured}
end
drawTrack=function(ui,fonts,layout,size,width,point,target,dx,base,isRed,peer)
    fonts.count=#layout.rows
    for i,line in ipairs(layout.rows) do
        local font=fonts[i]
        if not font then font=noteFont(ui.frame);fonts[i]=font end
        local y=base+(#layout.rows-i)*layout.lineHeight
        if point~="BOTTOM" then y=y+layout.lineHeight*.5 end
        font:ClearAllPoints()
        font:SetSize(width,layout.lineHeight)
        font:SetWordWrap(false)
        if font.SetMaxLines then font:SetMaxLines(1) end
        if font.SetJustifyV then font:SetJustifyV("MIDDLE") end
        font:SetJustifyH(point=="BOTTOM" and "CENTER" or point)
        sizeFont(font,size)
        font:SetText(line)
        if isRed then font:SetTextColor(1,.39,.44) else font:SetTextColor(.50,.96,.58) end
        font:SetPoint(point,ui.frame,target,dx,y)
        local glyphWidth=math.ceil(widthOf(font,line))+4
        noteHit(ui,font,point,math.min(width,glyphWidth),layout.lineHeight,peer)
    end
    for i,font in ipairs(fonts) do
        font:SetShown(i<=fonts.count)
        if i>fonts.count then hideHit(ui,font) end
    end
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
local function notesPlace(x,w,h,natural,wall,blocked,bottom,scale,allowDistant)
    local bestX,bestY,score
    local preferred=math.max(wall.l+3,math.min(x,wall.r-3-w))
    local function try(x)
        x=math.max(wall.l+3,math.min(x,wall.r-3-w))
        local drift=math.abs(x-preferred)
        -- A label can move sideways to use a real gap, but never so far
        -- that it appears to belong to another set of gear slots.
        if not allowDistant and drift>(bottom and 35 or 34)*scale then return end
        local y=notesY(x,x+w,h,natural,wall,blocked,bottom)
        local cost=y and (math.abs(y-natural)*(bottom and 1.4 or 1)+drift*(bottom and .65 or 2.1))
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

local function noteBridge(ui,r,x,y,w,h,side)
    local bottom,left=side=="bottom",side=="left"
    local midX,midY=(r.l+r.r)*.5,(r.b+r.t)*.5
    local sx,sy=bottom and midX or left and r.r or r.l,bottom and r.t or midY
    local ex=bottom and x+w*.5 or left and x or x+w
    local ey=bottom and y-2 or math.max(y+2,math.min(midY,y+h-2))
    if (bottom and ey-sy<=18*r.s and math.abs(ex-sx)<=10*r.s
        or not bottom and math.abs(ey-sy)<=10*r.s and math.abs(ex-sx)<=18*r.s) then
        if ui.bridge then ui.bridge:Hide() end
        return
    end
    local line=ui.bridge
    if not line and type(ui.frame.CreateLine)=="function" then
        line=safe(ui.frame.CreateLine,ui.frame,nil,"ARTWORK")
        if not line or type(line.SetStartPoint)~="function" or type(line.SetEndPoint)~="function"
            or type(line.SetThickness)~="function" or type(line.SetColorTexture)~="function" then return end
        line:SetThickness(1.2)
        line:SetColorTexture(.94,.76,.42,.65)
        ui.bridge=line
    end
    if not line then return end
    line:SetStartPoint("CENTER",ui.frame,(sx-midX)/r.s,(sy-midY)/r.s)
    line:SetEndPoint("CENTER",ui.frame,(ex-midX)/r.s,(ey-midY)/r.s)
    line:Show()
end
local lastNoteLayout
local function packNotes(notes,native,wall,size)
    local key={tostring(size)}
    for _,r in ipairs(native) do
        key[#key+1]=("%s:%.2f:%.2f:%.2f:%.2f:%.4f"):format(r.side,r.l-wall.l,r.r-wall.l,r.b-wall.b,r.t-wall.b,r.s)
    end
    for _,e in ipairs(notes) do
        key[#key+1]=table.concat({e.token,e.primary,e.gems,e.missing and "1" or "0",e.peer and "pair" or ""},"\030")
    end
    key[#key+1]=("%.2f:%.2f"):format(wall.r-wall.l,wall.t-wall.b)
    key=table.concat(key,"\031")
    if key==lastNoteLayout then return end
    lastNoteLayout=key
    stopHover()
    local blocked={}
    for _,r in ipairs(native) do blocked[#blocked+1]=r end
    -- Reserve the weapon cluster first, then pair body notes by height
    -- rather than letting one side claim the whole middle of the panel.
    local order={}
    local lo,hi,spacing
    local centers={}
    for _,r in ipairs(native) do
        if r.side=="bottom" then centers[#centers+1]=(r.l+r.r)*.5 end
    end
    table.sort(centers)
    for i=2,#centers do
        local delta=centers[i]-centers[i-1]
        if delta>0 then spacing=math.min(spacing or delta,delta) end
    end
    for _,e in ipairs(notes) do
        order[#order+1]=e
        if e.rect.side=="bottom" then
            lo=math.min(lo or e.rect.l,e.rect.l)
            hi=math.max(hi or e.rect.l,e.rect.l)
        end
    end
    table.sort(order,function(a,b)
        local x,y=a.rect,b.rect
        if (x.side=="bottom")~=(y.side=="bottom") then return x.side=="bottom" end
        if x.side=="bottom" and y.side=="bottom" then
            local xc,yc=x.l~=lo and x.l~=hi,y.l~=lo and y.l~=hi
            if xc~=yc then return not xc end -- leave middle-note caption room
            if (a.missing==true)~=(b.missing==true) then return a.missing==true end
            return x.l<y.l
        end
        if x.t~=y.t then return x.t>y.t end
        -- At the same height reserve space for the more constrained
        -- multi-line note before a one-line warning can split its gap.
        local aw,bw=#a.primary+#a.gems,#b.primary+#b.gems
        if aw~=bw then return aw>bw end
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
            -- Independent rows already handle wraps. Let short warnings
            -- fit one line when that keeps the label closer to its item.
            local mid=(r.l+r.r)/2
            local center=e.peerRect and (mid+(e.peerRect.l+e.peerRect.r)/2)/2 or mid
            local x,y,w,h,a,g
            local score,seen
            seen={}
            -- Try reflowing width as well as moving. The font size never
            -- changes between candidates; prefer fewer lines near the slot.
            local lane=bottom and spacing and spacing*1.75 or nil
            local compact=lane and math.max(64,math.floor(lane/s)) or 62
            local longWeapon=bottom and not e.missing and #e.primary>40
            local wideLimit=math.max(limit,math.min(bottom and 188 or 205,span))
            for i,b in ipairs({limit,math.min(limit,111),math.min(limit,85),math.min(limit,compact+7),
                math.min(limit,compact),wideLimit,math.min(wideLimit,177),wideLimit,limit,math.min(limit,111),
                math.min(limit,85)}) do
                -- Reflow broader only if no ordinary local track fits.
                -- Last resort: an in-window nearby gap beats drawing
                -- above the character panel; retain its ownership cue.
                if (i==6 and not longWeapon or i==8 and not longWeapon) and score and score<10000 then break end
                local allowDistant=i>=8
                local widthKey=allowDistant and -b or b
                if not seen[widthKey] then
                    seen[widthKey]=true
                    local pa=wrapNote(ui.detail,primary,b,size)
                    local pg=gem and wrapNote(ui.secondary,gem,b,size)
                    local pw=math.max(pa.width,pg and pg.width or 0)*s
                    local ph=(pa.height+(pg and pg.height+2 or 0))*s
                    local px=bottom and center-pw/2 or leftSide and r.r+gap or r.l-pw-gap
                    local ny=bottom and r.t+gap or (r.b+r.t-ph)/2
                    local bx,by,overflow=notesPlace(px,pw,ph,ny,wall,blocked,bottom,s,allowDistant)
                    local broken=(pa.fractured or pg and pg.fractured) and 27*s or 0
                    -- A compact two-line note leaves room for its two
                    -- neighboring weapon labels, rather than forcing all
                    -- of them onto vertically remote shelf positions.
                    local wide=lane and math.max(0,pw-lane)*.35 or 0
                    local cost=(overflow and 10000 or 0)+math.abs(by-ny)*(bottom and 1.4 or 1)
                        +math.abs(bx-px)*(bottom and .65 or 2.1)+ph*.65+broken+wide+(allowDistant and (longWeapon and 12 or 150) or 0)
                    if not score or cost<score then score,x,y,w,h,a,g=cost,bx,by,pw,ph,pa,pg end
                    if not longWeapon and not overflow and by==ny and bx==px and broken==0 and wide==0 then break end
                end
            end
            blocked[#blocked+1]={l=x,r=x+w,b=y,t=y+h}
            noteBridge(ui,r,x,y,w,h,side)
            local point=bottom and "BOTTOM" or leftSide and "LEFT" or "RIGHT"
            local target=bottom and "TOP" or leftSide and "RIGHT" or "LEFT"
            local dx=(bottom and x+w*.5-mid or leftSide and x-r.r or x+w-r.l)/s
            local dy=(y-(bottom and r.t or (r.b+r.t)*.5))/s
            -- Both still belong to the same slot. If an enchant and
            -- a gem are missing, keep the enchant warning nearest the icon.
            local closest=bottom and e.missing and g
            if g then drawTrack(ui,ui.gemRows,g,size,w/s,point,target,dx,dy+(closest and a.height+2 or 0),true) end
            drawTrack(ui,ui.detailRows,a,size,w/s,point,target,dx,dy+(not closest and g and g.height+2 or 0),
                e.missing or e.primary=="",e.peer)
    end
end
local function eligible(token,link,iLevel,id,exactItem)
    if not iLevel then return false end -- native item metadata is not ready
    local reported,_,_,inventory,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    if exactItem and reported~=id then return false end
    local bucket=armorTargets[token]
    if bucket and bucket[inventory] and class==4 then
        if token=="BackSlot" then return sub==0 or sub==1 end
        return sub==1 or sub==2 or sub==3 or sub==4
    end
    if token=="SecondaryHandSlot" and inventory=="INVTYPE_SHIELD" then return class==4 and sub==6 end
    if reported==id and class==2 and melee[sub] then
        if token=="MainHandSlot" then
            local one=oneHandMelee[sub]==true and (inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_WEAPONMAINHAND")
            return one or (inventory=="INVTYPE_2HWEAPON" and not oneHandMelee[sub]),one
        end
        if token=="SecondaryHandSlot" then
            local one=oneHandMelee[sub]==true and (inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_WEAPONOFFHAND")
            return one,one
        end
    end
    return false
end
local function weaponInstant(ok,...)
    if not ok then return end
    local count=select("#",...)
    local absent=count<=7
    for i=1,count do
        local v=select(i,...)
        if not plain(v) or v~=nil then absent=false;break end
    end
    -- A successful no-value or explicit nil packet is a pending read,
    -- not a negative type result. Opaque, partial, or contradictory
    -- metadata is not a receipt.
    if absent then return nil,nil,nil,nil,nil,nil,nil,true end
    local a,b,c,d,e,f,g=...
    return own(a),own(b),own(c),own(d),own(e),own(f),own(g)
end
local function weaponSkill(token,link,id,memo,allowReceipt)
    if token~="MainHandSlot" and token~="SecondaryHandSlot" and token~="RangedSlot" then return end
    local fn=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if type(fn)~="function" then return end
    local reported,_,_,loc,_,class,sub,noResult=weaponInstant(pcall(fn,link))
    if allowReceipt and noResult then return nil,"item" end
    local line=weaponSkillLines[sub]
    if reported~=id or class~=2 or not line then return end
    if token=="RangedSlot" then
        if not rangedSkillTypes[sub] or (loc~="INVTYPE_RANGED" and loc~="INVTYPE_RANGEDRIGHT"
            and (sub~=16 or loc~="INVTYPE_THROWN")) then return end
    elseif rangedSkillTypes[sub] or (loc~="INVTYPE_WEAPON" and (token=="MainHandSlot"
        and loc~="INVTYPE_2HWEAPON" and loc~="INVTYPE_WEAPONMAINHAND"
        or token=="SecondaryHandSlot" and loc~="INVTYPE_WEAPONOFFHAND")) then return end
    if memo[line]=="pending_skill" then return nil,allowReceipt and "skill" or nil end
    if memo[line]~=nil then return memo[line] or nil end
    memo[line]=false
    local reader=C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
    if type(reader)~="function" then return end
    local skill,_,_,_,_,_,_,noSkill=weaponInstant(pcall(reader,line))
    if noSkill then
        -- A typed equipped weapon may load before its skill line packet.
        -- Only an ordinary wholly absent native result can defer this
        -- exact slot; never retry restricted or contradictory metadata.
        memo[line]="pending_skill"
        return nil,allowReceipt and "skill" or nil
    end
    local rank,cap=field(skill,"rank"),field(skill,"maxRank")
    local name=norm(field(skill,"name"))
    if field(skill,"skillID")~=line or field(skill,"isHeader")~=false or not name
        or not integer(cap,9999) or type(rank)~="number" or rank<0 or rank>cap or rank%1~=0 then return end
    local value={label=name,rank=rank}
    memo[line]=value
    return value
end
local equippedWeaponSlots={{16,"MainHandSlot"},{17,"SecondaryHandSlot"},{18,"RangedSlot"}}
local function retryableWeaponLink(link)
    -- Only a whole, bounded equipped hyperlink can bind the follow-up.
    local payload=link:match("^|cnIQ%d+:?|Hitem:(%d+:[%d:%-]*)|h%[[^|]+%]|h|r$")
        or link:match("^|c%x%x%x%x%x%x%x%x|Hitem:(%d+:[%d:%-]*)|h%[[^|]+%]|h|r$")
    if not payload or #payload>512 then return false end
    local _,fields=payload:gsub(":",":")
    return fields>=12 and fields<=63
end
function AT.GetCharacterEquippedWeaponSkills()
    local out={}
    local supported,_,build=knownRules(equippedWeaponSkillBuilds)
    if not supported then return out end
    local memo,receipts={},{}
    for _,slot in ipairs(equippedWeaponSlots) do
        local native=safe(GetInventorySlotInfo,slot[2])
        if native==nil or native==slot[1] then
            local link=safe(GetInventoryItemLink,"player",slot[1])
            local id=itemPayload(link)
            if id then
                local known,pending=weaponSkill(slot[2],link,id,memo,weaponSkillRetryBuilds[build]==true and native==slot[1])
                if known then out[#out+1]={slot=slot[1],label=known.label,rank=known.rank}
                elseif pending and retryableWeaponLink(link) then
                    -- At most the three exact equipped slots; equal base
                    -- IDs still carry their own slot and full item link.
                    receipts[#receipts+1]={slot=slot[1],id=id,link=link,kind=pending}
                end
            end
        end
    end
    return out,#receipts>0 and receipts or nil
end
function AT.ResolveCharacterEquippedWeaponSkill(receipt)
    local slotID,id,wanted=field(receipt,"slot"),field(receipt,"id"),field(receipt,"link")
    if not (integer(slotID,18) and integer(id,2147483647) and text(wanted)) then return end
    local supported,_,build=knownRules(equippedWeaponSkillBuilds)
    if not supported or not weaponSkillRetryBuilds[build] then return end
    for _,slot in ipairs(equippedWeaponSlots) do
        if slot[1]==slotID then
            if safe(GetInventorySlotInfo,slot[2])~=slot[1] then return end
            local link=safe(GetInventoryItemLink,"player",slot[1])
            if link~=wanted or itemPayload(link)~=id then return end
            local known=weaponSkill(slot[2],link,id,{})
            if known then return {slot=slot[1],label=known.label,rank=known.rank} end
            return
        end
    end
end
local function scopeTarget(link,id,iLevel)
    if not iLevel then return false end
    local reported,_,_,inventory,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    return reported==id and class==2 and scopeSubclasses[sub]==true
        and (inventory=="INVTYPE_RANGED" or inventory=="INVTYPE_RANGEDRIGHT")
end
local socketTypes={"RED","YELLOW","BLUE","META","PRISMATIC","COGWHEEL","HYDRAULIC"}
local function emptySocket(caption)
    for _,kind in ipairs(socketTypes) do
        if caption==own(_G["EMPTY_SOCKET_"..kind]) then return true end
    end
    return false
end
-- The same base item can be equipped with different permanent enchants
-- and sockets. A positively conflicting enhancement payload is not the
-- current item's tooltip, even if the native packet's base ID matches.
local function enhancementIdentity(link)
    if not plain(link) or not text(link) then return end
    local payload=link:match("|Hitem:([^|]+)|h")
    if not payload then return end
    local fields={}
    for value in (payload..":"):gmatch("([^:]*):") do
        if value~="" and (#value>10 or not value:match("^%d+$")) then return end
        fields[#fields+1]=tonumber(value) or 0
        if #fields==6 then break end
    end
    if #fields~=6 or not integer(fields[1],2147483647) then return end
    for i=2,6 do
        if fields[i]<0 or fields[i]>2147483647 then return end
    end
    -- Normalize empty/zero link fields. Link tint, player level and
    -- presentation-only metadata do not change these enhancements.
    return table.concat(fields,":")
end
local function conflictingEnhancements(info,link)
    local expected=enhancementIdentity(link)
    if not expected or not plain(info) or type(info)~="table" then return end
    local witness=field(info,"hyperlink")
    if not plain(info.hyperlink) then return true end
    if witness~=nil then
        -- An explicit present but unreadable item link cannot support
        -- a typed enchant or gem line on the current exact loadout.
        return enhancementIdentity(witness)~=expected
    end
    local guid=field(info,"guid")
    if text(guid) and #guid<=64 and guid:match("^Item%-%d+%-%d+%-%x+$") then
        local linked=safe(C_Item and C_Item.GetItemLinkByGUID,guid)
        local actual=enhancementIdentity(linked)
        if actual and actual~=expected then return true end
    end
end
local function enchantData(slot,id,verifyAbsence,capture,exactLink)
    -- Pull the real equipped item's structured data; never touch a visible
    -- or hidden GameTooltip or compare arbitrary green text.
    local getter=C_TooltipInfo and C_TooltipInfo.GetInventoryItem
    if type(getter)~="function" then return end
    local ok,info=pcall(getter,"player",slot)
    if not ok or not plain(info) then return nil,nil,true end
    if info==nil then return nil,nil,nil,nil,nil,true end
    local lines,reported=field(info,"lines"),field(info,"id")
    -- A competing tooltip witness may be stale during a gear swap.
    if not plain(info) or type(info)=="table" and not plain(info.id)
        or reported~=nil and reported~=id then return nil,nil,true,nil,nil,nil,true end
    if exactLink and conflictingEnhancements(info,exactLink) then return nil,nil,true,nil,nil,nil,true end
    if type(lines)~="table" then return end
    -- An exactly typed current item with an explicitly empty line table
    -- proves no tooltip was rendered, not that no enchant exists. The
    -- existing exact equipped-link read may corroborate this pending packet.
    if capture and reported==id and field(info,"type")==0 and next(lines)==nil
        and plain(info.hyperlink) and info.hyperlink==nil and plain(info.guid) and info.guid==nil then
        return nil,nil,nil,nil,nil,true
    end
    local kinds=Enum and Enum.TooltipDataLineType
    local ench,gem=field(kinds,"ItemEnchantmentPermanent"),field(kinds,"GemSocket")
    local labels,seen={},{}
    local n,permanent
    local verified=verifyAbsence and reported==id and integer(#lines,64) and integer(ench,1024)
    local function add(s)
        if s then
            for row in (s:gsub("|n","\n").."\n"):gmatch("(.-)\n") do
                local value=norm(row)
                if value and not seen[value] then labels[#labels+1]=value;seen[value]=true end
            end
        end
    end
    for i=1,math.min(#lines,64) do
        local line=field(lines,i)
        local kind=field(line,"type")
        local value=norm(field(line,"leftText"))
        if verified and not (type(kind)=="number" and kind>=0 and kind<=1024 and kind%1==0) then verified=false end
        if ench~=nil and kind==ench then
            -- A typed permanent line with unreadable text is not absence.
            permanent=true
            local right=norm(field(line,"rightText"))
            add(value and right and value~=right and (value.." "..right) or value or right)
        elseif value and gem~=nil and kind==gem and emptySocket(value) then
            n=(n or 0)+1
        end
    end
    return #labels>0 and table.concat(labels,"\n") or nil,(n and n<=4) and n or nil,permanent,verified==true,capture and info or nil
end
-- A native inventory tooltip can return no rows while slot data loads.
-- A *returned nil*, not an error/protected/stale packet, permits one
-- alternate read of the exact current equipped item link. Restrict
-- to the same proven ordinary armor and weapon targets as the primary
-- structured tooltip; a nil inventory packet alone proves nothing.
local function typedEmptyEquipmentLink(token,slot,link,id)
    if not (armorTargets[token] or token=="MainHandSlot" or token=="SecondaryHandSlot" or token=="RangedSlot")
        or not empty71542Payload(link) then return end
    if safe(GetInventoryItemLink,"player",slot)~=link then return end
    local info=safe(C_TooltipInfo and C_TooltipInfo.GetHyperlink,link)
    if safe(GetInventoryItemLink,"player",slot)~=link then return end
    return current71542Enchant(token,link,id,info,true)
end
local function itemLevelRead(requireAbsence,fn,...)
    if not requireAbsence then local value=safe(fn,...);return value end
    if type(fn)~="function" then return end
    local ok,value,preview,sparse=pcall(fn,...)
    if ok and plain(value) then
        return value,value==nil and plain(preview) and preview==nil and plain(sparse) and sparse==nil
    end
end
local function liveItemLevel(slot,link,requireAbsence)
    local level,noCurrent,noDetail
    local at=safe(ItemLocation and ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot)
    if at then level,noCurrent=itemLevelRead(requireAbsence,C_Item and C_Item.GetCurrentItemLevel,at) end
    if not integer(level,9999) then
        level,noDetail=itemLevelRead(requireAbsence,C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,link)
    end
    if integer(level,9999) then return level end
    return nil,noCurrent==true and noDetail==true
end
local function gearOwner()
    local guid=safe(UnitGUID,"player")
    local ch=_G.CharacterFrame
    if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") and type(AT.char)=="table"
        and ch and shown(ch) and field(ch,"activeSubframe")=="PaperDollFrame"
        and paper==_G.PaperDollFrame and shown(paper) then return ch,AT.char,guid end
end
-- A rigid movement of the entire paper doll is not a new gear layout.
-- All note/bridge/badge anchors already follow their exact slot. Only
-- retain that layout when every measured blocker and native root has
-- the same translation, unchanged dimensions/scale and same identity.
local function translationBounds(frame)
    local source=safe(frame and frame.GetEffectiveScale,frame)
    local dest=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    local ratio=type(source)=="number" and type(dest)=="number" and dest>0 and source/dest
    if not (ratio and ratio>=.3 and ratio<=3) then return end
    return bounds(frame)
end
local function captureCombatLayout(ch,visible,geometry)
    local original={character=translationBounds(ch),paper=translationBounds(paper),
        host=CharacterFrameLeftPaneHost,slots={}}
    if not original.character or not original.paper then return end
    if original.host then
        original.hostRect=translationBounds(original.host)
        if not original.hostRect then return end
    end
    for token,info in pairs(visible) do
        local r,now=geometry[token],translationBounds(info[1])
        if not (r and now and r.l==now.l and r.r==now.r and r.b==now.b and r.t==now.t and r.s==now.s) then return end
        original.slots[token]={button=info[1],slot=info[2],rect=r}
    end
    if next(original.slots) then return original end
end
local function translatedLayout(receipt)
    local original=receipt.layout
    if not original or original.host~=CharacterFrameLeftPaneHost then return end
    local ch=translationBounds(receipt.frame)
    if not ch or ch.s~=original.character.s then return end
    local dx,dy=ch.l-original.character.l,ch.b-original.character.b
    if dx==0 and dy==0 then return end
    local function same(now,old)
        -- UI coordinates can introduce subpixel roundoff after movement.
        return now and old and now.s==old.s
            and math.abs(now.l-old.l-dx)<.01 and math.abs(now.r-old.r-dx)<.01
            and math.abs(now.b-old.b-dy)<.01 and math.abs(now.t-old.t-dy)<.01
    end
    if not same(ch,original.character) or not same(translationBounds(paper),original.paper)
        or original.host and not same(translationBounds(original.host),original.hostRect) then return end
    for _,known in ipairs(slots) do
        local token=known[1]
        local before=original.slots[token]
        local button,slot=visibleSlot(token)
        if before then
            if button~=before.button or slot~=before.slot
                or not same(translationBounds(button),before.rect) then return end
        elseif button then return end
    end
    return same
end
local function paintCombat(slotID,observeReopen,wake)
    -- A real newer inventory/panel event owns its own paint; never allow
    -- the older item-data callback to overwrite it after a reentrant read.
    if combatItemWake and wake~=combatItemWake then combatItemWake.superseded=true end
    stopHover()
    local receipt=renderReceipt
    local ch,character,guid=gearOwner()
    local checkLevel,checkDetail=toggles()
    if not (receipt and (checkLevel or checkDetail) and ch and receipt.frame==ch and receipt.character==character
        and receipt.guid==guid and receipt.paper==paper and receipt.db==AT.db
        and receipt.level==checkLevel and receipt.detail==checkDetail) then hide();return end
    local checked,geometryPending={},false
    local translated,checkedTranslation
    local function currentWake()
        if not wake then return true end
        if wake.superseded or combatItemWake~=wake or renderReceipt~=receipt or revision~=wake.rev
            or not watching or not combat() then return false end
        local currentReader=GetInventoryItemLink
        if not plain(currentReader) or not rawequal(currentReader,wake.reader) then return false end
        local frame,owner,id=gearOwner()
        local level,detail=toggles()
        return frame==receipt.frame and owner==receipt.character and id==receipt.guid
            and receipt.paper==paper and receipt.db==AT.db and receipt.level==level and receipt.detail==detail
            and renderReceipt==receipt and revision==wake.rev and not wake.superseded
            and plain(GetInventoryItemLink) and rawequal(GetInventoryItemLink,wake.reader)
    end
    local function sameBounds(a,b)
        return a and b and a.l==b.l and a.r==b.r and a.t==b.t and a.b==b.b and a.s==b.s
    end
    local function sameSlot(ui)
        local ok=checked[ui]
        if ok~=nil then return ok end
        local rect=ui.combatRect
        local button,slot=visibleSlot(ui.token)
        local bound=button==ui.slot and slot==ui.slotID and rect
        local now=bound and bounds(button)
        local link,cold,reader
        if (now or observeReopen and bound) and currentWake() then
            reader=GetInventoryItemLink
            if plain(reader) and type(reader)=="function" then
                local accepted,value=pcall(reader,"player",slot)
                if accepted and plain(value) then link=value;cold=value==nil end
            end
        end
        if wake then
            -- The item reader can synchronously retire the previous paper
            -- doll or change the exact slot binding/geometry. No old show.
            if not currentWake() then checked[ui]=false;return false end
            local currentButton,currentSlot=visibleSlot(ui.token)
            if currentButton~=button or currentSlot~=slot or not sameBounds(now,bounds(currentButton))
                or not currentWake() then checked[ui]=false;return false end
        end
        -- Only a successfully returned ordinary nil may arm a finite
        -- native item-result retry. Opaque/refused/missing reads do not.
        local pending=now and cold and itemPayload(ui.link)
        local old=wake and wake.targets[ui] or ui.pendingCombatItem
        if pending and plain(reader) and plain(GetInventoryItemLink) and rawequal(reader,GetInventoryItemLink) then
            if wake then
                if old and old.id==pending and old.receipt==receipt and old.reader==reader and old.tries<2 then
                    ui.pendingCombatItem=old
                else ui.pendingCombatItem=nil end
            else
                ui.pendingCombatItem={id=pending,reader=reader,receipt=receipt,rev=revision,tries=0}
            end
        else ui.pendingCombatItem=nil end
        ok=not not (now and link and link==ui.link and now.l==rect.l and now.r==rect.r
            and now.t==rect.t and now.b==rect.b and now.s==rect.s)
        if not ok and now and link==ui.link then
            if not checkedTranslation then translated=translatedLayout(receipt);checkedTranslation=true end
            if translated and translated(now,rect) then ok=true end
        end
        if observeReopen and link and link==ui.link and not ok then geometryPending=true end
        if wake and ok then wake.bounds[ui]=now end
        checked[ui]=ok
        return ok
    end
    for _,ui in pairs(displays) do
        local peer=ui.peer
        if wake and (wake.targets[ui] or peer and wake.targets[peer])
            or not wake and (not slotID or ui.slotID==slotID or peer and peer.slotID==slotID) then
            local visible=sameSlot(ui) and (not peer or sameSlot(peer))
            if wake then
                if not currentWake() then return end
                wake.paint[ui]=visible
            elseif visible then ui.frame:Show() else ui.frame:Hide() end
        end
    end
    if wake then
        -- Read every target/peer before publishing any old cached visual.
        -- A later native read can invalidate geometry of an earlier slot.
        for ui,visible in pairs(wake.paint) do
            if not currentWake() then return end
            if visible then
                local button,slot=visibleSlot(ui.token)
                visible=button==ui.slot and slot==ui.slotID and sameBounds(wake.bounds[ui],bounds(button))
                local peer=ui.peer
                if visible and peer then
                    button,slot=visibleSlot(peer.token)
                    visible=button==peer.slot and slot==peer.slotID and sameBounds(wake.bounds[peer],bounds(button))
                end
                if not currentWake() then return end
            end
            if visible then ui.frame:Show() else ui.frame:Hide() end
        end
    end
    return geometryPending
end
local paint
local gearSettlement
local function settleVisibleGear(wants,signature)
    -- The ordinary item-data event is preferred. Some native tooltip
    -- packets settle without one; let only the current visible paper doll
    -- recheck within a finite opening/equipment generation.
    if #wants==0 then gearSettlement=nil;return end
    if not (watching and C_Timer and type(C_Timer.After)=="function") then return end
    local ch,character,guid=gearOwner()
    if not ch then return end
    local lease=gearSettlement
    if not lease or lease.rev~=revision or lease.paper~=paper or lease.ch~=ch
        or lease.character~=character or lease.guid~=guid or lease.db~=AT.db or lease.signature~=signature then
        lease={rev=revision,paper=paper,ch=ch,character=character,guid=guid,db=AT.db,signature=signature,attempt=0}
        gearSettlement=lease
    end
    lease.wants=wants
    local now=nativeTime()
    if lease.waiting then
        local old=lease.waiting
        if now and old.started and (now<old.started or now>=old.started+old.delay+.5) then
            lease.waiting=nil;lease.attempt=lease.attempt+1
        else
            if now and not old.started then old.started=now end
            return
        end
    end
    if lease.attempt>=5 then return end
    local delay=.5*2^lease.attempt
    local ticket={started=now,delay=delay}
    lease.waiting=ticket
    local armed,premature
    local ok,result=pcall(C_Timer.After,delay,function()
        if armed==nil then premature=true;return end
        if not armed or gearSettlement~=lease or lease.waiting~=ticket then return end
        lease.waiting=nil
        local _,detail=toggles()
        if not (watching and detail and not queued and not combat() and revision==lease.rev
            and paper==lease.paper and AT.db==lease.db) then return end
        local owner,who,key=gearOwner()
        if owner~=lease.ch or who~=lease.character or key~=lease.guid then return end
        for _,r in ipairs(lease.wants) do
            local button,slot,native=visibleSlot(r.token)
            if button~=r.button or slot~=r.slot or not native
                or safe(GetInventoryItemLink,"player",slot)~=r.link then return end
        end
        lease.attempt=lease.attempt+1
        paint()
    end)
    armed=ok and plain(result) and result~=false and not premature
    if not armed and lease.waiting==ticket then
        -- A failed optional timer must not suppress later real item events.
        -- Do not retry inline or extend the finite settlement budget.
        lease.waiting=nil
        lease.attempt=lease.attempt+1
    end
end
paint=function()
    local checkLevel,checkDetail=toggles()
    if combat() then paintCombat();return end
    if not (checkLevel or checkDetail) or not shown(paper) then hide();return end
    renderReceipt=nil
    local rules,verifyAbsence,gearBuild
    if checkDetail then rules,verifyAbsence,gearBuild=knownRules(missingEnhancementBuilds) end
    local ch=_G.CharacterFrame
    local currentPositiveReceipt=gearBuild==71619 and paper==_G.PaperDollFrame and shown(ch)
        and field(ch,"activeSubframe")=="PaperDollFrame" and type(AT.char)=="table"
    local strict71542=gearBuild==71542 and paper==_G.PaperDollFrame and shown(ch)
        and field(ch,"activeSubframe")=="PaperDollFrame" and type(AT.char)=="table"
    local ilvlSize=points("characterGearILVLTextSize",12,9,16)
    local noteSize=points("characterEnhancementTextSize",11,9,15)
    local oldItems=items
    items={}
    local wall
    local native,geometry,notes,visible={},{},{},{}
    local entries,hands={},{}
    local settling,settlingKey={},{}
    if checkDetail then
        local l,r,b,t
        for _,known in ipairs(slots) do
            local name,side=known[1],known[2]
            local button,slot,nativeSlot=visibleSlot(name)
            if button then
                visible[name]={button,slot,nativeSlot}
                local rect=bounds(button)
                if rect then
                    rect.side=side;native[#native+1]=rect;geometry[name]=rect
                    l,r,b,t=math.min(l or rect.l,rect.l),math.max(r or rect.r,rect.r),
                        math.min(b or rect.b,rect.b),math.max(t or rect.t,rect.t)
                end
            end
        end
        local function holds(a)
            return a and a.l<=l+5 and a.r>=r-5 and a.b<=b+5 and a.t>=t-5
        end
        if l then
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
        else
            button,slot=visibleSlot(token)
            if button then visible[token]={button,slot};geometry[token]=bounds(button) end
        end
        local ui=displays[token]
        if ui and ui.slot~=button then stopHover(ui);ui.frame:Hide();ui=nil;displays[token]=nil end
        local link=slot and safe(GetInventoryItemLink,"player",slot)
        local id,enchant=itemPayload(link)
        if strict71542 and id then settlingKey[#settlingKey+1]=token.."="..link end
        local iLevel,label,gems,missing,oneHand,noItemLevel,noLevelWarning
        if id then
            items[id]=true
            local exactEmpty=strict71542 and visible[token][3] and enchant==0
            if checkLevel or rules then iLevel,noItemLevel=liveItemLevel(slot,link,checkLevel and exactEmpty) end
            if checkDetail then
                local tooltipUncertain,typedTooltip,proof,inventoryNoResult,identityConflict
                -- A missing optional badge cannot hide an otherwise proved warning.
                -- Only documented no-result reads and a direct matching item link
                -- qualify here; unreadable levels or GUID-only proof stay quiet.
                local capture=exactEmpty and (not checkLevel or iLevel or noItemLevel)
                label,gems,tooltipUncertain,typedTooltip,proof,inventoryNoResult,identityConflict=
                    enchantData(slot,id,verifyAbsence,capture,(strict71542 or currentPositiveReceipt) and visible[token][3] and link)
                local ranged=token=="RangedSlot"
                local scope=rules and ranged and scopeTarget(link,id,iLevel)
                local unnamed=not label and enchant and enchant>0
                if unnamed then label=("Enchant #%d"):format(enchant) end
                if not label and enchant==0 and rules and (not verifyAbsence or
                    typedTooltip and not tooltipUncertain and completeEmptyEnchantLink(link)) then
                    if scope and not tooltipUncertain then label,missing="Missing Scope",true
                    elseif not ranged then
                        local valid,one=eligible(token,link,iLevel,id,verifyAbsence)
                        local weapon=token=="MainHandSlot" or token=="SecondaryHandSlot"
                        if valid and (not weapon or not tooltipUncertain) then
                            label,missing,oneHand="Missing Enchant",true,one
                        end
                    end
                elseif not label and proof and not tooltipUncertain and (not noItemLevel or not gems) then
                    label,oneHand=current71542Enchant(token,link,id,proof,noItemLevel==true)
                    missing=label and true or nil
                    -- The exact identity/typed tooltip proved the warning;
                    -- the independent badge is still unavailable. Do not
                    -- displace an existing socket note or verified hand.
                    noLevelWarning=noItemLevel==true and missing==true
                elseif not label and capture and inventoryNoResult and not tooltipUncertain then
                    label,oneHand=typedEmptyEquipmentLink(token,slot,link,id)
                    missing=label and true or nil
                    noLevelWarning=noItemLevel==true and missing==true
                end
                local target=armorTargets[token] or token=="MainHandSlot" or token=="SecondaryHandSlot" or ranged
                if strict71542 and visible[token][3] and (identityConflict or unnamed or not label and target
                    and enchant==0 and empty71542Payload(link)) then
                    settling[#settling+1]={token=token,button=button,slot=slot,link=link}
                end
            end
            if not iLevel and (checkLevel or rules) and not combat() then requestGearData(C_Item,id) end
        end
        -- Metadata providers can deliver a native combat transition before
        -- this full paper-doll pass reaches its attached visual creation.
        if combat() then hide();return end
        local badge=checkLevel and iLevel
        if badge or label or gems then
            if not ui then ui=make(button);displays[token]=ui end
            if ui.link~=link or ui.slotID~=slot then stopHover(ui) end
            ui.pendingCombatItem=nil
            ui.token,ui.link,ui.slotID,ui.noLevelWarning=token,link,slot,noLevelWarning
            local entry={token=token,side=side,button=button,ui=ui,badge=badge,
                primary=label,gems=gems,missing=missing}
            entries[#entries+1]=entry
            if oneHand and not noLevelWarning then hands[token]=entry end
        elseif ui then stopHover(ui);ui.link,ui.slotID,ui.combatRect,ui.noLevelWarning=nil,nil,nil,nil;ui.frame:Hide() end
    end
    -- Verify both hands independently before consolidating presentation.
    -- A blank/unknown offhand, two-hander, shield or ranged item never
    -- becomes a member of the dual-wield warning. Keep gems separate.
    local main,off=hands.MainHandSlot,hands.SecondaryHandSlot
    if main and off and main.ui.slotID~=off.ui.slotID then
        main.peer=off.ui
        off.primary,off.missing=nil,nil
    end
    for _,entry in ipairs(entries) do
            if combat() then hide();return end
            local token,side,button,ui=entry.token,entry.side,entry.button,entry.ui
            local badge,label,gems,missing,peer=entry.badge,entry.primary,entry.gems,entry.missing,entry.peer
            local gemText=gems and (gems==1 and "Missing Gem" or ("Missing Gem x%d"):format(gems))
            local levelText=badge and tostring(badge) or ""
            local hostWidth=safe(CharacterFrameLeftPaneHost and CharacterFrameLeftPaneHost.GetWidth,CharacterFrameLeftPaneHost)
            local signature=table.concat({side,tostring(scaleFor(button)),tostring(hostWidth),ilvlSize,noteSize,
                levelText,label or "",gemText or "",
                missing and "missing" or "known",peer and "pair" or "",geometry[token] and "packed" or "local"},"\031")
            if ui.layout~=signature or ui.peer~=peer then
                setup(ui,side,levelText,label or "",gemText or "",missing,ilvlSize,noteSize,peer)
                ui.layout,ui.peer=signature,peer
                lastNoteLayout=nil
            end
            if wall and (label or gemText) and geometry[token] then
                notes[#notes+1]={ui=ui,token=token,rect=geometry[token],primary=label or "",gems=gemText or "",
                    missing=missing,peer=peer,peerRect=peer and geometry.SecondaryHandSlot}
            end
            ui.badge:SetShown(not not badge);ui.value:SetShown(not not badge)
            -- A verified missing enchant or scope is no less reliable
            -- because its unrelated iLvl badge did not resolve. Combat
            -- only reuses the exact same item, owner and measured layout.
            -- A verified iLvl badge also retains its unchanged slot when
            -- Show Enchants is disabled.
            ui.combatRect=(badge or label or gemText or hands[token])
                and (geometry[token] or badge and bounds(button)) or nil
            ui.frame:Show()
    end
    if combat() then hide();return end
    if wall then packNotes(notes,native,wall,noteSize) end
    if (checkLevel or checkDetail) and (rules or knownRules(gearCombatReceiptBuilds)) then
        local ch,character,guid=gearOwner()
        if ch then
            renderReceipt={frame=ch,character=character,guid=guid,db=AT.db,paper=paper,level=checkLevel,detail=checkDetail,
                layout=captureCombatLayout(ch,visible,geometry)}
        end
    end
    for id in pairs(oldItems) do if not items[id] then requested[id]=nil end end
    settleVisibleGear(settling,table.concat(settlingKey,"\031"))
end
local function queue()
    if not watching or not shown(paper) then return end
    local now=nativeTime()
    if queued then
        if now and queued.started and (now<queued.started or now-queued.started>=.5) then queued=false
        else if now and not queued.started then queued.started=now end;return end
    end
    local rev=revision
    local ticket={started=now};queued=ticket
    local arming,premature=true,false
    local function refresh()
        if rev~=revision or queued~=ticket then return end
        if arming then premature=true;return end
        queued=false
        if watching and shown(paper) then paint() end
    end
    local ok,result
    if C_Timer and type(C_Timer.After)=="function" then ok,result=pcall(C_Timer.After,0,refresh) end
    arming=false
    if ok and plain(result) and result~=false and not premature then queueFallbackAt=nil;return end
    if queued~=ticket then return end
    -- Rejected native coalescing may paint once, then wait for a later
    -- actual event or recovered timer. A stale rejected callback is inert.
    now=nativeTime()
    if now then
        if type(queueFallbackAt)=="number" and now>=queueFallbackAt and now-queueFallbackAt<.12 then queued=false;return end
        queueFallbackAt=now
    else
        if queueFallbackAt~=nil then queued=false;return end
        queueFallbackAt=true
    end
    refresh()
end
local hooked=setmetatable({},{__mode="k"})
local function attach()
    local panel=PaperDollFrame
    if panel~=paper then
        revision=revision+1;queued=false;gearSettlement=nil;combatReopen=nil
        paper=panel;lastNoteLayout=nil;renderReceipt=nil;hide()
    end
    if panel and not combat() and type(panel.HookScript)=="function" then
        local receipts=hooked[panel]
        if receipts and receipts.OnShow and receipts.OnSizeChanged and receipts.OnHide then return end
        if not receipts then receipts={};hooked[panel]=receipts end
        local function bind(event,fn)
            if not receipts[event] and not combat() and accepted(panel.HookScript,panel,event,fn) then receipts[event]=true end
        end
        bind("OnShow",function()
            if paper~=panel then return end
            if not combat() then queue();return end
            local version,build=safe(GetBuildInfo)
            local check=version=="1.60.1" and (tonumber(build)==71542 or tonumber(build)==71619)
            local pending=paintCombat(nil,check)
            if not pending or combatReopen or not (C_Timer and type(C_Timer.After)=="function") then return end
            local receipt,rev=renderReceipt,revision
            local token={}
            combatReopen=token
            -- One fresh read after the warm paper doll settles. Keep the
            -- original lease, exact slots/links/bounds and no tooltip reads.
            local armed,premature
            local ok,result=pcall(C_Timer.After,0,function()
                if armed==nil then premature=true;return end
                if not armed or combatReopen~=token then return end
                combatReopen=nil
                if watching and revision==rev and paper==panel and renderReceipt==receipt
                    and combat() and shown(panel) then paintCombat() end
            end)
            armed=ok and plain(result) and result~=false and not premature
            if not armed and combatReopen==token then combatReopen=nil end
        end)
        bind("OnSizeChanged",function()
            if paper==panel then
                stopHover()
                if combat() then paintCombat() else queue() end
            end
        end)
        bind("OnHide",function()
            if paper==panel and watching then
                revision=revision+1;queued=false;queueFallbackAt=nil;combatReopen=nil;gearSettlement=nil;hide()
            end
        end)
    end
end
local observerUnknown={}
local function observerState(frame,reader,key)
    local ok,fn=pcall(function()return frame[reader] end)
    if not ok or not plain(fn) then return observerUnknown,true end
    if fn==nil then return nil,false end
    if type(fn)~="function" then return observerUnknown,true end
    local good,v=pcall(fn,frame,key)
    if good and plain(v) then return v,true end
    return observerUnknown,true
end
local function observerWrite(frame,receipt,kind,key,wanted)
    local reader,writer,arg
    if kind=="event" then
        reader="IsEventRegistered";writer=wanted and "RegisterEvent" or "UnregisterEvent"
    else reader="GetScript";writer="SetScript";arg=wanted end
    local observed,available=observerState(frame,reader,key)
    local id=kind..":"..key
    local old=receipt[id]
    if available and observed==wanted and (kind=="event" or wanted~=nil or observed==nil)
        or not available and old and old.confirmed and old.wanted==wanted then
        if not (old and old.confirmed and old.wanted==wanted) then receipt[id]={confirmed=true,wanted=wanted} end
        return true
    end
    -- Missing native script readback is distinguishable from nil. A
    -- present script reader that throws/returns opaque is not evidence
    -- that a nonnil handler is armed, or that a requested nil is clear.
    local t=nativeTime()
    if old and old.wanted==wanted and not old.confirmed and old.at~=nil
        and (not t or old.at==true or type(old.at)=="number" and t>=old.at and t-old.at<.5) then return false end
    receipt[id]={wanted=wanted,at=t or true}
    local fn=frame[writer]
    local good,value;if kind=="event" then good,value=pcall(fn,frame,key)
    else good,value=pcall(fn,frame,key,arg) end
    local actual,has=observerState(frame,reader,key)
    local confirmed=has and actual==wanted or not has and good and plain(value) and value~=false
    if confirmed then receipt[id]={confirmed=true,wanted=wanted};return true end
    return false
end
local gearEvents={"ADDON_LOADED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","ITEM_DATA_LOAD_RESULT","GET_ITEM_INFO_RECEIVED",
    "PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}
local gearReceipt,gearCallback={},nil
local gearAuditAt,gearAuditClock,gearAuditGetter,gearAuditScript
local function syncGearObserver(wanted,irrelevantMetadata)
    if not driver then return end
    -- The global item-cache broadcast also fires for auction scans.
    -- No unrelated item can affect an equipped badge. Match the bag
    -- observer's bounded drift audit, but keep relevant/native lifecycle
    -- events immediate. These are our own observer's readbacks only.
    local clock,now=GetTime,nativeTime()
    local readersOK,getter,script=pcall(function()return driver.IsEventRegistered,driver.GetScript end)
    if irrelevantMetadata and wanted and now and gearAuditAt and plain(clock) and readersOK
        and plain(getter) and type(getter)=="function" and plain(script) and type(script)=="function" and rawequal(clock,gearAuditClock)
        and rawequal(getter,gearAuditGetter) and rawequal(script,gearAuditScript)
        and now>=gearAuditAt and now-gearAuditAt<.5 then return end
    observerWrite(driver,gearReceipt,"script","OnEvent",wanted and gearCallback or nil)
    for _,event in ipairs(gearEvents)do observerWrite(driver,gearReceipt,"event",event,wanted) end
    local currentOK,currentGetter,currentScript=pcall(function()return driver.IsEventRegistered,driver.GetScript end)
    if wanted and now and readersOK and currentOK and plain(clock) and plain(GetTime) and rawequal(clock,GetTime)
        and plain(getter) and type(getter)=="function" and plain(script) and type(script)=="function"
        and plain(currentGetter) and plain(currentScript) and rawequal(getter,currentGetter)
        and rawequal(script,currentScript) then
        gearAuditAt,gearAuditClock,gearAuditGetter,gearAuditScript=now,clock,getter,script
    else gearAuditAt,gearAuditClock,gearAuditGetter,gearAuditScript=nil,nil,nil,nil end
end
function AT.RefreshCharacterGear()
    local checkLevel,checkDetail=toggles()
    if not checkLevel and not checkDetail then
        if watching then
            watching=false;revision=revision+1;queued=false;queueFallbackAt=nil;renderReceipt=nil;combatEvent=nil;gearSettlement=nil
            hide();items,requested={},{}
        end
        syncGearObserver(false)
        return
    end
    if not driver then
        local ok,frame=pcall(CreateFrame,"Frame")
        if not ok or not plain(frame) or type(frame)~="table" then return end
        driver=frame
        gearCallback=function(_,event,itemID,ok)
            local level,detail=toggles()
            if not watching or not (level or detail) then return end
            local metadata=event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED"
            if metadata and not (plain(itemID) and plain(ok) and items[itemID]) then
                syncGearObserver(true,true)
                return
            end
            syncGearObserver(true)
            if event=="PLAYER_REGEN_DISABLED" then
                combatEvent=true;revision=revision+1;queued=false;queueFallbackAt=nil;gearSettlement=nil
                stopHover()
                for _,ui in pairs(displays) do
                    if ui.hits then for font in pairs(ui.hits) do hideHit(ui,font) end end
                    ui.layout=nil
                end
                lastNoteLayout=nil
                paintCombat();return
            elseif event=="PLAYER_REGEN_ENABLED" then
                combatEvent=nil;attach()
            elseif event=="PLAYER_LEAVING_WORLD" then
                combatEvent=nil;renderReceipt=nil;revision=revision+1;queued=false;queueFallbackAt=nil;gearSettlement=nil;hide();return
            elseif combat() then
                if event=="UNIT_INVENTORY_CHANGED" and plain(itemID) and itemID=="player"
                    or event=="PLAYER_ENTERING_WORLD" or event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then
                    if event=="PLAYER_ENTERING_WORLD" then renderReceipt=nil;requested={} end
                    paintCombat()
                elseif event=="PLAYER_EQUIPMENT_CHANGED" and plain(itemID) and integer(itemID,40) then
                    paintCombat(itemID)
                elseif (event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED")
                    and not combatItemWake and renderReceipt and plain(itemID) and integer(itemID,2147483647)
                    and items[itemID] and plain(ok) and ok==true and shown(paper) then
                    local reader=GetInventoryItemLink
                    local targets
                    for _,ui in pairs(displays) do
                        local pending=ui.pendingCombatItem
                        if ui.slotID and pending and pending.id==itemID then
                            if plain(reader) and type(reader)=="function" and pending.reader==reader
                                and pending.receipt==renderReceipt and pending.rev==revision and pending.tries<2 then
                                if not targets then targets={} end
                                targets[ui]=pending
                                pending.tries=pending.tries+1
                            end
                            -- Consume before the native read. Only a fresh
                            -- ordinary nil can re-arm this exact ticket.
                            ui.pendingCombatItem=nil
                        end
                    end
                    if targets then
                        local wake={targets=targets,reader=reader,rev=revision,bounds={},paint={}}
                        combatItemWake=wake
                        paintCombat(nil,nil,wake)
                        if combatItemWake==wake then combatItemWake=nil end
                    end
                end
                return
            end
            if event=="ADDON_LOADED" then
                if PaperDollFrame~=paper then attach();queue() end
                return
            end
            if event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED" then
                if not (plain(itemID) and plain(ok) and items[itemID]) then return end
                if ok==false then
                    local previous=requested[itemID]
                    if previous and previous.accepted then
                        local now=nativeTime()
                        requested[itemID]={accepted=false,acceptedTries=previous.acceptedTries,retryAt=now and now+.5 or nil}
                    end
                    return
                end
            elseif event=="UNIT_INVENTORY_CHANGED" then
                -- Applying a permanent scope can change the link without
                -- replacing the equipment. Only active player notes need it.
                local _,detail=toggles()
                if not plain(itemID) or itemID~="player" or not detail then return end
                if hover and (not sameEquipped(hover.ui) or hover.peer and not sameEquipped(hover.peer)) then stopHover() end
            elseif event=="PLAYER_ENTERING_WORLD" then renderReceipt=nil;queued=false;queueFallbackAt=nil;requested={}
            elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then
                stopHover()
            end
            queue()
        end
    end
    watching=true
    syncGearObserver(true)
    attach()
    queued=false;queueFallbackAt=nil
    paint()
end
