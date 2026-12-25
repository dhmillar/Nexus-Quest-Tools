#!/usr/bin/env python3
"""SPDX-License-Identifier: GPL-3.0-or-later
Conservative *negative-only* component index derived from NQT's existing
signed reciprocal 71542/71619 terrain (notice names SPF source c5f657d...).
Collapse all layers in each grid cell; retain old base components even if
overlaid or blocked; union every declared overlay edge that meets another
represented cell. The result is deliberately a supergraph of every actual
runtime layered edge, so distinct positively mapped components prove no
physical route, while equal components never prove traversability.
No client access, downloaded terrain or new walking edges.
"""
from array import array
from collections import Counter
from pathlib import Path
import re, hashlib, zipfile, json, sys, math
if len(sys.argv)!=3:
    raise SystemExit('usage: python RouteData.LayeredConnectivity71542.py <NQT-1.5.2371.zip> <output-directory>')
BASE=Path(sys.argv[1]).resolve()
OUT=Path(sys.argv[2]).resolve()
OUT.mkdir(parents=True,exist_ok=True)
EXPECTED='6b61ddf826d37dc47d9bf1f3dcf74b00f1538eedaf400d5773e0ad872a359ea5'
assert hashlib.sha256(BASE.read_bytes()).hexdigest()==EXPECTED
N=67;CAP=N*N;ALPH=b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
digits={v:i for i,v in enumerate(ALPH)}
DIRS=((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1))
def num(s,p,n):
    v=0
    for k in range(p,p+n): v=v*64+digits[s[k]]
    return v
def enc(v,n):
    assert 0<=v<64**n
    return bytes(ALPH[(v>>j)&63] for j in range((n-1)*6,-1,-6))
def chunks(z,pattern):
    result={}
    for name in sorted(z.namelist()):
        if not re.fullmatch(pattern,name):continue
        for k,s in re.findall(rb'^t\[(\d+)\]="([A-Za-z0-9+/]+)"$',z.read(name),re.M):
            k=int(k);assert k not in result,(name,k);result[k]=s
    return result
class DSU:
    def __init__(self,n):self.p=array('I',range(n+1))
    def new(self):
        n=len(self.p);self.p.append(n);return n
    def find(self,a):
        p=self.p
        while p[a]!=a:p[a]=p[p[a]];a=p[a]
        return a
    def union(self,a,b):
        if a==b:return
        p=self.p;a=self.find(a);b=self.find(b)
        if a!=b:
            if a>b:a,b=b,a
            p[b]=a
def rle_decode(s):
    assert len(s)%5==0
    v=array('I')
    for p in range(0,len(s),5):
        n,id=num(s,p,2),num(s,p+2,3);assert n>0
        v.extend(array('I',[id])*n)
    assert len(v)==CAP
    return v
def rle_encode(v):
    p=0;run=0;out=bytearray()
    for j in v:
        if j!=p or run==4095:
            if run:out.extend(enc(run,2)+enc(p,3))
            p=j;run=0
        run+=1
    if run:out.extend(enc(run,2)+enc(p,3))
    return bytes(out)
