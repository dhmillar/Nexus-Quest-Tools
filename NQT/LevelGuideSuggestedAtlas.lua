-- Suggested-leveling atlas, display only.  No map requests, protected
-- functions, quest tracking, pins, routes or character-setting writes.
-- The same character-owned census used by the Top 10 zone calculation
-- supplies eligibility.  A recorded location is never a live quest offer.
local _,AT=...
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function tbl(t) return plain(t) and type(t)=="table" end
local function field(t,k)
    if tbl(t) and plain(t[k]) then return t[k] end
end
local function read(f,...)
    if type(f)~="function" then return end
    local ok,a,b,c=pcall(f,...)
    if ok then
        if not plain(a) then a=nil end
        if not plain(b) then b=nil end
        if not plain(c) then c=nil end
        return a,b,c
    end
end
local function id(v)
    return plain(v) and type(v)=="number" and v>=1 and v<=2147483647 and v%1==0
end
local function point(x,y)
    return plain(x) and plain(y) and type(x)=="number" and type(y)=="number"
        and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
end
local function vectorXY(v)
    if not plain(v) or (type(v)~="table" and type(v)~="userdata") then return end
    local ok,m=pcall(function() return v.GetXY end)
    if ok then return read(m,v) end
end
local function name(v)
    return plain(v) and type(v)=="string" and #v>0 and #v<256
        and v:find("%S") and not v:find("[|%z\1-\31\127]") and v or nil
end
local function key(v)
    return name(v) and v:lower():gsub("^%s+",""):gsub("%s+$","") or ""
end
local function near(x,y,a,b,threshold)
    return math.abs(x-a)+math.abs(y-b)<=threshold
