#!/usr/bin/env python3
"""SPDX-License-Identifier: GPL-3.0-or-later
Deterministic connector-sized inert data chunks for the sealed packed
exact-layer module. All strings are copied byte-for-byte. Only the data
assembly prefix changes; the exact reader and shared guard tail is identical.
A missing/wrong/duplicate chunk disables optional exact proof, retaining the
previous coarse module. No extra full graph scans or runtime decoding.
Usage: ...split.py <monolithic-packed.lua> <output-directory>
"""
from pathlib import Path
import hashlib,re,sys,json
src=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
raw=src.read_bytes();SHA='0b0fc537ebcd3434347d23bc7e22b0ba66f3d812bb105aa9b52efb9b9cb76c0a'
assert hashlib.sha256(raw).hexdigest()==SHA
data,tail=raw.split(b'-- Exact table identity and byte receipts captured at initialization.',1)
tail=b'-- Exact table identity and byte receipts captured at initialization.'+tail
stage='NQTCaveExactLayerDataStage'
version=SHA[:24]
LIMIT=450000
metadata=[];records=[]
for w in(0,1):
 m=re.search(rb'^ \['+str(w).encode()+rb'\]=\{nx=(\d+),ny=(\d+),tx=(-?\d+),ty=(-?\d+),(.*?)^ \}\},$',data,re.M|re.S);assert m
 meta=[int(v)for v in m.groups()[:4]];metadata.append(meta)
 block=m[5]+b'\n }'
 for section in ('tiles','bins','extraKeys','extraLabels','extraBins'):
  text=re.search(rb'\b'+section.encode()+rb'=\{\n(.*?)\n \}',block,re.S);assert text,(w,section)
  for k,s in re.findall(rb'^ \[(\d+)\]="([A-Za-z0-9+/]+)",$',text[1],re.M):
   records.append((w,section,int(k),s))
keys=[(w,section,k)for w,section,k,s in records];assert len(keys)==len(set(keys))
header=('-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Inert staged exact-layer source groups.\nlocal _,AT=...\nAT.'+stage+'={version="'+version+'",loaded={},nextChunk=1,groups={\n').encode()
for w,(nx,ny,tx,ty)in enumerate(metadata):
 header+=f' [{w}]={{nx={nx},ny={ny},tx={tx},ty={ty},tiles={{}},bins={{}},extraKeys={{}},extraLabels={{}},extraBins={{}}}},\n'.encode()
header+=b'}}\n';(out/'CaveWorldLayerComponentsData.lua').write_bytes(header)
chunk_records=[];body=bytearray();last=None;tokens=[];paths=['CaveWorldLayerComponentsData.lua']
def flush():
 global body,last,chunk_records
 if not body:return
 n=len(tokens)+1;token=hashlib.sha256(body).hexdigest()
 prefix=f'''-- SPDX-License-Identifier: GPL-3.0-or-later
-- Exact-layer inert source chunk {n:02d}.
local _,AT=...
local S=AT.{stage}
if type(S)~="table" or S.version~="{version}" or S.invalid then return end
if type(S.loaded)~="table" or type(S.groups)~="table" then S.invalid=true;return end
if S.loaded[{n}]~=nil or S.nextChunk~={n} then S.invalid=true;return end
local groups=S.groups
for w=0,1 do
 local g=groups[w]
 if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" or type(g.extraKeys)~="table" or type(g.extraLabels)~="table" or type(g.extraBins)~="table" then S.invalid=true;return end
end
local t
'''.encode()
 suffix=f'S.loaded[{n}]="{token}"\nS.nextChunk={n+1}\n'.encode()
 result=prefix+body+suffix;assert len(result)<=LIMIT
 name=f'CaveWorldLayerComponentsData_{n:02d}.lua';(out/name).write_bytes(result)
 tokens.append(token);paths.append(name);chunk_records=[];body=bytearray();last=None
for w,section,k,s in records:
 tag=w,section
 new=(f't=groups[{w}].{section}\n'.encode()if tag!=last else b'')+f't[{k}]="'.encode()+s+b'"\n'
 if len(body)+len(new)>LIMIT-1100:
  flush()
  new=f't=groups[{w}].{section}\n'.encode()+f't[{k}]="'.encode()+s+b'"\n'
 body.extend(new);last=tag;chunk_records.append((w,section,k,s))
flush()
loader=('-- SPDX-License-Identifier: GPL-3.0-or-later\n-- Optional exact-layer proof only after all inert source chunks completed.\nlocal _,AT=...\nlocal S=AT.'+stage+'\nAT.'+stage+'=nil\nif type(S)~="table" or S.invalid or S.version~="'+version+'" then return end\nlocal receipts={\n').encode()
for token in tokens:loader+=f' "{token}",\n'.encode()
loader+=b'}\nif type(S.loaded)~="table" or S.nextChunk~=#receipts+1 then return end\nfor i=1,#receipts do if S.loaded[i]~=receipts[i] then return end end\nlocal groups=S.groups\nif type(groups)~="table" then return end\nfor w=0,1 do local g=groups[w];if type(g)~="table" or type(g.tiles)~="table" or type(g.bins)~="table" or type(g.extraKeys)~="table" or type(g.extraLabels)~="table" or type(g.extraBins)~="table" then return end end\nS=nil\n'+tail
name='CaveWorldLayerComponents.lua';(out/name).write_bytes(loader);paths.append(name)
# Independently reassemble every emitted key/string and check exact
# monolithic label table equality including world metadata and tail.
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
