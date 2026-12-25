-- SPDX-License-Identifier: GPL-3.0-or-later
-- Optional exact-layer proof only after all inert source chunks completed.
local _,AT=...
local S=AT.NQTCaveExactLayerDataStage
AT.NQTCaveExactLayerDataStage=nil
if type(S)~="table" or S.invalid or S.version~="0b0fc537ebcd3434347d23bc" then return end
local receipts={
 "4674e90fde3e32ab8534dc066b80f5f5c7eeff459b57d384f50fd541f075493e",
 "e9bddad9c29c9b0dd6c152a7a0a4bb2d1c68fbf823c497019fe747b86375973a",
 "ea71cfdccf8e0be57638f69712012d84e6e7f9e1ba1c592d916ed60ba692d0c5",
 "cff5cff757ea5ecb7a9bab26e8a703186db3cb9967c055c2fa4bd6306dadc398",
 "5c2e1bbe13e2e9ce5a1c9c43422451920cb83a20cb3098a650fc4852f7a26b6c",
 "8692c54f4b43b611af76af85ea2ebaf669d9e7d01760928392397dc2c531fe04",
 "ab13c1a190104a4fa9c0ed30d48f64f0182fd44677fb7429cb166a0c4d064594",
 "9dd70cf7bf38a2f33c478d29d451f9c960cfb7913e5553bc21878a4ac736c385",
 "a8db954f25d085c8f0127db8f950431d7dfa74f95f4cecd095f96d9f6563e44b",
 "7dc11bdd905992b1e866ef44a2b8beb19e9c94074da16d0ca4054f49b65ed043",
 "c781e368cb9de74a45d5ebe526405907b303523bbb2cb5c6adf63a10fb119731",
 "b66cc96641b6c9512a280752069028b8564c7d2dcedc4f4813e29de77e82a670",
 "14f67c5a202e5f732c9172f56c6ae62df2f462bf11b8a28d4daa15f95d6c320d",
 "926a7e1bdb79f53082e68c44d4d3394e94a4d65a2be751e62dfec9cc9c9a4575",
 "6f1a193000502ca27d2eb707088e4b2f21f8a1f44db0cf58ca93352409ac78d7",
}
if type(S.loaded)~="table" or S.nextChunk~=#receipts+1 then return end
for i=1,#receipts do if S.loaded[i]~=receipts[i] then return end end
local groups=S.groups
if type(groups)~="table" then return end
for w=0,1 do local g=groups[w];if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" or type(g.extraKeys)~="table" or type(g.extraLabels)~="table" or type(g.extraBins)~="table" then return end end
S=nil
-- Exact table identity and byte receipts captured at initialization. All
-- actual current runtime reciprocal edges belong to the same positive label.
-- A matching label is NOT a route; dynamic faction restrictions can only
-- subtract. A missing/altered source, reader or build returns no proof.
local function ordinary(v)return not issecretvalue or not issecretvalue(v)end
local digits={}
do local a="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" for i=1,#a do digits[a:byte(i)]=i-1 end end
local layers=AT.NQTCaveWorlds
local bases=AT.NQTDB and AT.NQTDB.Current71542Worlds
local factory,fallback=AT.GetCaveWorldReaders,AT.ReadNQTCaveBaseNode
local coarseFactory=AT.GetNQTCaveConnectivityReader
local witnesses,shared={},{}
local function capture(src)
    if not ordinary(src) or type(src)~="table" then return end
    local values,count={},0
    for k,v in pairs(src) do
        if not ordinary(k) or not ordinary(v) or type(k)~="number" or type(v)~="string" then return end
        values[k]=v;count=count+1
    end
    return {values=values,count=count}
end
local function matches(src,receipt)
    if not receipt or not ordinary(src) or type(src)~="table" then return false end
    local n=0
    for k,v in pairs(src) do
        if not ordinary(k) or not ordinary(v) or receipt.values[k]~=v then return false end
        n=n+1
    end
    return n==receipt.count
end
local function metadata(w,D,L,B)
    return type(L)=="table" and type(B)=="table" and L.world==w and B.world==w
        and L.nx==D.nx and L.ny==D.ny and L.tx==D.tx and L.ty==D.ty and L.cells==67
        and B.cells==67 and B.nx==D.nx and B.ny==D.ny and B.tx==D.tx and B.ty==D.ty
        and B.navigationBuild==71542
end
for w,D in pairs(groups) do
    local L,B=layers and layers[w],bases and bases[w]
    if metadata(w,D,L,B) then
        local layerTiles,layerIndex,baseTiles=capture(L.tiles),capture(L.index),capture(B.tiles)
        if layerTiles and layerIndex and baseTiles then
            witnesses[w]={L=L,B=B,tiles=L.tiles,index=L.index,base=B.tiles,
                layerTiles=layerTiles,layerIndex=layerIndex,baseTiles=baseTiles}
            -- Establish that the earlier sealed coarse index already
            -- validated these exact current graph bytes and identities.
            -- This allows one combined receipt rather than two full
            -- source-table scans on every immediate routing request.
            if type(coarseFactory)=="function" then
                local ok,read=pcall(coarseFactory,w)
                shared[w]=ok and ordinary(read) and type(read)=="function" or nil
            end
        end
    end
