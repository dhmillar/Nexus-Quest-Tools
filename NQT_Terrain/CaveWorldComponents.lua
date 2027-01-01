-- SPDX-License-Identifier: GPL-3.0-or-later
-- Coarse connectivity proof only after all inert source chunks completed.
local _,AT=...
local S=AT.NQTCaveCoarseConnectivityStage
AT.NQTCaveCoarseConnectivityStage=nil
if type(S)~="table" or S.invalid or S.version~="fe80043aeb6fc28ae354aecf" then return end
local receipts={
 "ff388d87d037ab21cf9bca390431a7ee9a840e1124f19ddce9fcfe66ab884626",
 "f24cc765e99893d1f67760a9a9c3c546b578c0111a8bcda6009f0a8a5e00144e",
 "042c10c644336d142d4b908407d7ff32455be3eb1bda20877f2e32de86b85231",
 "f46577f176fe85d62d9365efc9202293c96f70ea5a89dccfe680fc4741987c2e",
 "76a9a31b2efb63fce05218cdce590c72e5e7f9a331054f58429ba4680b037877",
 "c4d04f309f932b2bee07bd28876efd50cd010d922328c86e981124b82e50ca14",
 "0b39cc03ccff3a32d3155dcdab58a239f1a8bf61d8daf779f499bfe387e07056",
}
if type(S.loaded)~="table" or S.nextChunk~=#receipts+1 then return end
for i=1,#receipts do if S.loaded[i]~=receipts[i] then return end end
local groups=S.groups
if type(groups)~="table" then return end
for w=0,1 do local g=groups[w];if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" then return end end
S=nil
-- Bound to the exact graph tables loaded alongside this data. Missing or
-- replaced data cannot grant negative authority. A matching component never
-- proves route availability; this index deliberately joins coincident floors.
local function ordinary(v)return not issecretvalue or not issecretvalue(v)end
local digits={}
do local a="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" for i=1,#a do digits[a:byte(i)]=i-1 end end
local layers=AT.NQTCaveWorlds
local bases=AT.NQTDB and AT.NQTDB.Current71542Worlds
local factory,fallback=AT.GetCaveWorldReaders,AT.ReadNQTCaveBaseNode
local witnesses={}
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
-- Compact runs keep the original five-byte logical bin offsets. A
-- nonzero span selects a local three-digit label. Zero selects a full
-- five-digit record for long spans. No decoded row survives this call.
local byte=string.byte
local function compactComponent(row,offset,at,x,y)
    local labels,long=digits[x],digits[y]
    if not labels or not long then return end
    local extended=4+3*labels
    local first=extended+5*long
    local pos=first+2*((offset-1)/5)
    if pos>=#row or (#row-first+1)%2~=0 then return end
    for k=pos,#row,2 do
        local a,b=byte(row,k,k+1)
        local span,slot=digits[a],digits[b]
        if not span or not slot then return end
        local p
        if span==0 then
            if slot>=long then return end
            p=extended+5*slot
            local hi,lo=byte(row,p,p+1)
            local high,low=digits[hi],digits[lo]
            if not high or high==0 or not low then return end
            span=high*64+low
            p=p+2
        else
            if slot>=labels then return end
            p=4+3*slot
        end
        if at<span then
            local c,d,e=byte(row,p,p+2)
            local u,v,w=digits[c],digits[d],digits[e]
            if not u or not v or not w then return end
            local id=u*4096+v*64+w
            if id>0 then return id end
            return
        end
        at=at-span
    end
end
local function component(D,i,j)
    if not ordinary(i) or not ordinary(j) or type(i)~="number" or type(j)~="number"
        or i~=i or j~=j or i%1~=0 or j%1~=0
        or i<0 or j<0 or i>=D.nx*67 or j>=D.ny*67 then return end
    local key=math.floor(i/67)*D.ny+math.floor(j/67)+1
    local row=D.tiles[key]
    if not row then return end
    local at=(i%67)*67+j%67
    local bins=D.bins[key]
    if not bins or #bins~=497 then return end
    local bo=math.floor(at/64)*7+1
    local a,b,c,d,e,f,g=bins:byte(bo,bo+6)
    local A,B,C,H,E,F,G=digits[a],digits[b],digits[c],digits[d],digits[e],digits[f],digits[g]
    if not(A and B and C and H and E and F and G) then return end
    local offset=A*262144+B*4096+C*64+H
    local start=E*4096+F*64+G
    if offset<1 or offset%5~=1 or start>at then return end
    at=at-start
    local marker,x,y=byte(row,1,3)
    if marker==33 then return compactComponent(row,offset,at,x,y) end
    if #row%5~=0 or offset>#row then return end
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
-- Full table byte/reference receipt is checked once per synchronous request.
-- The returned reader is for immediate selected-node comparisons only.
-- Reacquire after any yield, owner, graph, or build change.
function AT.GetNQTCaveConnectivityReader(w)
    if not ordinary(w) or (w~=0 and w~=1) then return end
    local D,P=groups[w],witnesses[w]
    if not current(w,D,P) or not matches(P.tiles,P.layerTiles)
        or not matches(P.index,P.layerIndex) or not matches(P.base,P.baseTiles) then return end
    return function(i,j)
        if current(w,D,P) then return component(D,i,j) end
    end
end
function AT.ReadNQTCaveConnectivityComponent(w,i,j)
    local read=AT.GetNQTCaveConnectivityReader(w)
    return read and read(i,j) or nil
end
