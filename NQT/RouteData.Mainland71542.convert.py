# SPDX-License-Identifier: GPL-3.0-or-later
# Current-build conservative dry-base graph; exact pinned public source only.
from pathlib import Path
from array import array
from collections import Counter
import re,zlib,base64,hashlib,json,sys,time
from pack_nav_columns import restore_columns
from pack_nav_clearance import restore_clearance,Reader,clearance_offset,MOVES
N=67;CAP=N*N;A=b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";back=(1,0,3,2,7,6,5,4)
manifest=json.loads(Path("source-manifest.json").read_text())
assert manifest["head"]=="c5f657d7f5b91d584e92b58371e7212191bb08ce"
def convert(world):
 counts=Counter();head=Path(f"Nav{world}.lua").read_bytes()
 assert b"1.60.1.71542" in head and f"Map {world} (".encode() in head
 field=lambda k:int(re.search(rb"\b"+k.encode()+rb"\s*=\s*(-?\d+)\s*,",head)[1])
 TX,TY,NX,NY=map(field,("cx0","cy0","nx","ny"))
 H,W=NX*N,NY*N; size=H*W
 rawmask=bytearray(size);valid=bytearray(size);heights=array("h",[0])*size
 tiles={}; sourceTiles=set()
 for rec in manifest["files"]:
  name=rec["path"]
  if not re.fullmatch(fr"Nav{world}_\d+\.lua",name):continue
  s=Path(name).read_bytes()
  assert len(s)==rec["size"] and hashlib.sha1(b"blob "+str(len(s)).encode()+b"\0"+s).hexdigest()==rec["git"]
  for m in re.finditer(rb'data\.packed\.(grid|height|floor)\[(\d+)\] = \{([^}]+)\}',s):
   key=int(m[2]);f=m[1].decode();t=tiles.setdefault(key,{})
   assert 1<=key<=NX*NY and f not in t
   t[f]=b''.join(zlib.decompress(base64.b64decode(b)) for b in re.findall(rb'"([A-Za-z0-9+/=]+)"',m[3]))
 exp=int(re.search(rb'counts\s*=\s*\{[^}]*grid\s*=\s*(\d+)',head)[1])
 assert len(tiles)==exp and all("grid" in t and "height" in t for t in tiles.values()),(world,len(tiles),exp)
 for key,t in tiles.items():
  g=Reader(t["grid"]);palette=[g.take(2) for _ in range(g.take())];values=[]
  while g.pos<len(g.values):
   x=g.take()
   if x>=48:values.extend([values[-1]]*(x-47))
   else:values.append(g.take(2) if x==47 else palette[x])
  assert len(values)==CAP
  zs=Reader(t["height"]);localH=array("h",[0])*CAP;seen=bytearray(CAP);last=delta=rem=0
  for cell,v in enumerate(values):
   if v>>8==0:continue
   pred=localH[cell-1] if cell%N and seen[cell-1] else localH[cell-N] if cell>=N and seen[cell-N] else last
   if rem:rem-=1;last=pred+delta
   else:
    v=zs.take()
    if v==47:last=zs.take(2)-2048
    else:
     assert v<48;delta=v-23;last=pred+delta
     while zs.pos<len(zs.values) and zs.values[zs.pos]>=48:rem+=zs.take()-47
   localH[cell]=last;seen[cell]=1
  assert zs.pos==len(zs.values) and rem==0
  floors=bytearray(CAP);stands=bytearray(CAP);clear=bytearray(CAP)
  if "floor" in t:
   f=restore_clearance(restore_columns(t["floor"]),N)
   q=Reader(f);layers=q.take(3);cell=0
   for _ in range(layers):cell+=q.delta();assert cell<CAP;floors[cell]=1;q.take();q.take(2);q.take(2)
   counts["layers"]+=layers
   drops_at,tail,node_count=clearance_offset(Reader(f),N)
   q=Reader(f);q.pos=drops_at;drops=q.take(3);q.pos+=drops*8
   if q.values[q.pos:q.pos+1]==b"@":
    q.pos+=1;ct=q.take(3);node=0
    for _ in range(ct):
     node+=q.delta();assert node<node_count
     if node<CAP:stands[node]=1;counts["base_stands"]+=1
    counts["allstands"]+=ct;q.pos+=2*ct
   assert q.pos==tail
   for node,direction,layer in q.restrictions():
    assert node<node_count and direction<16
    if node<CAP and layer==0:clear[node]|=1<<(direction%8)
  x0=((key-1)//NY)*N;y0=((key-1)%NY)*N
  sourceTiles.add(key)
  for i,v in enumerate(values):
   if v>>8==1 and not floors[i] and not stands[i]:
    j=(x0+i//N)*W+y0+i%N
    rawmask[j]=(v&255)&~clear[i]
    heights[j]=localH[i]
  if key%100==0:print(world,"decode tile",key,flush=True)
 del tiles
 offsets=[dx*W+dy for dx,dy in MOVES]
 for j,m in enumerate(rawmask):
  if not m:continue
  x,y=divmod(j,W);v=0
  for d,(dx,dy) in enumerate(MOVES):
   if m&(1<<d) and 0<=x+dx<H and 0<=y+dy<W:
    k=j+offsets[d]
    if rawmask[k]&(1<<back[d]) and abs(heights[j]-heights[k])<=2:v|=1<<d
  valid[j]=v
 def encode_tile(key):
  x0=((key-1)//NY)*N;y0=((key-1)%NY)*N
  result=[];last=0;run=0
  def u(v,n):return bytes(A[(v>>shift)&63] for shift in range(6*(n-1),-1,-6))
  def flush():
   nonlocal run
   while run:
    n=min(run,4095);result.append(b"A"+u(n,2));run-=n
  for i in range(CAP):
   x=x0+i//N;y=y0+i%N;j=x*W+y;m=valid[j]
   # An admitted diagonal needs the same four reciprocal cardinal edges.
   if m&240:
    for d in range(4,8):
     if m&(1<<d):
      dx,dy=MOVES[d];sx=0 if dx==1 else 1;sy=2 if dy==1 else 3
      if not(m&(1<<sx) and m&(1<<sy) and valid[j+dx*W]&(1<<sy) and valid[j+dy]&(1<<sx)):m&=~(1<<d)
   if not m:run+=1;continue
   flush();counts["nodes"]+=1;counts["edges"]+=m.bit_count()
   z=heights[j]*4;delta=z-last;last=z
   result.append(u(m+64,2)+(u(delta+31,1) if -31<=delta<=31 else b"/"+u(2*z if z>=0 else -2*z-1,3)))
  flush();return b"".join(result)
 out=Path(f"World{world}.strict71542.lua")
 with out.open("wb") as f:
  f.write(f'-- SPDX-License-Identifier: GPL-3.0-or-later\n-- PRIVATE exact-build source-data candidate. No live coverage implied.\nlocal _,AT=...\nAT.NQTDB=AT.NQTDB or {{}}\nAT.NQTDB.Current71542Worlds=AT.NQTDB.Current71542Worlds or {{}}\nAT.NQTDB.Current71542Worlds[{world}]={{world={world},cells={N},nx={NX},ny={NY},tx={TX},ty={TY},navigationBuild=71542,codec="nq1",endpointFlags2=true,tiles={{\n'.encode())
  for key in sorted(sourceTiles):
   encoded=encode_tile(key);f.write(b" ["+str(key).encode()+b']="'+encoded+b'",\n')
  f.write(b" }}\n")
 counts["source_tiles"]=len(sourceTiles);counts["bytes"]=out.stat().st_size
 print("COMPLETED",world,dict(counts),"sha256",hashlib.sha256(out.read_bytes()).hexdigest(),flush=True)
if __name__=="__main__":
 for w in map(int,sys.argv[1:] or ["0","1"]):convert(w)