def rle_bins(s):
    # Exact containing run for each 64-cell group. Record byte offset
    # (1-based, 4 digits) plus absolute start cell (3 digits).
    p=start=0;out=bytearray()
    end=num(s,0,2)
    for c in range(0,CAP,64):
        while c>=end:
            p+=5;start=end;end+=num(s,p,2)
        out.extend(enc(p+1,4)+enc(start,3))
    assert len(out)==7*((CAP+63)//64)
    return bytes(out)
def base_masks(s):
    out=bytearray();p=z=0
    while p<len(s):
        a,b,c=num(s,p,1),num(s,p+1,1),num(s,p+2,1);p+=3
        if a==0:
            run=b*64+c;assert run>0;out.extend(bytes(run))
        else:
            m=(a-1)*64+b;assert 0<m<=255
            if c==63:
                q=num(s,p,3);p+=3;z=q//2 if q%2==0 else -(q+1)//2
            else:z+=c-31
            # Original strict base graph has no endpoint flags.
            assert z%4==0
            out.append(m)
    assert p==len(s) and len(out)==CAP
    return out
# Precompute cell-relative neighbor addresses; tile boundary shifts exact.
neighbors=[]
for c in range(CAP):
    i,j=divmod(c,N);neighbors.append(tuple(( (i+di)//N,(j+dj)//N,((i+di)%N)*N+(j+dj)%N ) for di,dj in DIRS))
directions=[tuple(i for i in range(8) if mask&(1<<i)) for mask in range(256)]
def adj(tiles,key,kx,ky,nx,ny,d):
    a,b=kx+d[0],ky+d[1]
    if a<0 or b<0 or a>=nx or b>=ny:return 0
    row=tiles.get(key+d[0]*ny+d[1]);return 0 if row is None else row[d[2]]
def rle_size(v):return len(rle_encode(v))
def make(z,w):
    rawHead=z.read(f'NQT/CaveWorld{w}.lua')
    meta={k.decode():int(v) for k,v in re.findall(rb'\b(world|tx|ty|nx|ny|cells)=(-?\d+)',rawHead)}
    assert meta['world']==w and meta['cells']==N
    nx,ny=meta['nx'],meta['ny']
    packedComp=chunks(z,fr'NQT/NQTDBCurrent71542_{w}_components\d+\.lua')
    packedBase=chunks(z,fr'NQT/NQTDBCurrent71542_{w}_tiles\d+\.lua')
    packedOverlay=chunks(z,fr'NQT/CaveWorld{w}_\d+\.lua')
    packedIndex={int(k):s for k,s in re.findall(rb'^ \[(\d+)\]="([A-Za-z0-9+/]+)"',rawHead,re.M)}
    assert set(packedBase)==set(packedComp)
    assert set(packedOverlay)==set(packedIndex)
    labels={k:rle_decode(s) for k,s in packedComp.items()}
    maxLabel=max(max(row) for row in labels.values());d=DSU(maxLabel)
    stats=Counter(base_tiles=len(packedBase),overlay_tiles=len(packedOverlay),base_labels=maxLabel)
    # Verify original base labels cover actual graph exactly.
    oldMasks={}
    for k,s in packedBase.items():
        assert 1<=k<=nx*ny
        m=base_masks(s);oldMasks[k]=m
        for c,v in enumerate(m):
            assert bool(v)==bool(labels[k][c]),(w,k,c,v,labels[k][c])
            if v:stats['base_nodes']+=1;stats['base_declared']+=v.bit_count()
    # Separate audit of every base edge. This prevents relying on an
    # incorrect historical component index as proof of disconnection.
    for k,ms in oldMasks.items():
        kx,ky=divmod(k-1,ny);row=labels[k]
        for c,m in enumerate(ms):
            if not m:continue
            a=row[c]
            for e in directions[m]:
                b=adj(labels,k,kx,ky,nx,ny,neighbors[c][e])
                assert b==a,(w,k,c,e,a,b)
    print('BASE VERIFIED',w,dict(stats),flush=True)
    overlayMasks={}
    for k,s in packedOverlay.items():
        assert 1<=k<=nx*ny
        if k not in labels:labels[k]=array('I',[0])*CAP
        row=labels[k];masks=bytearray(CAP);overlayMasks[k]=masks
        p=0;lastC=-1;layers=set();groups=[0]*((CAP+31)//32);g=0
        while p<len(s):
            begin=p;c=num(s,p,3);layer=num(s,p+3,1);f=num(s,p+6,1);m=num(s,p+7,2);ad=num(s,p+9,2);n=num(s,p+11,1)
            assert 0<=c<CAP and c>=lastC and 0<=f<16 and 0<=m<=255 and not ad&~m
            if c!=lastC:layers=set();lastC=c;stats['overlay_cells']+=1
            assert layer not in layers,(w,k,c,layer);layers.add(layer)
            while g<len(groups) and g*32<=c:groups[g]=begin+1;g+=1
            if not row[c]:row[c]=d.new();stats['overlay_only_cells']+=1
            if f&6:assert not m and not n;stats['blocked_records']+=1
            mask=m;stats['overlay_records']+=1;stats['overlay_declared']+=m.bit_count()+n
            p+=12
            for _ in range(n):
                direction,l=num(s,p,1),num(s,p+1,1);p+=2
                assert direction<16 and l<64
                mask|=1<<(direction%8)
            if f&8:
                assert p+2<=len(s);p+=2
            masks[c]|=mask
        assert p==len(s)
        assert packedIndex[k]==b''.join(enc(v,4) for v in groups),(w,k,'bad runtime index')
        stats['index_groups']+=len(groups)
    print('OVERLAY AND RUNTIME SPARSE INDEX VERIFIED',w,dict(stats),flush=True)
    # Union every declared overlay edge in the cell-collapsed supergraph.
    # Cross-layer endpoints are intentionally overjoined even if blocked.
    for k,ms in overlayMasks.items():
        kx,ky=divmod(k-1,ny);row=labels[k]
        for c,m in enumerate(ms):
            if not m:continue
            a=row[c];assert a
            for e in directions[m]:
                b=adj(labels,k,kx,ky,nx,ny,neighbors[c][e])
                if b:d.union(a,b);stats['overlay_cell_edge_union']+=1
                else:stats['overlay_without_represented_neighbor']+=1
    # Assigned compact IDs. Full RLE is simple, source-independent to decode.
    renumber={};encoded={}
    for k,row in sorted(labels.items()):
        for c,v in enumerate(row):
            if v:
                r=d.find(v);row[c]=renumber.setdefault(r,len(renumber)+1)
        encoded[k]=rle_encode(row)
    stats['union_vertices']=len(d.p)-1;stats['final_components']=len(renumber)
    stats['full_rle_bytes']=sum(map(len,encoded.values()))
    stats['old_rle_bytes']=sum(map(len,packedComp.values()))
    # Compare a compact alternative: only base labels changed + overlay-only
    # cells RLE. The final source accepts full RLE unless materially larger.
    oldToNew={}
    for k,s in packedComp.items():
        base=rle_decode(s);new=labels[k]
        for c,o in enumerate(base):
            if o:
                assert o not in oldToNew or oldToNew[o]==new[c]
                oldToNew[o]=new[c]
    supplementSize=0
    for k,new in labels.items():
        old=rle_decode(packedComp[k]) if k in packedComp else array('I',[0])*CAP
        patch=array('I',(n if not o else 0 for o,n in zip(old,new)))
        if any(patch):supplementSize+=len(rle_encode(patch))
    stats['compact_remap_records']=len(oldToNew)
    stats['compact_overlay_rle_bytes']=supplementSize
    stats['compact_total_raw_bytes']=supplementSize+3*len(oldToNew)
    print('SUPERGRAPH',w,dict(stats),flush=True)
    # Exact independently reproduced output edges. Every represented old
    # node and overlay cell has a positive output label; all possible
    # declared edges must remain inside its component.
    for k,ms in oldMasks.items():
        kx,ky=divmod(k-1,ny);row=labels[k]
        for c,m in enumerate(ms):
            if not m:continue
            a=row[c];assert a
            for e in directions[m]:
                assert adj(labels,k,kx,ky,nx,ny,neighbors[c][e])==a
                stats['base_edges_verified_final']+=1
    for k,ms in overlayMasks.items():
        kx,ky=divmod(k-1,ny);row=labels[k]
        for c,m in enumerate(ms):
            if not m:continue
            a=row[c];assert a
            for e in directions[m]:
                b=adj(labels,k,kx,ky,nx,ny,neighbors[c][e])
                if b:assert a==b;stats['overlay_edges_verified_final']+=1
    # Real Feralas reverse and island→mainland control from current graph.
    if w==1:
        def at(x,y):
            i,j=math.floor((x/(1600/3)-meta['tx'])*N),math.floor((y/(1600/3)-meta['ty'])*N)
            k=i//N*ny+j//N+1;c=i%N*N+j%N
            return i,j,int(labels[k][c])
        island=at(-4302.4875621891,3307.4626865672);coast=at(-4334.328358209,2352.2388059701)
        assert island[2]!=coast[2] and island[2] and coast[2]
        stats['real_feralas_island']=island;stats['real_feralas_coast']=coast
    # RLE round-trip all tiles.
    for k,v in encoded.items():assert rle_decode(v)==labels[k]
    stats['final_tiles']=len(encoded)
    return meta,encoded,dict(stats)
def write(path,worlds):
    with path.open('wb') as f:
        f.write(b'-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Conservative negative-only cell connectivity index from exact 71542/71619\n-- NQT signed terrain; derived via RouteData.LayeredConnectivity71542.py.\n-- Upstream attribution and parity: RouteData.Notice.md. No new edges.\nlocal _,AT=...\nlocal groups={\n')
        for meta,rows,stats in worlds:
            f.write((' ['+str(meta['world'])+']={nx='+str(meta['nx'])+',ny='+str(meta['ny'])+',tx='+str(meta['tx'])+',ty='+str(meta['ty'])+',tiles={\n').encode())
            for k,s in rows.items():f.write(f' [{k}]="'.encode()+s+b'",\n')
            f.write(b' },bins={\n')
            for k,s in rows.items():f.write(f' [{k}]="'.encode()+rle_bins(s)+b'",\n')
            f.write(b' }},\n')
        f.write(b'}\n')
        f.write(b'''-- Bound to the exact graph tables loaded alongside this data. Missing or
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
local function component(D,i,j)
    if not ordinary(i) or not ordinary(j) or type(i)~="number" or type(j)~="number"
        or i~=i or j~=j or i%1~=0 or j%1~=0
        or i<0 or j<0 or i>=D.nx*67 or j>=D.ny*67 then return end
    local key=math.floor(i/67)*D.ny+math.floor(j/67)+1
    local row=D.tiles[key]
    if not row or #row%5~=0 then return end
    local at=(i%67)*67+j%67
    local bins=D.bins[key]
    if not bins or #bins~=497 then return end
    local bo=math.floor(at/64)*7+1
    local a,b,c,d,e,f,g=bins:byte(bo,bo+6)
    local A,B,C,H,E,F,G=digits[a],digits[b],digits[c],digits[d],digits[e],digits[f],digits[g]
    if not(A and B and C and H and E and F and G) then return end
    local offset=A*262144+B*4096+C*64+H
    local start=E*4096+F*64+G
    if offset<1 or offset>#row or offset%5~=1 or start>at then return end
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
''')
with zipfile.ZipFile(BASE) as z:
    worlds=[make(z,w) for w in (0,1)]
path=OUT/'CaveWorldComponents.lua';write(path,worlds)
receipt={'official_base_sha256':EXPECTED,'data_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'worlds':{str(meta['world']):stats for meta,_,stats in worlds},'rule':'cell-collapsed static superset: distinct mapped labels only; never assert reachability'}
(OUT/'generation-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print('SEALED',receipt,flush=True)
