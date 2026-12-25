#!/usr/bin/env python3
"""SPDX-License-Identifier: GPL-3.0-or-later
Negative-only exact-layer graph index for the sealed NQT 71542/71619
terrain. Join each actual reciprocal edge from the runtime row priority
(overlay replaces a base cell; blocked rows excluded). Ignore all current
faction/edge policy restrictions; that makes the result a superset of any
actual search. No new edges, no protected APIs, no positive route claims.
"""
from array import array
from collections import Counter
from pathlib import Path
import re,hashlib,zipfile,json,sys
BASE=Path(sys.argv[1]).resolve(); OUT=Path(sys.argv[2]).resolve();OUT.mkdir(parents=True,exist_ok=True)
SHA='6b61ddf826d37dc47d9bf1f3dcf74b00f1538eedaf400d5773e0ad872a359ea5'
assert hashlib.sha256(BASE.read_bytes()).hexdigest()==SHA
N=67;CAP=N*N;ALPH=b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
digits={v:i for i,v in enumerate(ALPH)}
dirs=((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1));opp=(1,0,3,2,7,6,5,4)
def num(s,p,n):
    v=0
    for k in range(p,p+n):v=v*64+digits[s[k]]
    return v
def enc(v,n):
    assert 0<=v<64**n
    return bytes(ALPH[(v>>j)&63] for j in range((n-1)*6,-1,-6))
def chunks(z,regex):
    result={}
    for name in sorted(z.namelist()):
        if re.fullmatch(regex,name):
            for k,v in re.findall(rb'^t\[(\d+)\]="([A-Za-z0-9+/]+)"$',z.read(name),re.M):
                k=int(k);assert k not in result;result[k]=v
    return result
def base_masks(s):
    out=bytearray();p=0
    while p<len(s):
        a,b,c=num(s,p,1),num(s,p+1,1),num(s,p+2,1);p+=3
        if not a:
            run=b*64+c;assert run>0;out.extend(bytes(run))
        else:
            m=(a-1)*64+b;assert 0<m<=255
            if c==63:p+=3
            out.append(m)
    assert len(out)==CAP and p==len(s)
    return out
def rle(v):
    last,run=0,0;out=bytearray()
    for x in v:
        if x!=last or run==4095:
            if run:out.extend(enc(run,2)+enc(last,3))
            last,run=x,0
        run+=1
    if run:out.extend(enc(run,2)+enc(last,3))
    return bytes(out)
def bins(s):
    p=start=0;end=num(s,0,2);out=bytearray()
    for c in range(0,CAP,64):
        while c>=end:
            p+=5;start=end;end+=num(s,p,2)
        out.extend(enc(p+1,4)+enc(start,3))
    assert len(out)==497
    return bytes(out)
