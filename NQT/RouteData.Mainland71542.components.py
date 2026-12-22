# SPDX-License-Identifier: GPL-3.0-or-later
from array import array
from pathlib import Path
import re,hashlib,json
ALPH="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
D={ord(c):i for i,c in enumerate(ALPH)}
DX=(1,-1,0,0,1,1,-1,-1);DY=(0,0,1,-1,1,-1,1,-1);BACK=(1,0,3,2,7,6,5,4)
N=67
result={}
for w in (0,1):
 p=Path(f"World{w}.strict71542.lua"); raw=p.read_bytes()
 H=int(re.search(rb"nx=(\d+)",raw)[1])*N;W=int(re.search(rb"ny=(\d+)",raw)[1])*N
 masks=bytearray(H*W);heights=array('h',[0])*(H*W);seen=set()
 for k,s in re.findall(rb'\[(\d+)\]="([A-Za-z0-9+/]+)"',raw):
  k=int(k);assert k not in seen;seen.add(k)
  base=((k-1)//(W//N))*N*W+((k-1)%(W//N))*N
  c=i=z=0
  while i<len(s):
   a,b,d=map(D.__getitem__,s[i:i+3]);i+=3
   if a==0:
    run=64*b+d;assert run>0;c+=run
   else:
    m=(a-1)*64+b;assert 0<m<=255 and c<N*N
    if d==63:
     q=4096*D[s[i]]+64*D[s[i+1]]+D[s[i+2]];i+=3
     z=q//2 if q%2==0 else -(q+1)//2
    else:z+=d-31
    assert z%4==0 and -32768<=z<=32767
    j=base+(c//N)*W+c%N
    assert not masks[j];masks[j]=m;heights[j]=z;c+=1
  assert c==N*N
 expected=736 if w==0 else 979;assert len(seen)==expected
 neighbors=[dx*W+dy for dx,dy in zip(DX,DY)]
 nodes=edges=cross=0
 for j,m in enumerate(masks):
  if not m:continue
  nodes+=1;edges+=m.bit_count()
  x,y=divmod(j,W)
  for d in range(8):
   if not m&(1<<d):continue
   a,b=x+DX[d],y+DY[d]
   assert 0<=a<H and 0<=b<W
   k=j+neighbors[d]
   assert masks[k]&(1<<BACK[d]),(w,x,y,d,m,masks[k])
   assert abs(heights[j]-heights[k])<=8
   if a//N!=x//N or b//N!=y//N:cross+=1
   if d>=4:
    sx=0 if DX[d]==1 else 1;sy=2 if DY[d]==1 else 3
    assert m&(1<<sx) and m&(1<<sy) and masks[j+neighbors[sx]]&(1<<sy) and masks[j+neighbors[sy]]&(1<<sx)
 # Connected components: exact BFS on independently decoded runtime outputs.
 visited=bytearray(H*W);sizes=[];labels=array('H',[0])*(H*W)
 for j,m in enumerate(masks):
  if not m or visited[j]:continue
  queue=array('I',[j]);visited[j]=1;i=0
  while i<len(queue):
   c=queue[i];i+=1
   for d,off in enumerate(neighbors):
    if masks[c]&(1<<d):
     k=c+off
     if not visited[k]:visited[k]=1;queue.append(k)
  sizes.append(len(queue)); cid=len(sizes)
  for k in queue:labels[k]=cid
 assert sum(sizes)==nodes and len(sizes)<65536
 def code(v,n):return ''.join(ALPH[(v>>shift)&63] for shift in range(6*(n-1),-1,-6))
 with Path(f"World{w}.components71542.lua").open('w') as f:
  f.write('-- SPDX-License-Identifier: GPL-3.0-or-later\nlocal _,AT=...\nlocal D=AT.NQTDB.Current71542Worlds['+str(w)+']\nD.components={\n')
  for k in sorted(seen):
   base=((k-1)//(W//N))*N*W+((k-1)%(W//N))*N
   row=[labels[base+(i//N)*W+i%N] for i in range(N*N)]
   spans=[];prev=row[0];n=0
   for j in row:
    if j!=prev or n==4095:
     spans.append(code(n,2)+code(prev,3));prev=j;n=0
    n+=1
   spans.append(code(n,2)+code(prev,3))
   f.write(f' [{k}]="'+''.join(spans)+'",\n')
  f.write('}\n')

 row=dict(tiles=len(seen),nodes=nodes,edges=edges,cross_tile_edges=cross,components=len(sizes),largest=sorted(sizes,reverse=True)[:10],sha256=hashlib.sha256(raw).hexdigest())
 result[w]=row;print(w,row,flush=True)
Path("strict-verification.json").write_text(json.dumps(result,indent=2)+"\n")
