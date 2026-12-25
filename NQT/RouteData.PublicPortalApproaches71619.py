#!/usr/bin/env python3
"""GPL-3.0-or-later; derive public-portal dry *vicinity* witnesses.
No access to WoW, no portal edges, no teleport action or timing
predictions. Inputs are exact previously published factual source exports.
See RouteData.Notice.md for provenance and limits.
"""
import argparse,csv,hashlib,json,math,re
from pathlib import Path
from zipfile import ZipFile
from functools import lru_cache

P=argparse.ArgumentParser()
P.add_argument('archive',type=Path)
P.add_argument('triggers',type=Path)
P.add_argument('actionsets',type=Path)
P.add_argument('historical',type=Path)
P.add_argument('maps',type=Path)
P.add_argument('assignments',type=Path)
P.add_argument('output',type=Path)
a=P.parse_args()
expected={
'archive':'078276f605beee63ee9c77718705245fec620e511ae8f4128da3b98024886c6f',
'triggers':'c42305d819d250a0003159458f458c17f0720ae1561194fdc1283d7e530f8a8e',
'actionsets':'c3e7eca0a39ba67b26f784524943e69bc0581f3c8ff1e6a4c88495609fc9cb6b',
'historical':'4504f652e13ac771d2a7ba87c7f7a3881e42bee8f3f84446f5a69c467cb3d76d',
'maps':'1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b',
'assignments':'79267e8be8034e47daab14350411b3acc0b1f64e86efc9d821a217497254ca0a'}
for k,v in expected.items():
 assert hashlib.sha256(getattr(a,k).read_bytes()).hexdigest()==v,k
csvrows=lambda p:list(csv.DictReader(p.open()))
triggers={int(r['ID']):r for r in csvrows(a.triggers)}
actionsets={int(r['ID']):r for r in csvrows(a.actionsets)}
exits=json.loads(a.historical.read_text())['portals']
maps={int(r['ID']):r for r in csvrows(a.maps)}
assignments=csvrows(a.assignments)
for m in (1438,1457):
 assert maps[m]['Type']=='3' and maps[m]['ParentUiMapID']=='1414'
 assert len([r for r in assignments if int(r['UiMapID'])==m and r['MapID']=='1'])==1
regions={}
for m in (1438,1457):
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
 def trigger(id,action):
  r=triggers[id]
  assert r['ContinentID']=='1' and r['Radius']=='10' and r['ShapeType']=='0'
  assert all(r[k]=='0' for k in ('PhaseUseFlags','PhaseID','PhaseGroupID','Flags','ShapeID'))
  assert int(r['AreaTriggerActionSetID'])==action and actionsets[action]['Flags']=='8'
  return tuple(float(r[k]) for k in ('Pos_0','Pos_1','Pos_2','Radius'))
 def choose(id,other,action,mapid):
  # Historical reciprocally recorded exit is corroboration only. The
  # known current public trigger is the portal vicinity authority. Select
  # the nearest existing current dry source node to that exit, outside
  # the current trigger radius; do not invent a link into its footprint.
  ax,ay,az,radius=trigger(id,action)
  exit=exits[str(other)];assert exit['map']==1
  x,y,height=exit['x'],exit['y'],exit['z']
  assert radius<math.hypot(ax-x,ay-y)<25 and abs(az-height)<3
  low=indices(x-8,y-8);high=indices(x+8,y+8)
  minx,miny,maxx,maxy=regions[mapid];choices=[]
  for i in range(low[0],high[0]+1):
   for j in range(low[1],high[1]+1):
    n=dry(i,j)
    if not n:continue
    X,Y,h,comp,I,J=n
    delta=math.hypot(X-x,Y-y);dtrigger=math.hypot(X-ax,Y-ay)
    if delta<=8 and abs(h-height)<=3 and radius<dtrigger<=25 and abs(h-az)<=3 and minx<=X<=maxx and miny<=Y<=maxy:
     choices.append((delta,n,dtrigger))
  assert choices;choices.sort()
  best=choices[0]
  return {'id':id,'other':other,'map':mapid,'trigger':[ax,ay,az,radius],
          'historicalReciprocalExit':exit,'sourceCell':best[1],'distanceToHistoricalExit':best[0],
          'distanceToCurrentTrigger':best[2]}
 lower=choose(542,527,18537,1438);upper=choose(527,542,18536,1457)
 assert lower['sourceCell'][3]==16487 and upper['sourceCell'][3]==16527
 print(json.dumps({'portal':'darnassus-ruttheran','lower':lower,'upper':upper},sort_keys=True))

lines=['-- SPDX-License-Identifier: GPL-3.0-or-later',
'-- Exact supported 71619 public portal dry VICINITIES, not teleport endpoints.',
'-- See RouteData.Notice.md; no transfer geometry, timing or automated action.',
'local _,AT=...',
'AT.NQTPublicPortalApproaches={build=71619,world=1,side="Alliance",pairs={',
' {id="darnassus-ruttheran",name="Darnassus-Rut\'theran portal",']
for direction,record,name in [('lower',lower,"Rut'theran portal (dry approach)"),('upper',upper,"Darnassus portal (dry approach)")]:
 X,Y,h,comp,i,j=record['sourceCell'];ax,ay,az,radius=record['trigger']
 lines.append(f'  {direction}={{map={record["map"]},wx={X:.12f},wy={Y:.12f},z={h},layer=0,i={i},j={j},component={comp},name="{name}",triggerID={record["id"]},triggerWX={ax:.12f},triggerWY={ay:.12f},triggerZ={az:.12f},triggerRadius={radius:g}}},')
lines.extend([' },','}}'])
a.output.write_text('\n'.join(lines)+'\n',encoding='utf-8')
print('output_sha256',hashlib.sha256(a.output.read_bytes()).hexdigest())
