"""Offline audit helper. Emits a temporary candidate index, never game coordinates for release."""
import gzip,hashlib,pathlib,json,re,sys
src=pathlib.Path(sys.argv[1]);assert hashlib.sha256(src.read_bytes()).hexdigest()=="4f92db520868ab4e566726f68b5b2e380ae781209beaf22237b4f7f04600d0c0"
out={}
with gzip.open(src,'rt',encoding='utf8') as fp:
    cols=[];schema=False;found=False
    for l in fp:
        if l.startswith("CREATE TABLE `creature` "): schema=True;continue
        if schema:
            m=re.match(r"\s*`([^`]+)`",l)
            if m: cols.append(m[1])
            if l.startswith(")"):schema=False
        if l.startswith("INSERT INTO `creature` VALUES "):
            assert cols[:5]==['guid','id','map','spawnMask','position_x'] and cols[-2:]==['spawndist','MovementType'],cols
            found=True
            for m in re.finditer(r"\(([-\d.e+,]+)\)",l,re.I):
                v=list(map(float,m[1].split(','))); assert len(v)==len(cols)
                npc,world=int(v[1]),int(v[2])
                if not npc or world not in (0,1) or int(v[3])!=1 or v[-1] not in (0,1) or v[-2]>6:continue
                out.setdefault(npc,[]).append([world,v[4],v[5],v[6],v[-2]])
        elif found and l.startswith("UNLOCK TABLES"):break
assert len(out)>500
pathlib.Path(sys.argv[2]).write_text(json.dumps(out,separators=(',',':')),encoding='utf8');print(len(out),sum(map(len,out.values())))
