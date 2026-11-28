"use strict";
// Two-sided hand-ins are separate destinations. Cross-build sightings may corroborate
// the exact dry standing place witnessed in a quest-taking window; never infer a spawn.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,addon='NQT',lock=p.join(__dirname,'nqtdb-stationary-handin-source-lock.json')]=process.argv.slice(2);
const pinned=JSON.parse(fs.readFileSync(lock,'utf8').replace(/^\uFEFF/,''));
const source=fs.readFileSync(p.join(addon,'ForeverTownPins.lua'),'utf8').replace(/\r\n/g,'\n').split('AT.ObservedQuestTurnIns={')[1].split('\n}',1)[0];
const dbFile=p.join(addon,'NQTDB.lua'),bytes=fs.readFileSync(dbFile,'utf8'),db=bytes.replace(/\r\n/g,'\n'),legacy=new Set([...db.split('db.StationaryHandInApproaches={')[1].split('\n}',1)[0].matchAll(/^\s*\[(\d+)\]=/gm)].map(r=>r[1]));
const W=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)])),titles=new Map,table=new Map,profiles=new Map,reject=new Set;
for(const r of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').matchAll(/^ \[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:[^"\\]|\\.)*"),/gm))titles.set(r[1],JSON.parse(r[2]));
for(const q of source.matchAll(/^ \[(\d+)\]=\{\n([\s\S]*?)\n \},/gm)){
 if(!titles.has(q[1])||legacy.has(q[1]))continue;
 const entries=q[2].split('\n'),sides=new Map;
 for(const line of entries){const r=line.match(/^\s*\{(\d+),([\d.]+),([\d.]+),1,(\d+),([12]),("(?:[^"\\]|\\.)*")\},?(?:\s*--.*)?\s*$/);
  if(!r||sides.has(+r[5])||!JSON.parse(r[6])){sides.clear();break}
  sides.set(+r[5],{map:+r[1],u:+r[2],v:+r[3],id:+r[4],name:JSON.parse(r[6]),side:+r[5],hits:[]});
 }if(sides.size)table.set(q[1],sides)
}
if(table.size<800||!table.get('91899')||table.get('91899').size!==2)throw Error('source table parse');
const sideOf={Alliance:1,Horde:2};const valid=z=>z&&Number.isFinite(z.worldX)&&Number.isFinite(z.worldY)&&W.has(z.instance)&&Number.isInteger(z.uiMap)&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1;
const dist=(a,b)=>a.instance===b.instance&&a.uiMap===b.uiMap?Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY):Infinity;
for(const fn of Object.keys(pinned).sort()){
 const raw=fs.readFileSync(p.join(obs,fn),'utf8').replace(/\r\n/g,'\n');if(h.createHash('sha256').update(raw).digest('hex')!==pinned[fn])throw Error('source lock '+fn);
 const data=JSON.parse(raw),m=data.meta;if(m.dataset!=='npcs'||m.product!=='wowf'||m.schemaVersion!==1||m.license!=='CC BY 4.0'||fn!==m.clientBuild+'-npcs.json')throw Error('source metadata '+fn);
 for(const [kind,dict]of [[1,data.npcs],[2,data.objects]])for(const [id,n]of Object.entries(dict||{})){
  const ps=n.positions||[],side=sideOf[n.side];
  if(kind===1){if(!profiles.has(+id))profiles.set(+id,[]);profiles.get(+id).push({build:fn,side,name:n.name,ps})}
  for(const [q,t]of Object.entries(n.takes||{})){const s=table.get(q);if(!s)continue;
   const r=s.get(side);if(kind!==1||!r||r.id!==+id||r.name!==n.name||t.title!==titles.get(q)){reject.add(q);continue}
   if(ps.length)r.hits.push({build:fn,ps})
  }
 }
}
const output=[];
for(const [q,s]of table){
 if(reject.has(q))continue;
 for(const r of s.values()){
  if(!r.hits.length)continue;const obs=profiles.get(r.id)||[],all=obs.flatMap(o=>o.ps),hps=r.hits.flatMap(x=>x.ps);
  if(obs.some(v=>v.name&&v.name!==r.name||v.side&&v.side!==r.side)||new Set(obs.filter(v=>v.ps.length).map(v=>v.build)).size<2||all.some(z=>!valid(z)||z.uiMap!==r.map||all.some(v=>!valid(v)||dist(z,v)>12)))continue;
  const orig=hps.find(z=>Math.hypot(z.mapX-r.u,z.mapY-r.v)<.000071);if(!orig||locate(W,orig).status==='dryCell')continue;
  const candidates=[];for(const h of r.hits)for(const z of h.ps){
   if(locate(W,z).status!=='dryCell'||dist(orig,z)<.3||candidates.some(a=>a.mapX===z.mapX&&a.mapY===z.mapY))continue;
   // One accepted hand-in build alone is not cross-build evidence. Additionally demand another
   // actual sight within two yards, with the same numeric ID, same name/faction and map.
   if(r.hits.length<2&&!obs.some(o=>o.build!==h.build&&o.side===r.side&&o.name===r.name&&o.ps.some(v=>dist(v,z)<=2)))continue;
   candidates.push(z)
  }
  if(candidates.length)output.push([+q,r,candidates.slice(0,4)]);
 }
}
const key='faction hand-in approaches',begin='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
const lines=[begin,'-- Corroborated player interaction stands, not NPC spawn coordinates. Efficient Games Forever (CC BY 4.0):',
 '-- https://github.com/JIVESCORP/eg-link-output-wowf | https://creativecommons.org/licenses/by/4.0/','db.FactionHandInApproaches={'];
const by=new Map;for(const [q,r,ps]of output.sort((a,b)=>a[0]-b[0]||a[1].side-b[1].side)){
 if(!by.has(q))by.set(q,[]);by.get(q).push('['+r.side+']={'+[r.map,r.u,r.v,r.id,r.side,'{'+ps.map(z=>'{'+z.mapX+','+z.mapY+'}').join(',')+'}',JSON.stringify(r.name)].join(',')+'}')
}
for(const [q,a]of by)lines.push(' ['+q+']={'+a.join(',')+'},');
lines.push('}',end,'');const block=lines.join('\n'),i=db.indexOf(begin),j=db.indexOf(end);
if((i<0)!==(j<0)||i>=0&&(j<=i||db.indexOf(begin,i+1)!==-1||db.indexOf(end,j+1)!==-1))throw Error('markers');
const next=i<0?db.trimEnd()+'\n'+block:db.slice(0,i)+block+db.slice(j+end.length).replace(/^\n/,'');
const result=bytes.includes('\r\n')?next.replace(/\n/g,'\r\n'):next;if(bytes!==result)fs.writeFileSync(dbFile,result);
console.log({quests:by.size,branches:output.length,points:output.reduce((t,e)=>t+e[2].length,0),ids:[...by.keys()]});
