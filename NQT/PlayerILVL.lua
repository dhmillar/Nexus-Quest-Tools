local _,AT=...
local frame,window,shortcut,scroll,body,summary,hooked
local active,ownRequest=false,false
local ordered,roster,cache,attempted,rows,retries={},{},{},{},{},{}
local gearCache,gearLoads={},{}
local pending,timer,hover,nextInspect,rangeUntil,busyTimer
local generation=0
local interval,timeout,ttl=2.25,4,120
local worker,paint
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end
        if not plain(b) then b=nil end
        return a,b
    end
end
local function finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local function id(unit)
    if type(unit)~="string" or safe(UnitIsPlayer,unit)~=true then return end
    local guid=safe(UnitGUID,unit)
    if type(guid)=="string" and guid:match("^Player%-") then return guid end
end
local function level(v)
    if finite(v) and v>0 then return math.floor(v*10+.5)/10 end
end
local function levelText(v) return v and (v%1==0 and ("%d"):format(v) or ("%.1f"):format(v)) or nil end
local function now() return GetTime() end
local function current(r)
    if r.unit=="player" then local _,equipped=safe(GetAverageItemLevel);return level(equipped) end
    local old=cache[r.guid]
    if old and old.untilTime>now() then return old.value end
end
local function shown(f) return f and f:IsShown() end
local function combat() return safe(InCombatLockdown)==true end
local function canRead()
    return C_PaperDollInfo and type(C_PaperDollInfo.GetInspectItemLevel)=="function"
        and type(NotifyInspect)=="function" and type(CanInspect)=="function"
end
local function available(r)
    return r and id(r.unit)==r.guid and safe(UnitIsConnected,r.unit)~=false
        and safe(CanInspect,r.unit,false)==true
end
local function inspectVisible(f)
    if not f then return false end
    local visible=safe(f.IsVisible,f)
    if visible~=nil then return visible==true end
    return safe(f.IsShown,f)==true
end
local function inspectBusy()
    -- Blizzard leaves the selected paper-doll tab shown when its parent
    -- closes. Native Inspect owns the channel only while a view is visible.
    return inspectVisible(InspectFrame) or inspectVisible(InspectPaperDollFrame)
        or (inspectVisible(PlayerSpellsFrame) and safe(PlayerSpellsFrame.IsInspecting,PlayerSpellsFrame)==true)
end
local function schedule(delay)
    if not active or timer or not C_Timer or not C_Timer.NewTimer then return end
    local g=generation
    timer=C_Timer.NewTimer(delay or .05,function()
        if g~=generation then return end
        timer,busyTimer=nil,nil;worker()
    end)
end
local function clearTimer()
    if timer then timer:Cancel();timer=nil end
    busyTimer=nil
