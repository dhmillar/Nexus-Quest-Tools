#!/usr/bin/env python3
"""GPL-3.0-or-later; derive public-lift dry *vicinity* witnesses.
No access to WoW, no transport edges, no moving object geometry or timing
predictions. Inputs are exact previously published factual source exports.
See RouteData.Notice.md for provenance and limits.
"""
import argparse,csv,hashlib,json,math,re
from pathlib import Path
from zipfile import ZipFile
from functools import lru_cache

P=argparse.ArgumentParser()
P.add_argument('archive',type=Path)
P.add_argument('animation',type=Path)
P.add_argument('historical',type=Path)
P.add_argument('old_lips',type=Path)
P.add_argument('maps',type=Path)
P.add_argument('assignments',type=Path)
P.add_argument('output',type=Path)
a=P.parse_args()
expected={
'archive':'1a54cb89de57b139bbe69fc8584207a989fca12fbe605737f8c231a0f6bfa4eb',
'animation':'d734b9cc688c122e2e57cd0c890a3d0545034d48c8a377dfa4da0df50f5836eb',
'historical':'4504f652e13ac771d2a7ba87c7f7a3881e42bee8f3f84446f5a69c467cb3d76d',
'old_lips':'6fecca76e7059e82b4a5e88d6be73134bfc7a4c3843947709a5da2289850435f',
'maps':'1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b',
'assignments':'79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a'}
for k,v in expected.items():
 assert hashlib.sha256(getattr(a,k).read_bytes()).hexdigest()==v,k
csvrows=lambda p:list(csv.DictReader(p.open()))
animation=csvrows(a.animation);historical_lips=csvrows(a.old_lips);spawns=json.loads(a.historical.read_text())['spawns']
maps={int(r['ID']):r for r in csvrows(a.maps)}
assignments=csvrows(a.assignments)
for m in (1412,1456,1441):
 assert maps[m]['Type']=='3' and maps[m]['ParentUiMapID']=='1414'
 assert len([r for r in assignments if int(r['UiMapID'])==m and r['MapID']=='1'])==1
regions={}
for m in (1412,1456,1441):
 r=next(r for r in assignments if int(r['UiMapID'])==m and r['MapID']=='1')
 regions[m]=tuple(float(r['Region_'+str(i)]) for i in (0,1,3,4))