neighbors=[]
for c in range(CAP):
    i,j=divmod(c,N)
    neighbors.append(tuple(((i+di)//N,(j+dj)//N,((i+di)%N)*N+(j+dj)%N) for di,dj in dirs))
maskdirs=[tuple(d for d in range(8) if m&(1<<d))for m in range(256)]
def make(z,w):
    raw=z.read(f'NQT/CaveWorld{w}.lua')
    meta={k.decode():int(v) for k,v in re.findall(rb'\b(world|tx|ty|nx|ny|cells)=(-?\d+)',raw)}
    assert meta['world']==w and meta['cells']==67
    nx,ny=meta['nx'],meta['ny']
    base=chunks(z,fr'NQT/NQTDBCurrent71542_{w}_tiles\d+\.lua')
    overlay=chunks(z,fr'NQT/CaveWorld{w}_\d+\.lua')
    index={int(k):s for k,s in re.findall(rb'^ \[(\d+)\]="([A-Za-z0-9+/]+)"',raw,re.M)}
    assert set(overlay)==set(index)
    # Per-world compact arrays. IDs are sequential, not sparse global node IDs.
    p=array('I',[0]);mask=bytearray([0]);layer=bytearray([0]);exstart=array('I',[0]);excount=bytearray([0]);extra=array('H')
    tiles={};extras={};stats=Counter()
    def new(k,c,l,m,e):
        n=len(p);p.append(n);mask.append(m);layer.append(l);exstart.append(len(extra));excount.append(len(e));extra.extend(e)
        if not l:assert not tiles[k][c];tiles[k][c]=n
        else:
            d=extras.setdefault(k,{})
            key=c*64+l;assert key not in d;d[key]=n
        return n
    for k in sorted(set(base)|set(overlay)):
        assert 1<=k<=nx*ny
        tiles[k]=array('I',[0])*CAP;represented=bytearray(CAP);s=overlay.get(k,b'')
        off=0;last=-1;used=set();g=0;groups=[0]*((CAP+31)//32)
        while off<len(s):
            begin=off;c=num(s,off,3);l=num(s,off+3,1);f=num(s,off+6,1);m=num(s,off+7,2);ad=num(s,off+9,2);n=num(s,off+11,1)
            assert 0<=c<CAP and c>=last and f<16 and m<=255 and not ad&~m
            if c!=last:used=set();last=c;represented[c]=1;stats['overlay_cells']+=1
            assert l not in used;used.add(l)
            while g<len(groups) and g*32<=c:groups[g]=begin+1;g+=1
            off+=12;e=[]
            for _ in range(n):
                d,L=num(s,off,1),num(s,off+1,1);off+=2;assert d<16
                e.append((d%8)*64+L)
            if f&8:off+=2
            stats['overlay_records']+=1
            if f&6:
                assert not m and not e;stats['blocked']+=1
            else:
                new(k,c,l,m,e);stats['overlay_nodes']+=1
        assert off==len(s)
        if k in overlay:assert index[k]==b''.join(enc(v,4)for v in groups)
        if k in base:
            for c,m in enumerate(base_masks(base[k])):
                if m:
                    if represented[c]:stats['base_replaced']+=1
                    else:new(k,c,0,m,());stats['base_nodes']+=1
    def find(x):
        while p[x]!=x:p[x]=p[p[x]];x=p[x]
        return x
    def join(a,b):
        a=find(a);b=find(b)
        if a!=b:
            if a>b:a,b=b,a
            p[b]=a
    def edge(n,d,l):
        if l==0 and mask[n]&(1<<d):return True
        x=d*64+l;beg=exstart[n]
        for j in range(beg,beg+excount[n]):
            if extra[j]==x:return True
        return False
    def allnodes():
        for k,row in tiles.items():
            for c,n in enumerate(row):
                if n:yield k,c,n
            for v,n in extras.get(k,{}).items():yield k,v//64,n
    def step(k,c,n,d,l):
        di,dj,nc=neighbors[c][d];nk=k+di*ny+dj
        ki,kj=divmod(k-1,ny)
        if not(0<=ki+di<nx and 0<=kj+dj<ny) or nk not in tiles:return 0
        b=tiles[nk][nc] if l==0 else extras.get(nk,{}).get(nc*64+l,0)
        if not b:return 0
        if not edge(b,opp[d],layer[n]):return 0
        return b
    # Union only actual reciprocal source edges. Policy can only subtract.
    for k,c,n in allnodes():
        for d in maskdirs[mask[n]]:
            b=step(k,c,n,d,0)
            stats['declared']+=1
            if b:join(n,b);stats['reciprocal']+=1
            else:stats['nonruntime']+=1
        for e in extra[exstart[n]:exstart[n]+excount[n]]:
            b=step(k,c,n,e//64,e%64)
            stats['declared']+=1
            if b:join(n,b);stats['reciprocal']+=1
            else:stats['nonruntime']+=1
    print("GRAPH",w,dict(stats),"nodes",len(p)-1,flush=True)
    names={};idmap=array('I',[0])*len(p)
    for n in range(1,len(p)):
        root=find(n);idmap[n]=names.setdefault(root,len(names)+1)
    assert len(names)<64**3
    # Encode ordinary source labels in RLE and extra exact layers using
    # sparse fixed-width binary-search keys. Zero means no usable node.
    encoded={};extraEncoded={}
    for k,row in sorted(tiles.items()):
        out=array('I',(idmap[n]for n in row))
        if any(out):encoded[k]=rle(out)
        ex=extras.get(k)
        if ex:
            s=bytearray()
            for v,n in sorted(ex.items()):s.extend(enc(v//64,3)+enc(v%64,1)+enc(idmap[n],3))
            extraEncoded[k]=bytes(s)
    stats['nodes']=len(p)-1;stats['components']=len(names);stats['ordinary_bytes']=sum(map(len,encoded.values()));stats['extra_bytes']=sum(map(len,extraEncoded.values()));stats['extra_nodes']=sum(len(s)//7 for s in extraEncoded.values())
    # Second exact source-edge witness (separate verification implementation
    # runs on serialized output too).
    for k,c,n in allnodes():
        for d in maskdirs[mask[n]]:
            b=step(k,c,n,d,0)
            if b:assert idmap[n]==idmap[b];stats['verified']+=1
        for e in extra[exstart[n]:exstart[n]+excount[n]]:
            b=step(k,c,n,e//64,e%64)
            if b:assert idmap[n]==idmap[b];stats['verified']+=1
    assert stats['verified']==stats['reciprocal']
    print("ENCODE",w,dict(stats),flush=True)
    return meta,encoded,extraEncoded,dict(stats)
with zipfile.ZipFile(BASE)as z:
    worlds=[make(z,w)for w in (0,1)]
# Emit data only first; reader runtime in separate same-source generated file.
path=OUT/'exact-data.lua'
with path.open('wb')as f:
    f.write(b'-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Exact reciprocal layer components, generated no new edges.\nlocal _,AT=...\nlocal groups={\n')
    for meta,rows,extraRows,stats in worlds:
        f.write(f" [{meta['world']}]={{nx={meta['nx']},ny={meta['ny']},tx={meta['tx']},ty={meta['ty']},tiles={{\n".encode())
        for k,s in rows.items():f.write(f' [{k}]="'.encode()+s+b'",\n')
        f.write(b' },bins={\n')
        for k,s in rows.items():f.write(f' [{k}]="'.encode()+bins(s)+b'",\n')
        f.write(b' },extras={\n')
        for k,s in extraRows.items():f.write(f' [{k}]="'.encode()+s+b'",\n')
        f.write(b' }},\n')
    f.write(b'}\n')
receipt={'official_base_sha256':SHA,'data_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'worlds':{str(meta['world']):stats for meta,_,_,stats in worlds},'rule':'actual runtime reciprocal directional layer node graph, ignoring restrictive policy; negative only'}
(OUT/'generation.json').write_text(json.dumps(receipt,indent=2)+'\n')
import resource
print("GENERATED",receipt,"maxRSS_KiB",resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,flush=True)
