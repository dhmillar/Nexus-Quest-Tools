-- SPDX-License-Identifier: GPL-3.0-or-later
-- Optional exact-layer proof only after all inert source chunks completed.
local _,AT=...
local S=AT.NQTCaveExactLayerDataStage
AT.NQTCaveExactLayerDataStage=nil
if type(S)~="table" or S.invalid or S.version~="3ceeb702c0cb38417941caae" then return end
local receipts={
 "e58f1ad57359a96cae6fd447f07d83945782ba648d0199b1cc0dd8b5e8240961",
 "a63099a8826fc44030a0f0b6a1132ffe0fc92f076e92222d04cabf713f812334",
 "f9275e928de05d0cfd932eee8bbc28a99971fcc7e85c5cd74b06a5b83585a8e1",
 "cff5cff757ea5ecb7a9bab26e8a703186db3cb9967c055c2fa4bd6306dadc398",
 "5c2e1bbe13e2e9ce5a1c9c43422451920cb83a20cb3098a650fc4852f7a26b6c",
 "90ca09b2718a40a6fa80fb68c649e8988dcaa4e15e6ca5bbd24aa91918b9867f",
 "519e1a1b0afb3a7fc159e3a79a46d5d1fe1f195b252d986c8c15b3d437d09d8f",
 "9f0d3b2c61dab4eb8a20426542568c968b76bbed6f17c0d42f4c20be2018093e",
 "7ed5394d14808c10354c7f9191fd9a67e8c68f64e44f6de157836823816c3744",
 "71e1574e4554ed1cedb68376df6b29e98f704003865454780d704f1c5914bdbc",
 "c781e368cb9de74a45d5ebe526405907b303523bbb2cb5c6adf63a10fb119731",
 "b66cc96641b6c9512a280752069028b8564c7d2dcedc4f4813e29de77e82a670",
 "14f67c5a202e5f732c9172f56c6ae62df2f462bf11b8a28d4daa15f95d6c320d",
 "68478d6eaf61e9f921a94333c9a6cd501132bfb272d7a95543839617f45a34bc",
 "22f951116907332481bbab84e6d01d684dee8eb61272485b040594f0fa800722",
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
    local a,b,c,d=s:byte(p,p+n-1)
    local x,y,z=digits[a],digits[b],digits[c]
    if not (x and y and z) then return end
    local value=x*4096+y*64+z
    if n==3 then return value end
    local last=digits[d]
    if last then return value*64+last end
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
local function indexed(row,bins,at,count)
    if not row or not bins or #bins~=7*floor((count+63)/64)
        or at<0 or at>=count then return end
    local bo=floor(at/64)*7+1
    local offset,start=number(bins,bo,4),number(bins,bo+4,3)
    if not offset or not start or offset<1 or offset%5~=1 or start>at then return end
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