end
local function supported()
    if type(GetBuildInfo)~="function" then return false end
    local ok,v,b=pcall(GetBuildInfo)
    return ok and ordinary(v) and ordinary(b) and v=="1.60.1"
        and (b=="71542" or b==71542 or b=="71619" or b==71619)
end
local function current(w,D,P)
    return D and P and supported() and AT.NQTCaveWorlds==layers and AT.NQTDB
        and AT.NQTDB.Current71542Worlds==bases and layers[w]==P.L and bases[w]==P.B
        and metadata(w,D,P.L,P.B)
        and P.L.tiles==P.tiles and P.L.index==P.index and P.B.tiles==P.base
        and type(factory)=="function" and AT.GetCaveWorldReaders==factory
        and type(fallback)=="function" and AT.ReadNQTCaveBaseNode==fallback
end
local floor=math.floor
local function number(s,p,n)
    local v=0
    for i=p,p+n-1 do
        local d=digits[s:byte(i)]
        if not d then return end
        v=v*64+d
    end
    return v
end
local function indexed(row,bins,at,count)
    if not row or #row%5~=0 or not bins or #bins~=7*floor((count+63)/64)
        or at<0 or at>=count then return end
    local bo=floor(at/64)*7+1
    local offset,start=number(bins,bo,4),number(bins,bo+4,3)
    if not offset or not start or offset<1 or offset>#row or offset%5~=1 or start>at then return end
    at=at-start
    for k=offset,#row,5 do
        local a,b,c,e,f=row:byte(k,k+4)
        local A,B,C,E,F=digits[a],digits[b],digits[c],digits[e],digits[f]
        if not(A and B and C and E and F) then return end
        local span=A*64+B
        if span<=0 then return end
        if at<span then local id=C*4096+E*64+F;if id>0 then return id end;return end
        at=at-span
    end
end
local function extraOrdinal(keys,wanted)
    if not keys or #keys<4 then return end
    local full,rem=floor(#keys/49),#keys%49
    if rem>0 and (rem<4 or (rem-4)%3~=0) then return end
    local count=16*full+(rem==0 and 0 or 1+(rem-4)/3)
    local lo,hi,block=0,floor((count-1)/16),nil
    while lo<=hi do
        local mid=floor((lo+hi)/2)
        local anchor=number(keys,49*mid+1,4)
        if not anchor then return end
        if anchor<=wanted then block=mid;lo=mid+1 else hi=mid-1 end
    end
    if block==nil then return end
    local start,at=49*block+1,16*block
    local key=number(keys,start,4)
    if not key then return end
    if key==wanted then return at,count end
    for i=1,math.min(15,count-at-1) do
        local delta=number(keys,start+4+3*(i-1),3)
        if not delta or delta<=0 then return end
        key=key+delta
        if key==wanted then return at+i,count end
        if key>wanted then return end
    end
end
local function integer(v)
    return ordinary(v) and type(v)=="number" and v==v and v%1==0
end
local function component(D,i,j,l)
    if not integer(i) or not integer(j) or not integer(l)
        or i<0 or j<0 or i>=D.nx*67 or j>=D.ny*67 or l<0 or l>63 then return end
    local key=floor(i/67)*D.ny+floor(j/67)+1
    local at=(i%67)*67+j%67
    if l==0 then return indexed(D.tiles[key],D.bins[key],at,4489) end
    local ordinal,count=extraOrdinal(D.extraKeys[key],at*64+l)
    if ordinal~=nil then return indexed(D.extraLabels[key],D.extraBins[key],ordinal,count) end
end
-- Immediate-use closure: reacquire after any yield or world/owner/source change.
function AT.GetNQTCaveLayerConnectivityReader(w)
    if not ordinary(w) or (w~=0 and w~=1) then return end
    local D,P=groups[w],witnesses[w]
    if not current(w,D,P) or not matches(P.tiles,P.layerTiles)
        or not matches(P.index,P.layerIndex) or not matches(P.base,P.baseTiles) then return end
    return function(i,j,l)
        if current(w,D,P) then return component(D,i,j,l) end
    end
end
function AT.ReadNQTCaveLayerConnectivityComponent(w,i,j,l)
    local read=AT.GetNQTCaveLayerConnectivityReader(w)
    return read and read(i,j,l) or nil
end
-- Immediate shared guard, coarse first. Both readers use the SAME source
-- bytes/identities. The exact factory is lazy and is valid only in this
-- synchronous scope; a caller must reacquire after any yield or callback.
-- No shared receipt if the earlier coarse provider was absent/replaced.
function AT.GetNQTCaveConnectivityReaders(w)
    if not ordinary(w) or (w~=0 and w~=1)
        or type(coarseFactory)~="function" or AT.GetNQTCaveConnectivityReader~=coarseFactory then return end
    local ok,coarse=pcall(coarseFactory,w)
    if not ok or not ordinary(coarse) or type(coarse)~="function" then return end
    local D,P=groups[w],witnesses[w]
    if not shared[w] or not current(w,D,P) then return coarse end
    return coarse,function()
        if AT.GetNQTCaveConnectivityReader~=coarseFactory or not current(w,D,P) then return end
        return function(i,j,l)
            if AT.GetNQTCaveConnectivityReader==coarseFactory and current(w,D,P) then
                return component(D,i,j,l)
            end
        end
    end
end
