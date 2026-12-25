#!/usr/bin/env python3
"""SPDX-License-Identifier: GPL-3.0-or-later
Exact strict Zephras component index; derived from NQT's already
attributed public SPF 71542 terrain. No new route edges or coordinates.
"""
from pathlib import Path
import hashlib,zipfile,re,sys,json
from collections import deque
if len(sys.argv)!=3:raise SystemExit('usage: python RouteData.ZephrasTransit71542.py <NQT-1.5.2371.zip> <output-directory>')
BASE=Path(sys.argv[1]).resolve();OUT=Path(sys.argv[2]).resolve();OUT.mkdir(parents=True,exist_ok=True)
EXPECTED='6b61ddf826d37dc47d9bf1f3dcf74b00f1538eedaf400d5773e0ad872a359ea5'
assert hashlib.sha256(BASE.read_bytes()).hexdigest()==EXPECTED
with zipfile.ZipFile(BASE) as z:raw=z.read('NQT/NQTDBZephras71542.lua')
sourceSHA=hashlib.sha256(raw).hexdigest()
N=67;T=1600/3;A=b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';D={v:i for i,v in enumerate(A)}
def enc(v,n):
    assert 0<=v<64**n
    return bytes(A[(v>>shift)&63] for shift in range((n-1)*6,-1,-6))
meta={k.decode():int(v) for k,v in re.findall(rb'\b(world|cells|nx|ny|tx|ty|navigationBuild)=(-?\d+)',raw)}
assert meta=={'world':2991,'cells':67,'nx':7,'ny':6,'tx':2,'ty':0,'navigationBuild':71542}
ny=meta['ny'];nx=meta['nx'];rows={};tiles=set()
for k,s in re.findall(rb'^ \[(\d+)\]="([A-Za-z0-9+/]+)"',raw,re.M):
    k=int(k);assert 1<=k<=nx*ny and k not in tiles;tiles.add(k)
    p=c=z=0
    while p<len(s):
        a,b,q=map(D.__getitem__,s[p:p+3]);p+=3
        if a==0:
            run=b*64+q;assert run>0;c+=run
        else:
            mask=(a-1)*64+b;assert 0<mask<=255 and c<N*N
            if q==63:
                v=D[s[p]]*4096+D[s[p+1]]*64+D[s[p+2]];p+=3;z=v//2 if v%2==0 else -(v+1)//2
            else:z+=q-31
            assert z%4==0
            X,Y=(k-1)//ny*N+c//N,(k-1)%ny*N+c%N
            assert (X,Y) not in rows;rows[X,Y]=(mask,z//2);c+=1
    assert p==len(s) and c==N*N
assert len(tiles)==25 and len(rows)==23053
MOVES=((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1));OPP=(1,0,3,2,7,6,5,4)
components={};sizes={};edges=0
for a,(mask,z) in rows.items():
    for d,(di,dj) in enumerate(MOVES):
        if mask&(1<<d):
            b=(a[0]+di,a[1]+dj)
            assert b in rows and rows[b][0]&(1<<OPP[d])
            assert abs(rows[b][1]-z)<=4
            if d>=4:
                sx=0 if di==1 else 1;sy=2 if dj==1 else 3
                assert mask&(1<<sx) and mask&(1<<sy)
                assert rows[a[0]+di,a[1]][0]&(1<<sy) and rows[a[0],a[1]+dj][0]&(1<<sx)
            edges+=1
assert edges==139170
for a in sorted(rows):
    if a in components:continue
    ident=len(sizes)+1;q=deque([a]);components[a]=ident;count=0
    while q:
        b=q.popleft();count+=1
        for d,(di,dj) in enumerate(MOVES):
            if rows[b][0]&(1<<d):
                c=b[0]+di,b[1]+dj
                if c not in components:components[c]=ident;q.append(c)
                else:assert components[c]==ident
    sizes[ident]=count
assert len(sizes)==298 and sum(sizes.values())==len(rows)
assert components[100,74]!=components[118,81] and components[103,69]!=components[118,81]
assert components[110,77]==components[118,81] and sizes[components[118,81]]==387
assert components[118,124]==components[133,123] and sizes[components[133,123]]==2513
path=OUT/'NQTDBZephrasTransit71542.lua'
with path.open('wb') as f:
    f.write(b'-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Exact strict Zephras component data, no additional edges.\n-- Derived from the attributed NQTDBZephras71542.lua; see RouteData.Notice.md.\nlocal _,AT=...\nAT.NQTDB=AT.NQTDB or {}\n')
    f.write((f'AT.NQTDB.ZephrasTransit71542={{world=2991,cells=67,nx=7,ny=6,tx=2,ty=0,navigationBuild=71542,sourceSHA="{sourceSHA}",components={{\n').encode())
    for k in sorted(tiles):
        vals=[components.get(((k-1)//ny*N+c//N,(k-1)%ny*N+c%N),0) for c in range(N*N)]
        out=bytearray();prev=0;count=0
        for v in vals:
            if v!=prev or count==4095:
                if count:out.extend(enc(count,2)+enc(prev,3))
                prev=v;count=0
            count+=1
        if count:out.extend(enc(count,2)+enc(prev,3))
        f.write(f' [{k}]="'.encode()+out+b'",\n')
    f.write(b'}}\n')
receipt={'official_archive_sha256':EXPECTED,'strict_source_sha256':sourceSHA,'data_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'tiles':len(tiles),'nodes':len(rows),'directed_reciprocal_edges':edges,'components':len(sizes),'bytes':path.stat().st_size,'horde_example_component':components[133,123],'alliance_example_component':components[118,81],'alliance_global_nearest_components':[components[100,74],components[103,69]],'scope':'negative component exclusion only; actual path search still mandatory'}
(OUT/'zephras-generation.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(receipt)
