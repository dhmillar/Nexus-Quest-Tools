"""GPL-3.0-or-later. NQT's independently implemented, reciprocal dry layer
supplement, derived from pinned SPF 71542 terrain; no upstream runtime."""
from pathlib import Path
from array import array
from collections import Counter,defaultdict
import re,json,hashlib,zlib,base64,sys,math
P=Path(__file__).resolve().parent
# Arguments: source directory (pinned manifest, Nav modules, decoder utilities),
# base package directory (ordinary current graph), raw output directory, worlds.
if len(sys.argv)<4:raise SystemExit('usage: convert.py SOURCE BASE_NQT OUTPUT [0 1]')
SRC=Path(sys.argv[1]).resolve();BASE=Path(sys.argv[2]).resolve();OUT=Path(sys.argv[3]).resolve();OUT.mkdir(exist_ok=True)
sys.path.insert(0,str(SRC))
from pack_nav_columns import restore_columns
from pack_nav_clearance import restore_clearance,Reader,MOVES
M=json.loads((SRC/'source-manifest.json').read_text());assert M['head']=='c5f657d7f5b91d584e92b58371e7212191bb08ce'
N=67;CAP=N*N;A='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';OPP=(1,0,3,2,7,6,5,4)
def u(n,w):
 assert 0<=n<64**w,(n,w)
 return ''.join(A[(n>>i)&63] for i in range(6*(w-1),-1,-6))
def decodeceiling(s):
 r=Reader(s);key=-1;res={}
 def vu():
  n=sh=0
  while True:
   v=r.take();n|=(v&31)<<sh
   if v<32:return n
   sh+=5;assert sh<40
 while r.pos<len(r.values):
  key+=vu();v=vu()
  if v%2==0:
   z=v//2;res[key]=(z//2 if z%2==0 else -(z+1)//2)/8
 return res
