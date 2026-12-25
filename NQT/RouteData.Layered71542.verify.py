from pathlib import Path
import re, math, heapq, collections, json, csv
A='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
D={c:i for i,c in enumerate(A)};N=67;T=1600/3
MOVES=((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1));OPP=(1,0,3,2,7,6,5,4)
def num(s): 
 a=0
 for x in s:a=a*64+D[x]
 return a
class Graph:
 def __init__(self,w):
  self.w=w
  p=RAW/f'CaveWorld{w}.lua';s=p.read_text();d={k:int(v) for k,v in re.findall(r'(tx|ty|nx|ny)=(-?\d+)',s)};self.__dict__.update(d)
  self.overlay={};self.base={}
  for match in re.finditer(r'^ \[(\d+)\]="([^"]*)"',s,re.M):
   k=int(match[1]);t=match[2];i=0;table={}
   while i<len(t):
    c=num(t[i:i+3]);l=num(t[i+3]);z=num(t[i+4:i+6])-2048;f=num(t[i+6]);m=num(t[i+7:i+9]);ad=num(t[i+9:i+11]);n=num(t[i+11]);raw=[(num(t[i+12+2*j]),num(t[i+13+2*j])) for j in range(n)];nodes=[(d%8,l) for d,l in raw]
    i+=12+2*n;ox=oy=.5
    if f&8:ox=(num(t[i])+0.5)/64;oy=(num(t[i+1])+0.5)/64;i+=2
    assert c<N*N and m<256 and l<64 and f<16 and len(set(nodes))==len(nodes) and not ad&~m and all(d<16 for d,l in raw)
    assert not f&2 or not m and not nodes
    assert not f&4 or f&2
    assert all(di<8 and 0<lay<64 for di,lay in nodes)
    table.setdefault(c,{})[l]=(z,f,m,tuple(nodes),ox,oy,ad,tuple((d%8,l) for d,l in raw if d>=8))
   assert i==len(t)
   self.overlay[k]=table
  oldroot=BASE
  from array import array
  for path in sorted(oldroot.glob(f'NQTDBCurrent71542_{w}_tiles*.lua')):
   for hit in re.finditer(r'^t\[(\d+)\]="([^"]*)"$',path.read_text(),re.M):
    k=int(hit[1]);code=hit[2];pos=z=0;mask=bytearray();height=array('h')
    while pos<len(code):
     a,b,c=(D[v] for v in code[pos:pos+3]);pos+=3
     if a==0:r=b*64+c;mask.extend(bytes(r));height.extend([0]*r)
     else:
      mask.append((a-1)*64+b)
      if c==63:
       n=num(code[pos:pos+3]);pos+=3;z=n//2 if n%2==0 else -(n+1)//2
      else:z+=c-31
      height.append(z)
    assert len(mask)==N*N and len(height)==N*N
    self.base[k]=mask,height
 def cell(self,i,j):
  if not (0<=i<self.nx*N and 0<=j<self.ny*N):return None,None
  return i//N*self.ny+j//N+1,i%N*N+j%N
 def rows(self,i,j,base=False):
  k,c=self.cell(i,j)
  if not base and c in self.overlay.get(k,{}):return self.overlay[k][c]
  if k in self.base:
   m,z=self.base[k][0][c],self.base[k][1][c];f=z%4
   if m and f==0:return {0:((z-f)//2,0,m,(),.5,.5)}
  return {}
 def node(self,i,j,l,base=False):
  r=self.rows(i,j,base).get(l)
  return r if r and not r[1]&6 else None
 def ij(self,x,y):return math.floor((x/T-self.tx)*N),math.floor((y/T-self.ty)*N)
 def xy(self,key,r):return (self.tx+(key[0]+r[4])/N)*T,(self.ty+(key[1]+r[5])/N)*T
 def links(self,a,r,base=False):
  for d,l in [*((d,0) for d in range(8) if r[2]&(1<<d)),*r[3]]:
   i,j=a[0]+MOVES[d][0],a[1]+MOVES[d][1];b=(i,j,l);s=self.node(*b,base=base)
   if s and (a[2]==0 and s[2]&(1<<OPP[d]) or (OPP[d],a[2]) in s[3]):yield b,s
 def route(self,a,b,base=False,max_visits=100000):
  A=self.node(*a,base=base);B=self.node(*b,base=base)
  if not A or not B:return None,0,0
  Bx,By=self.xy(b,B)
  def h(n,r):x,y=self.xy(n,r);return math.sqrt((x-Bx)**2+(y-By)**2+(r[0]-B[0])**2)
  heap=[(h(a,A),0,a)];dist={a:0};parent={};vis=0
  while heap and vis<max_visits:
   _,c,k=heapq.heappop(heap)
   if c!=dist[k]:continue
   vis+=1
   if k==b:
    path=[k]
    while k in parent:k=parent[k];path.append(k)
    return path[::-1],c,vis
   r=self.node(*k,base=base);x,y=self.xy(k,r)
   for n,s in self.links(k,r,base):
    X,Y=self.xy(n,s);g=c+math.sqrt((x-X)**2+(y-Y)**2+(r[0]-s[0])**2)
    if g<dist.get(n,math.inf):dist[n]=g;parent[n]=k;heapq.heappush(heap,(g+h(n,s),g,n))
  return None,0,vis
 def verify(self):
  cnt=collections.Counter()
  for k,tile in self.overlay.items():
   for c,rows in tile.items():
    i,j=(k-1)//self.ny*N+c//N,(k-1)%self.ny*N+c%N
    for l,r in rows.items():
     cnt['nodes']+=1
     if r[1]&6:continue
     expected=r[2].bit_count()+len(r[3])
     actual=sum(1 for _ in self.links((i,j,l),r))
     cnt['declared']+=expected;cnt['admitted']+=actual;cnt['rejected']+=expected-actual;cnt['advisory']+=r[6].bit_count()+len(r[7])
  return dict(cnt)

if __name__=='__main__':
 import sys
 if len(sys.argv)<3:raise SystemExit('usage: verify.py RAW_OUTPUT BASE_NQT [0 1]')
 RAW=Path(sys.argv[1]);BASE=Path(sys.argv[2])
 for w in map(int,sys.argv[3:] or [0,1]):
  result=Graph(w).verify();print(w,result,flush=True);assert result['rejected']==0