B64={x:i for i,x in enumerate(b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/')}
def val(s):return sum(B64[x]<<(6*(len(s)-i-1)) for i,x in enumerate(s))
N=67;T=1600/3
with ZipFile(a.archive) as z:
 head=z.read('NQT/CaveWorld1.lua')
 assert b'world=1,tx=-24,ty=-17,nx=56,ny=49,cells=67' in head
 metadata=(56,49,-24,-17);nx,ny,tx,ty=metadata
 def chunks(regex):
  result={}
  for name in z.namelist():
   if re.fullmatch(regex,name):
    for k,s in re.findall(rb'^t\[(\d+)\]="([A-Za-z0-9+/]+)"$',z.read(name),re.M):
     k=int(k);assert k not in result;result[k]=s
  return result
 base=chunks(r'NQT/NQTDBCurrent71542_1_tiles\d+\.lua')
 overlay=chunks(r'NQT/CaveWorld1_\d+\.lua')
 labels={}
 for name in sorted(z.namelist()):
  if not re.fullmatch(r'NQT/CaveWorldLayerComponentsData_\d+\.lua',name):continue
  text=z.read(name)
  parts=re.split(rb'^t=groups\[(\d+)\]\.([A-Za-z]+)\n',text,flags=re.M)
  for p in range(1,len(parts),3):
   if parts[p]!=b'1' or parts[p+1]!=b'tiles':continue
   for k,s in re.findall(rb'^t\[(\d+)\]="([A-Za-z0-9+/]+)"$',parts[p+2],re.M):
    k=int(k);assert k not in labels;labels[k]=s
 assert labels
 def indices(x,y):return math.floor((x/T-tx)*N),math.floor((y/T-ty)*N)
 def position(i,j):return (tx+(i+.5)/N)*T,(ty+(j+.5)/N)*T
 def key(i,j):return (i//N)*ny+j//N+1,(i%N)*N+j%N
 @lru_cache(maxsize=12)
 def decode_overlay(k):
  raw=overlay.get(k,b'');p=0;rows={}
  while p<len(raw):
   c,l,h,f,m,n=val(raw[p:p+3]),val(raw[p+3:p+4]),val(raw[p+4:p+6])-2048,val(raw[p+6:p+7]),val(raw[p+7:p+9]),val(raw[p+11:p+12])
   rows.setdefault(c,[]).append((l,h,f,m,n))
   p+=12+2*n+(2 if f&8 else 0)
  assert p==len(raw);return rows
 @lru_cache(maxsize=12)
 def decode_base(k):
  s=base.get(k,b'');p=c=h=0;out={}
  while p<len(s):
   A,B,C=(B64[x] for x in s[p:p+3]);p+=3
   if not A:c+=B*64+C;continue
   mask=(A-1)*64+B
   if C==63:
    q=val(s[p:p+3]);p+=3;h=q//2 if not q%2 else -(q+1)//2
   else:h+=C-31
   assert h%4==0
   out[c]=(0,h//2,0,mask,0);c+=1
  assert not s or c==N*N
  return out
 def label(k,c):
  s=labels.get(k,b'');start=0
  for p in range(0,len(s),5):
   n=val(s[p:p+2]);v=val(s[p+2:p+5])
   if start<=c<start+n:return v
   start+=n
  return 0
 def dry(i,j):
  if not (0<=i<nx*N and 0<=j<ny*N):return
  k,c=key(i,j);r=decode_overlay(k).get(c)
  if r is not None:
   if len(r)!=1:return
   l,h,f,m,n=r[0]
  else:
   row=decode_base(k).get(c)
   if row is None:return
   l,h,f,m,n=row
  if l!=0 or f!=0 or not (m or n):return
  component=label(k,c)
  if not component:return
  X,Y=position(i,j)
  return (X,Y,h,component,i,j)
 def choose(x,y,height,mapid):
  low=indices(x-45,y-45);high=indices(x+45,y+45)
  minx,miny,maxx,maxy=regions[mapid];choices=[]
  for i in range(low[0],high[0]+1):
   for j in range(low[1],high[1]+1):
    n=dry(i,j)
    if not n:continue
    X,Y,h,comp,I,J=n
    delta=math.hypot(X-x,Y-y)
    if delta<=45 and abs(h-height)<=5 and minx<=X<=maxx and miny<=Y<=maxy:
     choices.append((delta,n))
  assert choices
  choices.sort();return choices[0]
 pairs=[]
 for name,ident,tid in [('Thunder Bluff West Lift','thunder-bluff-west',4171),('Thunder Bluff North Lift','thunder-bluff-north',47296)]:
  source=spawns[str(tid)]
  assert len(source)==1 and source[0]['map']==1
  sp=source[0];track=[r for r in animation if int(r['TransportID'])==tid]
  assert track and max(int(r['TimeIndex']) for r in track)==30000
  assert all(abs(float(r['Pos_0']))<.01 and abs(float(r['Pos_1']))<.01 for r in track)
  zs=[float(r['Pos_2'])+sp['z'] for r in track]
  lo,hi=min(zs),max(zs);assert 60<hi-lo<72
  # Independently corroborate the historical exact shaft identity. The
  # 71346 lip records are NOT imported or asserted current walk endpoints.
  lip=[r for r in historical_lips if r['map']=='1' and r['build']=='1.60.1.71346'
       and abs(float(r['x'])-sp['x'])<=.01 and abs(float(r['y'])-sp['y'])<=.01]
  assert len(lip)==2 and abs(min(float(r['z']) for r in lip)-lo)<=.01 and abs(max(float(r['z']) for r in lip)-hi)<=.01
  assert all(math.hypot(float(r['lip_x'])-sp['x'],float(r['lip_y'])-sp['y'])<8 and abs(float(r['lip_z'])-float(r['z']))<2 for r in lip)
  lower=choose(sp['x'],sp['y'],lo,1412);upper=choose(sp['x'],sp['y'],hi,1456)
  assert lower[1][3]==471 and upper[1][3]==7649
  # Preserve physical chart/type, graph cell, signed floor. The adjacent
  # static source graph cannot prove the last connector onto the moving car.
  pairs.append((name,ident,tid,1412,1456,lower,upper))
  print(json.dumps({'lift':ident,'transportAnimation':tid,'historical':sp,'animationAbsoluteZ':[lo,hi],
                    'lower':lower,'upper':upper},sort_keys=True))

 # Two independent Freewind shafts in Thousand Needles, not Great Lift.
 # The same animation IDs have two historical placements each: name and
 # exact shaft XY, not object ID alone, distinguish the two locations.
 for name,ident,tid,guid,expectedxy in [
    ('Freewind Post West Lift','freewind-post-west',11898,16875,(-5399.19,-2504.62)),
    ('Freewind Post East Lift','freewind-post-east',11899,16877,(-5382.5,-2489.42))]:
  sources=spawns[str(tid)];assert len(sources)==2
  sp=next(r for r in sources if r['guid']==guid);assert sp['map']==1 and (sp['x'],sp['y'])==expectedxy
  track=[r for r in animation if int(r['TransportID'])==tid]
  assert track and max(int(r['TimeIndex']) for r in track)==30000
  assert all(abs(float(r['Pos_0']))<.01 and abs(float(r['Pos_1']))<.01 for r in track)
  zs=[float(r['Pos_2'])+sp['z'] for r in track];lo,hi=min(zs),max(zs);assert 129<hi-lo<130
  lip=[r for r in historical_lips if r['map']=='1' and r['build']=='1.60.1.71346'
       and abs(float(r['x'])-sp['x'])<=.01 and abs(float(r['y'])-sp['y'])<=.01]
  assert len(lip)==2 and abs(min(float(r['z']) for r in lip)-lo)<=.01 and abs(max(float(r['z']) for r in lip)-hi)<=.01
  assert all(math.hypot(float(r['lip_x'])-sp['x'],float(r['lip_y'])-sp['y'])<8 and abs(float(r['lip_z'])-float(r['z']))<2 for r in lip)
  lower=choose(sp['x'],sp['y'],lo,1441);upper=choose(sp['x'],sp['y'],hi,1441)
  assert lower[1][3]==471 and upper[1][3]==4154
  pairs.append((name,ident,tid,1441,1441,lower,upper))
  print(json.dumps({'lift':ident,'transportAnimation':tid,'historical':sp,'animationAbsoluteZ':[lo,hi],
                    'lower':lower,'upper':upper},sort_keys=True))

lines=['-- SPDX-License-Identifier: GPL-3.0-or-later',
'-- Exact supported 71619 public lift dry VICINITIES, not car landings.',
'-- See RouteData.Notice.md; no transfer geometry, timing or automated action.',
'local _,AT=...',
'AT.NQTPublicLiftApproaches={build=71619,world=1,side="Horde",pairs={']
for name,ident,tid,maplo,maphi,lo,hi in pairs:
 lines.append(' {id="'+ident+'",name="'+name+'",'+('sameChart=true,' if maplo==maphi else ''))
 for direction,mapid,(_,n) in [('lower',maplo,lo),('upper',maphi,hi)]:
  X,Y,h,comp,i,j=n
  lines.append(f'  {direction}={{map={mapid},wx={X:.12f},wy={Y:.12f},z={h},layer=0,i={i},j={j},component={comp},name="{name} ({direction} dry approach)"}},')
 lines.append(' },')
lines.append('}}')
a.output.write_text('\n'.join(lines)+'\n',encoding='utf-8')
print('output_sha256',hashlib.sha256(a.output.read_bytes()).hexdigest())