class Tile:
 def __init__(self,t):
  g=Reader(t['grid']);pal=[g.take(2) for _ in range(g.take())];vals=[]
  while g.pos<len(g.values):
   x=g.take()
   if x>=48:vals.extend([vals[-1]]*(x-47))
   else:vals.append(g.take(2) if x==47 else pal[x])
  assert len(vals)==CAP
  self.kind=bytearray(v>>8 for v in vals);self.mask=bytearray(v&255 for v in vals)
  self.z=array('h',[0])*CAP;self.extra={};self.cells=list(range(CAP));self.layer=bytearray(CAP)
  zs=Reader(t['height']);last=delta=rem=0
  for i,v in enumerate(self.kind):
   if not v:continue
   pred=self.z[i-1] if i%N and self.kind[i-1] else self.z[i-N] if i>=N and self.kind[i-N] else last
   if rem:rem-=1;last=pred+delta
   else:
    v=zs.take()
    if v==47:last=zs.take(2)-2048
    else:
     assert v<48;delta=v-23;last=pred+delta
     while zs.pos<len(zs.values) and zs.values[zs.pos]>=48:rem+=zs.take()-47
   self.z[i]=last
  assert not rem and zs.pos==len(zs.values)
  # decodeHeights: base values are quantized in two-yard steps; floor records are already whole yards.
  self.z=array('h',(z*2 for z in self.z))
  self.explicit={};self.stands={};self.restrict=set();self.ground={}
  self.ceiling=decodeceiling(t['ceiling']) if 'ceiling' in t else {}
  if 'terrain' in t:
   g=Reader(t['terrain']);cell=-1
   while g.pos<len(g.values):
    symbol=g.take();cell+=symbol+1 if symbol<63 else 64+g.take(3)
    assert 0<=cell<CAP
    n=g.take();self.ground[cell]=None if n==63 else n+1
  if 'floor' not in t:return
  f=restore_clearance(restore_columns(t['floor']),N);r=Reader(f)
  n=r.take(3);cell=0;ordered=[]
  for _ in range(n):
   cell+=r.delta();assert cell<CAP
   kind,z,mask=r.take(),r.take(2)-2048,r.take(2)
   idx=len(self.kind);lay=len(self.extra.get(cell,[]))+1
   assert lay<64
   self.extra.setdefault(cell,[]).append(idx);self.cells.append(cell);self.layer.append(lay)
   self.kind.append(kind);self.z.append(z);self.mask.append(0);ordered.append((idx,mask))
  b=r.take(3);node=0
  for _ in range(b):
   node+=r.delta();assert node<CAP;ordered.append((node,r.take(2)))
  ovn=r.take(3);end=r.pos+ovn
  override=Reader(b'');override.values=r.values[r.pos:end];r.pos=end
  ordinal=0;nextOverride=override.delta() if ovn else math.inf
  def landing(reader):
   v=reader.take()
   if v==0:return tuple(reader.take() for _ in range(reader.take(2)))
   return tuple(i for i in range(6) if v&(1<<i))
  for node,mask in ordered:
   cell=self.cells[node];i,j=divmod(cell,N)
   target=[]
   for d,(di,dj) in enumerate(MOVES):
    if not mask&(1<<d):continue
    I,J=i+di,j+dj;implied=None
    if 0<=I<N and 0<=J<N:
     layers=self.extra.get(I*N+J,[])
     if node<CAP and len(layers)==1:implied=1
     elif node>=CAP and not layers:implied=0
    if implied is not None:
     ordinal+=1
     if ordinal==nextOverride:
      ls=landing(override);nextOverride=nextOverride+override.delta() if override.pos<len(override.values) else math.inf
     else:ls=(implied,)
    else:ls=landing(r)
    for lay in ls:
     assert 0<=lay<64;target.append((d,lay))
   self.explicit[node]=tuple(target)
  assert override.pos==len(override.values)
  drops=r.take(3);r.pos+=8*drops # explicitly omit all priced/drop/one-way links
  if r.values[r.pos:r.pos+1]==b'@':
   r.pos+=1;ct=r.take(3);node=0;nodes=[]
   for _ in range(ct):
    node+=r.delta();assert node<len(self.kind);nodes.append(node)
   xs=[r.take() for _ in nodes];ys=[r.take() for _ in nodes]
   for node,x,y in zip(nodes,xs,ys):self.stands[node]=(x,y)
  for node,d,lay in r.restrictions():
   assert node<len(self.kind) and d<16 and lay<64
   self.restrict.add((node,d,lay))
 def node(self,cell,layer):
  if layer==0:return cell
  x=self.extra.get(cell,[])
  return x[layer-1] if layer<=len(x) else None
 def dry(self,node):
  return node is not None and self.kind[node]==1
 def old(self,node):
  return self.dry(node) and node<CAP and node not in self.extra and node not in self.stands
 def cave(self,node):
  c=self.cells[node];z=self.ceiling.get(c*64+self.layer[node])
  if z is not None and z-self.z[node]>=2:return True
  # When the source terrain witness explicitly identifies a higher
  # ground layer, the lower surface is physically below terrain.
  if c in self.ground and self.ground[c] is not None:
   ground=self.node(c,self.ground[c])
   if ground is not None and self.kind[ground] and self.z[ground]-self.z[node]>=4:return True
  return False
 def outgoing(self,node):
  if node<CAP:
   yield from ((d,0) for d in range(8) if self.mask[node]&(1<<d))
  yield from self.explicit.get(node,())
 def permits(self,node,d,layer,wide=False):
  return ((node<CAP and layer==0 and self.mask[node]&(1<<d)) or (d,layer) in self.explicit.get(node,())) and (node,d,layer) not in self.restrict and (not wide or (node,d+8,layer) not in self.restrict)
