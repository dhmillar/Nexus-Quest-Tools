"use strict";
// Rescue existing exact collection objectives whose shipped approaches all land on excluded terrain.
// Never use arbitrary bag gains: require physical player/event AND a matching loot source at that point.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,loot,books,sight,addon='NQT']=process.argv.slice(2),locks=Object.assign({},...['historical','loot','extended','creature'].map(x=>JSON.parse(fs.readFileSync(p.join(__dirname,'nqtdb-'+x+'-walk-source-lock.json'),'utf8'))));
function get(dir,file,tag){const bytes=fs.readFileSync(p.join(dir,file),'utf8').replace(/\r\n/g,'\n');if(h.createHash('sha256').update(bytes).digest('hex')!==locks[file])throw Error('source lock '+file);const d=JSON.parse(bytes),m=d.meta;if(m.clientBuild!==file.split('-')[0]||m.dataset!==tag||m.product!=='wowf'||m.schemaVersion!==1||m.license!=='CC BY 4.0'||tag==='quests'&&m.locale!=='enUS')throw Error('source metadata '+file);return d}
const C=new Map,W=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)])),D=new Map,idx=new Map;
for(const r of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').matchAll(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:[^"\\]|\\.)*"),\{(.*)\}\},/gm))C.set(r[1],{title:JSON.parse(r[2]),os:[...r[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g)].map(m=>m.slice(1).map(Number))});
const f=p.join(addon,'NQTDB.lua'),bytes=fs.readFileSync(f,'utf8'),db=bytes.replace(/\r\n/g,'\n'),body=db.split('db.ObjectiveSpots={')[1].split('\n}',1)[0];
const priorRecovery=db.split("-- BEGIN NQTDB dry objective sample recovery (generated)")[1]?.split("-- END NQTDB dry objective sample recovery")[0];if(!priorRecovery)throw Error("apply dry objective sample recovery before this builder");
const already=new Set([...priorRecovery.matchAll(/^\s*\{(\d+),(\d+),"/gm)].map(r=>r[1]+":"+r[2]));
const point=(m,u,v)=>[m,Number(u).toFixed(4),Number(v).toFixed(4)].join(':'),valid=z=>z&&W.has(z.instance)&&Number.isFinite(z.worldX)&&Number.isFinite(z.worldY)&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1;
const distance=(a,b)=>a.uiMap===b.uiMap&&a.instance===b.instance?Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY):Infinity;
for(const qm of body.matchAll(/^\s*\[(\d+)\]=\{(.*)/gm))for(const r of qm[2].matchAll(/\[(\d+)\]=\{"item",(\d+),(\d+),\{((?:\{\d+,[\d.]+,[\d.]+\},?)+)\}\}/g)){
 const [q,i,t,n]=[qm[1],+r[1],+r[2],+r[3]],c=C.get(q);if(already.has(q+":"+i)||!c||c.os[i-1]?.join()!=[2,t,n].join()||c.os.filter(v=>v[0]===2&&v[2]===n).length!==1)continue;
 const base=[...r[4].matchAll(/\{(\d+),([\d.]+),([\d.]+)\}/g)].map(x=>x.slice(1).map(Number)),o={i,q,t,n,base,profile:new Map,seen:new Map,sites:[],observedSource:new Map};
 D.set(q+':'+i,o);const l=idx.get(t)||[];idx.set(t,l);l.push(o);
}
if(D.size<200)throw Error('failed to parse collection objectives');
const seq=Object.keys(locks).filter(f=>f.endsWith('-objectives.json')).sort().map(f=>f.split('-')[0]),have=Object.keys(locks).filter(f=>f.endsWith('-quests.enUS.json')).sort();
for(const fn of have){const b=fn.split('-')[0],data=get(b.endsWith('.71139')?loot:books,fn,'quests').quests;for(const v of D.values()){const qt=data[v.q];if(!qt?.objectives)continue;const e=qt.objectives[v.i-1],c=C.get(v.q);
 if(qt.title!==c.title||e?.type!=='item'||e.objectId!==v.t||e.storageIndex!==v.i-1||e.amount!==v.n||!Number.isSafeInteger(e.id)||e.id<=0||qt.objectives.filter(z=>z.type==='item'&&z.objectId===v.t).length!==1)v.block=true;
 else v.profile.set(b,e.id);}}
for(const b of seq){
 const O=get(obs,b+'-objectives.json','objectives').quests,L=get(loot,b+'-loot.json','loot');if(L.format!==3)throw Error('loot format');
 const G=get(sight,b+'-creatures.json','creatures').creatures;
 for(const [q,os]of Object.entries(O))for(const [i,r]of Object.entries(os)){const v=D.get(q+':'+i);if(!v||r.type!=='item'||r.required!==v.n)continue;for(const z of (r.positions||[]).filter(valid)){const k=point(z.uiMap,z.mapX,z.mapY),s=locate(W,z).status;if(v.seen.has(k)&&v.seen.get(k)!==s)v.block=true;v.seen.set(k,s);}}
 for(const [key,r]of Object.entries(L.sources||{})){const m=key.match(/^(npc):(\d+)\|quest(?:\|group)?$/)||key.match(/^(object):(\d+)\|spell:\d+(?:\|group)?$/);if(!m||!r.sources||!r.windows)continue;
  for(const [it,lootItem]of Object.entries(r.items||{})){const list=idx.get(+it);if(!list||lootItem.quest!==true||!(lootItem.drops>0)||lootItem.shared)continue;
   for(const v of list){const quest=r.quests?.[v.q],credit=quest?.items?.[it];if(m[1]==='npc'&&(!(credit?.drops>0)||credit.shared||!quest?.sources||!quest?.windows))continue;
    const source=m[1]+':'+m[2],records=v.observedSource.get(source)||new Set;v.observedSource.set(source,records);records.add(b);
    const o=O[v.q]?.[v.i];if(o?.type!=='item'||o.required!==v.n||!(o.gains>0))continue;
    const ps=(r.positions||[]).filter(valid),creatures=(G[m[2]]?.positions||[]).filter(valid);
    for(const z of (o.positions||[]).filter(valid)){if(locate(W,z).status!=='dryCell')continue;const d=Math.min(...ps.map(k=>distance(k,z)));
     if(d>3)continue;
     const allWindows=m[1]==='object'?lootItem.drops===r.windows:credit.drops===quest.windows;
     const exactCorpse=m[1]==='npc'&&d<=.35&&creatures.some(k=>distance(k,z)<=8);
     if(allWindows||exactCorpse)v.sites.push({z,b,source});
    }
   }
  }
 }
}
const rows=[];for(const v of D.values()){
 if(v.block||v.profile.size<2||new Set(v.profile.values()).size!==1||v.base.some(z=>!v.seen.has(point(...z))||v.seen.get(point(...z))==='dryCell'))continue;
 const out=[];for(const {z,b,source}of v.sites){
  if(v.observedSource.get(source).size<2)continue;
  if(!v.profile.has(b)&&!(v.profile.size>=3&&[...v.profile.keys()].some(f=>Math.abs(seq.indexOf(f)-seq.indexOf(b))===1)))continue;
  if(out.every(a=>distance(a,z)>8))out.push(z);if(out.length===4)break;
 }if(out.length)rows.push([v,out]);
}
const begin='-- BEGIN NQTDB dry loot fallback sites (generated)',end='-- END NQTDB dry loot fallback sites',lines=[begin,'-- Actual independently corroborated source/quest acquisition positions (Efficient Games Forever, CC BY 4.0).','-- https://github.com/JIVESCORP/eg-link-output-wowf | https://creativecommons.org/licenses/by/4.0/','do','local evidence={'];
for(const[v,ps]of rows.sort((a,b)=>+a[0].q- +b[0].q||a[0].i-b[0].i))lines.push(' {'+[v.q,v.i,v.t,v.n,'{'+v.base.map(p=>'{'+p.join(',')+'}').join(',')+'}','{'+ps.map(z=>'{'+[z.uiMap,z.mapX,z.mapY].join(',')+'}').join(',')+'}'].join(',')+'},');
lines.push('}','for _,a in ipairs(evidence) do',' local q=db.ObjectiveSpots[a[1]];local r=q and q[a[2]]',' if r and r[1]=="item" and r[2]==a[3] and r[3]==a[4] and #r[4]==#a[5] then','  local same=true;for i,p in ipairs(a[5]) do local old=r[4][i];if old[1]~=p[1] or old[2]~=p[2] or old[3]~=p[3] then same=false;break end end','  if same then for _,p in ipairs(a[6]) do r[4][#r[4]+1]=p end end',' end','end','end',end,'');const block=lines.join('\n'),i=db.indexOf(begin),j=db.indexOf(end);if((i<0)!==(j<0)||i>=0&&(j<=i||db.indexOf(begin,i+1)!==-1||db.indexOf(end,j+1)!==-1))throw Error('markers');
const next=i<0?db.trimEnd()+'\n'+block:db.slice(0,i)+block+db.slice(j+end.length).replace(/^\n/,'');const result=bytes.includes('\r\n')?next.replace(/\n/g,'\r\n'):next;if(bytes!==result)fs.writeFileSync(f,result);
console.log({count:rows.length,points:rows.reduce((n,x)=>n+x[1].length,0),ids:rows.map(x=>x[0].q)});
