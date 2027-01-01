local _,AT=...
-- Optional read-only hostile NPC warning. Never acquire or change native
-- nameplate settings, native art, secure controls, or another addon's frames.
-- Exact Camelot stock faction art (71619 UnitFramePvPIndicatorStyle).
local atlas={Alliance="UI-HUD-UnitFrame-SmallCircle-Alliance",Horde="UI-HUD-UnitFrame-SmallCircle-Horde"}
local watcher,watching
local active,spare,pending={}, {}, {}
local generation=0
local MAX=128
local eventList={"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED",
    "UNIT_FACTION","UNIT_FLAGS","UNIT_NAME_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD",
    "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED","CVAR_UPDATE","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}
local function ordinary(v)
    if type(issecretvalue)=="function" then local ok,s=pcall(issecretvalue,v);if not ok or s~=false then return false end end
    if type(canaccessvalue)=="function" then local ok,a=pcall(canaccessvalue,v);if not ok or a~=true then return false end end
    return true
end
local function read(f,...)
    if not ordinary(f) or type(f)~="function" then return nil,false end
    local ok,v=pcall(f,...)
    if ok and ordinary(v) then return v,true end
    return nil,false
end
local function get(f,...)
    local v=read(f,...);return v
end
local function member(o,k)
    if not ordinary(o) or type(o)~="table" then return nil,false end
    local ok,v=pcall(function()return o[k]end)
    if ok and ordinary(v) then return v,true end
    return nil,false
end
local function field(o,k)local v=member(o,k);return v end
local function m(o,k,...)
    return get(field(o,k),o,...)
end
local function safeRegion(o,region)
    if not ordinary(o) or type(o)~="table" or m(o,"IsForbidden")~=false then return false end
    local ok,c=pcall(function()return o.CanBeAccessedInContext end)
    if not ok or not ordinary(c) or c~=nil and get(c,o)~=true then return false end
    local ok,p=pcall(function()return o.IsProtected end)
    return ok and ordinary(p) and (region and p==nil or get(p,o)==false)
end
local function write(o,k,...)
    if not safeRegion(o,true) then return false end
    local f=field(o,k)
    if type(f)~="function" then return false end
    local ok,v=pcall(f,o,...)
    return ok and ordinary(v) and v~=false
end
local function token(u)
    if not ordinary(u) or type(u)~="string" then return false end
    local n=u:match("^nameplate(%d+)$");n=n and tonumber(n)
    return n and n>=1 and n<=MAX and u=="nameplate"..n
end
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.enemyNPCPvPIcon==true
end
local function combatOK()return get(InCombatLockdown)==false end
local function guid(u)
    local v=get(UnitGUID,u)
    if type(v)=="string" and v:match("^Creature%-") then return v end
end
local function unitProof(u)
    if not token(u) or not enabled() or not combatOK() then return end
    local g=guid(u)
    if not g or get(UnitExists,u)~=true or get(UnitIsPlayer,u)~=false
        or get(UnitPlayerControlled,u)~=false or get(UnitIsDeadOrGhost,u)~=false
        or get(UnitCanAttack,"player",u)~=true or get(UnitIsFriend,"player",u)~=false
        or get(UnitIsPVP,u)~=true then return end
    local reaction=get(UnitReaction,u,"player")
    if type(reaction)~="number" or reaction%1~=0 or reaction<1 or reaction>3 then return end
    local playerFaction=get(UnitFactionGroup,"player")
    local faction=get(UnitFactionGroup,u)
    if not atlas[playerFaction] or not atlas[faction] or faction==playerFaction or guid(u)~=g then return end
    return g,faction
end
local function number(v)
    return type(v)=="number" and v==v and v>0 and v<10000
end
local function plateFor(u)
    return get(field(C_NamePlate,"GetNamePlateForUnit"),u,false)
end
local function snapshot(u)
    local g,faction=unitProof(u)
    if not g then return end
    local plate,plateOK=read(field(C_NamePlate,"GetNamePlateForUnit"),u,false)
    if not plateOK then return end
    if plate==nil then return nil,"cold" end
    if not safeRegion(plate,false) then return end
    -- Stock AcquireUnitFrame/SetUnit may still be settling when the native
    -- ADD event runs. Only a successful ordinary nil token on this exact
    -- public plate is cold; an opaque/refused/wrong token cannot arm work.
    local plateUnit,plateUnitOK=read(field(plate,"GetUnit"),plate)
    if not plateUnitOK then return end
    if plateUnit==nil then return nil,"cold",plate end
    if plateUnit~=u then return end
    local plateVisible=m(plate,"IsVisible")
    if plateVisible==false then return nil,"cold",plate end
    if plateVisible~=true then return end
    local uf,ufOK=member(plate,"UnitFrame")
    if not ufOK then return end
    if uf==nil then return nil,"cold",plate end
    if not safeRegion(uf,false) then return end
    local nativeUnit,unitOK=member(uf,"unit")
    if not unitOK then return end
    if nativeUnit==nil then return nil,"cold",plate end
    if nativeUnit~=u then return end
    local ufVisible=m(uf,"IsVisible")
    if ufVisible==false then return nil,"cold",plate end
    if ufVisible~=true then return end
    local name,nameOK=member(uf,"name")
    if not nameOK then return end
    if name==nil then return nil,"cold",plate end
    if not safeRegion(name,true) or m(name,"GetObjectType")~="FontString"
        or not rawequal(m(name,"GetParent"),uf) then return end
    local nameVisible=m(name,"IsVisible")
    if nameVisible==false then return nil,"cold",plate end
    if nameVisible~=true then return end
    -- The stock name may fill a wide centered/right-aligned region; attach
    -- to the visible glyph's left edge, not to the full health-bar box.
    local w,wOK=read(field(name,"GetWidth"),name)
    local textW,textOK=read(field(name,"GetStringWidth"),name)
    local h,hOK=read(field(name,"GetHeight"),name)
    local justify=m(name,"GetJustifyH")
    if not wOK or not textOK or not hOK then return end
    if w==0 or textW==0 or h==0 then return nil,"cold",plate end
    if not number(w) or not number(textW) or not number(h) then return end
    local span=math.max(0,w-math.min(w,textW))
    local offset=justify=="LEFT" and 0 or justify=="CENTER" and span/2 or justify=="RIGHT" and span
    if type(offset)~="number" then return end
    local size=math.max(12,math.min(24,h+4))
    local level,strata=m(uf,"GetFrameLevel"),m(uf,"GetFrameStrata")
    if type(level)~="number" or level<0 or level>=10000 or level%1~=0
        or type(strata)~="string" or strata=="" then return end
    local g2,faction2=unitProof(u)
    if g2~=g or faction2~=faction or not rawequal(plateFor(u),plate)
        or m(plate,"GetUnit")~=u or not rawequal(field(plate,"UnitFrame"),uf) or field(uf,"unit")~=u
        or not rawequal(field(uf,"name"),name) then return end
    return {guid=g,faction=faction,plate=plate,uf=uf,name=name,offset=offset-3,size=size,
        level=level+1,strata=strata,db=AT.db,char=AT.char}
end
local function same(a,b)
    return a and b and a.guid==b.guid and a.faction==b.faction and rawequal(a.plate,b.plate)
        and rawequal(a.uf,b.uf) and rawequal(a.name,b.name) and a.offset==b.offset and a.size==b.size
        and a.level==b.level and a.strata==b.strata and rawequal(a.db,b.db) and rawequal(a.char,b.char)
end
local function retire(u,keepPending)
    if not keepPending then pending[u]=nil end
    local e=active[u]
    if not e then return end
    active[u]=nil
    -- Retire own marker only, even on a native plate removal or combat.
    -- Do not touch the foreign anchor/parent while restricted.
    local artHidden=write(e.art,"Hide") and m(e.art,"IsShown")==false
    local frameHidden=write(e.frame,"Hide") and m(e.frame,"IsShown")==false
    if artHidden and frameHidden then
        e.proof=nil
        spare[#spare+1]=e
    end
end
local function clear()
    generation=generation+1
    pending={}
    for u in pairs(active) do retire(u) end
end
local created=0
local function allocate()
    local e=table.remove(spare)
    if e then return e end
    if created>=MAX or not combatOK() then return end
    local frame=get(CreateFrame,"Frame",nil,UIParent)
    if not safeRegion(frame,false) then return end
    created=created+1
    if not write(frame,"Hide") then return end
    local art=m(frame,"CreateTexture",nil,"OVERLAY")
    if not safeRegion(art,true) or not write(art,"SetAllPoints",frame) or not write(art,"Hide") then return end
    return {frame=frame,art=art}
end
local function pointMatches(f,p)
    local fn=field(f,"GetPoint")
    if type(fn)~="function" then return false end
    local ok,a,b,c,x,y=pcall(fn,f,1)
    return ok and ordinary(a) and ordinary(b) and ordinary(c) and ordinary(x) and ordinary(y)
        and a=="RIGHT" and rawequal(b,p.name) and c=="LEFT" and type(x)=="number" and math.abs(x-p.offset)<.01 and y==0
end
local function render(u)
    local p,why,coldPlate=snapshot(u)
    if not p then retire(u,why=="cold");return false,why,coldPlate end
    local e=active[u]
    if e and same(e.proof,p) and m(e.frame,"IsShown")==true and rawequal(m(e.frame,"GetParent"),p.uf)
        and m(e.art,"GetAtlas")==atlas[p.faction] and m(e.art,"IsShown")==true
        and m(e.frame,"GetFrameLevel")==p.level and m(e.frame,"GetFrameStrata")==p.strata
        and pointMatches(e.frame,p) then return true end
    retire(u)
    e=allocate()
    if not e then return false end
    active[u]=e
    -- Only the addon-owned frame/texture receive writes. Native parent is
    -- used for ordinary show/hide lifetime; anchor follows the native name.
    if not same(p,snapshot(u)) or not write(e.frame,"SetParent",p.uf)
        or not rawequal(m(e.frame,"GetParent"),p.uf)
        or (m(e.frame,"GetFrameStrata")~=p.strata and not write(e.frame,"SetFrameStrata",p.strata))
        or (m(e.frame,"GetFrameLevel")~=p.level and not write(e.frame,"SetFrameLevel",p.level))
        or m(e.frame,"GetFrameStrata")~=p.strata or m(e.frame,"GetFrameLevel")~=p.level
        or not write(e.frame,"ClearAllPoints") or not write(e.frame,"SetSize",p.size,p.size) or not write(e.frame,"SetPoint","RIGHT",p.name,"LEFT",p.offset,0)
        or not pointMatches(e.frame,p) or not write(e.art,"SetAtlas",atlas[p.faction],false)
        or m(e.art,"GetAtlas")~=atlas[p.faction] or not same(p,snapshot(u)) then retire(u);return false end
    e.proof=p
    if not write(e.art,"Show") or m(e.art,"IsShown")~=true
        or not write(e.frame,"Show") or m(e.frame,"IsShown")~=true
        or not same(p,snapshot(u)) then retire(u);return false end
    return true
end
local function add(u)
    if not token(u) then return end
    local g=unitProof(u)
    if not g then retire(u);return end
    local old=pending[u]
    if old and (old.gen~=generation or old.guid~=g or not rawequal(old.db,AT.db)
        or not rawequal(old.char,AT.char)) then pending[u]=nil;old=nil end
    local shown,why,coldPlate=render(u)
    if shown or why~="cold" then pending[u]=nil;return end
    -- ADD/flag/faction/name/selected-unit events can precede the ordinary
    -- stock name layout. Coalesce the exact same owner/plate into ONE
    -- next-frame reconciliation; no repeating timer or idle work.
    if old and pending[u]==old and (coldPlate==nil or old.plate==nil or rawequal(old.plate,coldPlate)) then
        if old.plate==nil and coldPlate then old.plate=coldPlate end
        return
    end
    pending[u]=nil
    if not C_Timer or type(C_Timer.After)~="function" then return end
    local r={guid=g,gen=generation,db=AT.db,char=AT.char,plate=coldPlate}
    pending[u]=r
    local arming,armed=true,false
    local ok,value=pcall(C_Timer.After,0,function()
        if arming or not armed or pending[u]~=r then return end
        armed=false;pending[u]=nil
        if r.gen==generation and rawequal(r.db,AT.db) and rawequal(r.char,AT.char) and unitProof(u)==r.guid
            and (r.plate==nil or rawequal(plateFor(u),r.plate)) then render(u) end
    end)
    arming=false;armed=ok and ordinary(value) and value~=false
    if not armed and pending[u]==r then pending[u]=nil end
end
local function census()
    clear()
    if not enabled() or not combatOK() then return end
    local plates=get(field(C_NamePlate,"GetNamePlates"))
    if type(plates)~="table" then return end
    local seen={}
    local count=0
    -- Exact public plate identities only. Sparse/keyed native lists are OK.
    pcall(function()
        for _,plate in pairs(plates) do
            count=count+1
            if count>MAX then break end
            if safeRegion(plate,false) then
                local u=m(plate,"GetUnit")
                if token(u) and not seen[u] and rawequal(plateFor(u),plate) then seen[u]=true;add(u) end
            end
        end
    end)
end
local function dispatch(_,event,u)
    if event=="NAME_PLATE_UNIT_REMOVED" then if token(u) then retire(u) end;return end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then clear();return end
    if not enabled() or not combatOK() then clear();return end
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" or event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then census();return end
    if event=="NAME_PLATE_UNIT_ADDED" then add(u);return end
    if event=="UNIT_FACTION" and ordinary(u) and u=="player" then census();return end
    if event=="CVAR_UPDATE" then
        if ordinary(u) and type(u)=="string" and u:lower():match("^nameplate") then census() end
        return
    end
    if event=="PLAYER_TARGET_CHANGED" then
        -- Existing visible art alone needs revalidation after target-driven
        -- name layout changes; no global plate census for this event.
        local ids,targetToken={}
        local plate=plateFor("target")
        if safeRegion(plate,false) then
            local k=m(plate,"GetUnit")
            if token(k) and get(UnitIsUnit,"target",k)==true and rawequal(plateFor(k),plate) then targetToken=k end
        end
        for k in pairs(active) do if k~=targetToken then ids[#ids+1]=k end end
        for _,k in ipairs(ids) do add(k) end
        if targetToken then add(targetToken) end
        return
    end
    if token(u) then add(u);return end
    -- A unit event may identify the same ordinary native unit as target,
    -- focus or mouseover rather than its nameplate token.
    if ordinary(u) and (u=="target" or u=="focus" or u=="mouseover") then
        local plate=plateFor(u)
        if safeRegion(plate,false) then
            local k=m(plate,"GetUnit")
            if token(k) and get(UnitIsUnit,u,k)==true and rawequal(plateFor(k),plate) then add(k) end
        end
    end
end
function AT.RefreshEnemyNPCPvPIcon()
    if not enabled() then
        clear()
        if watcher and watching then watcher:UnregisterAllEvents();watching=false end
        return
    end
    if not watcher then watcher=CreateFrame("Frame");watcher:SetScript("OnEvent",dispatch) end
    if not watching then
        watching=true
        for _,event in ipairs(eventList) do pcall(watcher.RegisterEvent,watcher,event) end
    end
    census()
end
function AT.InitEnemyNPCPvPIcon() AT.RefreshEnemyNPCPvPIcon() end
