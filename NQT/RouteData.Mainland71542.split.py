from pathlib import Path
import re
out=Path('release-2158-new');out.mkdir(exist_ok=True)
modules=[]
def emit(name,s):
 p=out/name;p.write_bytes(s);assert p.stat().st_size<=440_000;modules.append(name)
for world in (0,1):
 raw=Path(f"World{world}.strict71542.lua").read_bytes()
 prefix,body=raw.split(b"tiles={\n",1)
 rows=re.findall(rb" \[(\d+)\]=\"([A-Za-z0-9+/]+)\",\n",body)
 name=f"NQTDBCurrent71542_{world}_00.lua"
 emit(name,prefix.replace(b"PRIVATE exact-build source-data candidate. No live coverage implied.",b"Exact-build source terrain; see RouteData.Notice.md.")+b"tiles={},components={} }\n")
 for label,source in [('tiles',raw),('components',Path(f'World{world}.components71542.lua').read_bytes())]:
  rows=re.findall(rb" \[(\d+)\]=\"([A-Za-z0-9+/]+)\",\n",source);assert len(rows)==(736 if world==0 else 979)
  heading=f'-- SPDX-License-Identifier: GPL-3.0-or-later\nlocal _,AT=...\nlocal t=AT.NQTDB.Current71542Worlds[{world}].{label}\n'.encode()
  lines=[];size=len(heading);part=1
  for idx,packed in rows:
   line=b"t["+idx+b']=\"'+packed+b'\"\n'
   if size+len(line)>420000:
    emit(f"NQTDBCurrent71542_{world}_{label}{part:02}.lua",heading+b"".join(lines));part+=1;lines=[];size=len(heading)
   lines.append(line);size+=len(line)
  if lines:emit(f"NQTDBCurrent71542_{world}_{label}{part:02}.lua",heading+b"".join(lines))
Path("mainland-toc.txt").write_text("\n".join(modules)+"\n")
print(len(modules),sum((out/n).stat().st_size for n in modules))
