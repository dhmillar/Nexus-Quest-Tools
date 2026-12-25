"""GPL-3.0-or-later. Sparse negative-only arrival ambiguity mask from pinned source.
Usage: python RouteData.ZephrasArrivalAmbiguity71542.py RAW_NAV SOURCE_CODEC BASE_NQT OUTPUT_LUA
No route, height, edge or positive arrival admission in output.
"""
import sys,importlib.util,base64,zlib,re,hashlib,math
from pathlib import Path
from collections import Counter
if len(sys.argv)!=5:raise SystemExit(__doc__)
R,S,P,O=map(Path,sys.argv[1:]);R,S,P,O=map(lambda x:x.resolve(),(R,S,P,O))
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
for p,h in [(P/'NQTDBZephras71542.lua','7a50126f8157ef7af9870ef6ab30a1250570cd033c7a9763b7c45e003f6dfd65'),(P/'RouteData.Layered71542.convert.py','2c11add044e62fff5dd4d36eafcbd437ee20c432195df6df4a74866c392c68b3'),(S/'pack_nav_columns.py','60b483c7fc1e1ba57a014fc0db98501efc24ca398aabfe7aaf6abc90637f4948'),(S/'pack_nav_clearance.py','8d206748c16aa97ae00850af1f3b8df0f498ccdce19ae09ee37acfd3af6e3df2'),(S/'source-manifest.json','8f1924e31765c26454afdf4ec50fb1d13e347b82d2f2acf93c675be73893540e')]:assert sha(p)==h,(p,sha(p))
for name,digest in [('Nav2991.lua','fe386466044c0df03f8e3b44df5b5f82f2e6722bd45afef8c9c70a426455990e'),('Nav2991_1.lua','96b784a50b248102b7be3c154a091b2dade4c527908dd86bc717b84d472e45f6')]:
 assert hashlib.sha256((R/name).read_bytes()).hexdigest()==digest
sys.argv=[str(P/'RouteData.Layered71542.convert.py'),str(S),str(P),str(O.parent)]
spec=importlib.util.spec_from_file_location('terrain',sys.argv[0]);mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
head=(R/'Nav2991.lua').read_bytes();assert b'1.60.1.71542' in head
tx,ty,nx,ny=(int(re.search(rb'\b'+k.encode()+rb'\s*=\s*(-?\d+)\s*,',head)[1]) for k in ('cx0','cy0','nx','ny'))
assert (tx,ty,nx,ny)==(2,0,7,6)
tiles={}
for m in re.finditer(rb'data\.packed\.(grid|height|floor|ceiling|terrain)\[(\d+)\] = \{([^}]+)\}',(R/'Nav2991_1.lua').read_bytes()):
 t=tiles.setdefault(int(m[2]),{});f=m[1].decode();assert f not in t
 t[f]=b''.join(zlib.decompress(base64.b64decode(b)) for b in re.findall(rb'"([A-Za-z0-9+/=]+)"',m[3]))
assert len(tiles)==25
tiles={k:mod.Tile(t)for k,t in tiles.items()};N=67;TILE=1600/3
def loc(i,j):
 if not(0<=i<nx*N and 0<=j<ny*N):return None,None,None
 k=i//N*ny+j//N+1;return k,tiles.get(k),i%N*N+j%N
def source_edges(k,t,c,node):
 i,j=(k-1)//ny*N+c//N,(k-1)%ny*N+c%N
 for d,lay in set(t.outgoing(node)):
  if d>=4:continue # conservative cardinal only
  di,dj=mod.MOVES[d];K,U,C=loc(i+di,j+dj)
  if not U:continue
  b=U.node(C,lay)
  if b is None or U.kind[b]!=1:continue
  if not t.permits(node,d,lay,True) or not U.permits(b,mod.OPP[d],t.layer[node],True):continue
  yield d,lay,K,C,t.z[node],U.z[b]
counts=Counter();result=[];center=[]
for k,t in sorted(tiles.items()):
 for c,extras in t.extra.items():
  walk=[]
  for n in (c,*extras):
   if t.kind[n]!=1:continue
   edges=list(source_edges(k,t,c,n))
   if edges:walk.append((n,edges))
  if len(set(t.z[n]for n,_ in walk))<2:continue
  i,j=(k-1)//ny*N+c//N,(k-1)%ny*N+c%N
  row=[(int(t.layer[n]),int(t.z[n]),t.stands.get(n),t.cave(n),edges)for n,edges in walk]
  X,Y=(tx+(i+.5)/N)*TILE,(ty+(j+.5)/N)*TILE
  result.append((i,j,X,Y,row));counts['cells']+=1;counts['dry_layers']+=len(row)
  if len(set(r[1]for r in row if r[2] is None))>=2:center.append((i,j,X,Y,row))
assert counts=={'cells':98,'dry_layers':196} and len(center)==98
assert len({(i,j)for i,j,*_ in center})==98
rows={}
for i,j,*_ in center:rows.setdefault(i,[]).append(j)
lines=['-- SPDX-License-Identifier: GPL-3.0-or-later','-- Negative-only source mask: no geometry, floors, edges or arrival admission.','-- Derived from cjber and contributors, Shortest Path Forever pinned 71542; see RouteData.Notice.md.','local _,AT=...','AT.NQTZephrasStackedArrival={world=2991,map=2521,build=71619,navigationBuild=71542,cells=67,tx=2,ty=0,nx=7,ny=6,',' sourceSHA="7a50126f8157ef7af9870ef6ab30a1250570cd033c7a9763b7c45e003f6dfd65",',' rawSourceSHA="96b784a50b248102b7be3c154a091b2dade4c527908dd86bc717b84d472e45f6",count=98,rows={']
for i,js in sorted(rows.items()):
 ranges=[]
 for j in sorted(js):
  if ranges and j==ranges[-1]+1:ranges[-1]=j
  else:ranges.extend((j,j))
 lines.append(' [%d]={%s},'%(i,','.join(map(str,ranges))))
lines.append('}}')
O.write_text('\n'.join(lines)+'\n')
print('PASS exact source indexed',len(center),'cells',counts['dry_layers'],'center reciprocal traversable floors',sha(O))
for i,j,X,Y,row in center:print('CELL',i,j,X,Y,row)
