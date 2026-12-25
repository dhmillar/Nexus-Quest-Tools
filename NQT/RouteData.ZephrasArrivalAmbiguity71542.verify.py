"""GPL-3.0-or-later. Independent raw-column-cell decoder; no NQT terrain translator.
Usage: verify.py RAW_NAV SOURCE_CODEC OUTPUT_LUA
"""
import sys,re,hashlib,zlib,base64
from pathlib import Path
from collections import defaultdict
R,S,O=map(Path,sys.argv[1:]);sys.path.insert(0,str(S.resolve()))
from pack_nav_columns import restore_columns
from pack_nav_clearance import restore_clearance,Reader
N=67;CAP=N*N;MOV=((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1));OPP=(1,0,3,2,7,6,5,4)
for p,h in [(R/'Nav2991.lua','fe386466044c0df03f8e3b44df5b5f82f2e6722bd45afef8c9c70a426455990e'),(R/'Nav2991_1.lua','96b784a50b248102b7be3c154a091b2dade4c527908dd86bc717b84d472e45f6'),(S/'pack_nav_columns.py','60b483c7fc1e1ba57a014fc0db98501efc24ca398aabfe7aaf6abc90637f4948'),(S/'pack_nav_clearance.py','8d206748c16aa97ae00850af1f3b8df0f498ccdce19ae09ee37acfd3af6e3df2')]: assert hashlib.sha256(p.read_bytes()).hexdigest()==h
raw=defaultdict(dict)
for field,tile,payload in re.findall(rb'data\.packed\.(grid|height|floor|terrain|ceiling)\[(\d+)\] = \{([^}]+)\}',(R/'Nav2991_1.lua').read_bytes()):
 raw[int(tile)][field.decode()]=b''.join(map(zlib.decompress,map(base64.b64decode,re.findall(rb'"([A-Za-z0-9+/=]+)"',payload))))
assert len(raw)==25
# tuples keyed by (global i,j,layer), actual source height and outbound cardinal links
nodes={};adj={};restrictions={};offcenter=set();multicells=set()
def ij(tile,cell):return ((tile-1)//6*N+cell//N,(tile-1)%6*N+cell%N)
for tile,fields in raw.items():
 g=Reader(fields['grid']);palette=tuple(g.take(2) for _ in range(g.take()));grid=[]
 while g.pos<len(g.values):
  symbol=g.take()
  if symbol>=48:grid += [grid[-1]]*(symbol-47)
  else:grid.append(g.take(2) if symbol==47 else palette[symbol])
 assert len(grid)==CAP
 h=Reader(fields['height']);height={};prev=0;remaining=0;delta=0
 ordkeys=[(*ij(tile,c),0) for c in range(CAP)]
 for c,g in enumerate(grid):
  if g//256==0:continue
  pred=height.get(c-1) if c%N else None
  if pred is None:pred=height.get(c-N,prev)
  if remaining:remaining-=1;prev=pred+delta
  else:
   q=h.take()
   if q==47:prev=h.take(2)-2048
   else:
    assert q<48;delta=q-23;prev=pred+delta
    while h.pos<len(h.values) and h.values[h.pos]>=48:remaining+=h.take()-47
  height[c]=prev
  key=ordkeys[c];nodes[key]=(g//256,prev*2);adj[key]={(d,0)for d in range(4)if g&(1<<d)}
 assert not remaining and h.pos==len(h.values)
 if 'floor' not in fields:continue
 f=Reader(restore_clearance(restore_columns(fields['floor']),N));layers=defaultdict(int);ordered=[];c=0
 for _ in range(f.take(3)):
  c+=f.delta();kind,z,mask=f.take(),f.take(2)-2048,f.take(2);layers[c]+=1;key=(*ij(tile,c),layers[c]);nodes[key]=(kind,z);adj[key]=set();ordkeys.append(key);ordered.append((key,c,mask));multicells.add(key[:2])
 c=0
 for _ in range(f.take(3)):
  c+=f.delta();ordered.append((ordkeys[c],c,f.take(2)))
 length=f.take(3);override=Reader(b'');override.values=f.values[f.pos:f.pos+length];f.pos+=length
 def landing(r):
  q=r.take();return tuple(r.take()for _ in range(r.take(2))) if q==0 else tuple(k for k in range(6)if q&(1<<k))
 ovnum=override.delta() if length else None;ordinal=0
 for key,c,mask in ordered:
  x,y=divmod(c,N)
  for d,(dx,dy) in enumerate(MOV):
   if not mask&(1<<d):continue
   xc,yc=x+dx,y+dy;explicit=True
   if 0<=xc<N and 0<=yc<N:
    many=layers.get(xc*N+yc,0);implicit=1 if key[2]==0 and many==1 else 0 if key[2]>0 and many==0 else None
    if implicit is not None:
     explicit=False;ordinal+=1
     if ordinal==ovnum:
      ls=landing(override);ovnum=ovnum+override.delta() if override.pos<len(override.values) else None
     else:ls=(implicit,)
   if explicit:ls=landing(f)
   if d<4:adj[key].update((d,l)for l in ls)
 assert override.pos==len(override.values)
 drops=f.take(3);f.pos+=8*drops
 if f.values[f.pos:f.pos+1]==b'@':
  f.pos+=1;count=f.take(3);k=0;keys=[]
  for _ in range(count):k+=f.delta();keys.append(ordkeys[k])
  f.pos+=2*count;offcenter.update(keys)
 for k,d,l in f.restrictions():restrictions.setdefault(ordkeys[k],set()).add((d,l))
def clean_edge(a,d,l):
 return (d,l) in adj.get(a,()) and not ({(d,l),(d+8,l)}&restrictions.get(a,set()))
proved={};floorcount=0
for i,j in multicells:
 floors=[]
 for layer in range(64):
  a=i,j,layer
  if a not in nodes:continue
  if nodes[a][0]!=1 or a in offcenter:continue
  for d,l in adj.get(a,()):
   dx,dy=MOV[d];b=i+dx,j+dy,l
   if nodes.get(b,(0,))[0]==1 and clean_edge(a,d,l) and clean_edge(b,OPP[d],layer):
    floors.append((layer,nodes[a][1]));break
 if len({z for _,z in floors})>=2:proved[i,j]=floors;floorcount+=len(floors)
expected=set()
for i,ranges in re.findall(r'^ \[(\d+)\]=\{([\d,]+)\},$',O.read_text(),re.M):
 rr=list(map(int,ranges.split(',')));assert len(rr)%2==0
 for a,b in zip(rr[::2],rr[1::2]):
  for j in range(a,b+1):assert (int(i),j) not in expected;expected.add((int(i),j))
assert expected==set(proved),(expected-set(proved),set(proved)-expected)
assert len(expected)==98 and floorcount==196
print('PASS independent raw source decoder',len(raw),'tiles',len(nodes),'records',len(multicells),'multi-cells',len(expected),'exact negative cells',floorcount,'reciprocal centered distinct floors')
for i,j in sorted(proved):print('CELL',i,j,proved[i,j])
