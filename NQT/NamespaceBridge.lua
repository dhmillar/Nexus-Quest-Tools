-- Private one-shot handoff from the required database addon. Native
-- readiness is checked before the handoff; no permanent public Core
-- addon-table opt-in or global reference to settings/character data.
local name,AT=...
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function read(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and ordinary(a) and ordinary(b) then return a,b end
end
if name~="NQT" then return end
local attach=_G.NQTInternalDatabaseAttach
_G.NQTInternalDatabaseAttach=nil
local api=C_AddOns
if not ordinary(api) or type(api)~="table" then return end
local a,b=read(api.IsAddOnLoaded,"NQT_Database")
if a~=true or b~=true or read(api.DoesAddOnHaveLoadError,"NQT_Database")~=false then return end
if not ordinary(attach) or type(attach)~="function" then return end
read(attach,name,AT)
