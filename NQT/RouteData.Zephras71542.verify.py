# SPDX-License-Identifier: GPL-3.0-or-later
# Run from a detached scratch directory with the exact named upstream
# Nav2991.lua, Nav2991_1.lua, pack_nav_columns.py, pack_nav_clearance.py
# from c5f657d7f5b91d584e92b58371e7212191bb08ce, plus the shipped
# NQTDBZephras71542.lua. This is an independent derived-grid witness;
# it never accesses a client or modifies files.
from pathlib import Path
from collections import Counter
import base64,zlib,re,hashlib
from pack_nav_columns import restore_columns
from pack_nav_clearance import restore_clearance, Reader, clearance_offset, MOVES
N=67;CAP=N*N;NX=7;NY=6;A=b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
D={}; counts=Counter()
header=Path("Nav2991.lua").read_bytes()
assert b"1.60.1.71542" in header and b"Map 2991 (Zephras Isle)" in header
p=Path("Nav2991_1.lua").read_bytes()
for m in re.finditer(rb'data\.packed\.(grid|height|floor)\[(\d+)\] = \{([^}]+)\}',p):
 field=m[1].decode();key=int(m[2]);raw=b''.join(zlib.decompress(base64.b64decode(b)) for b in re.findall(rb'"([A-Za-z0-9+/=]+)"',m[3]));D.setdefault(key,{})[field]=raw
assert len(D)==25
for k,t in D.items():
 g=Reader(t["grid"]);palette=[g.take(2) for _ in range(g.take())];values=[]
 while g.pos<len(g.values):
  x=g.take()
  if x>=48:values.extend([values[-1]]*(x-47))
  else:values.append(g.take(2) if x==47 else palette[x])
 assert len(values)==CAP
 z=Reader(t["height"]);heights={};last=delta=rem=0
 for cell,v in enumerate(values):
  if v>>8==0:continue
  pred=heights.get(cell-1) if cell%N else None
  if pred is None:pred=heights.get(cell-N,last)
  if rem:rem-=1;last=pred+delta
  else:
   v=z.take()
   if v==47:last=z.take(2)-2048
   else:
    assert v<48;delta=v-23;last=pred+delta
    while z.pos<len(z.values) and z.values[z.pos]>=48:rem+=z.take()-47
  heights[cell]=last
 assert z.pos==len(z.values) and rem==0
 f=restore_clearance(restore_columns(t["floor"]),N)
 # Independently use upstream restoration and structural reader, then extract only
 # the fields needed by conservative center-based base graph.
 q=Reader(f);layers=q.take(3);floor=set();cell=0
 for _ in range(layers):
  cell+=q.delta();floor.add(cell);q.take();q.take(2);q.take(2)
 bases=q.take(3)
 for _ in range(bases):q.delta();q.take(2)
 # Upstream parser handles landing/clearance offset. Use its boundary, and
 # reconstruct stand nodes by replaying from the drops prefix.
 drops_at,tail,node_count=clearance_offset(Reader(f),N)
 q=Reader(f);q.pos=drops_at;drops=q.take(3);q.pos+=drops*8;stands=set()
 if q.values[q.pos:q.pos+1]==b"@":
  q.pos+=1;ct=q.take(3);node=0
  for _ in range(ct):
   node+=q.delta()
   if node<CAP:stands.add(node)
  q.pos+=2*ct
  counts["allstands"]+=ct
 assert q.pos==tail
 clear=[0]*CAP
 for node,direction,layer in q.restrictions():
  if node<CAP and layer==0:clear[node]|=1<<(direction%8)
 t.update(values=values,heights=heights,floor=floor,stands=stands,clear=clear)
 counts["base_stands"]+=len(stands);counts["layers"]+=layers
back=[1,0,3,2,7,6,5,4];bins={k:bytearray(3*CAP) for k in D}
def slot(x,y):
 if not(0<=x<NX*N and 0<=y<NY*N):return
 k=x//N*NY+y//N+1;t=D.get(k);i=x%N*N+y%N
 if t and t["values"][i]>>8==1 and i not in t["floor"] and i not in t["stands"]:return k,t,i
def edge(a,b,d):
 if a is None or b is None:return False
 _,s,i=a;_,t,j=b
 return bool(s["values"][i]&(1<<d) and t["values"][j]&(1<<back[d]) and not(s["clear"][i]&(1<<d)) and not(t["clear"][j]&(1<<back[d])) and abs(s["heights"][i]-t["heights"][j])<=2)
for x in range(NX*N):
 for y in range(NY*N):
  a=slot(x,y)
  if a is None:continue
  k,t,i=a;mask=0
  for d,(dx,dy) in enumerate(MOVES):
   b=slot(x+dx,y+dy)
   if not edge(a,b,d):continue
   if d>=4:
    sx=0 if dx==1 else 1;sy=2 if dy==1 else 3
    q=slot(x+dx,y);r=slot(x,y+dy)
    if not(edge(a,q,sx) and edge(a,r,sy) and edge(q,b,sy) and edge(r,b,sx)):continue
   mask|=1<<d;counts["edges"]+=1
  if mask:
   counts["nodes"]+=1;bins[k][i*3]=mask;bins[k][i*3+1:i*3+3]=(t["heights"][i]*4).to_bytes(2,"little",signed=True)
def decode(s):
 p=0;z=0;out=bytearray()
 while p<len(s):
  a,b,c=[A.index(v) for v in s[p:p+3]];p+=3
  if a==0:out.extend(bytes(3*(b*64+c)));continue
  mask=(a-1)*64+b
  if c==63:
   d,e,f=[A.index(v) for v in s[p:p+3]];p+=3;n=d*4096+e*64+f;z=n//2 if n%2==0 else -(n+1)//2
  else:z+=c-31
  out.append(mask);out.extend(z.to_bytes(2,'little',signed=True))
 assert len(out)==CAP*3
 return out
source=Path("NQTDBZephras71542.lua").read_bytes()
new={int(m[1]):decode(m[2]) for m in re.finditer(rb'\[(\d+)\]="([A-Za-z0-9+/]+)"',source)}
assert bins==new,[(k,sum(a!=b for a,b in zip(bins[k],new[k]))) for k in bins if bins[k]!=new[k]]
assert counts["nodes"]==23053 and counts["edges"]==139170
assert counts["allstands"]==2111 and counts["base_stands"]==1159
print("PASS authoritative upstream Python floor restoration, 336675 exact encoded bytes, all 25 tiles,",dict(counts))
print("SHA256",hashlib.sha256(source).hexdigest())
