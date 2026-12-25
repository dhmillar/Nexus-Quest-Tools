#!/usr/bin/env python3
"""SPDX-License-Identifier: GPL-3.0-or-later
Deterministic connector-sized inert data chunks for the sealed coarse
cell-connectivity module. All strings are copied byte-for-byte. Only the data
assembly prefix changes; the coarse reader and source-guard tail is identical.
A missing/wrong/duplicate chunk disables coarse proof; actual source route search remains available. No extra full graph scans or runtime decoding.
Usage: ...split.py <monolithic-packed.lua> <output-directory>
"""
from pathlib import Path
import hashlib,re,sys,json
src=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
raw=src.read_bytes();SHA='a10689328ae804bff7a4f24765d3fdfc0d5f966808f6f988a3f626e5ec01dd3b'
assert hashlib.sha256(raw).hexdigest()==SHA
data,tail=raw.split(b'-- Bound to the exact graph tables loaded alongside this data.',1)
tail=b'-- Bound to the exact graph tables loaded alongside this data.'+tail
stage='NQTCaveCoarseConnectivityStage'
version=SHA[:24]
LIMIT=450000
metadata=[];records=[]
for w in(0,1):
 m=re.search(rb'^ \['+str(w).encode()+rb'\]=\{nx=(\d+),ny=(\d+),tx=(-?\d+),ty=(-?\d+),(.*?)^ \}\},$',data,re.M|re.S);assert m
 meta=[int(v)for v in m.groups()[:4]];metadata.append(meta)
 block=m[5]+b'\n }'
 for section in ('tiles','bins'):
  text=re.search(rb'\b'+section.encode()+rb'=\{\n(.*?)\n \}',block,re.S);assert text,(w,section)
  for k,s in re.findall(rb'^ \[(\d+)\]="([A-Za-z0-9+/]+)",$',text[1],re.M):
   records.append((w,section,int(k),s))
keys=[(w,section,k)for w,section,k,s in records];assert len(keys)==len(set(keys))
header=('-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Inert staged conservative cell connectivity source groups.\nlocal _,AT=...\nAT.'+stage+'={version="'+version+'",loaded={},nextChunk=1,groups={\n').encode()
for w,(nx,ny,tx,ty)in enumerate(metadata):
 header+=f' [{w}]={{nx={nx},ny={ny},tx={tx},ty={ty},tiles={{}},bins={{}}}},\n'.encode()
header+=b'}}\n';(out/'CaveWorldComponentsData.lua').write_bytes(header)
chunk_records=[];body=bytearray();last=None;tokens=[];paths=['CaveWorldComponentsData.lua']
def flush():
 global body,last,chunk_records
 if not body:return
 n=len(tokens)+1;token=hashlib.sha256(body).hexdigest()
 prefix=f'''-- SPDX-License-Identifier: GPL-3.0-or-later
-- Coarse cell-connectivity inert source chunk {n:02d}.
local _,AT=...
local S=AT.{stage}
if type(S)~="table" or S.version~="{version}" or S.invalid then return end
if type(S.loaded)~="table" or type(S.groups)~="table" then S.invalid=true;return end
if S.loaded[{n}]~=nil or S.nextChunk~={n} then S.invalid=true;return end
local groups=S.groups
for w=0,1 do
 local g=groups[w]
 if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" then S.invalid=true;return end
end
local t
'''.encode()
 suffix=f'S.loaded[{n}]="{token}"\nS.nextChunk={n+1}\n'.encode()
 result=prefix+body+suffix;assert len(result)<=LIMIT
 name=f'CaveWorldComponentsData_{n:02d}.lua';(out/name).write_bytes(result)
 tokens.append(token);paths.append(name);chunk_records=[];body=bytearray();last=None
for w,section,k,s in records:
 tag=w,section
 new=(f't=groups[{w}].{section}\n'.encode()if tag!=last else b'')+f't[{k}]="'.encode()+s+b'"\n'
 if len(body)+len(new)>LIMIT-1100:
  flush()
  new=f't=groups[{w}].{section}\n'.encode()+f't[{k}]="'.encode()+s+b'"\n'
 body.extend(new);last=tag;chunk_records.append((w,section,k,s))
flush()
loader=('-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Coarse connectivity proof only after all inert source chunks completed.\nlocal _,AT=...\nlocal S=AT.'+stage+'\nAT.'+stage+'=nil\nif type(S)~="table" or S.invalid or S.version~="'+version+'" then return end\nlocal receipts={\n').encode()
for token in tokens:loader+=f' "{token}",\n'.encode()
loader+=b'}\nif type(S.loaded)~="table" or S.nextChunk~=#receipts+1 then return end\nfor i=1,#receipts do if S.loaded[i]~=receipts[i] then return end end\nlocal groups=S.groups\nif type(groups)~="table" then return end\nfor w=0,1 do local g=groups[w];if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" then return end end\nS=nil\n'+tail
name='CaveWorldComponents.lua';(out/name).write_bytes(loader);paths.append(name)
# Independently reassemble every emitted key/string and check exact
# monolithic coarse label table equality including world metadata and tail.
emitted={}
for name in paths[1:-1]:
 text=(out/name).read_bytes();world=section=None
 for line in text.splitlines():
  m=re.fullmatch(rb't=groups\[(\d+)\]\.([A-Za-z]+)',line)
  if m:world=int(m[1]);section=m[2].decode();continue
  m=re.fullmatch(rb't\[(\d+)\]="([A-Za-z0-9+/]+)"',line)
  if m:
   key=(world,section,int(m[1]));assert key not in emitted;emitted[key]=m[2]
 assert len(text)<=LIMIT
assert emitted=={(w,section,k):s for w,section,k,s in records}
assert loader.endswith(tail)
receipt={'monolithic_sha256':SHA,'tail_sha256':hashlib.sha256(tail).hexdigest(),'stage_version':version,'data_records':len(records),'chunk_count':len(tokens),'paths_order':paths,'files':{n:{'sha256':hashlib.sha256((out/n).read_bytes()).hexdigest(),'bytes':(out/n).stat().st_size}for n in paths}}
(out/'split-manifest.json').write_text(json.dumps(receipt,indent=2)+'\n')
print("SPLIT",len(records),"data strings",len(tokens),"chunks",max((out/n).stat().st_size for n in paths),"max bytes","total",sum((out/n).stat().st_size for n in paths),flush=True)
