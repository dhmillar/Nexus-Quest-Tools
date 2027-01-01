-- Module-private handoff valid only during Core's synchronous native
-- LoadAddOn call. A failed or out-of-band load cannot publish providers.
local name,terrain=...
local attach=_G.NQTInternalTerrainAttach
if name~="NQT_Terrain" or type(attach)~="function" or attach(name,terrain)~=true then
    error("NQT Terrain must be loaded by its own Core")
end
