from pathlib import Path
import os,json,re
e=Path(__file__).resolve().parents[1];logs=e/'logs'
dev=Path(os.environ['NQT_ROUTE_DEV_LOGS'])
spec=[('completion','completion','CASE130','GREEN130',1,38),('corner-fresh','corner-fresh','CASE134','GREEN134',2,14),('forward-progress','forward-progress','CASE134','GREEN134',2,6),('corner-empty-physical-final','corner-empty-physical-final','CASE134','GREEN134',2,2),('corner-resize','corner-empty','CASE134','GREEN134',2,2),('threshold','threshold','CASE50','GREEN50',1,8),('camera-floor','camera-floor','CASE50','GREEN50',1,12),('geometry-final','geometry-final','CASE50','GREEN50',1,18),('owner-correct','owner','CASE130','GREEN130',1,6),('registration-correct','registration','CASE130','GREEN130',1,6),('performance-suspended','performance-suspended','CASE50','GREEN50',1,4)]
count=0
for name,ref,pre,out,i,n in spec:
 t=(logs/('target-'+name+'.log')).read_text(); base=(dev/('146-'+ref+'.log')).read_text()
 modes=list(dict.fromkeys(x.split()[i] for x in base.splitlines() if x.startswith(pre+' ')))
 if name=='corner-resize':modes=['corner-resize-reopen']
 assert len(modes)*2==n,(name,modes,n)
 expected={(mode,v) if i==1 else (v,mode) for mode in modes for v in ('stock','openmap-own')}
 matches=re.findall(re.escape(out)+r'\s+(\S+)\s+(\S+)',t)
 assert len(matches)==n and set(matches)==expected and not re.search(r'RED(?:130|134|50)\s',t),(name,matches,expected)
 count+=n;print('PASS exact targeted',name,n)
print('TOTAL EXACT TARGETED',count,'green 0 red')