end
local function allowed(side,other) return other==0 or other==side end
local function addSource(marker,source)
    marker.sources=marker.sources or {}
    for _,s in ipairs(marker.sources) do if s==source then return end end
    marker.sources[#marker.sources+1]=source
end
local function entityName(entity)
    return name(field(field(AT.QuestMobData,"creatures"),entity) and
        field(field(field(AT.QuestMobData,"creatures"),entity),1))
end
local function sortedIDs(set)
    local out={}
    for q in pairs(set) do if id(q) then out[#out+1]=q end end
    table.sort(out);return out
end
local function owner(snapshot)
    local stamp=field(snapshot,"levelingOfferIdentity")
    if not (tbl(stamp) and tbl(AT.char) and rawequal(field(stamp,"owner"),AT.char)) then return end
    local guid=field(stamp,"guid")
    local faction=field(stamp,"faction")
    local level=field(stamp,"level")
    local actual=read(UnitLevel,"player")
    if type(AT.GetLiveLevelGuideLevel)=="function" then actual=read(AT.GetLiveLevelGuideLevel) end
    if not (name(guid) and guid:match("^Player%-%d+%-%x+$") and read(UnitGUID,"player")==guid
        and (faction=="Alliance" or faction=="Horde") and read(UnitFactionGroup,"player")==faction
        and id(level) and level==field(snapshot,"level") and level==actual) then return end
    local _,_,race=read(UnitRace,"player")
    local _,_,class=read(UnitClass,"player")
    if field(stamp,"race")~=nil and field(stamp,"race")~=race
        or field(stamp,"class")~=nil and field(stamp,"class")~=class then return end
    return stamp,faction=="Alliance" and 1 or 2
end
-- Reuse the exact map-art indexed native file IDs already shipped with NQT
-- in LevelGuideZoneRanges.lua. All 84 art records, 1073 regions and 1739 files
-- were independently matched to build 1.60.1.71619 WorldMapOverlay/Tile data
-- (via https://github.com/cjber/tweaks-forever/blob/main/Data/Overlays.lua).
-- No artwork bytes or second copy of the data are bundled.
local function whole0(v)
    return plain(v) and type(v)=="number" and v>=0 and v<=16384 and v%1==0
end
local function pow2Texture(v)
    local n=16
    while n<v do n=n*2 end
    return n
end
-- Separate exact map tile from its padded texture dimensions. Clip to the
-- atlas canvas without stretching, and keep transparent edge UVs correct.
local function overlayTiles(out,row,w,h,tw,th)
    local x,y,ow,oh=field(row,"x"),field(row,"y"),field(row,"w"),field(row,"h")
    local files=field(row,"files")
    if not (whole0(x) and whole0(y) and id(ow) and id(oh) and ow<=16384 and oh<=16384 and tbl(files)) then return false end
    local cols,rows=math.ceil(ow/tw),math.ceil(oh/th)
    if cols*rows>144 or #files~=cols*rows then return false end
    for i=1,#files do if not id(field(files,i)) then return false end end
    for i,file in ipairs(files) do
        local dx,dy=((i-1)%cols)*tw,math.floor((i-1)/cols)*th
        local sw,sh=math.min(tw,ow-dx),math.min(th,oh-dy)
        local fw,fh=pow2Texture(sw),pow2Texture(sh)
        local tx,ty=x+dx,y+dy
        local cw,ch=math.min(sw,w-tx),math.min(sh,h-ty)
        if cw>0 and ch>0 then
            out[#out+1]={file=file,x=tx,y=ty,w=cw,h=ch,tw=fw,th=fh,u=cw/fw,v=ch/fh,overlay=true,sublevel=row.top and 2 or 1}
        end
    end
    return true
end
local function readOverlayArtwork(map,artID,w,h,tw,th,allowCatalog)
    local version,build=read(GetBuildInfo)
    local data=allowCatalog~=false and version=="1.60.1" and (build=="71619" or build==71619) and id(artID) and field(AT.LevelGuideMapReveal,artID)
    local out={}
    if tbl(data) then
        local keys={}
        for k in pairs(data) do
            if type(k)=="string" then keys[#keys+1]=k end
        end
        table.sort(keys)
        for _,k in ipairs(keys) do
            local rw,rh,x,y=k:match("^(%d+):(%d+):(%d+):(%d+)$")
            local desc=field(data,k)
            local files={}
            if type(desc)=="string" then
                for v in desc:gmatch("%d+") do files[#files+1]=tonumber(v) end
            end
            if not overlayTiles(out,{x=tonumber(x),y=tonumber(y),w=tonumber(rw),h=tonumber(rh),files=files},w,h,tw,th) then
                out={};data=nil;break
            end
        end
        if data and #out>0 then return out,"catalog",#keys end
    end
    -- Unsupported or mismatched map artwork: the public read-only API
    -- still restores the explored pieces. Never fabricate undiscovered art.
    local native=read(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures,map)
    local count=0
    if tbl(native) then
        for _,r in ipairs(native) do
            if tbl(r) and not field(r,"isShownByMouseOver") then
                if overlayTiles(out,{x=field(r,"offsetX"),y=field(r,"offsetY"),w=field(r,"textureWidth"),h=field(r,"textureHeight"),
                    files=field(r,"fileDataIDs"),top=field(r,"isDrawOnTopLayer")==true},w,h,tw,th) then count=count+1 end
            end
        end
    end
    return out,"native",count
end

-- The current build has an exact phase-0 map-to-art and row-major base
-- tile receipt for every shipped chart. Treat only absent/partial native
-- values as a cold read; contradictory positive evidence is never blindly
-- filled with another map's textures. Native complete artwork remains
-- authoritative if it differs from the recorded build.
local function pinnedBase(map,info,layer,nativeFiles,nativeArtID,version,build)
    local src=version=="1.60.1" and tonumber(build)==71619 and field(AT.LevelGuideAtlasBase71619,map)
    local style=src and field(AT.LevelGuideAtlasStyles71619,field(src,4))
    local files=field(src,5)
    if not (tbl(src) and tbl(style) and tbl(files) and id(field(src,1))) then return end
    local typ,parent=field(info,"mapType"),field(info,"parentMapID")
    local nativeID=field(info,"mapID")
    -- Some APIs label capital cities as City while DB2 stores a zone.
    local city=map>=1453 and map<=1458 and typ==2 and src[2]==3
    if nativeID~=nil and nativeID~=map or typ~=nil and typ~=src[2] and not city
        or parent~=nil and parent~=src[3] then return end
    local keys={"layerWidth","layerHeight","tileWidth","tileHeight"}
    for i,k in ipairs(keys) do
        local v=field(layer,k)
        if v~=nil and v~=0 and v~=style[i] then return end
    end
    local count=0
    if tbl(nativeFiles) then
        for i,v in pairs(nativeFiles) do
            if not id(i) or i>#files or not plain(v) or (v~=0 and v~=files[i]) then return end
            if v==files[i] then count=count+1 end
        end
    elseif nativeFiles~=nil then return end
    -- If the whole current native tile vector agrees, a transient art-ID
    -- read cannot confuse overlay ownership. Otherwise a positive foreign
    -- art ID is a contradiction and blocks the cold fallback.
    if id(nativeArtID) and nativeArtID~=src[1] and count~=#files then return end
    return src,style,count==#files
end
-- Shared read-only map artwork for dashboard, local review, guide and
-- dungeon/preview panels. Never requests a map load, changes exploration,
-- or writes a waypoint. General panels may read native instance maps.
function AT.ReadLevelGuideAtlasArtwork(map,allowOtherTypes)
    if not id(map) then return end
    local api=C_Map
    local info=read(api and api.GetMapInfo,map)
    local version,build=read(GetBuildInfo)
    local receipt=version=="1.60.1" and tonumber(build)==71619 and field(AT.LevelGuideAtlasBase71619,map)
    local infoID=field(info,"mapID")
    if infoID~=nil and infoID~=map then return end
    if not allowOtherTypes and infoID~=map and not receipt then return end
    local chartType=field(info,"mapType") or field(receipt,2)
    local m=Enum and Enum.UIMapType
    if not allowOtherTypes and chartType~=(m and m.Zone or 3) and chartType~=(m and m.Micro or 5)
        and not (chartType==(m and m.City or 2) and map>=1453 and map<=1458) then return end
    local layer=field(read(api and api.GetMapArtLayers,map),1)
    local w,h,tw,th=field(layer,"layerWidth"),field(layer,"layerHeight"),field(layer,"tileWidth"),field(layer,"tileHeight")
    local ids=read(api and api.GetMapArtLayerTextures,map,1)
    local artID=read(api and api.GetMapArtID,map)
    local exact,style,complete=pinnedBase(map,info,layer,ids,artID,version,build)
    if exact then
        w,h,tw,th=style[1],style[2],style[3],style[4]
        ids,artID=exact[5],exact[1]
    end
    if not (id(w) and id(h) and id(tw) and id(th) and w<=16384 and h<=16384 and tw<=4096 and th<=4096) then return end
    local cols,rows=math.ceil(w/tw),math.ceil(h/th)
    if cols*rows>144 or not tbl(ids) or #ids~=cols*rows then return end
    local tiles={}
    for i=1,#ids do
        local file=field(ids,i)
        if not id(file) then return end
        local x,y=((i-1)%cols)*tw,math.floor((i-1)/cols)*th
        local dw,dh=math.min(tw,w-x),math.min(th,h-y)
        tiles[i]={file=file,x=x,y=y,w=dw,h=dh,tw=tw,th=th,u=dw/tw,v=dh/th}
    end
    local overlays,mode,regions
    if exact and field(exact,6)==0 then overlays,mode,regions={},"base",0
    else
        -- If a complete native chart contradicts the current DB2 receipt,
        -- retain its native base art and native explored overlays only.
        -- Never paint a known art ID's fully revealed tiles on another chart.
        overlays,mode,regions=readOverlayArtwork(map,artID,w,h,tw,th,not receipt or exact~=nil)
    end
    for _,tile in ipairs(overlays) do tiles[#tiles+1]=tile end
    return {mapID=map,artID=artID,width=w,height=h,w=w,h=h,tileWidth=tw,tileHeight=th,tw=tw,th=th,tiles=tiles,
        revealMode=mode,revealedRegions=regions,overlayTileCount=#overlays,
        sourceMode=exact and not complete and "current-chart" or "native",
        awaitingReveal=not id(artID) or nil}
end
function AT.ReadSuggestedLevelingAtlasArt(map)
    return AT.ReadLevelGuideAtlasArtwork(map,false)
end
-- A same-chart cold read should be retried without rebuilding the whole
-- character census or resetting the user's zoom. The exact pinned current
-- chart is complete immediately and therefore never polls.
function AT.RefreshLevelGuideAtlasArtwork(atlas)
    if not tbl(atlas) or not id(atlas.mapID) or atlas.art and not atlas.art.awaitingReveal then return false end
    local now=read(GetTime)
    if type(now)=="number" and now<(atlas.artRetryAt or 0) then return false end
    if type(now)=="number" then atlas.artRetryAt=now+.25 end
    local fresh=AT.ReadSuggestedLevelingAtlasArt(atlas.mapID)
    if fresh then
        atlas.art=fresh
        if tbl(atlas.coverage) then atlas.coverage.artAvailable=true end
        return true
    end
    return false
end
local function sameZone(p,map)
    if p.kind=="zone" then return p.map==map and p.id=="zone:"..map end
    if p.kind=="dungeon" then
        local entrance=read(AT.GetDungeonEntranceZone,p.name)
        return (id(entrance) and entrance or p.map)==map
    end
    return false
end
local function stateOf(r)
    return r.held and "held" or r.locked and "locked" or "recorded"
end
local statusOrder={confirmed=4,held=3,locked=2,recorded=1}
local function markerSort(a,b)
    if a.kind~=b.kind then
        local kinds={quest=1,flight=2,inn=3}
        return kinds[a.kind]<kinds[b.kind]
    end
    if a.x~=b.x then return a.x<b.x end
    if a.y~=b.y then return a.y<b.y end
    if a.name~=b.name then return a.name<b.name end
    return (a.entityID or 0)<(b.entityID or 0)
end
-- Exact current-build public recorded quest-offer contact references ONLY.
-- Efficient Games (https://efficient.games), CC BY 4.0.
-- https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf/1.60.1.71619
-- npcs.json blob 44ce28dba258b7f99ba7a5d9b3bb4c071b82dc9e, Dec 23-24 2026.
-- SHA256 83dc3a19964f6cd93855c261cbc23e08f0fb634daccd777d9dfc010112bbe7c1.
-- Joined exact currently shipped quest identity and 71619 QuestV2 ID evidence;
-- chart identities validated against 71619 UiMap data.
-- No claim of current character eligibility, quest unlock, neutral faction,
-- exact object click reach, navigation/route proof, or actual native offer.
-- Coordinates represent recorded actor positions in the offering dataset.
-- Reported actor side UNKNOWN is not a proof of neutral or accessible.
-- Separate preview catalogue: do not use these rows as automatic offer/route
-- authority; the consumer independently verifies current character identity,
-- permit/eligibility, and matching exact quest title/level/race before display.
AT.LevelGuideRecordedCurrentStarts71619={
 [17]={{kind="npc",entityID=1470,name="Ghak Healtouch",map=1432,x=0.3707,y=0.4925,instance=0,reportedSide="Alliance",sources=1,title="Uldaman Reagent Run",minimum=38,questLevel=42,raceMask="ffffffffffffffff"}},
 [298]={{kind="npc",entityID=1344,name="Prospector Ironband",map=1432,x=0.6579,y=0.6553,instance=0,reportedSide="Alliance",sources=1,title="Excavation Progress Report",minimum=10,questLevel=15,raceMask="ffffffffffffffff"}},
 [706]={{kind="npc",entityID=2860,name="Sigrun Ironhew",map=1418,x=0.5378,y=0.4342,instance=0,reportedSide="Alliance",sources=1,title="Fiery Blaze Enchantments",minimum=40,questLevel=45,raceMask="ffffffffffffffff"}},
 [717]={{kind="npc",entityID=2888,name="Garek",map=1418,x=0.6188,y=0.5416,instance=0,reportedSide="UNKNOWN",sources=1,title="Tremors of the Earth",minimum=40,questLevel=50,raceMask="ffffffffffffffff"}},
 [718]={{kind="npc",entityID=2860,name="Sigrun Ironhew",map=1418,x=0.5378,y=0.4342,instance=0,reportedSide="Alliance",sources=1,title="Mirages",minimum=35,questLevel=38,raceMask="ffffffffffffffff"}},
 [719]={{kind="npc",entityID=2910,name="Prospector Ryedol",map=1418,x=0.5342,y=0.4353,instance=0,reportedSide="Alliance",sources=1,title="A Dwarf and His Tools",minimum=35,questLevel=35,raceMask="ffffffffffffffff"}},
 [727]={{kind="npc",entityID=2785,name="Theldurin the Lost",map=1418,x=0.5123,y=0.7662,instance=0,reportedSide="UNKNOWN",sources=1,title="To Ironforge for Yagyin's Digest",minimum=30,questLevel=40,raceMask="55155555b1354c4d"}},
 [732]={{kind="npc",entityID=2888,name="Garek",map=1418,x=0.6188,y=0.5416,instance=0,reportedSide="UNKNOWN",sources=1,title="Tremors of the Earth",minimum=40,questLevel=43,raceMask="ffffffffffffffff"}},
 [733]={{kind="npc",entityID=2860,name="Sigrun Ironhew",map=1418,x=0.5378,y=0.4342,instance=0,reportedSide="Alliance",sources=1,title="Scrounging",minimum=35,questLevel=40,raceMask="ffffffffffffffff"}},
 [738]={{kind="npc",entityID=1344,name="Prospector Ironband",map=1432,x=0.6579,y=0.6553,instance=0,reportedSide="Alliance",sources=1,title="Find Agmond",minimum=30,questLevel=38,raceMask="ffffffffffffffff"}},
 [1204]={{kind="npc",entityID=4794,name="Morgan Stern",map=1445,x=0.6634,y=0.4544,instance=1,reportedSide="Alliance",sources=1,title="Mudrock Soup and Bugs",minimum=33,questLevel=38,raceMask="ffffffffffffffff"}},
 [1219]={{kind="object",entityID=20985,name="Loose Dirt",map=1445,x=0.554,y=0.2592,instance=1,reportedSide="UNKNOWN",sources=1,title="The Orc Report",minimum=30,questLevel=35,raceMask="55155555b1354c4d"}},
 [1220]={{kind="npc",entityID=4947,name="Theramore Lieutenant",map=1445,x=0.6505,y=0.4707,instance=1,reportedSide="Alliance",sources=1,title="Captain Vimes",minimum=30,questLevel=35,raceMask="ffffffffffffffff"}},
 [1222]={{kind="npc",entityID=4880,name="\"Stinky\" Ignatz",map=1445,x=0.4686,y=0.1765,instance=1,reportedSide="UNKNOWN",sources=1,title="Stinky's Escape",minimum=30,questLevel=37,raceMask="55155555b1354c4d"}},
 [1252]={{kind="object",entityID=21042,name="Theramore Guard Badge",map=1445,x=0.2979,y=0.4828,instance=1,reportedSide="UNKNOWN",sources=1,title="Lieutenant Paval Reethe",minimum=30,questLevel=40,raceMask="55155555b1354c4d"}},
 [1253]={{kind="object",entityID=20992,name="Black Shield",map=1445,x=0.2964,y=0.4852,instance=1,reportedSide="UNKNOWN",sources=1,title="The Black Shield",minimum=30,questLevel=35,raceMask="55155555b1354c4d"}},
 [1258]={{kind="npc",entityID=4794,name="Morgan Stern",map=1445,x=0.6634,y=0.4544,instance=1,reportedSide="Alliance",sources=1,title="... and Bugs",minimum=33,questLevel=40,raceMask="ffffffffffffffff"}},
 [1259]={{kind="npc",entityID=4944,name="Captain Garran Vimes",map=1445,x=0.6821,y=0.4857,instance=1,reportedSide="Alliance",sources=1,title="Lieutenant Paval Reethe",minimum=30,questLevel=40,raceMask="ffffffffffffffff"}},
 [1284]={{kind="object",entityID=21015,name="Hoofprints",map=1445,x=0.2971,y=0.4768,instance=1,reportedSide="UNKNOWN",sources=1,title="Suspicious Hoofprints",minimum=30,questLevel=35,raceMask="55155555b1354c4d"},{kind="object",entityID=21016,name="Hoofprints",map=1445,x=0.2966,y=0.4767,instance=1,reportedSide="UNKNOWN",sources=1,title="Suspicious Hoofprints",minimum=30,questLevel=35,raceMask="55155555b1354c4d"}},
 [1285]={{kind="npc",entityID=4948,name="Adjutant Tesoran",map=1445,x=0.6804,y=0.4816,instance=1,reportedSide="Alliance",sources=1,title="Daelin's Men",minimum=30,questLevel=38,raceMask="ffffffffffffffff"}},
 [1286]={{kind="npc",entityID=4944,name="Captain Garran Vimes",map=1445,x=0.6821,y=0.4857,instance=1,reportedSide="Alliance",sources=1,title="The Deserters",minimum=30,questLevel=38,raceMask="ffffffffffffffff"}},
 [1287]={{kind="npc",entityID=5089,name="Balos Jacken",map=1445,x=0.3612,y=0.5429,instance=1,reportedSide="Alliance",sources=1,title="The Deserters",minimum=30,questLevel=38,raceMask="ffffffffffffffff"}},
 [1319]={{kind="npc",entityID=4944,name="Captain Garran Vimes",map=1445,x=0.6821,y=0.4857,instance=1,reportedSide="Alliance",sources=1,title="The Black Shield",minimum=30,questLevel=35,raceMask="ffffffffffffffff"}},
 [1320]={{kind="npc",entityID=4941,name="Caz Twosprocket",map=1445,x=0.6476,y=0.5038,instance=1,reportedSide="Alliance",sources=1,title="The Black Shield",minimum=30,questLevel=35,raceMask="ffffffffffffffff"}},
 [2338]={{kind="npc",entityID=6868,name="Jarkal Mossmeld",map=1418,x=0.0258,y=0.4614,instance=0,reportedSide="Horde",sources=1,title="Translating the Journal",minimum=37,questLevel=42,raceMask="ffffffffffffffff"}},
 [2398]={{kind="npc",entityID=1356,name="Prospector Stormpike",map=1455,x=0.7449,y=0.1159,instance=0,reportedSide="Alliance",sources=1,title="The Lost Dwarves",minimum=35,questLevel=40,raceMask="ffffffffffffffff"}},
 [2500]={{kind="npc",entityID=1470,name="Ghak Healtouch",map=1432,x=0.3707,y=0.4925,instance=0,reportedSide="Alliance",sources=1,title="Badlands Reagent Run",minimum=36,questLevel=39,raceMask="ffffffffffffffff"}},
 [2861]={{kind="npc",entityID=5497,name="Jennea Cannon",map=1453,x=0.4963,y=0.8612,instance=0,reportedSide="Alliance",sources=1,title="Tabetha's Task",minimum=40,questLevel=46,raceMask="ffffffffffffffff"}},
 [3501]={{kind="npc",entityID=7363,name="Kum'isha the Collector",map=1419,x=0.519,y=0.3544,instance=0,reportedSide="UNKNOWN",sources=1,title="Everything Counts In Large Amounts",minimum=45,questLevel=55,raceMask="ffffffffffffffff"}},
 [3636]={{kind="npc",entityID=1284,name="Archbishop Benedictus",map=1453,x=0.5024,y=0.4557,instance=0,reportedSide="Alliance",sources=1,title="Bring the Light",minimum=39,questLevel=42,raceMask="ffffffffffffffff"}},
 [5211]={{kind="npc",entityID=11063,name="Carlin Redpath",map=1423,x=0.717,y=0.5014,instance=0,reportedSide="UNKNOWN",sources=1,title="Defenders of Darrowshire",minimum=50,questLevel=55,raceMask="ffffffffffffffff"}},
 [5264]={{kind="npc",entityID=11039,name="Duke Nicholas Zverenhoff",map=1423,x=0.7155,y=0.4997,instance=0,reportedSide="UNKNOWN",sources=1,title="Lord Maxwell Tyrosus",minimum=55,questLevel=60,raceMask="ffffffffffffffff"}},
 [5265]={{kind="npc",entityID=11034,name="Lord Maxwell Tyrosus",map=1423,x=0.7186,y=0.4847,instance=0,reportedSide="UNKNOWN",sources=1,title="The Argent Hold",minimum=55,questLevel=60,raceMask="ffffffffffffffff"}},
 [5513]={{kind="npc",entityID=11536,name="Quartermaster Miranda Breechlock",map=1423,x=0.717,y=0.502,instance=0,reportedSide="UNKNOWN",sources=1,title="Mantles of the Dawn",minimum=55,questLevel=60,raceMask="ffffffffffffffff"}},
 [7070]={{kind="npc",entityID=4967,name="Archmage Tervosh",map=1445,x=0.6639,y=0.4928,instance=1,reportedSide="Alliance",sources=1,title="Shadowshard Fragments",minimum=39,questLevel=42,raceMask="ffffffffffffffff"}},
 [8367]={{kind="npc",entityID=15350,name="Horde Warbringer",map=1454,x=0.8052,y=0.3081,instance=1,reportedSide="Horde",sources=1,title="For Great Honor",minimum=51,questLevel=60,raceMask="ffffffffffffffff"}},
 [8430]={{kind="npc",entityID=15350,name="Horde Warbringer",map=1454,x=0.8052,y=0.3081,instance=1,reportedSide="Horde",sources=1,title="Battle of Warsong Gulch",minimum=60,questLevel=60,raceMask="ffffffffffffffff"}},
 [8439]={{kind="npc",entityID=15350,name="Horde Warbringer",map=1454,x=0.8052,y=0.3081,instance=1,reportedSide="Horde",sources=1,title="Conquering Arathi Basin",minimum=60,questLevel=60,raceMask="ffffffffffffffff"}},
 [8995]={{kind="npc",entityID=16033,name="Bodley",map=1428,x=0.3227,y=0.2592,instance=0,reportedSide="UNKNOWN",sources=1,title="Mea Culpa, Lord Valthalak",minimum=58,questLevel=60,raceMask="ffffffffffffffff"}},
 [8998]={{kind="npc",entityID=16033,name="Bodley",map=1428,x=0.3227,y=0.2592,instance=0,reportedSide="UNKNOWN",sources=1,title="Back to the Beginning",minimum=58,questLevel=60,raceMask="aa2aaaaa4e0ab3b2"}},
 [84203]={{kind="npc",entityID=230317,name="Mokvar",map=1454,x=0.3506,y=0.3805,instance=1,reportedSide="Horde",sources=1,title="Saving the Best for Last",minimum=58,questLevel=60,raceMask="aa2aaaaa4e0ab3b2"}},
 [91881]={{kind="npc",entityID=257753,name="Curious Crow",map=2482,x=0.4829,y=0.858,instance=1,reportedSide="UNKNOWN",sources=1,title="The Western Post",minimum=54,questLevel=57,raceMask="55155555b1354c4d"}},
 [95219]={{kind="npc",entityID=255897,name="Friz Frazzlespark",map=2548,x=0.7715,y=0.5287,instance=0,reportedSide="UNKNOWN",sources=1,title="From Port to Port",minimum=40,questLevel=41,raceMask="55155555b1354c4d"}},
 [96126]={{kind="npc",entityID=259057,name="Dunston Willis",map=2548,x=0.6872,y=0.1254,instance=0,reportedSide="Alliance",sources=1,title="An Ogre's Captive",minimum=38,questLevel=44,raceMask="55155555b1354c4d"}},
 [96770]={{kind="npc",entityID=20735,name="Archmage Lan'dalock",map=1416,x=0.1538,y=0.7391,instance=0,reportedSide="Alliance",sources=1,title="The Witch Doctor's Head",minimum=39,questLevel=46,raceMask="55155555b1354c4d"}},
 [96773]={{kind="npc",entityID=20735,name="Archmage Lan'dalock",map=1416,x=0.1538,y=0.7391,instance=0,reportedSide="Alliance",sources=1,title="The Coldbringer's Eye",minimum=34,questLevel=41,raceMask="55155555b1354c4d"}},
 [97617]={{kind="npc",entityID=269577,name="Dorgaron",map=1418,x=0.5452,y=0.128,instance=0,reportedSide="Alliance",sources=1,title="Safety Checks",minimum=35,questLevel=40,raceMask="55155555b1354c4d"}},
 [98233]={{kind="npc",entityID=271167,name="Guard Jameson",map=1445,x=0.6555,y=0.4556,instance=1,reportedSide="Alliance",sources=1,title="Sword in the Slime",minimum=36,questLevel=42,raceMask="55155555b1354c4d"}},
 [98893]={{kind="npc",entityID=15350,name="Horde Warbringer",map=1454,x=0.8052,y=0.3081,instance=1,reportedSide="Horde",sources=1,title="Conflict at Darkspear Islands",minimum=60,questLevel=60,raceMask="ffffffffffffffff"}},
}

-- Records are indexed by quest ID, not by a single planner/prospect row.
-- Remote pickup starts for another zone's dungeon/quest can appear on this
-- chart, but do not add that other zone's quest XP to this zone.
function AT.BuildSuggestedLevelingAtlas(area,snapshot,options)
    local stamp,side=owner(snapshot)
    local map=field(area,"map") or field(area,"mapID")
    if not (stamp and id(map) and field(area,"id")=="zone:"..map
        and (field(area,"map")==nil or field(area,"mapID")==nil or field(area,"map")==field(area,"mapID"))) then return end
    local places=field(snapshot,"places")
    if not tbl(places) then return end
    local zone
    for _,p in ipairs(places) do
        if tbl(p) and p.kind=="zone" and p.id=="zone:"..map and p.map==map then
            if zone then return end
            zone=p
        end
    end
    if not zone then return end
    local history=field(snapshot,"historyLoaded")==true
    local result={mapID=map,name=name(zone.name) or "Zone "..map,stamp=stamp,questStarts={},itemStartAreas={},flightMasters={},innkeepers={},markers={},markerClusters={}}
    local coverage={historyKnown=history,localCatalogQuests=0,localCatalogWithStart=0,localCatalogWithoutStart=0,
        confirmedStarts=0,recordedStarts=0,heldStarts=0,lockedStarts=0,uniqueStartingQuests=0,
        questStartLocations=0,itemStartAreas=0,itemStartQuests=0,flightMasters=0,innkeepers=0,unknownFactionServices=0,
        nativeTaxiRead=false,nativeInnRead=false,artAvailable=false,ambiguousNativeServices=0}
    result.coverage=coverage
    local records,relevant,live,census={},{},{},{}
    local dungeonPlaces={}
    for _,p in ipairs(places) do
        if tbl(p) and p.kind=="dungeon" and name(p.name) then dungeonPlaces[p.name]=p end
    end
    local function belongs(q,p)
        local ds=read(AT.ForeverDungeonsForQuest,q)
        if tbl(ds) and #ds>0 then
            for _,n in ipairs(ds) do
                local entrance=read(AT.GetDungeonEntranceZone,n)
                local d=dungeonPlaces[n]
                if (id(entrance) and entrance or d and d.map)==map then return true end
            end
            return false
        end
        return sameZone(p,map)
    end
    local function excluded(q)
        return field(field(snapshot,"completed"),q)==true
            or field(field(snapshot,"hiddenQuestIDs"),q)
            or field(field(snapshot,"pendingAccepted"),q)
            or field(field(snapshot,"retiredPending"),q)
    end
    local function admit(q,title,r,here)
        if not (id(q) and name(title) and not excluded(q)) then return end
        local old=records[q]
        if not old then
            old={id=q,title=title,held=r.held==true,locked=r.locked==true}
            records[q]=old
        elseif old.title~=title then
            -- Conflicting quest identity is not a displayable location.
            old.conflict=true
        else
            old.held=old.held or r.held==true; old.locked=old.locked or r.locked==true
        end
        if here then relevant[q]=true end
    end
    for _,p in ipairs(places) do
        if tbl(p) and (p.kind=="zone" or p.kind=="dungeon") then
            if history and tbl(p.top10Catalog) then
                for q,r in pairs(p.top10Catalog) do
                    if tbl(r) and r.id==q and r.top10Eligible==true and field(field(snapshot,"completed"),q)==false
                        and id(r.min) and r.min<=snapshot.level then
                        admit(q,r.name,r,belongs(q,p))
                        census[q]=true
                    end
                end
            end
            -- Capture native chart points only from the already-admitted,
            -- current census. No new quest offer or per-quest native scan.
            for _,q in ipairs(tbl(p.quests) and p.quests or {}) do
                if tbl(q) and q.top10Eligible==true and q.eligible==true and q.confirmed==true and not excluded(q.id)
                    and not (q.journeyFailed or q.journeyUnavailable or q.journeyActiveRepeat)
                    and (q.held==true or q.status=="Pick up") and id(q.min) and q.min<=snapshot.level then
                    admit(q.id,q.name,q,belongs(q.id,p))
                    if q.held~=true and q.status=="Pick up" then
                        local k="zone:"..map
                        local v=field(q.levelingOfferPoints,k)
                        if field(q.journeyOffers,k)=="map_offer" and field(v,"map")==map and point(field(v,"x"),field(v,"y")) then
                            local pos=live[q.id]
                            if pos==nil then
                                live[q.id]={x=v.x,y=v.y,name=name(field(q.journeyNativeOfferActors,k)) or name(field(v,"catalogActor")),
                                    entityID=id(field(v,"catalogEntity")) and v.catalogEntity or nil}
                            elseif pos~=false and (pos.x~=v.x or pos.y~=v.y) then live[q.id]=false end
                        end
                    end
                end
            end
        end
    end
    local function questMarker(q,x,y,entity,label,source,status,faction,startType)
        if not (point(x,y) and records[q] and not records[q].conflict) then return end
        local list=result.questStarts
        local found
        for _,m in ipairs(list) do
            local sameActor=id(entity) and entity==m.entityID
            local sameName=key(label)~="" and key(label)==key(m.name)
            local sameQuest=m.byQuest[q]~=nil
            -- A named NPC may offer many quests. Repeated observations
            -- at the same point are grouped; preserve separate actor IDs.
            if near(x,y,m.x,m.y,.004) and not (id(entity) and m.entityID and entity~=m.entityID)
                and (sameActor or sameName or sameQuest and (not entity or not m.entityID)) then
                if found and found~=m then found=false;break end
                found=m
            end
        end
        if not found then
            found={kind="quest",mapID=map,x=x,y=y,entityID=id(entity) and entity or nil,name=name(label) or records[q].title,
                faction=faction,source=source,startType=startType or "recorded-site",quests={},byQuest={}}
            list[#list+1]=found
        else
            if not found.entityID and id(entity) then found.entityID=entity end
            if startType and found.startType=="recorded-site" then found.startType=startType end
            if name(label) and (found.name==records[q].title or source=="native") then found.name=label end
            if faction==side then found.faction=side end
        end
        addSource(found,source)
        local item=found.byQuest[q]
        if not item then
            item={id=q,title=records[q].title,status=status,source=source}
            found.byQuest[q]=item
            found.quests[#found.quests+1]=item
        elseif statusOrder[status]>statusOrder[item.status] then item.status,item.source=status,source end
    end
    local data=AT.NQTDB or {}
    local primary={AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {},data.Starts or {}}
    local observed=field(AT.ObservedQuestStarts,map) or {}
    local obsByID={}
    for _,r in ipairs(observed) do
        local q=field(r,1)
        if records[q] then
            local rows=obsByID[q] or {};obsByID[q]=rows;rows[#rows+1]=r
        end
    end
    local function offer(q,r,source)
        if not (tbl(r) and r[1]==map and point(r[2],r[3]) and allowed(side,r[4])
            and id(r[5]) and name(r[6]) and (r[7]==nil or r[7]==0 or r[7]==1)) then return end
        if r[4]==0 then
            for _,set in ipairs(primary) do
                for _,o in ipairs(field(set,q) or {}) do
                    if o[1]==map and o[4]==3-side and o[5]==r[5]
                        and point(o[2],o[3]) and near(r[2],r[3],o[2],o[3],.006) then return end
                end
            end
        end
        questMarker(q,r[2],r[3],r[5],r[6],source,stateOf(records[q]),r[4],r[7]==1 and "object" or "npc")
        return true
    end
    local version,build=read(GetBuildInfo)
    local currentRecords=version=="1.60.1" and (build==71619 or build=="71619")
    local function recordedCurrentOffer(q,r)
        if not (currentRecords and census[q]) then return end
        local d=field(AT.ForeverLevelGuideQuests,q)
        if not tbl(d) then return end
        local entries=field(AT.LevelGuideRecordedCurrentStarts71619,q)
        if not tbl(entries) then return end
        local sideName=side==1 and "Alliance" or "Horde"
        for _,a in ipairs(entries) do
            if tbl(a) and a.map==map and a.reportedSide==sideName
                and a.title==r.title and a.title==d[9] and a.minimum==d[1] and a.questLevel==d[2] and a.raceMask==d[5]
                and id(a.minimum) and a.minimum<=snapshot.level and point(a.x,a.y)
                and id(a.entityID) and name(a.name) and (a.kind=="npc" or a.kind=="object") then
                -- Explicit same-faction recorded contacts only, never
                -- unknown/neutral or a newly inferred native offer.
                -- Preserve an existing confirmed/native marker if grouped.
                questMarker(q,a.x,a.y,a.entityID,a.name,"recorded-71619-contact",stateOf(r),side,a.kind)
            end
        end
    end
    for _,q in ipairs(sortedIDs(records)) do
        local r=records[q]
        if not r.conflict then
            local v=live[q]
            if v then questMarker(q,v.x,v.y,v.entityID,v.name,"native","confirmed",side) end
            local item=field(AT.LevelGuideItemStarts,q)
            if tbl(item) and id(item[1]) then
                -- An item-start's drop or pickup area is not an NPC start.
                -- Retain its quoted radius in a separate approximate model.
                if item[3]==nil or item[3]==side then
                    for _,row in ipairs(field(item,2) or {}) do
                        if row[1]==map and point(row[2],row[3]) and type(row[4])=="number"
                            and row[4]>0 and row[4]<=.5 and (row[9]==nil or allowed(side,row[9])) then
                            local duplicate
                            for _,a in ipairs(result.itemStartAreas) do
                                if a.questID==q and near(a.x,a.y,row[2],row[3],.004) and a.radius==row[4] then duplicate=true;break end
                            end
                            if not duplicate then
                                local area={kind="item-area",mapID=map,questID=q,itemID=item[1],name=r.title,
                                    x=row[2],y=row[3],radius=row[4],sourceName=name(row[7]),sourceArea=name(row[8]),
                                    status=stateOf(r),source="recorded-item-source"}
                                result.itemStartAreas[#result.itemStartAreas+1]=area
                            end
                        end
                    end
                end
            else
            recordedCurrentOffer(q,r)
            local hasRecorded
            for i,set in ipairs(primary) do
                for _,row in ipairs(field(set,q) or {}) do
                    if tbl(row) and id(row[1]) and point(row[2],row[3]) and allowed(side,row[4])
                        and id(row[5]) and name(row[6]) and (row[7]==nil or row[7]==0 or row[7]==1) then
                        hasRecorded=true
                    end
                    offer(q,row,i==1 and "forever-giver" or i==2 and "forever-additional-offer" or "authored-start")
                end
            end
            if not hasRecorded and not v then
                -- Historical Classic data is a fallback explicitly marked
                -- as such, never a confirmed pickup or a target coordinate.
                for _,row in ipairs(field(AT.LevelGuideHistoricalStartLeads,q) or {}) do offer(q,row,"historical-start") end
                for _,row in ipairs(field(data.ClassicStarts,q) or {}) do offer(q,row,"historical-start") end
            end
            for _,row in ipairs(obsByID[q] or {}) do
                if point(row[2],row[3]) and allowed(side,row[4]) then
                    local opposite,matching
                    for _,set in ipairs(primary) do
                        for _,o in ipairs(field(set,q) or {}) do
                            if o[1]==map and point(o[2],o[3]) and near(row[2],row[3],o[2],o[3],.006) then
                                if o[4]==3-side then opposite=true elseif o[4]==side then matching=true end
                            end
                        end
                    end
                    if not opposite or matching then
                        questMarker(q,row[2],row[3],nil,nil,"recorded-interaction",stateOf(r),row[4])
                    end
                end
            end
            end
        end
    end
    -- Source-backed service roles. Exact same-chart projection only.
    -- Side zero is a neutral/unspecified catalog observation, not proof
    -- that every player may interact. Explicit opposing rows are hidden.
    local services,opposed={},{}
    local function service(kind,x,y,entity,label,faction,source,native,nodeID)
        if not point(x,y) or not allowed(side,faction) then return end
        local list=kind=="flight" and result.flightMasters or result.innkeepers
        local display=name(label) or entityName(entity)
        local found,candidates=nil,0
        for _,m in ipairs(list) do
            local sameID=id(entity) and m.entityID==entity
            local sameName=display and key(display)==key(m.name)
            local collides=id(entity) and m.entityID and entity~=m.entityID
            if near(x,y,m.x,m.y,.004) and not collides and (sameID or sameName or native or not display or not m.named) then
                found=m;candidates=candidates+1
            end
        end
        if native and candidates>1 then
            -- One untyped map POI cannot prove which of two named
            -- service actors it represents. Both static actors remain.
            coverage.ambiguousNativeServices=coverage.ambiguousNativeServices+1
            return
        end
        if candidates~=1 then found=nil end
        if not found then
            found={kind=kind,mapID=map,x=x,y=y,name=display or ((kind=="flight" and "Flight master" or "Innkeeper")..(id(entity) and " #"..entity or "")),
                named=display~=nil,entityID=id(entity) and entity or nil,faction=faction,source=source,quests={}}
            list[#list+1]=found
        else
            if not found.entityID and id(entity) then found.entityID=entity end
            if display and not found.named then found.name,found.named=display,true end
            if faction==side then found.faction=side end
        end
        if native then found.native=true;found.nativeName=display;found.nodeID=nodeID end
        addSource(found,source)
    end
    local function collect(kind,x,y,entity,label,faction,source)
        if not (kind=="flight" or kind=="inn") or not point(x,y) or (faction~=0 and faction~=1 and faction~=2) then return end
        local r={kind=kind,x=x,y=y,entity=entity,label=label,faction=faction,source=source}
        if faction==3-side then opposed[#opposed+1]=r else services[#services+1]=r end
    end
    local function namedService(r,source)
        if field(r,"map")~=map then return end
        local role=field(r,"role")
        local k=role=="flight" and "flight" or role=="innkeeper" and "inn"
        if k then collect(k,field(r,"x"),field(r,"y"),field(r,"id"),field(r,"name"),field(r,"faction"),source) end
    end
    for _,r in ipairs(AT.TownServiceData or {}) do namedService(r,"forever-town-service") end
    local function guideRows(set,source)
        for _,r in ipairs(field(set,map) or {}) do
            local k=r[1]==1 and "flight" or r[1]==2 and "inn"
                or r[1]==6 and name(r[5]) and r[5]:match("^Innkeeper%s") and "inn"
            if k then collect(k,r[3],r[4],r[6],r[5],r[2],source) end
        end
    end
    guideRows(AT.LevelGuideNPCServices,"forever-guide-service")
    guideRows(data.AdditionalGuideNPCServicePins,"authored-service")
    for _,r in ipairs(field(AT.ObservedTownPins,map) or {}) do
        local k=r[1]==1 and "inn" or r[1]==2 and "flight"
        if k then collect(k,r[4],r[5],r[2],entityName(r[2]),r[3],"recorded-service") end
    end
    for _,r in ipairs(AT.TownServiceClassicReference or {}) do
        if field(r,"map")==map and point(field(r,"x"),field(r,"y")) then
            local role=field(r,"role")
            local kind=role=="flight" and "flight" or role=="innkeeper" and "inn"
            local matched,nearby
            if kind then
                for _,s in ipairs(services) do
                    if s.kind==kind and (id(field(r,"id")) and s.entity==r.id
                        or key(field(r,"name"))~="" and key(s.label)==key(r.name)) then
                        matched=true
                        if near(r.x,r.y,s.x,s.y,.004) then nearby=true end
                    end
                end
            end
            if not matched or nearby then namedService(r,"historical-service") end
        end
    end
    local function opposedOnly(kind,x,y,entity,label)
        for _,o in ipairs(opposed) do
            if kind==o.kind and near(x,y,o.x,o.y,.006)
                and (not id(entity) or not id(o.entity) or entity==o.entity or key(label)==key(o.label)) then
                local friendly
                for _,s in ipairs(services) do
                    if s.kind==kind and s.faction==side and near(x,y,s.x,s.y,.004)
                        and (not id(entity) or not id(s.entity) or entity==s.entity or key(label)==key(s.label)) then friendly=true;break end
                end
                if not friendly then return true end
            end
        end
    end
    for _,s in ipairs(services) do
        if s.faction==side or not opposedOnly(s.kind,s.x,s.y,s.entity,s.label) then
            service(s.kind,s.x,s.y,s.entity,s.label,s.faction,s.source)
        end
    end
    if not (options and options.skipNativeServices) then
        local nodes=read(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,map)
        local factions=Enum and Enum.FlightPathFaction
        if tbl(nodes) and tbl(factions) then
            coverage.nativeTaxiRead=true
            for _,r in ipairs(nodes) do
                local f=field(r,"faction")
                local ours=side==1 and field(factions,"Alliance") or field(factions,"Horde")
                local neutral=field(factions,"Neutral")
                if f~=nil and (f==ours or f==neutral) then
                    local x,y=vectorXY(field(r,"position"))
                    if point(x,y) then
                        service("flight",x,y,nil,field(r,"name"),f==ours and side or 0,"native-taxi",true,field(r,"nodeID"))
                    end
                end
            end
        end
        local api=C_AreaPoiInfo
        local keys=read(api and api.GetAreaPOIForMap,map)
        if tbl(keys) then
            coverage.nativeInnRead=true
            for _,k in ipairs(keys) do
                if id(k) then
                    local r=read(api.GetAreaPOIInfo,map,k)
                    local atlas=key(field(r,"atlasName")):gsub("%-","")
                    if atlas=="poiinn" or atlas=="innkeeper" then
                        local x,y=vectorXY(field(r,"position"))
                        if point(x,y) and not opposedOnly("inn",x,y,nil,field(r,"name")) then
                            service("inn",x,y,nil,field(r,"name"),0,"native-inn-poi",true)
                        end
                    end
                end
            end
        end
    end
    local all,confirmed,recorded,held,locked={},{},{},{},{}
    for _,m in ipairs(result.questStarts) do
        m.status="recorded"
        m.confirmedCount=0
        for _,q in ipairs(m.quests) do
            if statusOrder[q.status]>statusOrder[m.status] then m.status=q.status end
            if q.status=="confirmed" then m.confirmedCount=m.confirmedCount+1 end
            all[q.id]=true
            if q.status=="confirmed" then confirmed[q.id]=true
            elseif q.status=="held" then held[q.id]=true
            elseif q.status=="locked" then locked[q.id]=true
            else recorded[q.id]=true end
        end
        m.byQuest=nil
        table.sort(m.quests,function(a,b) return a.id<b.id end)
    end
    for q in pairs(relevant) do
        if records[q] and not records[q].conflict then
            coverage.localCatalogQuests=coverage.localCatalogQuests+1
            if all[q] then coverage.localCatalogWithStart=coverage.localCatalogWithStart+1 end
        end
    end
    coverage.localCatalogWithoutStart=coverage.localCatalogQuests-coverage.localCatalogWithStart
    for q in pairs(all) do
        coverage.uniqueStartingQuests=coverage.uniqueStartingQuests+1
        if confirmed[q] then coverage.confirmedStarts=coverage.confirmedStarts+1
        elseif held[q] then coverage.heldStarts=coverage.heldStarts+1
        elseif locked[q] then coverage.lockedStarts=coverage.lockedStarts+1
        elseif recorded[q] then coverage.recordedStarts=coverage.recordedStarts+1 end
    end
    table.sort(result.questStarts,markerSort)
    table.sort(result.flightMasters,markerSort)
    table.sort(result.innkeepers,markerSort)
    for _,rows in ipairs({result.questStarts,result.flightMasters,result.innkeepers}) do
        for _,m in ipairs(rows) do
            if m.kind~="quest" then
                m.factionStatus=m.faction==side and "matching-faction" or "neutral-or-unspecified"
                if m.faction==0 then coverage.unknownFactionServices=coverage.unknownFactionServices+1 end
            end
            result.markers[#result.markers+1]=m
        end
    end
    -- Stack exact shared map pixels for the display without discarding
    -- distinct actors or turning multiple services into one identity.
    -- Keep member references available for a tooltip and optional list.
    local clusterKeys={}
    for _,m in ipairs(result.markers) do
        local k=("%.4f:%.4f"):format(m.x,m.y)
        local stack=clusterKeys[k]
        if not stack then
            stack={mapID=map,x=m.x,y=m.y,members={},quest=0,flight=0,inn=0}
            clusterKeys[k]=stack;result.markerClusters[#result.markerClusters+1]=stack
        end
        stack.members[#stack.members+1]=m
        stack[m.kind]=stack[m.kind]+1
    end
    coverage.markerClusters=#result.markerClusters
    coverage.questStartLocations=#result.questStarts
    coverage.itemStartAreas=#result.itemStartAreas
    local itemIDs={}
    for _,r in ipairs(result.itemStartAreas) do itemIDs[r.questID]=true end
    for _ in pairs(itemIDs) do coverage.itemStartQuests=coverage.itemStartQuests+1 end
    table.sort(result.itemStartAreas,function(a,b)
        if a.questID~=b.questID then return a.questID<b.questID end
        if a.x~=b.x then return a.x<b.x end
        if a.y~=b.y then return a.y<b.y end
        return a.radius<b.radius
    end)
    coverage.flightMasters=#result.flightMasters;coverage.innkeepers=#result.innkeepers
    if not (options and options.skipArt) then result.art=AT.ReadSuggestedLevelingAtlasArt(map) end
    coverage.artAvailable=result.art~=nil
    return result
end
