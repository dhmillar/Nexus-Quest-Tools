-- Last file in Database. Only the package's Core consumes this one-shot
-- bridge during its native loading lifecycle, then removes the global.
-- The DB closures keep their native local table and dynamically resolve
-- settings/char through the canonical Core, without public table access.
local name,data=...
if name~="NQT_Database" or type(data.NQTDB)~="table" then return end
local atlas=data.NQTDB
if type(data.ForeverLevelGuideQuests)~="table" or atlas.Quests~=data.ForeverLevelGuideQuests
    or type(data.ForeverQuestFacts)~="table" or atlas.QuestFacts~=data.ForeverQuestFacts
    or type(data.QuestMobData)~="table" or type(data.QuestMobData.creatures)~="table"
    or atlas.Creatures~=data.QuestMobData.creatures or type(data.ObservedQuestCorpseSources)~="table"
    or atlas.CorpseSources~=data.ObservedQuestCorpseSources
    or type(data.ClassicQuestDropReferences)~="table" or atlas.ClassicDropRefs~=data.ClassicQuestDropReferences
    or type(data.ClassicQuestCreatureProfiles)~="table" or atlas.ClassicCreatureRefs~=data.ClassicQuestCreatureProfiles then return end
data.NQTDatabaseModuleReady=true
if _G.NQTInternalDatabaseAttach~=nil then return end
local used=false
_G.NQTInternalDatabaseAttach=function(coreName,core)
    if used or coreName~="NQT" or type(core)~="table" or core==data or getmetatable(data)~=nil then return false end
    local api=C_AddOns
    if type(api)~="table" or type(api.IsAddOnLoaded)~="function" then return false end
    local ok,a,b=pcall(api.IsAddOnLoaded,"NQT")
    if not ok or issecretvalue and (issecretvalue(a) or issecretvalue(b)) or a~=true or b~=false then return false end
    for k in pairs(data) do if rawget(core,k)~=nil then return false end end
    used=true
    -- Move only references. No duplicated static table or stale captured
    -- AT, and no new saved-variable declaration.
    for k,v in pairs(data) do core[k]=v;data[k]=nil end
    setmetatable(data,{__index=core,__newindex=core})
    return true
end