end
local function add(unit)
    local guid=id(unit)
    if not guid or roster[guid] then return end
    local name=safe(GetUnitName,unit,true) or safe(UnitName,unit)
    if type(name)~="string" or name=="" or name==UNKNOWNOBJECT then return end
    local _,class=safe(UnitClass,unit)
    local row={guid=guid,unit=unit,name=name,class=class}
    roster[guid]=row;ordered[#ordered+1]=row
end
local function rebuild(reset)
    ordered,roster={},{}
    add("player")
    local n=safe(GetNumGroupMembers)
    n=finite(n) and math.max(0,math.min(40,math.floor(n))) or 0
    if safe(IsInRaid)==true then
        for i=1,n do add("raid"..i) end
    elseif n>1 then
        for i=1,math.min(n-1,4) do add("party"..i) end
    end
    for k in pairs(cache) do if reset or not roster[k] then cache[k]=nil end end
    for k in pairs(gearCache) do if reset or not roster[k] then gearCache[k]=nil end end
    for k in pairs(attempted) do if reset or not roster[k] then attempted[k]=nil end end
    for k in pairs(retries) do if reset or not roster[k] then retries[k]=nil end end
end
local function fill(f,r,g,b,a)
    local art="Interface/Buttons/WHITE8X8"
    f:SetBackdrop({bgFile=art,edgeFile=art,edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
    f:SetBackdropColor(r,g,b,a or 1);f:SetBackdropBorderColor(.43,.33,.20,1)
end
local function label(parent,template)
    return parent:CreateFontString(nil,"OVERLAY",template or "GameFontHighlightSmall")
end
local function button(parent,name,text,w,h)
    local b=CreateFrame("Button",name,parent,"BackdropTemplate")
    b:SetSize(w,h);fill(b,.14,.109,.077)
    local l=label(b)
    l:SetPoint("CENTER");l:SetTextColor(.98,.85,.60);l:SetText(text)
    b.caption=l
    return b
end
local function floatingShortcut()
    local b=CreateFrame("Button","NQTPlayerILVLShortcut",UIParent,"BackdropTemplate")
    b:SetSize(49,31);fill(b,.14,.109,.077)
    local crest=b:CreateTexture(nil,"ARTWORK")
    crest:SetPoint("CENTER",b,"CENTER",0,0);crest:SetSize(29,29)
    crest:SetTexture("Interface\\AddOns\\NQT\\MinimapAT.tga")
    -- Keep the NQT crest square and make the mixed-case label legible over
    -- its bright flames. These regions add no input or change the hitbox.
    local badge=b:CreateTexture(nil,"OVERLAY",nil,1)
    badge:SetPoint("BOTTOM",b,"BOTTOM",0,1);badge:SetSize(29,13)
    badge:SetColorTexture(.025,.020,.016,.95)
    local text=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall",2)
    text:SetPoint("CENTER",badge,"CENTER",0,0)
    local face=safe(text.GetFont,text)
    if type(face)=="string" and text.SetFont then text:SetFont(face,11,"OUTLINE") end
    text:SetTextColor(1,.98,.89)
    text:SetText("iLvL")
    return b
end
local function movable(f,key,x,y,handle)
    f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
    local pos=AT.char and AT.char[key]
    local px,py=type(pos)=="table" and pos[1],type(pos)=="table" and pos[2]
    f:SetPoint("CENTER",UIParent,"CENTER",finite(px) and px or x,finite(py) and py or y)
    handle=handle or f
    handle:EnableMouse(true);handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",function(self)
        self.nqtDragged=true;f:StartMoving()
    end)
    handle:SetScript("OnDragStop",function(self)
        f:StopMovingOrSizing()
        local xx,yy=f:GetCenter()
        local cx,cy=UIParent:GetCenter()
        if AT.char and finite(xx) and finite(yy) and finite(cx) and finite(cy) then
            AT.char[key]={xx-cx,yy-cy}
        end
        if C_Timer and C_Timer.After then C_Timer.After(0,function() self.nqtDragged=nil end)
        else self.nqtDragged=nil end
    end)
end
local function tried(r) return attempted[r.guid] and attempted[r.guid]>now() end
local function status(r)
    if r.unit~="player" and safe(UnitIsConnected,r.unit)==false then return "Offline" end
    local value=levelText(current(r))
    if value then return value,true end
    if pending and pending.guid==r.guid then return "Inspecting..." end
    if r.unit=="player" or not canRead() then return "Unavailable" end
    if not available(r) then return "Out of range" end
    if combat() then return "After combat" end
    if inspectBusy() then return "Inspect in use" end
    if tried(r) then return "Unavailable" end
    if (retries[r.guid] or 0)>=2 then return "Unavailable" end
    return "Waiting..."
end
-- Live combat stats are sampled only from the local character. Equipped
-- bonuses from Inspect and optional group snapshots are distinct sources.
local STAT_PREFIX="NQTILVLSTATS1"
local modeNames={"Melee","Ranged","Spell"}
local statEvents={"UNIT_AURA","UNIT_DAMAGE","UNIT_ATTACK_POWER","UNIT_RANGED_ATTACK_POWER",
    "COMBAT_RATING_UPDATE","PLAYER_DAMAGE_DONE_MODS","SPELL_POWER_CHANGED","PLAYER_TALENT_UPDATE","UPDATE_SHAPESHIFT_FORM"}
local stats={mode=1,seq=0,data={}}
local layoutStats,fitWindow
local function bounded(v,lo,hi)
    return finite(v) and v>=lo and v<=hi and v or nil
end
local function rounded(v,scale,lo,hi)
    v=bounded(v,lo,hi)
    return v and math.floor(v*scale+.5) or nil
end
local function hit(getModifier,index)
    local m=safe(getModifier)
    local b=safe(GetCombatRatingBonus,index)
    if finite(m) and finite(b) then return rounded(m+b,10,-100,200) end
end
local function schoolPower()
    local lo
    for i=2,7 do
        local v=safe(GetSpellBonusDamage,i)
        if not bounded(v,-100000,100000) then return end
        lo=not lo and v or math.min(lo,v)
    end
    return lo
end
local function attackPower(fn,sp)
    if type(GetOverrideAPBySpellPower)=="function" then
        local override=safe(GetOverrideAPBySpellPower)
        if not finite(override) then return end
        if override>0 then
            local healing=safe(GetSpellBonusHealing)
            if finite(sp) and finite(healing) then return rounded(math.min(sp,healing)*override,1,0,100000) end
            return
        end
    end
    if type(fn)~="function" then return end
    -- The three native returns are separately guarded; never treat a
    -- restricted modifier as zero.
    local ok,base,buff,debuff=pcall(fn,"player")
    if ok and plain(base) and plain(buff) and plain(debuff) and finite(base) and finite(buff) and finite(debuff) then
        return rounded(math.max(0,base+buff+debuff),1,0,100000)
    end
end
local function sampleStats()
    -- Forever 1.60.1 Camelot PaperDollFrameStats: native crit; each hit
    -- rating bonus plus its own modifier; lowest nonphysical spell power.
    local sp=schoolPower()
    return {rounded(safe(GetCritChance),10,0,200),rounded(safe(GetRangedCritChance),10,0,200),
        rounded(safe(GetSpellCritChance),10,0,200),
        hit(GetHitModifier,CR_HIT_MELEE or 6),hit(GetRangedHitModifier,CR_HIT_RANGED or 7),hit(GetSpellHitModifier,CR_HIT_SPELL or 8),
        rounded(sp,1,-100000,100000),attackPower(UnitAttackPower,sp),attackPower(UnitRangedAttackPower,sp)}
end
local function statsVisible() return active and stats.show and shown(window) end
local function statsGUID(g)
    return type(g)=="string" and #g<=36 and g:match("^Player%-%d+%-%x+$") and g
end
local function groupProof()
    local cat=LE_PARTY_CATEGORY_INSTANCE
    local instance=cat~=nil and safe(IsInGroup,cat)==true
    -- Party unit tokens aren't a safe witness for two overlapping rosters.
    if instance and LE_PARTY_CATEGORY_HOME~=nil and safe(IsInGroup,LE_PARTY_CATEGORY_HOME)==true then
        return nil,"You are in overlapping groups. Sharing needs one verified roster."
    end
    if not instance then
        local grouped=safe(IsInGroup)
        if grouped==false then return nil,"Live sharing is available only in a party or raid." end
        if grouped~=true then return nil,"WoW has not confirmed your group roster. Try again shortly." end
    end
    local category=instance and cat or nil
    local raid,n
    if category~=nil then
        raid,n=safe(IsInRaid,category),safe(GetNumGroupMembers,category)
    else raid,n=safe(IsInRaid),safe(GetNumGroupMembers) end
    local unverified="WoW has not confirmed the full group roster. Try again shortly."
    if raid~=true and raid~=false then return nil,unverified end
    if not finite(n) or n%1~=0 or n<2 or n>(raid and 40 or 5) then return nil,unverified end
    local me=statsGUID(id("player"))
    if not me then return nil,unverified end
    local members,ids={[me]="player"},{me}
    for i=1,raid and n or n-1 do
        local u=(raid and "raid" or "party")..i
        local g=statsGUID(id(u))
        if not g then return nil,unverified end
        if not members[g] then members[g]=u;ids[#ids+1]=g end
    end
    if #ids~=n then return nil,unverified end
    table.sort(ids)
    local channel=instance and "INSTANCE_CHAT" or raid and "RAID" or "PARTY"
    return {key=channel..":"..me..":"..table.concat(ids,","),channel=channel,members=members,me=me}
end
local function realmName(s)
    if type(s)=="string" and #s>0 and #s<=64 then
        s=s:gsub("%s",""):lower()
        if s~="" then return s end
    end
end
local function actualSender(proof,g,sender)
    local u=proof.members[g]
    if not u or u=="player" or safe(UnitIsConnected,u)~=true then return end
    if type(sender)~="string" or #sender>100 then return end
    local n,realm=safe(UnitFullName,u)
    if type(n)~="string" or n=="" then return end
    local home=realmName(safe(GetNormalizedRealmName))
    local from,fromRealm=sender:match("^([^%-]+)%-(.+)$")
    if not from then from,fromRealm=sender,home end
    realm=realmName(realm) or home
    return realm and from:lower()==n:lower() and realmName(fromRealm)==realm
end
local function wireProblem()
    if not C_ChatInfo or type(C_ChatInfo.SendAddonMessage)~="function" then
        return "WoW's addon messaging API is unavailable."
    end
    if combat() then return "Try again after combat." end
    local gate=C_ChatInfo.AreOutgoingAddonChatMessagesRestricted
    if type(gate)=="function" then
        local restricted=safe(gate)
        if restricted==true then return "WoW is blocking outgoing addon messages here." end
        if restricted~=false then return "WoW could not confirm that addon messaging is available." end
    end
end
local function wireAllowed() return wireProblem()==nil end
local function listenForStats()
    if safe(frame.IsEventRegistered,frame,"CHAT_MSG_ADDON")==true then return true end
    local ok,result=pcall(frame.RegisterEvent,frame,"CHAT_MSG_ADDON")
    if not ok or not plain(result) or result==false then return false end
    return type(frame.IsEventRegistered)~="function" or safe(frame.IsEventRegistered,frame,"CHAT_MSG_ADDON")==true
end
local function sendStats(message,proof)
    local value=safe(C_ChatInfo.SendAddonMessage,STAT_PREFIX,message,proof.channel)
    local e=Enum and Enum.SendAddonMessageResult
    -- Forever's native enum uses 0 (not true) for success. Legacy bool
    -- support is harmless; failures never create a receive receipt.
    return value==true or e and e.Success~=nil and value==e.Success
end
local function statsPrefix()
    if stats.prefix then return true end
    if not C_ChatInfo then return end
    local val=safe(C_ChatInfo.RegisterAddonMessagePrefix,STAT_PREFIX)
    local e=Enum and Enum.RegisterAddonMessagePrefixResult
    stats.prefix=val==true or e and (e.Success~=nil and val==e.Success
        or e.DuplicatePrefix~=nil and val==e.DuplicatePrefix)
    return stats.prefix
end
local function stopStatsTimer()
    if stats.expiry then stats.expiry:Cancel();stats.expiry=nil end
end
local function resetStatsScope()
    stats.request,stats.share,stats.scope,stats.refreshAfterCombat=nil,nil,nil,nil
    stats.shareRegistrationFailed=nil
    stats.data,stats.replied={},{}
    stopStatsTimer()
    if not statsVisible() and frame and frame.UnregisterEvent then frame:UnregisterEvent("CHAT_MSG_ADDON") end
end
local function applyStatsScope(proof)
    local key=proof and proof.key
    if stats.scope~=key then
        resetStatsScope();stats.scope=key
        if shown(window) and layoutStats then layoutStats() end
    end
end
local function requestStats()
    if not statsVisible() then return end
    local proof=groupProof()
    applyStatsScope(proof)
    local t=now()
    if not proof or t<(stats.nextRequest or 0) or not wireAllowed() or not statsPrefix() or not listenForStats() then return end
    stats.nextRequest=t+6;stats.seq=stats.seq+1
    local token=tostring(math.floor(t*1000)).."."..tostring(stats.seq)
    if not sendStats("Q1:"..token..":"..proof.me,proof) then return end
    stopStatsTimer()
    stats.data={}
    local receipt={key=proof.key,token=token,replyUntil=t+6,expires=t+35}
    stats.request=receipt
    if C_Timer and C_Timer.NewTimer then
        -- Single expiry timer; no periodic requests or stat traffic.
        stats.expiry=C_Timer.NewTimer(35,function()
            if stats.request==receipt then stats.request,stats.expiry=nil,nil;stats.data={};paint() end
        end)
    end
end
local function encodeStats(a)
    local values={}
    for i=1,9 do values[i]=a[i] and tostring(a[i]) or "-" end
    return table.concat(values,",")
end
local function decodeStats(raw)
    local a,i,some={},0,false
    if raw=="" or raw:find(",,",1,true) or raw:sub(1,1)=="," or raw:sub(-1)=="," then return end
    for v in raw:gmatch("[^,]+") do
        i=i+1
        if i>9 or #v>7 then return end
        if v~="-" then
            local minv=i<=3 and 0 or i<=6 and -1000 or i==7 and -100000 or 0
            local maxv=i<=6 and 2000 or 100000
            local n=v:match("^%-?%d+$") and tonumber(v)
            if not bounded(n,minv,maxv) then return end
            a[i],some=n,true
        end
    end
    if i==9 and some then return a end
end
local queueStatsPaint
local function statsMessage(prefix,payload,channel,sender)
    if not active or not (statsVisible() or stats.share) or not (plain(prefix) and plain(payload) and plain(channel) and plain(sender))
        or prefix~=STAT_PREFIX or type(payload)~="string" or #payload>168 then return end
    if channel~="PARTY" and channel~="RAID" and channel~="INSTANCE_CHAT" then return end
    local t=now()
    local token,g=payload:match("^Q1:(%d+%.%d+):([^:]+)$")
    if token then
        if not stats.share or #token>25 or not statsGUID(g)
            or t<(stats.replied[g] or 0) or not wireAllowed()
            or stats.replyWindow and t<stats.replyWindow and stats.replyCount>=4 then return end
        local proof=groupProof()
        applyStatsScope(proof)
        if not proof or proof.channel~=channel or stats.share~=proof.key or not actualSender(proof,g,sender) then return end
        if not stats.replyWindow or t>=stats.replyWindow then stats.replyWindow,stats.replyCount=t+1,0 end
        stats.replyCount=stats.replyCount+1;stats.replied[g]=t+5
        local a=sampleStats()
        if next(a) then sendStats("R1:"..token..":"..g..":"..proof.me..":"..encodeStats(a),proof) end
        return
    end
    local receipt=stats.request
    if not statsVisible() or not receipt or t>=receipt.replyUntil then return end
    local key,to,from,raw=payload:match("^R1:(%d+%.%d+):([^:]+):([^:]+):([%d,%-]+)$")
    if key~=receipt.token or not statsGUID(from) or stats.data[from]
        or receipt.inventoryChanged and receipt.inventoryChanged[from] then return end
    local proof=groupProof()
    applyStatsScope(proof)
    if not proof or receipt.key~=proof.key or proof.channel~=channel
        or to~=proof.me or not actualSender(proof,from,sender) then return end
    local values=decodeStats(raw)
    if values then stats.data[from]=values;queueStatsPaint() end
end
local function roundText(n)
    return n and (n%1==0 and ("%d"):format(n) or ("%.1f"):format(n)) or "–"
end
local function statsCells(a)
    local m=stats.mode
    local crit,hitBonus=a[m],a[m+3]
    return {"Crit "..(crit and roundText(crit/10).."%" or "–"),
        "Hit "..(hitBonus and (hitBonus>0 and "+" or "")..roundText(hitBonus/10).."%" or "–"),
        "Spell Power "..roundText(a[7]),
        (m==2 and "Ranged AP " or "Melee AP ")..roundText(a[m==2 and 9 or 8])}
end

-- Remote player totals are not an Inspect API. Snapshot only equipped
-- links returned for our current INSPECT_READY and use native item-stat
-- keys. Item ratings remain ratings; combat percentages are not implied.
local combatSlots={1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
local gearTTL=120
local function canReadGear()
    return type(GetInventoryItemLink)=="function" and C_Item and type(C_Item.GetItemStats)=="function"
end
local function equippedLink(link)
    if type(link)~="string" or #link>480 then return end
    local item=link:match("|Hitem:(%d+)[^|]*|h")
    if not item and link:match("^item:[%d:%-]+$") then item=link:match("^item:(%d+)") end
    item=item and tonumber(item)
    return item and item>0 and item<2147483648 and item or nil
end
-- Supplemental text comes only from Blizzard's exact typed inventory
-- lines for the same inspected item. No localized string is interpreted
-- as a rating or added to the sparse GetItemStats totals.
local enhancementBuilds={[71139]=true,[71309]=true,[71346]=true}
local slotCaption={[1]="Head",[2]="Neck",[3]="Shoulder",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",
    [9]="Wrist",[10]="Hands",[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",
    [15]="Back",[16]="Main hand",[17]="Off hand",[18]="Ranged"}
local function gearField(t,k)
    if plain(t) and type(t)=="table" then
        local v=t[k]
        if plain(v) then return v end
    end
end
local function gearTooltipAPI()
    local version,build=safe(GetBuildInfo)
    if version~="1.60.1" or not enhancementBuilds[tonumber(build)] then return end
    local kinds=Enum and Enum.TooltipDataLineType
    local enum=Enum and Enum.TooltipDataType
    local item,ench,gem=gearField(enum,"Item"),gearField(kinds,"ItemEnchantmentPermanent"),gearField(kinds,"GemSocketEnchantment")
    local getter=C_TooltipInfo and C_TooltipInfo.GetInventoryItem
    if finite(item) and finite(ench) and finite(gem) and ench~=gem and type(getter)=="function" then
        return getter,item,ench,gem
    end
end
local function enhancementHints(link)
    -- A full equipped item link has an enchant field followed by four
    -- socket fields. Positive fields only bound which slots we inspect;
    -- a missing or zero field is not used to assert a missing enhancement.
    local e,g1,g2,g3,g4=link:match("|Hitem:%d+:([%d]*):([%d]*):([%d]*):([%d]*):([%d]*):")
    if not e then return end
    local function positive(v)
        local n=tonumber(v)
        return n and n>0 and n<2147483648
    end
    local gems=0
    for _,g in ipairs({g1,g2,g3,g4}) do if positive(g) then gems=gems+1 end end
    return positive(e),gems
end
local function gearCaption(v)
    if type(v)~="string" or #v>240 then return end
    v=v:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|n"," "):gsub("%s+"," "):gsub("^ ",""):gsub(" $","")
    if v~="" and not v:find("[|%c]") then return v end
end
local function recordEnhancements(p,r,slot,link,item,api)
    local hasEnchant,hasGem=enhancementHints(link)
    if not hasEnchant and (not hasGem or hasGem==0) then return end
    p.enhancedSlots=p.enhancedSlots+1
    local fetch,itemKind,enchKind,gemKind=unpack(api)
    local data=safe(fetch,r.unit,slot)
    -- Confirm the link is still the full exact equipped variant after
    -- the native read, not another inspected unit or a same-ID swap.
    if not statsVisible() or not available(r) or combat() or inspectBusy()
        or safe(GetInventoryItemLink,r.unit,slot)~=link then return false end
    local lines=gearField(data,"lines")
    if gearField(data,"id")~=item or gearField(data,"type")~=itemKind or type(lines)~="table" then return end
    local enchantFound,gemFound,seen=false,0,{}
    for i=1,math.min(#lines,64) do
        local line=gearField(lines,i)
        local k=gearField(line,"type")
        local kind=k==enchKind and hasEnchant and "Enchant" or k==gemKind and hasGem>0 and "Gem"
        if kind then
            local left,right=gearCaption(gearField(line,"leftText")),gearCaption(gearField(line,"rightText"))
            local value=left and right and left~=right and (left.." · "..right) or left or right
            if value and #value<=240 then
                if kind=="Enchant" then enchantFound=true else gemFound=gemFound+1 end
            end
            if value and #value<=240 and not seen[kind..value] then
                seen[kind..value]=true
                if #p.enhancements<10 then p.enhancements[#p.enhancements+1]=slotCaption[slot].." · "..kind..": "..value
                else p.moreEnhancements=p.moreEnhancements+1 end
            end
        end
    end
    if (not hasEnchant or enchantFound) and gemFound>=hasGem then p.enhancementSlotsRead=p.enhancementSlotsRead+1 end
end
-- The stat table is sparse. Accept explicit, mode-specific legacy keys
-- when the shared key is absent; never add shared and typed aliases on
-- the same item. AP and ranged-only AP remain separate contributions.
local gearKeys={
    {"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_MELEE_RATING_SHORT"},
    {"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_RANGED_RATING_SHORT"},
    {"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_SPELL_RATING_SHORT"},
    {"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_MELEE_RATING_SHORT"},
    {"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_RANGED_RATING_SHORT"},
    {"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_SPELL_RATING_SHORT"},
    {"ITEM_MOD_SPELL_POWER_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE_SHORT"},
    {"ITEM_MOD_ATTACK_POWER_SHORT"},
    {"ITEM_MOD_RANGED_ATTACK_POWER_SHORT"},
}
local function gearStat(a,k)
    local v=a[k]
    if not plain(v) then return nil,true end
    if v==nil then return end
    if bounded(v,-100000,100000) then return v end
    return nil,true
end
local function scoreItemGear(p,link,cacheProven)
    local a=safe(C_Item and C_Item.GetItemStats,link)
    if type(a)~="table" then return end
    -- An empty table from an unconfirmed cache cannot prove a statless item.
    if not cacheProven and not next(a) then return end
    if cacheProven then p.proven=p.proven+1 end
    for i,keys in ipairs(gearKeys) do
        local v,bad=gearStat(a,keys[1])
        if v==nil and not bad and keys[2] then v,bad=gearStat(a,keys[2]) end
        if bad then p.unknown[i]=true
        elseif v~=nil then p.values[i]=(p.values[i] or 0)+v end
    end
    return true
end
local function gearFor(r)
    local p=r and gearCache[r.guid]
    if p and p.untilTime>now() and p.owner==AT.char and p.player==id("player")
        and id(r.unit)==r.guid and safe(UnitIsConnected,r.unit)~=false then return p end
end
local function captureGear(r,request)
    if not (statsVisible() and canReadGear() and r and r.unit~="player" and request.unit==r.unit
        and now()<request.deadline and available(r) and not combat() and not inspectBusy()) then return end
    local t=now()
    for i,due in pairs(gearLoads) do if due<=t then gearLoads[i]=nil end end
    local p={owner=AT.char,player=id("player"),untilTime=t+gearTTL,values={},waiting={},unknown={},read=0,links=0,proven=0,unlinked=0}
    if not p.player then return end
    local loads={}
    local enhancementAPI={gearTooltipAPI()}
    if enhancementAPI[1] then
        p.enhancedSlots,p.enhancementSlotsRead,p.moreEnhancements,p.enhancements=0,0,0,{}
    end
    for _,slot in ipairs(combatSlots) do
        local link=safe(GetInventoryItemLink,r.unit,slot)
        local item=equippedLink(link)
        if item then
            p.links=p.links+1
            if not enhancementAPI[1] or recordEnhancements(p,r,slot,link,item,enhancementAPI)~=false then
                local cached=safe(C_Item.IsItemDataCachedByID,item)
                if cached~=false and scoreItemGear(p,link,cached==true) then p.read=p.read+1
                elseif type(C_Item.RequestLoadItemDataByID)=="function" then
                    local entries=p.waiting[item]
                    if not entries then entries={};p.waiting[item]=entries end
                    entries[#entries+1]=link
                    if not gearLoads[item] then gearLoads[item]=t+45;loads[#loads+1]=item end
                end
            end
        else
            -- The stock Inspect paper doll can confirm an equipped item ID
            -- even when its full link has not arrived. Never substitute the
            -- ID for the link (random properties and variants could differ).
            local occupied=safe(GetInventoryItemID,r.unit,slot)
            if finite(occupied) and occupied%1==0 and occupied>0 and occupied<2147483648 then
                p.unlinked=p.unlinked+1
            end
        end
    end
    -- INSPECT_READY can carry iLvL without any readable inventory links.
    -- Do not cache that as a gear snapshot; the existing bounded Inspect
    -- retry may still receive real links on the next owned result.
    if p.links==0 or enhancementAPI[1] and (not statsVisible() or not available(r) or combat() or inspectBusy()) then return end
    gearCache[r.guid]=p
    -- Fetch only the inspect-owned item IDs that the client didn't have.
    -- Replays use the captured links, not the now-global inspect target.
    for _,item in ipairs(loads) do safe(C_Item.RequestLoadItemDataByID,item) end
    return true
end
local function gearLoaded(item,success)
    if not (statsVisible() and canReadGear() and plain(item) and plain(success)
        and finite(item) and item>0 and item%1==0 and (success==true or success==false)) then return end
    local changed=false
    for guid,p in pairs(gearCache) do
        local entries=p.waiting[item]
        if entries then
            p.waiting[item]=nil
            if success and gearFor(roster[guid])==p then
                for _,link in ipairs(entries) do
                    if scoreItemGear(p,link,true) then p.read=p.read+1;changed=true end
                end
            end
        end
    end
    if changed then queueStatsPaint() end
end
local function pendingGearLink(p)
    return not p or p.unlinked>0
end
local function gearCells(p,width)
    local v=p.values
    local suffix=width<350 and "r" or " rtg"
    local full=p.proven==#combatSlots
    local function value(key,endText)
        local n=v[key]
        if n==nil and full and not p.unknown[key] then n=0 end
        if n==0 and (not full or p.unknown[key]) then n=nil end
        return n~=nil and roundText(n)..(endText or "") or "–"
    end
    -- Do not infer AP from primary stats or treat an AP contribution
    -- as a second ranged-only bonus. The label tells which is shown.
    local m=stats.mode
    local range=m==2 and v[9]~=nil and v[9]~=0
    local apName=width<360 and "AP " or "Attack Power "
    local ap=apName..value(8)
    if range then
        local ranged=(width<360 and "Rng AP " or "Ranged AP ")..value(9)
        ap=v[8]~=nil and v[8]~=0 and (ap.." · "..ranged) or ranged
    end
    return {"Crit "..value(m,suffix),"Hit "..value(m+3,suffix),"Spell Power "..value(7),ap}
end

local function retireStatsView(revoke)
    if revoke then gearCache,gearLoads={},{}
    else
        -- No deferred item reads after closing. Finished snapshots can
        -- survive a toggle; incomplete receipts need a fresh inspect.
        for guid,p in pairs(gearCache) do if next(p.waiting) then gearCache[guid]=nil end end
    end
    if frame and frame.UnregisterEvent then
        frame:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
        frame:UnregisterEvent("UNIT_INVENTORY_CHANGED")
    end
    if revoke then resetStatsScope()
    else
        stats.request,stats.data,stats.refreshAfterCombat=nil,{},nil
        stopStatsTimer()
    end
    stats.self=nil
    stats.epoch=(stats.epoch or 0)+1;stats.paintQueued,stats.sampleQueued=nil,nil
    for _,e in ipairs(statEvents) do if frame and frame.UnregisterEvent then frame:UnregisterEvent(e) end end
    if not stats.share and frame and frame.UnregisterEvent then frame:UnregisterEvent("CHAT_MSG_ADDON") end
end
local function activateStatsView()
    if not statsVisible() then return end
    for _,e in ipairs(statEvents) do pcall(frame.RegisterEvent,frame,e) end
    if statsPrefix() then listenForStats() end
    if canReadGear() then
        pcall(frame.RegisterEvent,frame,"ITEM_DATA_LOAD_RESULT")
        pcall(frame.RegisterEvent,frame,"UNIT_INVENTORY_CHANGED")
        -- Existing item-level results should not impose the old attempt's
        -- 15-second backoff on the newly requested gear snapshot.
        local supplement
        for guid,r in pairs(roster) do
            if r.unit~="player" and current(r) and not gearFor(r) and (not pending or pending.guid~=guid) then
                attempted[guid],retries[guid]=nil,nil
                supplement=true
            end
        end
        -- Do not wait for a range-only retry; the normal worker still
        -- enforces ownership, combat, distance and the existing cadence.
        if supplement and not pending then clearTimer() end
        rangeUntil=now()+60;schedule()
    end
    stats.self=nil;requestStats()
end
queueStatsPaint=function(sample)
    if sample then stats.sampleQueued=true end
    if stats.paintQueued then return end
    local epoch=stats.epoch
    local function redraw()
        if stats.epoch~=epoch then return end
        stats.paintQueued=nil
        if stats.sampleQueued then stats.self=nil;stats.sampleQueued=nil end
        if statsVisible() then paint() end
    end
    if not C_Timer or not C_Timer.After then redraw();return end
    stats.paintQueued=true;C_Timer.After(.12,redraw)
end
local bottomInset=20
local textMin,textMax,textStep=85,160,5
local textPrefs={pct=100,tableTop=92}
local function textPercent(n)
    if not finite(n) then return 100 end
    return math.max(textMin,math.min(textMax,math.floor(n/textStep+.5)*textStep))
end
local function sizedText(f,cap)
    if not f then return end
    if not f.nqtBaseFont then
        local ok,face,size,flags=pcall(f.GetFont,f)
        if ok and plain(face) and plain(size) and plain(flags) and type(face)=="string" and finite(size) and size>0 then
            f.nqtBaseFont={face,size,flags}
        end
    end
    local base=f.nqtBaseFont
    if not base then return end
    local px=math.max(8,math.floor(base[2]*math.min(textPrefs.pct,cap or textMax)/100+.5))
    if px~=f.nqtFontSize then
        if safe(f.SetFont,f,base[1],px,base[3])~=false then f.nqtFontSize=px end
    end
end
local function textWidth(f)
    local w=safe(f.GetUnboundedStringWidth,f) or safe(f.GetStringWidth,f)
    if finite(w) then return math.max(0,w) end
    local s=safe(f.GetText,f) or ""
    return #s*(f.nqtFontSize or 12)*.57
end
local function textHeight(f,width)
    local native=safe(f.GetStringHeight,f)
    local leading=math.ceil((f.nqtFontSize or 12)*1.16)
    if finite(native) and native>0 then return math.ceil(math.max(leading,native)) end
    return leading*math.max(1,math.ceil(textWidth(f)/math.max(1,width)))
end
local function atText(f,x,y,width)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",x,-y);f:SetWidth(math.max(1,width))
    f:SetWordWrap(true)
    if f.SetNonSpaceWrap then f:SetNonSpaceWrap(true) end
end
local function limits()
    local sw,sh=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    local w=finite(sw) and sw>0 and math.min(780,math.max(1,math.floor(sw)-12)) or 780
    local h=finite(sh) and sh>0 and math.min(760,math.max(1,math.floor(sh)-12)) or 760
    return math.min(306,w),math.min(240,h),w,h
end
local function clampSize(w,h)
    local minW,minH,maxW,maxH=limits()
    return math.max(minW,math.min(maxW,w)),math.max(minH,math.min(maxH,h))
end
local function finishResize()
    if not window or not window.resizing then return end
    window.resizing=nil;window:StopMovingOrSizing()
    local w,h=clampSize(window:GetWidth(),window:GetHeight())
    window:SetSize(w,h)
    if AT.char then
        AT.char.playerILVLWindowSize={math.floor(w+.5),math.floor(h+.5)}
        local x,y=window:GetCenter()
        local px,py=UIParent:GetCenter()
        if finite(x) and finite(y) and finite(px) and finite(py) then AT.char.playerILVLWindowPoint={x-px,y-py} end
    end
end
fitWindow=function()
    local minW,minH,maxW,maxH=limits()
    if window.SetResizeBounds then window:SetResizeBounds(minW,minH,maxW,maxH)
    elseif window.SetMinResize and window.SetMaxResize then
        window:SetMinResize(minW,minH);window:SetMaxResize(maxW,maxH)
    end
    local size=AT.char and AT.char.playerILVLWindowSize
    local w=type(size)=="table" and size[1]
    local h=type(size)=="table" and size[2]
    if not finite(w) or w<=0 then w=stats.show and 432 or 358 end
    if not finite(h) or h<=0 then h=stats.show and 428 or 380 end
    window:SetSize(clampSize(w,h))
end
layoutStats=function()
    local extra=stats.show
    local controls=extra or stats.share~=nil
    local width=window:GetWidth()
    local offset=shown(textPrefs.drawer) and 66 or 0
    textPrefs.tableTop=(controls and 117 or 92)+offset
    sizedText(window.title,125);sizedText(summary,120)
    sizedText(window.playerColumn,135);sizedText(window.levelColumn,135)
    sizedText(stats.viewCheck.textLabel,115);sizedText(stats.shareCheck.textLabel,115)
    sizedText(stats.modeButton.caption,120)
    body:SetWidth(math.max(1,width-44))
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",13,-textPrefs.tableTop);scroll:SetPoint("BOTTOMRIGHT",-30,bottomInset)
    window.playerColumn:ClearAllPoints()
    local labelsTop=(controls and 94 or 68)+offset
    window.playerColumn:SetPoint("TOPLEFT",21,-labelsTop)
    window.levelColumn:ClearAllPoints()
    window.levelColumn:SetPoint("TOPRIGHT",-36,-labelsTop)
    summary:ClearAllPoints();summary:SetPoint("TOPLEFT",16,-39-offset)
    summary:SetWidth(math.max(1,width-135))
    local viewW=math.max(102,math.ceil(textWidth(stats.viewCheck.textLabel))+26)
    local shareW=math.min(math.max(1,width-126),math.max(150,math.ceil(textWidth(stats.shareCheck.textLabel))+26))
    stats.viewCheck:SetWidth(viewW)
    stats.shareCheck:SetWidth(shareW)
    summary:SetWidth(math.max(1,width-viewW-44))
    stats.viewCheck:ClearAllPoints();stats.viewCheck:SetPoint("TOPRIGHT",-13,-39-offset)
    stats.shareCheck:ClearAllPoints();stats.shareCheck:SetPoint("TOPLEFT",16,-66-offset)
    stats.modeButton:ClearAllPoints();stats.modeButton:SetPoint("TOPRIGHT",-13,-66-offset)
    stats.shareCheck:SetShown(controls==true);stats.modeButton:SetShown(extra==true)
    stats.shareCheck:SetChecked(stats.share~=nil)
    if textPrefs.value then textPrefs.value:SetText(textPrefs.pct.."%") end
end
local function rowTextLayout(row,width,extra,hasStats)
    local inner=math.max(1,width-16)
    local vw=math.min(math.max(39,textWidth(row.value)+3),math.max(1,math.floor(inner*.45)))
    local source=extra and row.statSource:IsShown()
    local sw=source and math.ceil(textWidth(row.statSource))+2 or 0
    local inline=source and inner-vw-sw-13>=math.min(100,inner*.42)
    local nw=math.max(1,inner-vw-(inline and sw+13 or 8))
    local lead=extra and 5 or 4
    atText(row.name,8,lead,nw)
    atText(row.value,width-8-vw,lead,vw)
    local nh,vh=textHeight(row.name,nw),textHeight(row.value,vw)
    if source then
        if inline then
            atText(row.statSource,width-15-vw-sw,lead,sw)
            vh=math.max(vh,textHeight(row.statSource,sw))
        else
            sw=math.min(inner,math.max(vw,sw))
            atText(row.statSource,width-8-sw,lead+vh+1,sw)
            vh=vh+1+textHeight(row.statSource,sw)
        end
    end
    local main=math.max(nh,vh)
    if not extra then return math.max(23,lead+main+4) end
    local y=math.max(23,lead+main+4)
    if not hasStats then
        local f=row.stats[1]
        atText(f,8,y,inner)
        return math.max(42,y+textHeight(f,inner)+5)
    end
    local fractions={0,.205,.405,.728,1}
    local compact=false
    for k,f in ipairs(row.stats) do
        if textWidth(f)>math.floor(inner*(fractions[k+1]-fractions[k]))-2 then compact=true;break end
    end
    if not compact then
        local line=0
        for k,f in ipairs(row.stats) do
            local fw=math.max(1,math.floor(inner*(fractions[k+1]-fractions[k]))-2)
            atText(f,8+math.floor(inner*fractions[k]),y,fw)
            line=math.max(line,textHeight(f,fw))
        end
        return math.max(42,y+line+5)
    end
    -- Keep every label/value when the requested size is larger than the
    -- four-column lane. Two columns, or one at an exceptionally small viewport.
    local columns=inner>=176 and 2 or 1
    local gap=8
    local cell=math.max(1,math.floor((inner-gap*(columns-1))/columns))
    local tallest=0
    for k,f in ipairs(row.stats) do
        local col=(k-1)%columns
        atText(f,8+col*(cell+gap),y,cell)
        tallest=math.max(tallest,textHeight(f,cell))
        if col==columns-1 or k==#row.stats then y=y+tallest+3;tallest=0 end
    end
    return math.max(42,y+2)
end
local function hideGearTooltip(hit)
    if GameTooltip and safe(GameTooltip.IsOwned,GameTooltip,hit)==true then safe(GameTooltip.Hide,GameTooltip) end
end
local function gearHover(row,p)
    local hit=row.gearHover
    if p and not hit and GameTooltip then
        hit=CreateFrame("Frame",nil,row)
        row.gearHover=hit
        hit:Hide()
        if type(hit.SetMouseMotionEnabled)~="function" or type(hit.SetMouseClickEnabled)~="function" then return end
        hit:SetMouseClickEnabled(false);hit:SetMouseMotionEnabled(true)
        if hit.SetPropagateMouseMotion then hit:SetPropagateMouseMotion(true) end
        hit:SetAllPoints(row.statSource)
        local underline=hit:CreateTexture(nil,"ARTWORK")
        underline:SetPoint("BOTTOMLEFT",hit,"BOTTOMLEFT",0,-1)
        underline:SetPoint("BOTTOMRIGHT",hit,"BOTTOMRIGHT",0,-1)
        underline:SetHeight(1);underline:SetColorTexture(.71,.61,.40,.72)
        hit:SetScript("OnLeave",hideGearTooltip)
        hit:SetScript("OnHide",hideGearTooltip)
        hit:SetScript("OnEnter",function(self)
            local r=roster[row.owner]
            local proof=row.gearHoverEvidence
            if not statsVisible() or not proof or gearFor(r)~=proof or not row.statSource:IsShown() then return end
            local y=safe(scroll.GetVerticalScroll,scroll)
            local h=safe(scroll.GetHeight,scroll)
            if finite(y) and finite(h) and h>0 and (row.nqtY+row:GetHeight()<=y or row.nqtY>=y+h) then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText("Inspected gear details")
            GameTooltip:AddLine("Base gear bonuses only, not live character totals.",.91,.86,.72,true)
            GameTooltip:AddLine(("%d/%d linked items read for base stats"):format(proof.read,proof.links),.80,.77,.66,true)
            if proof.unlinked>0 then
                GameTooltip:AddLine(("%d equipped item links not yet readable"):format(proof.unlinked),.92,.69,.52,true)
            end
            GameTooltip:AddLine("Crit and Hit are rating, not percentages. Generic AP and ranged-only AP are separate bonuses.",.82,.83,.81,true)
            if proof.enhancements and #proof.enhancements>0 then
                GameTooltip:AddLine("Native enchant and gem descriptions. Not added to the gear totals.",.82,.83,.81,true)
                for _,text in ipairs(proof.enhancements) do GameTooltip:AddLine(text,.92,.84,.63,true) end
                if proof.moreEnhancements>0 then
                    GameTooltip:AddLine(("+%d additional reported lines"):format(proof.moreEnhancements),.78,.77,.72,true)
                end
            elseif proof.enhancedSlots and proof.enhancedSlots>0 then
                GameTooltip:AddLine("WoW did not provide readable enchant or gem details for these items.",.82,.83,.81,true)
            end
            if proof.enhancedSlots and proof.enhancementSlotsRead<proof.enhancedSlots then
                GameTooltip:AddLine("Some linked enhancements could not be confirmed.",.81,.76,.63,true)
            end
            GameTooltip:Show()
        end)
        hit.nqtActive=true
    end
    if hit and hit.nqtActive then
        if row.gearHoverEvidence~=p then hideGearTooltip(hit) end
        row.gearHoverEvidence=p
        hit:SetShown(p~=nil)
    end
end
paint=function(geometryOnly)
    if not shown(window) then return end
    local extra=statsVisible()
    local oldOffset=safe(scroll.GetVerticalScroll,scroll)
    local anchor,inside
    if geometryOnly and finite(oldOffset) and oldOffset>0 then
        for _,r in ipairs(rows) do
            if r:IsShown() and r.nqtY and r.nqtY<=oldOffset and r.nqtY+r:GetHeight()>oldOffset then
                anchor,inside=r.owner,oldOffset-r.nqtY;break
            end
        end
    end
    local pos,targetOffset=0,nil
    if extra then
        if not stats.self then stats.self=sampleStats() end
        stats.shareCheck:SetChecked(stats.share~=nil)
        stats.modeButton.caption:SetText(modeNames[stats.mode])
    end
    for i,r in ipairs(ordered) do
        local row=rows[i]
        if not row then
            row=CreateFrame("Frame",nil,body)
            local bg=row:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints()
            bg:SetColorTexture(.9,.77,.56,i%2==0 and .045 or .018)
            row.name=label(row,"GameFontHighlight")
            row.name:SetJustifyH("LEFT")
            row.value=label(row,"GameFontHighlight");row.value:SetJustifyH("RIGHT")
            rows[i]=row
        end
        row.width=body:GetWidth()
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT",body,"TOPLEFT",0,-pos)
        row:SetPoint("TOPRIGHT",body,"TOPRIGHT",0,-pos)
        sizedText(row.name);sizedText(row.value)
        local hasStats
        if extra then
            if not row.stats then
                row.stats={}
                row.statSource=label(row)
                row.statSource:SetJustifyH("RIGHT");row.statSource:SetTextColor(.68,.69,.65)
                for k=1,4 do
                    local f=label(row)
                    f:SetJustifyH("LEFT");f:SetWordWrap(false);f:SetTextColor(.87,.78,.63)
                    row.stats[k]=f
                end
            end
            local reply=stats.request
            local a=r.unit=="player" and stats.self or reply and now()<reply.expires
                and safe(UnitIsConnected,r.unit)==true and id(r.unit)==r.guid and stats.data[r.guid]
            local live=a and next(a)
            local gear=not live and r.unit~="player" and gearFor(r)
            local text=live and statsCells(a) or gear and (next(gear.values) or gear.proven==#combatSlots) and gearCells(gear,row.width)
            local enhancements=gear and gear.enhancedSlots and gear.enhancedSlots>0
            local partial=gear and (gear.unlinked>0 or gear.read<gear.links or next(gear.unknown))
            local source=live and "Live" or gear and (partial and "Partial gear" or text and "Base gear"
                or enhancements and "Gear details") or nil
            sizedText(row.statSource);row.statSource:SetText(source or "")
            row.statSource:SetShown(source~=nil)
            gearHover(row,source and gear or nil)
            hasStats=not not text
            for k,f in ipairs(row.stats) do
                sizedText(f)
                f:SetText(text and text[k] or k==1 and (r.unit=="player" and "Stats unavailable"
                    or safe(UnitIsConnected,r.unit)==false and "Offline"
                    or gear and (gear.read<gear.links and (next(gear.waiting) and "Loading gear stats…" or "Gear stats incomplete")
                        or gear.unlinked>0 and "Equipped item links unavailable" or "No verified gear bonuses")
                    or canReadGear() and (inspectBusy() and "Inspect in use" or combat() and "After combat"
                        or not available(r) and "Gear out of range"
                        or pending and pending.guid==r.guid and "Inspecting gear…"
                        or (retries[r.guid] or 0)>=2 and "Gear stats unavailable"
                        or now()>=(rangeUntil or 0) and "Gear stats unavailable · Refresh to retry"
                        or tried(r) and "Gear retry on cooldown" or "Waiting for gear inspection")
                    or "Gear stats unavailable") or "")
                f:SetShown(not not (text or k==1))
            end
        elseif row.stats then
            gearHover(row)
            row.statSource:Hide()
            for _,f in ipairs(row.stats) do f:Hide() end
        end
        if not geometryOnly or row.owner~=r.guid then
            row.owner=r.guid
            local color=RAID_CLASS_COLORS and r.class and RAID_CLASS_COLORS[r.class]
            row.name:SetTextColor(color and color.r or .91,color and color.g or .87,color and color.b or .76)
            row.name:SetText(r.name)
            local value,known=status(r)
            row.value:SetTextColor(known and 1 or .68,known and .90 or .63,known and .71 or .56)
            row.value:SetText(value)
        end
        local height=rowTextLayout(row,row.width,extra,hasStats)
        row.nqtY=pos;row:SetHeight(height)
        if row.owner==anchor and finite(inside) then targetOffset=pos+math.min(inside,height-1) end
        pos=pos+height;row:Show()
    end
    for i=#ordered+1,#rows do gearHover(rows[i]);rows[i]:Hide() end
    body:SetHeight(math.max(1,pos))
    summary:SetText(#ordered>1 and ("%d players • equipped gear"):format(#ordered) or "")
    if #ordered>1 and textWidth(summary)>summary:GetWidth() then summary:SetText(("%d players"):format(#ordered)) end
    summary:SetShown(#ordered>1)
    local maxOffset=math.max(0,pos-math.max(1,window:GetHeight()-textPrefs.tableTop-bottomInset))
    if finite(oldOffset) then
        local adjusted=math.min(targetOffset or oldOffset,maxOffset)
        if adjusted~=oldOffset then scroll:SetVerticalScroll(adjusted) end
    end
end
local function tooltipUnit(t)
    local _,u=safe(t.GetUnit,t)
    return id(u)
end
local function tipString(r)
    local v=safe(UnitIsConnected,r.unit)~=false and levelText(current(r))
    return "Equipped item level: "..(v or "Unavailable")
end
local function paintHover()
    local h=hover
    if not h or not shown(GameTooltip) or tooltipUnit(GameTooltip)~=h.guid or not roster[h.guid] then return end
    local fs=h.index and _G["GameTooltipTextLeft"..h.index]
    if fs and safe(fs.GetText,fs)==h.text then
        h.text=tipString(roster[h.guid]);fs:SetText(h.text)
    end
end
local function tooltip(t)
    if not active or t~=GameTooltip then return end
    local guid=tooltipUnit(t)
    local r=guid and roster[guid]
    if not r or id(r.unit)~=guid or (#ordered<2 and r.unit=="player") then return end
    local h=hover
    if h and h.guid==guid then
        local fs=h.index and _G["GameTooltipTextLeft"..h.index]
        if fs and safe(fs.GetText,fs)==h.text then paintHover();schedule();return end
    end
    local text=tipString(r)
    t:AddLine(text,.97,.81,.50)
    local index=safe(t.NumLines,t)
    hover={guid=guid,text=text,index=finite(index) and index or nil}
    schedule()
end
local function interest()
    return shown(window) or (hover and shown(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid])
end
local function needsInspect(r)
    return not current(r) or statsVisible() and canReadGear() and pendingGearLink(gearFor(r))
end
local hookedInspectFrames=setmetatable({},{__mode="k"})
local function inspectClosed()
    if not active or not interest() or inspectBusy() then return end
    -- Only replace the busy retry, never an owned reply or cadence timer.
    if busyTimer and timer==busyTimer then clearTimer() end
    schedule()
end
local function hookInspectClose(f)
    if f and not hookedInspectFrames[f] and type(f.HookScript)=="function" then
        hookedInspectFrames[f]=pcall(f.HookScript,f,"OnHide",inspectClosed) or nil
    end
end
worker=function()
    if not active or not interest() then return end
    local t=now()
    if pending then
        if t<pending.deadline then schedule(pending.deadline-t);return end
        pending=nil
    end
    if not canRead() or combat() then paint();return end
    if inspectBusy() then
        hookInspectClose(InspectFrame)
        hookInspectClose(InspectPaperDollFrame)
        hookInspectClose(PlayerSpellsFrame)
        paint()
        if shown(window) and t<(rangeUntil or 0) then schedule(4);busyTimer=timer end
        return
    end
    local function eligible(r)
        return r and r.unit~="player" and needsInspect(r) and not tried(r)
            and (retries[r.guid] or 0)<2 and available(r)
    end
    local r=hover and shown(GameTooltip) and tooltipUnit(GameTooltip)==hover.guid and roster[hover.guid]
    if not eligible(r) then
        r=nil
        if shown(window) then for _,p in ipairs(ordered) do if eligible(p) then r=p;break end end end
    end
    if not r then
        paint()
        -- Range updates only hint that eligibility may have changed;
        -- independently recheck briefly while the list is actually visible.
        if shown(window) and t<(rangeUntil or 0) then
            local future
            for _,p in ipairs(ordered) do
                if p.unit~="player" and needsInspect(p) and safe(UnitIsConnected,p.unit)~=false
                    and (retries[p.guid] or 0)<2 then
                    local due=tried(p) and math.max(.1,attempted[p.guid]-t) or 4
                    future=future and math.min(future,due) or due
                end
            end
            if future then schedule(math.min(future,rangeUntil-t)) end
        end
        return
    end
    if t<(nextInspect or 0) then schedule(nextInspect-t);return end
    attempted[r.guid]=t+15
    retries[r.guid]=(retries[r.guid] or 0)+1
    pending={guid=r.guid,unit=r.unit,deadline=t+timeout}
    nextInspect=t+interval
    ownRequest=true;local ok=pcall(NotifyInspect,r.unit);ownRequest=false
    if not ok then pending=nil end
    paint()
    schedule(ok and timeout or interval)
end
local function event(_,e,guid,...)
    if not active then return end
    if e=="CHAT_MSG_ADDON" then statsMessage(guid,...);return end
    if e=="ITEM_DATA_LOAD_RESULT" then gearLoaded(guid,...);return end
    if e=="DISPLAY_SIZE_CHANGED" or e=="UI_SCALE_CHANGED" then
        if window then finishResize();fitWindow();layoutStats();paint(true) end
        return
    end
    for _,ev in ipairs(statEvents) do
        if e==ev then
            if statsVisible() and (ev:sub(1,5)~="UNIT_" or guid=="player") then queueStatsPaint(true) end
            return
        end
    end
    if e=="UNIT_IN_RANGE_UPDATE" then
        if shown(window) then rangeUntil=now()+60;schedule() end
        return
    end
    if e=="UNIT_INVENTORY_CHANGED" then
        -- Match the same native token the stock Inspect paper doll uses.
        -- Ignore events during this unit's outstanding NQT Inspect, which
        -- can coincide with delivery of inventory data for that request.
        if not (statsVisible() and plain(guid) and type(guid)=="string" and guid~="player") then return end
        local g=id(guid)
        local r=g and roster[g]
        if r and r.unit==guid and not ownRequest and (not pending or pending.guid~=g) then
            local changed=false
            if gearFor(r) then
                -- Keep the last confirmed iLvL until a valid owned response.
                gearCache[g]=nil;changed=true
                schedule()
            end
            if stats.request then
                -- A reply to the older query can no longer prove current
                -- stats for this peer. Do not request or send a new snapshot.
                local receipt=stats.request
                receipt.inventoryChanged=receipt.inventoryChanged or {}
                receipt.inventoryChanged[g]=true
                if stats.data[g] then stats.data[g]=nil;changed=true end
            end
            if changed then queueStatsPaint() end
        end
        return
    end
    if e=="INSPECT_READY" then
        if not plain(guid) or not pending or guid~=pending.guid then return end
        local r,request=roster[guid],pending
        pending=nil;clearTimer()
        if r and id(r.unit)==guid and not inspectBusy() and not combat() then
            local value=level(safe(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel,r.unit))
            if value then cache[guid]={value=value,untilTime=now()+ttl} end
            local tookGear=pendingGearLink(gearFor(r)) and captureGear(r,request)
            if (value or tookGear) and not (statsVisible() and canReadGear() and pendingGearLink(gearFor(r))) then
                retries[guid]=nil
            end
        end
        paintHover();paint();schedule()
        return
    end
    if e=="GROUP_ROSTER_UPDATE" or e=="PLAYER_ENTERING_WORLD" or e=="UNIT_NAME_UPDATE" then
        rebuild(e=="PLAYER_ENTERING_WORLD")
        if statsVisible() or stats.share then
            local before=stats.scope
            local proof=groupProof()
            applyStatsScope(proof)
            if statsVisible() and proof and proof.key~=before and e~="UNIT_NAME_UPDATE" then requestStats() end
            if shown(window) and before~=stats.scope then layoutStats() end
        end
        if pending and not roster[pending.guid] then pending=nil;clearTimer() end
    end
    if statsVisible() and (e=="PLAYER_EQUIPMENT_CHANGED" or e=="PLAYER_REGEN_DISABLED" or e=="PLAYER_REGEN_ENABLED") then
        stats.self=nil
        if e=="PLAYER_REGEN_ENABLED" and stats.refreshAfterCombat then
            local wanted,proof=stats.refreshAfterCombat,groupProof()
            stats.refreshAfterCombat=nil
            if proof and proof.key==wanted then requestStats() end
        end
    end
    if e=="PLAYER_REGEN_DISABLED" then
        pending=nil;clearTimer()
        if shown(textPrefs.drawer) and textPrefs.slider and textPrefs.slider.EnableKeyboard then textPrefs.slider:EnableKeyboard(false) end
    end
    paint();paintHover()
    if interest() then schedule() end
end
local function makeWindow()
    window=CreateFrame("Frame","NQTPlayerILVLWindow",UIParent,"BackdropTemplate")
    window:SetResizable(true);window:SetFrameStrata("DIALOG");fill(window,.075,.063,.048,.99)
    local header=CreateFrame("Frame",nil,window)
    header:SetPoint("TOPLEFT",6,-4);header:SetPoint("TOPRIGHT",-105,-4);header:SetHeight(33)
    movable(window,"playerILVLWindowPoint",0,0,header)
    local title=label(header,"GameFontNormalLarge");title:SetPoint("TOPLEFT",10,-8);title:SetText("Player ILVL")
    window.title=title
    summary=label(window)
    summary:SetPoint("TOPLEFT",16,-39);summary:SetTextColor(.77,.69,.55)
    local function input(b)
        -- All header controls must win over the mouse-enabled title strip.
        if b.SetFrameLevel and header.GetFrameLevel then b:SetFrameLevel(header:GetFrameLevel()+2) end
        b:EnableMouse(true)
        if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
        if b.Enable then b:Enable() end
        return b
    end
    local close=input(button(window,"NQTPlayerILVLClose","×",29,26));close:SetPoint("TOPRIGHT",-9,-8)
    close:SetScript("OnClick",function() window:Hide() end)
    local gear=input(button(window,"NQTPlayerILVLSettings","",26,26))
    gear:SetPoint("RIGHT",close,"LEFT",-4,0)
    local refresh=input(button(window,"NQTPlayerILVLRefresh","",26,26))
    refresh:SetPoint("RIGHT",gear,"LEFT",-4,0)
    local arrow=refresh:CreateTexture(nil,"ARTWORK")
    arrow:SetSize(18,18);arrow:SetPoint("CENTER")
    arrow:SetTexture("Interface\\AddOns\\NQT\\ResumeAuto.tga")
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(refresh,"Refresh group","Refresh equipped item levels and shared stats. Nearby inspections and outgoing stat requests wait until combat ends.")
    end
    refresh:SetScript("OnClick",function()
        -- Keep any in-flight request so a stale reply cannot satisfy a new one.
        rebuild(true)
        if pending and roster[pending.guid] then attempted[pending.guid]=now()+15;retries[pending.guid]=1 end
        if statsVisible() and canReadGear() and not pending then clearTimer() end
        rangeUntil=now()+60;stats.self=nil
        if combat() and statsVisible() then
            local proof=groupProof()
            stats.refreshAfterCombat=proof and proof.key
        else requestStats() end
        paint();schedule()
    end)
    window.playerColumn=label(window,"GameFontNormal");window.playerColumn:SetText("Player")
    window.levelColumn=label(window,"GameFontNormal");window.levelColumn:SetText("Item level")
    scroll=CreateFrame("ScrollFrame","NQTPlayerILVLScroll",window,"UIPanelScrollFrameTemplate")
    body=CreateFrame("Frame",nil,scroll);body:SetHeight(1);scroll:SetScrollChild(body)
    local function check(name,caption,width)
        -- The caption is inside the CheckButton, not an extended hit area
        -- across the draggable title. Keep the native checkbox art square.
        local b=input(CreateFrame("CheckButton",name,window,"UICheckButtonTemplate"))
        b:SetSize(width,22)
        if b.SetHitRectInsets then b:SetHitRectInsets(0,0,0,0) end
        for _,getter in ipairs({"GetNormalTexture","GetPushedTexture","GetHighlightTexture",
            "GetCheckedTexture","GetDisabledCheckedTexture","GetDisabledTexture"}) do
            local t=safe(b[getter],b)
            if t then
                t:ClearAllPoints();t:SetPoint("LEFT",b,"LEFT",0,0);t:SetSize(21,21)
            end
        end
        local l=label(b);l:SetPoint("LEFT",b,"LEFT",24,0);l:SetText(caption);l:SetTextColor(.94,.84,.67)
        b.textLabel=l
        return b
    end
    stats.viewCheck=check("NQTPlayerILVLShowStats","Show stats",102)
    stats.viewCheck:SetPoint("TOPRIGHT",-13,-39)
    stats.shareCheck=check("NQTPlayerILVLShareStats","Share with this group",150)
    stats.shareCheck:SetPoint("TOPLEFT",16,-66)
    stats.viewCheck:SetScript("OnClick",function(self)
        if not shown(window) or not active then return end
        stats.show=self:GetChecked()==true
        if AT.char then AT.char.playerILVLShowStats=stats.show end
        if stats.show then activateStatsView() else retireStatsView() end
        fitWindow();layoutStats();paint()
    end)
    stats.shareCheck:SetScript("OnClick",function(self)
        if not active or not shown(window) or not shown(self) then return end
        -- Scope changes redraw the checkbox. Capture the actual click before
        -- that redraw so an arriving roster cannot swallow the first opt-in.
        local wantsShare=self:GetChecked()==true
        local group,problem=groupProof()
        applyStatsScope(group)
        stats.share=nil;stats.shareRegistrationFailed=nil
        if wantsShare then
            if group then
                problem=wireProblem()
                if not problem then
                    if statsPrefix() and listenForStats() then stats.share=group.key
                    else
                        stats.shareRegistrationFailed="WoW could not register live stats messaging. Gear inspection still works."
                        problem=stats.shareRegistrationFailed
                    end
                end
            end
            if problem and UIErrorsFrame then
                safe(UIErrorsFrame.AddMessage,UIErrorsFrame,"Player ILVL: "..problem,1,.72,.39,1)
            end
        end
        if not stats.share and not statsVisible() then frame:UnregisterEvent("CHAT_MSG_ADDON") end
        layoutStats()
    end)
    stats.modeButton=input(button(window,"NQTPlayerILVLStatMode","Melee",88,21))
    stats.modeButton:SetPoint("TOPRIGHT",-13,-66)
    stats.modeButton:SetScript("OnClick",function()
        if not statsVisible() then return end
        stats.mode=stats.mode%#modeNames+1;paint()
    end)
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(stats.viewCheck,"Show stats","No sharing needed to see gear bonuses. Base gear shows only direct item bonuses. Partial gear means WoW did not provide some equipped item links or stats. Dashes mean unknown; zeros only refer to verified base gear, never the player's totals. r / rtg is rating, not percent. Hover a gear badge for coverage and available enchant/gem descriptions. Live means your own stats or an optional shared snapshot.")
        AT.AttachSettingsTooltip(stats.shareCheck,function()
            local group,problem=groupProof()
            if group then problem=wireProblem() or stats.shareRegistrationFailed end
            if problem then return "Sharing unavailable · "..problem end
            return group and stats.share==group.key and "Sharing live stats with this group" or "Share with this group"
        end,"Optional: share your live character stats with this group. Gear inspection does not require sharing. Sharing works with this window closed and stops when switched off, Player ILVL is disabled, or the group changes.")
        AT.AttachSettingsTooltip(stats.modeButton,"Stat view","Switch Melee, Ranged and Spell. Gear uses the shared rating or the matching mode-specific rating the item reports, never both on the same item. Gear does not calculate live percentages. Ranged AP is an additional item-stat field. It is shown separately from generic AP; the two are not summed.")
    end
    -- Draw the same rounded outline and tooth proportions used by the
    -- Character gear control with native textures (no font glyph needed).
    local paintCog={}
    for i=1,8 do
        local angle=(i-1)*math.pi/4
        for part=1,2 do
            local t=gear:CreateTexture(nil,"ARTWORK")
            local radius=part==1 and 7 or 4.8
            t:SetPoint("CENTER",gear,"CENTER",math.cos(angle)*radius,math.sin(angle)*radius)
            t:SetSize(part==1 and 3.7 or 5.1,part==1 and 3.2 or 2.3)
            if t.SetRotation then t:SetRotation(part==1 and angle or angle+math.pi/2) end
            paintCog[#paintCog+1]=t
        end
    end
    local drawer=CreateFrame("Frame","NQTPlayerILVLTextSettings",window,"BackdropTemplate")
    textPrefs.drawer=drawer
    drawer:SetPoint("TOPLEFT",9,-36);drawer:SetPoint("TOPRIGHT",-9,-36);drawer:SetHeight(61)
    if drawer.SetFrameLevel and gear.GetFrameLevel then drawer:SetFrameLevel(gear:GetFrameLevel()+2) end
    drawer:EnableMouse(true);fill(drawer,.103,.083,.060,.99)
    local heading=label(drawer,"GameFontNormal");heading:SetPoint("TOPLEFT",12,-8);heading:SetText("Text size")
    local percent=label(drawer,"GameFontHighlight")
    percent:SetPoint("TOPRIGHT",-12,-8);textPrefs.value=percent
    local slider=CreateFrame("Slider","NQTPlayerILVLTextSize",drawer,"BackdropTemplate")
    textPrefs.slider=slider
    slider:SetPoint("TOPLEFT",46,-37);slider:SetPoint("TOPRIGHT",-46,-37);slider:SetHeight(13)
    slider:SetOrientation("HORIZONTAL");slider:EnableMouse(true);fill(slider,.072,.056,.039)
    slider:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Horizontal")
    slider:SetMinMaxValues(textMin,textMax);slider:SetValueStep(textStep)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValue(textPrefs.pct)
    local less=button(drawer,"NQTPlayerILVLTextLess","−",25,21);less:SetPoint("TOPLEFT",12,-32)
    local more=button(drawer,"NQTPlayerILVLTextMore","+",25,21);more:SetPoint("TOPRIGHT",-12,-32)
    local function setControlKey(on)
        if slider.EnableKeyboard then slider:EnableKeyboard(on and not combat()) end
        safe(slider.SetPropagateKeyboardInput,slider,true)
    end
    local function showTextDrawer(on)
        drawer:SetShown(on)
        setControlKey(on)
        for _,t in ipairs(paintCog) do
            if on then t:SetColorTexture(1,.79,.41,1) else t:SetColorTexture(.91,.83,.68,1) end
        end
        if shown(window) and window:GetWidth()>1 then layoutStats();paint(true) end
    end
    local function apply(n)
        if not shown(drawer) or not shown(window) then return end
        n=textPercent(n)
        if n==textPrefs.pct then return end
        textPrefs.pct=n
        if AT.char then AT.char.playerILVLTextScale=n end
        layoutStats();paint(true)
    end
    slider:SetScript("OnValueChanged",function(_,v) apply(v) end)
    if slider.HookScript then slider:HookScript("OnMouseDown",function() setControlKey(true) end) end
    slider:SetScript("OnKeyDown",function(self,key)
        if not shown(drawer) or not shown(window) then return end
        local k=key=="LEFT" and textPrefs.pct-textStep or key=="RIGHT" and textPrefs.pct+textStep
            or key=="HOME" and textMin or key=="END" and textMax
        safe(self.SetPropagateKeyboardInput,self,not k and key~="ESCAPE")
        if k then self:SetValue(textPercent(k))
        elseif key=="ESCAPE" then
            showTextDrawer(false)
            -- Stop this key before the default window-close handler sees it.
            safe(self.SetPropagateKeyboardInput,self,false)
        end
    end)
    if slider.EnableMouseWheel then
        slider:EnableMouseWheel(true)
        slider:SetScript("OnMouseWheel",function(self,d)
            if shown(drawer) and finite(d) and d~=0 then self:SetValue(textPercent(textPrefs.pct+(d>0 and textStep or -textStep))) end
        end)
    end
    less:SetScript("OnClick",function() if shown(drawer) then slider:SetValue(textPercent(textPrefs.pct-textStep)) end end)
    more:SetScript("OnClick",function() if shown(drawer) then slider:SetValue(textPercent(textPrefs.pct+textStep)) end end)
    gear:SetScript("OnClick",function() if shown(window) then showTextDrawer(not shown(drawer)) end end)
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(gear,"Player ILVL settings","Adjust the text size without changing the window size.")
        AT.AttachSettingsTooltip(slider,"Text size","Drag the slider, use the plus/minus buttons, or press Left and Right. Home and End jump to either limit.")
    end
    showTextDrawer(false)
    window:SetScript("OnHide",function()
        for _,row in ipairs(rows) do gearHover(row) end
        showTextDrawer(false)
        rangeUntil=nil;finishResize();retireStatsView()
        if frame.UnregisterEvent then frame:UnregisterEvent("UNIT_IN_RANGE_UPDATE") end
        if not interest() then clearTimer() end
    end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="NQTPlayerILVLWindow" end
    local grip=CreateFrame("Button","NQTPlayerILVLResizeGrip",window)
    grip:SetSize(18,18);grip:SetPoint("BOTTOMRIGHT",-3,3)
    local handle=grip:CreateTexture(nil,"ARTWORK");handle:SetAllPoints()
    handle:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function(_,mouse)
        if mouse=="LeftButton" and shown(window) and not window.resizing then
            window.resizing=true;window:StartSizing("BOTTOMRIGHT")
        end
    end)
    grip:SetScript("OnMouseUp",function(_,mouse)
        if mouse=="LeftButton" then finishResize() end
    end)
    window:SetScript("OnSizeChanged",function()
        if not shown(window) then return end
        layoutStats();paint(true)
    end)
    stats.show=false;fitWindow();layoutStats()
    window:Hide()
end
function AT.TogglePlayerILVL()
    if not active then return end
    if not window then makeWindow() end
    if shown(window) then window:Hide();return end
    rebuild(false)
    for k in pairs(attempted) do
        if not pending or pending.guid~=k then attempted[k]=nil;retries[k]=nil end
    end
    rangeUntil=now()+60
    pcall(frame.RegisterEvent,frame,"UNIT_IN_RANGE_UPDATE")
    window:Show()
    textPrefs.pct=textPercent(AT.char and AT.char.playerILVLTextScale)
    textPrefs.slider:SetValue(textPrefs.pct)
    stats.show=AT.char and AT.char.playerILVLShowStats==true or false
    stats.viewCheck:SetChecked(stats.show)
    fitWindow();layoutStats()
    activateStatsView()
    paint();schedule()
end
local function hook()
    if hooked or not GameTooltip then return end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        hooked=pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Unit,tooltip)
    elseif GameTooltip.HookScript then
        hooked=pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipSetUnit",tooltip)
    end
    if not hooked then return end
    if GameTooltip.HookScript then
        local function clear() if active then hover=nil end end
        pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipCleared",clear)
        pcall(GameTooltip.HookScript,GameTooltip,"OnHide",clear)
    end
end
local inspectHooked
function AT.RefreshPlayerILVL()
    local d=AT.db
    local wanted=d and d.enabled==true and d.playerILVLEnabled==true
    if not wanted then
        if not active then return end
        local h=hover
        local fs=h and h.index and _G["GameTooltipTextLeft"..h.index]
        if fs and shown(GameTooltip) and tooltipUnit(GameTooltip)==h.guid and safe(fs.GetText,fs)==h.text then
            fs:SetText("")
        end
        active=false;generation=generation+1;clearTimer();pending=nil;hover=nil
        retireStatsView(true)
        frame:UnregisterAllEvents()
        if window then window:Hide() end
        if shortcut then shortcut:Hide() end
        ordered,roster,cache,attempted,retries={},{},{},{},{}
        return
    end
    if not active then
        active=true
        if not frame then frame=CreateFrame("Frame");frame:SetScript("OnEvent",event) end
        for _,e in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE","INSPECT_READY",
            "PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
            pcall(frame.RegisterEvent,frame,e)
        end
        if not inspectHooked and type(NotifyInspect)=="function" and hooksecurefunc then
            inspectHooked=pcall(hooksecurefunc,"NotifyInspect",function()
                if active and not ownRequest then
                    pending=nil;nextInspect=now()+interval
                    clearTimer()
                    if interest() then schedule(interval) end
                end
            end)
        end
        hook();rebuild(true)
    end
    if d.playerILVLFloating and not shortcut then
        shortcut=floatingShortcut()
        shortcut:SetFrameStrata("MEDIUM")
        movable(shortcut,"playerILVLShortcutPoint",215,-100)
        shortcut:SetScript("OnClick",function(self) if not self.nqtDragged then AT.TogglePlayerILVL() end end)
        if AT.AttachSettingsTooltip then AT.AttachSettingsTooltip(shortcut,"Player ILVL","Click to view your group's equipped item levels. Drag to move.") end
    end
    if shortcut then shortcut:SetShown(d.playerILVLFloating==true) end
    paint()
end
