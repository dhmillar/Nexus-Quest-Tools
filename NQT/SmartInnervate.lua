local _,AT=...
local HEADER="# NQT:smart-innervate:v1"
local LABELS={"Smart Innervate","NQT Innervate"}
local SPELL=29166
local frame,cache,busy
local function ordinary(v)
    if type(issecretvalue)~="function" then return false end
    local ok,r=pcall(issecretvalue,v);return ok and r==false
end
local function read(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return nil,false end
    local ok,a,b,c=pcall(fn,...)
    if not ok or not ordinary(a) or not ordinary(b) or not ordinary(c) then return nil,false end
    return a,true,b,c
end
local function value(fn,...)
    local a,ok=read(fn,...);if ok then return a end
end
local function member(o,k)
    if not ordinary(o) or not o then return end
    local ok,v=pcall(function()return o[k]end)
    if ok and ordinary(v) then return v end
end
local function method(o,k,...)
    return value(member(o,k),o,...)
end
local function integer(v,min,max)
    return ordinary(v) and type(v)=="number" and v%1==0 and v>=min and v<=max
end
local function ready()
    local _,ok,class=read(UnitClass,"player")
    local version,known,build=read(GetBuildInfo)
    return ok and class=="DRUID" and known and version=="1.60.1" and (build=="71619" or build==71619)
        and type(AT.db)=="table" and AT.db.enabled~=false and type(AT.char)=="table"
end
local function unlocked()
    return ready() and value(InCombatLockdown)==false
end
local function spell()
    local book=C_SpellBook
    if value(member(book,"IsSpellKnown"),SPELL)~=true then return end
    local name=value(member(C_Spell,"GetSpellName"),SPELL)
    if type(name)~="string" or #name<1 or #name>80 or name:find("[%c%[%];]") then return end
    return name
end
local function guid(v)
    return type(v)=="string" and #v<=48 and v:match("^Player%-%d+%-%x+$")~=nil
end
local function full(unit)
    local name,ok,realm=read(UnitFullName,unit)
    if not ok or type(name)~="string" or name=="" or #name>48 or name:find("[%s%c%[%],;@|%-]") then return end
    if realm==nil or realm=="" then realm=value(GetNormalizedRealmName) end
    if type(realm)~="string" or realm=="" or #realm>80 or realm:find("[%c%[%],;@|]") then return end
    realm=realm:gsub("%s","")
    if realm=="" then return end
    return name.."-"..realm
end
local function roster()
    local raid=value(IsInRaid);local group=value(IsInGroup)
    if type(raid)~="boolean" or type(group)~="boolean" or not group then return end
    local n=raid and value(GetNumGroupMembers) or value(GetNumSubgroupMembers)
    if not integer(n,1,raid and 40 or 4) then return end
    local own=value(UnitGUID,"player");if not guid(own) then return end
    local rows,seen,names={}, {},{}
    for i=1,n do
        local u=(raid and "raid" or "party")..i
        local g=value(UnitGUID,u)
        local name=full(u)
        if not guid(g) or not name or seen[g] or names[name:lower()] then return end
        seen[g]=true;names[name:lower()]=true
        if g~=own then
            rows[#rows+1]={unit=u,guid=g,name=name,connected=value(UnitIsConnected,u)==true}
        end
    end
    if raid and not seen[own] then return end
    table.sort(rows,function(a,b)return a.name:lower()<b.name:lower()end)
    return rows
end
local function identify(g,name)
    for _,r in ipairs(roster() or {}) do
        if r.guid==g and r.name==name and r.connected
            and value(UnitGUID,r.unit)==g and value(UnitGUID,r.name)==g
            and full(r.unit)==name then return r end
    end
end
local function body(name,target)
    local b=HEADER.."\n#showtooltip "..name
    if target then b=b.."\n/cast [btn:1,@"..target..",help,nodead] "..name end
    return b
end
local function targetOf(b,name)
    if b==body(name) then return false end
    local prefix=body(name).."\n/cast [btn:1,@"
    local suffix=",help,nodead] "..name
    if type(b)~="string" or b:sub(1,#prefix)~=prefix or b:sub(-#suffix)~=suffix then return end
    local target=b:sub(#prefix+1,#b-#suffix)
    if #target<3 or #target>128 or not target:find("-",1,true)
        or target:find("[%s%c%[%],;@|]") then return end
    return target
end
local function limits()
    local c=member(Constants,"MacroConsts")
    local account=member(c,"MAX_ACCOUNT_MACROS") or MAX_ACCOUNT_MACROS
    local chars=member(c,"MAX_CHARACTER_MACROS") or MAX_CHARACTER_MACROS
    if integer(account,1,500) and integer(chars,1,100) then return account,account+chars end
end
-- Match MacroFrame's two populated ranges. Empty capacity is not a
-- readable macro, and character IDs start after the account capacity.
local function inspect(name)
    local first,last=limits();if not first then return end
    local count,info=GetNumMacros,GetMacroInfo
    local account,ok,chars=read(count)
    if not ok or not integer(account,0,first) or not integer(chars,0,last-first) then return end
    local labels,owned={},nil
    for index=1,account+chars do
        local id=index<=account and index or first+(index-account)
        local label,valid,_,b=read(info,id)
        if not valid or type(label)~="string" or type(b)~="string" then return end
        local key=label:lower()
        labels[key]=(labels[key] or 0)+1
        if id>first and b:sub(1,#HEADER)==HEADER then
            if owned or label~=LABELS[1] and label~=LABELS[2] or targetOf(b,name)==nil then return end
            owned={id=id,label=label,body=b}
        end
    end
    local a,stable,c=read(count)
    if not stable or a~=account or c~=chars or GetNumMacros~=count or GetMacroInfo~=info
        or owned and labels[owned.label:lower()]~=1 then return end
    local label
    if not owned and chars<last-first then
        for _,v in ipairs(LABELS) do if not labels[v:lower()] then label=v;break end end
    end
    return {owned=owned,label=label,full=chars==last-first}
end
local function record()
    local name=spell()
    if not name then return end
    local found=inspect(name)
    if found then return found.owned,name,found end
end
local function say(s)
    if AT.Say then AT.Say(s) end
end
local function cursorEmpty()
    local kind,ok=read(GetCursorInfo)
    return ok and kind==nil
end
local function save(target,pickup,expected,retainPreference)
    if busy or not unlocked() then return false,"Leave combat before changing Smart Innervate." end
    if pickup and (not PickupMacro or not cursorEmpty()) then return false,"Clear your cursor before picking up Smart Innervate." end
    local name=spell()
    if not name then return false,"Learn Innervate before setting up the macro." end
    local found=inspect(name)
    if not found then return false,"Cannot verify a unique owned Smart Innervate macro." end
    local old=found.owned
    local saved=AT.char.smartInnervateTarget
    if old then
        local bound=targetOf(old.body,name)
        if bound and (type(saved)~="table" or bound~=saved.name or not guid(saved.guid)) then
            return false,"Smart Innervate was manually changed. Restore or remove the owned macro before setup."
        end
    end
    if expected and (not old or old.id~=expected.id or old.label~=expected.label or old.body~=expected.body) then
        return false,"The macro changed. Reopen the target list."
    end
    local label=old and old.label or found.label
    if not label and found.full then return false,"No character macro slots available." end
    if not label then return false,"Both Smart Innervate macro names are already in use." end
    local owner,profile,reader,editor,creator=AT.char,AT.db,GetMacroInfo,EditMacro,CreateMacro
    local function sameOwner()
        return owner==AT.char and profile==AT.db and reader==GetMacroInfo and editor==EditMacro and creator==CreateMacro
    end
    local function same()
        return unlocked() and sameOwner()
    end
    if target and not identify(target.guid,target.name) then return false,"That teammate is no longer available or cannot be verified." end
    local wanted=body(name,target and target.name)
    if #wanted>255 or not same() then return false,"Cannot safely write the macro." end
    if old and old.body~=wanted then
        local check=inspect(name)
        if not check or not check.owned or check.owned.id~=old.id or check.owned.body~=old.body or check.owned.label~=old.label
            or not same() or target and not identify(target.guid,target.name) then return false,"The macro or group changed. Reopen the list." end
    end
    if target and not identify(target.guid,target.name) or not same() then
        return false,"The group or combat state changed. Reopen the list."
    end
    busy=true
    local ok=true
    if not old or old.body~=wanted then
        local r,success
        if old then r,success=read(editor,old.id,label,nil,wanted)
        else r,success=read(creator,label,134400,wanted,true) end
        ok=success and r~=false
    end
    cache=nil
    local latest=sameOwner() and inspect(name)
    local actual=latest and latest.owned
    if not actual or actual.body~=wanted or actual.label~=label or not ok or not sameOwner() then
        busy=false;return false,"WoW did not save the macro. Check character macro space."
    end
    if not retainPreference then owner.smartInnervateTarget=target and {guid=target.guid,name=target.name} or nil end
    owner.smartInnervateMacroLabel=actual.label
    cache=actual
    busy=false
    if pickup then
        if not same() or not cursorEmpty() then return false,"Leave combat and clear your cursor before picking up the macro." end
        local _,picked=read(PickupMacro,actual.id)
        if not picked or value(GetCursorInfo)~="macro" then return false,"Open the native macro window and drag "..label.." to an empty action slot." end
    end
    return true
end
function AT.PickupSmartInnervateMacro()
    local current,name=record()
    local saved=AT.char and AT.char.smartInnervateTarget
    local target=type(saved)=="table" and identify(saved.guid,saved.name) and saved or nil
    return save(target,true,current,not target and type(saved)=="table")
end
function AT.OpenSmartInnervateMenu(owner,expected)
    if not unlocked() then say("Leave combat to change your Innervate target.");return false end
    local macro,name=record()
    if not macro then say("Place Smart Innervate first.");return false end
    if expected and (macro.id~=expected.id or macro.body~=expected.body or macro.label~=expected.label) then return false end
    local rows=roster()
    if not MenuUtil or type(MenuUtil.CreateContextMenu)~="function" then say("The native target menu is unavailable.");return false end
    local character,profile=AT.char,AT.db
    MenuUtil.CreateContextMenu(owner,function(_,root)
        root:CreateTitle("Smart Innervate target")
        if rows and #rows>12 and type(root.SetScrollMode)=="function" then root:SetScrollMode(400) end
        if not rows or #rows==0 then root:CreateTitle("No verified party or raid members") end
        for _,r in ipairs(rows or {}) do
            local entry=root:CreateButton(r.name,function()
                if character~=AT.char or profile~=AT.db then return end
                local ok,why=save(r,false,macro);if not ok then say(why) end
            end)
            if entry and entry.SetEnabled then entry:SetEnabled(r.connected and identify(r.guid,r.name)~=nil) end
        end
        root:CreateButton("Clear target",function()
            if character~=AT.char or profile~=AT.db then return end
            local ok,why=save(nil,false,macro);if not ok then say(why) end
        end)
    end)
    return true
end
local function actionMacro(button)
    if not ready() then return end
    local action=member(button,"action")
    if not integer(action,1,400) or value(GetActionInfo,action)~="macro" then return end
    local label=value(member(C_ActionBar,"GetActionText"),action)
    if type(label)~="string" then return end
    local name=spell();if not name then return end
    local stored=AT.char and AT.char.smartInnervateTarget
    local known=label==LABELS[1] or label==LABELS[2] or cache and cache.label==label
        or AT.char.smartInnervateMacroLabel==label
    if not known then return end
    if not cache or cache.label~=label then cache=record() end
    if not cache or cache.label~=label then return end
    local l,ok,_,b=read(GetMacroInfo,cache.id)
    if not ok or l~=label or b~=cache.body or targetOf(b,name)==nil then cache=nil;return end
    return cache,name,stored
end
local function disarmStale()
    if busy or not unlocked() then return end
    local saved=AT.char.smartInnervateTarget
    if type(saved)~="table" or not guid(saved.guid) or type(saved.name)~="string" then return end
    if identify(saved.guid,saved.name) then return end
    local macro,name=record()
    if macro and targetOf(macro.body,name)==saved.name then
        save(nil,false,macro,true)
    end
end
function AT.InitSmartInnervate()
    if frame then return end
    frame=CreateFrame("Frame")
    frame:RegisterEvent("UPDATE_MACROS");frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE");frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("UNIT_CONNECTION")
    frame:SetScript("OnEvent",function(_,event,unit)
        if event=="UPDATE_MACROS" or event=="PLAYER_ENTERING_WORLD" then
            local known=cache or ready() and (AT.char.smartInnervateMacroLabel or AT.char.smartInnervateTarget)
            cache=nil
            if known and not busy and ready() then
                cache=record()
                if cache then AT.char.smartInnervateMacroLabel=cache.label end
            end
        end
        if event=="UNIT_CONNECTION" then
            if not ordinary(unit) or type(unit)~="string" or not unit:match("^party%d+$") and not unit:match("^raid%d+$") then return end
            local saved=AT.char and AT.char.smartInnervateTarget
            local g=value(UnitGUID,unit)
            if type(saved)~="table" or guid(g) and g~=saved.guid then return end
        end
        if event~="UPDATE_MACROS" then disarmStale() end
    end)
    local mixin=ActionBarActionButtonMixin
    if not mixin or not hooksecurefunc or type(mixin.OnClick)~="function" or type(mixin.SetTooltip)~="function" then return end
    hooksecurefunc(mixin,"OnClick",function(button,mouse,down)
        if mouse~="RightButton" or down~=false then return end
        -- BindingUtil returns nil when the stock quick-binding frame is absent.
        -- An unreadable helper or an existing frame with unknown state still vetoes.
        local binding,known=read(KeybindFrames_InQuickKeybindMode)
        if not known or binding~=false and not (binding==nil and ordinary(QuickKeybindFrame) and QuickKeybindFrame==nil) then return end
        if not cursorEmpty() then return end
        local r=actionMacro(button)
        if r then AT.OpenSmartInnervateMenu(button,r) end
    end)
    local function addTooltip(button)
        local r,name,saved=actionMacro(button)
        if not r or not GameTooltip or method(GameTooltip,"GetOwner")~=button then return end
        local target=targetOf(r.body,name)
        local text=target and ("Innervate target: "..target) or "Innervate target: not selected"
        if not target and type(saved)=="table" and type(saved.name)=="string" then
            text="Innervate target: "..saved.name.." (inactive; reselect)"
        end
        if target and (not saved or saved.name~=target or not identify(saved.guid,target)) then text=text.." (unavailable / unverified)" end
        method(GameTooltip,"AddLine",text,1,.82,.2,true)
        method(GameTooltip,"AddLine","Right-click out of combat to choose a teammate.",.85,.85,.85,true)
        method(GameTooltip,"Show")
    end
    -- The native derived mixin copies SetTooltip into stock frame objects
    -- before login. Hook each registered stock instance, not only the
    -- copied-from base mixin; later native-created frames use the same registry.
    local registry=ActionBarButtonEventsFrame
    local instances=setmetatable({},{__mode="k"})
    local function hookTooltip(button)
        if not ordinary(button) or not button or instances[button] or type(member(button,"SetTooltip"))~="function" then return end
        if pcall(hooksecurefunc,button,"SetTooltip",addTooltip) then instances[button]=true end
    end
    if registry and type(member(registry,"ForEachFrame"))=="function" and type(member(registry,"RegisterFrame"))=="function" then
        pcall(registry.ForEachFrame,registry,hookTooltip)
        pcall(hooksecurefunc,registry,"RegisterFrame",function(_,button)hookTooltip(button)end)
    end
end
