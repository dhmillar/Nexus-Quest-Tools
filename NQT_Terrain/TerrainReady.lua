-- Last file in the terrain manifest; never certify a partially loaded
-- solver, even if the native add-on loader returns successfully.
local name,AT=...
if name=="NQT_Terrain" and type(AT.NQTDB)=="table"
    and type(AT.NQTDB.RouteWorlds)=="table" and type(AT.NQTDB.Current71542Worlds)=="table"
    and type(AT.NQTCaveWorlds)=="table"
    and type(AT.GetBundledWalkingAPI)=="function"
    and type(AT.GetRetainedDryWalkAPI)=="function"
    and type(AT.GetCaveQuestWalkingData)=="function"
    and type(AT.CheckSW71542)=="function" then
    AT.NQTTerrainModuleReady=true
end
