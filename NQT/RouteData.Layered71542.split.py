from pathlib import Path
import re,sys,hashlib
A='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';D={x:i for i,x in enumerate(A)}
def num(s):
 r=0
 for x in s:r=r*64+D[x]
 return r
def u(v,n):
 assert 0<=v<64**n
 return ''.join(A[(v>>i)&63] for i in range(6*(n-1),-1,-6))
if len(sys.argv)<3:raise SystemExit('usage: split.py RAW_OUTPUT NQT_DEST [0 1]')
root=Path(sys.argv[1]);dest=Path(sys.argv[2]);dest.mkdir(exist_ok=True)
for w in map(int,sys.argv[3:] or [0,1]):
 p=root/f'CaveWorld{w}.lua';src=p.read_text();head=src[:src.index('tiles={')+len('tiles={')]
 # Split into ~256KB source files, one tile indivisible. The original
 # graph data stays exactly byte-for-byte, and sparse per-cell group
 # indexes cost less than 1% extra. No runtime tile-wide decode.
 chunks=[];out=[];count=0;indices=[]
 for hit in re.finditer(r'^ \[(\d+)\]="([^"]*)"',src,re.M):
  k=int(hit[1]);s=hit[2];a=[];i=0
  while i<len(s):
   c=num(s[i:i+3]);f=num(s[i+6]);n=num(s[i+11]);a.append((c,i))
   i+=12+2*n+2*bool(f&8)
  assert i==len(s)
  j=0;idx=[]
  for group in range((67*67+31)//32):
   while j<len(a) and a[j][0]<group*32:j+=1
   idx.append(u(a[j][1]+1,4) if j<len(a) else 'AAAA')
  indices.append((k,''.join(idx)))
  entry=f't[{k}]="{s}"\n'
  if count+len(entry)>256000 and out:chunks.append(out);out=[];count=0
  out.append(entry);count+=len(entry)
 if out:chunks.append(out)
 p0=dest/f'CaveWorld{w}.lua';p0.write_text(head+'},index={\n'+''.join(f' [{k}]="{s}",\n' for k,s in indices)+' }}\n')
 for i,c in enumerate(chunks):
  (dest/f'CaveWorld{w}_{i:02}.lua').write_text('-- SPDX-License-Identifier: GPL-3.0-or-later\nlocal _,AT=...\nlocal t=AT.NQTCaveWorlds['+str(w)+'].tiles\n'+''.join(c))
 print(w,len(chunks),len(indices),sum(len(s) for _,s in indices),flush=True)