class World:
 def __init__(self,w):
  self.world=w;head=(SRC/f'Nav{w}.lua').read_bytes()
  assert b'1.60.1.71542' in head
  self.tx,self.ty,self.nx,self.ny=(int(re.search(rb'\b'+k.encode()+rb'\s*=\s*(-?\d+)\s*,',head)[1]) for k in ('cx0','cy0','nx','ny'))
  tiles={}
  for rec in M['files']:
   name=rec['path']
   if not re.fullmatch(fr'Nav{w}_\d+\.lua',name):continue
   s=(SRC/name).read_bytes();assert hashlib.sha256(s).hexdigest()==rec['sha256']
   for m in re.finditer(rb'data\.packed\.(grid|height|floor|ceiling|terrain)\[(\d+)\] = \{([^}]+)\}',s):
    t=tiles.setdefault(int(m[2]),{});f=m[1].decode();assert f not in t
    t[f]=b''.join(zlib.decompress(base64.b64decode(b)) for b in re.findall(rb'"([A-Za-z0-9+/=]+)"',m[3]))
  self.baseline={}
  oldroot=BASE
  alphabet={c:i for i,c in enumerate(A)}
  for path in sorted(oldroot.glob(f'NQTDBCurrent71542_{w}_tiles*.lua')):
   for hit in re.finditer(r'^t\[(\d+)\]="([^"]*)"$',path.read_text(),re.M):
    k=int(hit[1]);code=hit[2];pos=0;mask=bytearray()
    while pos<len(code):
     a,b,c=(alphabet[v] for v in code[pos:pos+3]);pos+=3
     if a==0:mask.extend(bytes(b*64+c))
     else:
      mask.append((a-1)*64+b)
      if c==63:pos+=3
    assert len(mask)==CAP and k not in self.baseline
    self.baseline[k]=mask
  self.tiles={}
  for k,t in tiles.items():
   self.tiles[k]=Tile(t)
  assert len(self.tiles)==int(re.search(rb'counts\s*=\s*\{[^}]*grid\s*=\s*(\d+)',head)[1])
 def loc(self,i,j):
  if not(0<=i<self.nx*N and 0<=j<self.ny*N):return None,None,None
  k=i//N*self.ny+j//N+1;t=self.tiles.get(k);cell=i%N*N+j%N
  return k,t,cell
 def abspos(self,k,cell):
  return ((k-1)//self.ny*N+cell//N,(k-1)%self.ny*N+cell%N)
 def point(self,i,j):
  T=1600/3
  return (self.tx+(i+.5)/N)*T,(self.ty+(j+.5)/N)*T
 def ij(self,x,y):
  T=1600/3;return math.floor((x/T-self.tx)*N),math.floor((y/T-self.ty)*N)
 def quality(self,i,j,layer,d,lay,candidates):
  k,t,c=self.loc(i,j);I,J=i+MOVES[d][0],j+MOVES[d][1];K,U,C=self.loc(I,J)
  if not t or not U:return None
  a,b=t.node(c,layer),U.node(C,lay)
  if a is None or b is None or t.kind[a] not in (1,3) or U.kind[b] not in (1,3):return None
  # Format 5's baked directed adjacency is the walkability authority.
  # Retain only reciprocal, equal-height steep steps; never priced drops.
  if (t.kind[a]==3 or U.kind[b]==3) and t.z[a]!=U.z[b]:return None
  if (d,lay) not in set(t.outgoing(a)) or (OPP[d],layer) not in set(U.outgoing(b)):return None
  old=layer==lay==0 and self.oldEdge(i,j,d) and self.oldEdge(I,J,OPP[d])
  if not old and (K,C) not in candidates:return None
  # A certified grid walk and a certified straight segment are different.
  # Raw adjacency remains a source-backed walking step; if direct dry
  # clearance is absent, only dotted node-to-node guidance may be drawn.
  wide=a in t.stands or b in U.stands
  clear=t.permits(a,d,lay,wide) and U.permits(b,OPP[d],layer,wide)
  if not old and (k,c) in self.boundary and (K,C) in self.boundary:return None
  if not old and ((k,c) in self.boundary or (K,C) in self.boundary) and not clear:return None
  return 0 if old or clear else 1
 def oldEdge(self,i,j,d):
  k,t,c=self.loc(i,j)
  return bool(t and self.baseline.get(k) and self.baseline[k][c]&(1<<d))
 def neighbors(self,i,j,layer,candidates):
  k,t,c=self.loc(i,j)
  if not t:return
  n=t.node(c,layer)
  if n is None or t.kind[n] not in (1,3):return
  for d,lay in set(t.outgoing(n)):
   q=self.quality(i,j,layer,d,lay,candidates)
   if q is not None:yield d,lay,q
 def export(self):
  candidates=set()
  for k,t in self.tiles.items():
   cells=set(t.extra)|{t.cells[n] for n in t.explicit}
   # Include dry shore and bridge-deck cells adjacent to water. A deck
   # need not be encoded as an extra layer when water is the only surface
   # underneath it. This is global, not a Bloodhoof exception.
   for cell,kind in enumerate(t.kind[:CAP]):
    if kind!=2:continue
    i,j=self.abspos(k,cell)
    for di,dj in MOVES:
     K,U,C=self.loc(i+di,j+dj)
     if U and U.kind[C] in (1,3):
      candidates.add((K,C))
      for a,b in MOVES:
       Q,V,F=self.loc(i+di+a,j+dj+b)
       if V:candidates.add((Q,F))
   for cl in t.ceiling:
    cell,layer=divmod(cl,64);node=t.node(cell,layer)
    if t.dry(node) and t.cave(node):cells.add(cell)
   for cell in cells:
    i,j=self.abspos(k,cell)
    for di,dj in ((0,0),*MOVES):
     K,U,C=self.loc(i+di,j+dj)
     if U:candidates.add((K,C))
  # One nonrecursive stitch into the ordinary baseline. A source-clear
  # reciprocal step can meet the old graph even if the filtering removed
  # the candidate-side node's old mask. Never grow raw adjacency globally.
  self.boundary=set()
  for k,c in candidates:
   t=self.tiles[k]
   if t.kind[c]!=1:continue
   i,j=self.abspos(k,c)
   for d,(di,dj) in enumerate(MOVES):
    K,U,C=self.loc(i+di,j+dj)
    if not U or (K,C) in candidates or not self.baseline.get(K) or not self.baseline[K][C] or U.kind[C]!=1:continue
    if self.oldEdge(i,j,d) and self.oldEdge(i+di,j+dj,OPP[d]):continue
    if not (t.mask[c]&(1<<d) and U.mask[C]&(1<<OPP[d])):continue
    wide=c in t.stands or C in U.stands
    if t.permits(c,d,0,wide) and U.permits(C,OPP[d],0,wide):self.boundary.add((K,C))
  candidates.update(self.boundary)
  by=defaultdict(list);counts=Counter()
  for k,c in sorted(candidates):
   t=self.tiles[k];i,j=self.abspos(k,c)
   surfaces=[]
   for layer,n in enumerate([c]+t.extra.get(c,[])):
    if not t.kind[n]:continue
    es=list(self.neighbors(i,j,layer,candidates));mask=sum(1<<d for d,l,q in es if l==0);advisory=sum(1<<d for d,l,q in es if l==0 and q);links=sorted((d+8*q,l) for d,l,q in es if l>0)
    ordinary=self.baseline[k][c] if layer==0 and t.old(n) else 0
    cave=t.cave(n);layered=c in t.extra
    # Preserve every competing raw surface only in cells with a cave
    # witness or a verified traversable layer. Cells with no evidence
    # and no dry reciprocal link cannot be a destination at all.
    surfaces.append((layer,n,es,mask,advisory,links,ordinary,cave))
   justified=any(cave or es and (layer>0 or c in t.extra or mask!=ordinary or advisory or links or n in t.stands) for layer,n,es,mask,advisory,links,ordinary,cave in surfaces)
   if not justified:continue
   for layer,n,es,mask,advisory,links,ordinary,cave in surfaces:
    off=n in t.stands
    flags=int(cave)+2*int(not es)+4*int(t.kind[n] not in (1,3))+8*int(off)
    assert len(links)<64
    offset=''.join(u(x,1) for x in t.stands[n]) if off else ''
    row=u(c,3)+u(layer,1)+u(t.z[n]+2048,2)+u(flags,1)+u(mask,2)+u(advisory,2)+u(len(links),1)+''.join(u(d,1)+u(l,1) for d,l in links)+offset
    by[k].append(row);counts['nodes']+=1;counts['cave_nodes']+=bool(cave);counts['extra_nodes']+=layer>0;counts['edges']+=len(es);counts['advisory_edges']+=sum(q for _,_,q in es);counts['blocked_surfaces']+=not es;counts['offcentre_nodes']+=off
  file=OUT/f'CaveWorld{self.world}.lua'
  with file.open('w') as f:
   f.write('-- SPDX-License-Identifier: GPL-3.0-or-later\n-- NQT reciprocal layer supplement from SPF pinned 1.60.1.71542 bake.\nlocal _,AT=...\nAT.NQTCaveWorlds=AT.NQTCaveWorlds or {}\n')
   f.write(f'AT.NQTCaveWorlds[{self.world}]={{world={self.world},tx={self.tx},ty={self.ty},nx={self.nx},ny={self.ny},cells=67,tiles={{\n')
   for k,rows in sorted(by.items()):f.write(f' [{k}]="'+''.join(rows)+'",\n')
   f.write(' }}\n')
  counts['boundary_cells']=len(self.boundary);counts['tiles']=len(by);counts['bytes']=file.stat().st_size
  print('WORLD',self.world,dict(counts),hashlib.sha256(file.read_bytes()).hexdigest(),flush=True)
  return dict(counts)
if __name__=='__main__':
 reports={}
 for w in map(int,sys.argv[4:] or [0,1]):
  W=World(w);reports[w]=W.export()
 (OUT/'counts.json').write_text(json.dumps(reports,indent=2))
