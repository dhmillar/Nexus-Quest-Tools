"use strict";
// These observations only check a live, readable unit sighting. They never supply a destination.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto');
const [src,addon='NQT',out='NQTDBLiveFinisherChecks.lua']=process.argv.slice(2);
const locks=JSON.parse(fs.readFileSync('tools/nqtdb-stationary-handin-source-lock.json','utf8'));
const T=fs.readFileSync(p.join(addon,'ForeverTownPins.lua'),'utf8').replace(/\r\n/g,'\n').split('AT.ObservedQuestTurnIns={')[1].split('\n}',1)[0];
const names=new Map();
for(const m of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').matchAll(/^ \[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:[^"\\]|\\.)*"),/gm))names.set(m[1],JSON.parse(m[2]));
const qmap=new Map();
for(const qm of T.matchAll(/^ \[(\d+)\]=\{\n([\s\S]*?)^ \},/gm)){
 const r=[...qm[2].matchAll(/\{(\d+),([\d.]+),([\d.]+),(\d+),(\d+),(\d+),("(?:[^"\\]|\\.)*")\},/g)].map(i=>[...i.slice(1,7).map(Number),JSON.parse(i[7])]);
 if(r.length<2||r.length>16)continue;
 const a=r[0];if(a[3]!==1||!a[6]||r.some(v=>[0,3,4,5,6].some(k=>v[k]!==a[k])))continue;
 qmap.set(qm[1],{a,r,candidates:[],base:new Map(),bad:false});
}
for(const file of Object.keys(locks).sort()){
 const text=fs.readFileSync(p.join(src,file),'utf8').replace(/\r\n/g,'\n');if(h.createHash('sha256').update(text).digest('hex')!==locks[file])throw Error('source lock '+file);
 const x=JSON.parse(text);if(x.meta.product!=='wowf'||x.meta.license!=='CC BY 4.0'||x.meta.dataset!=='npcs'||file!==x.meta.clientBuild+'-npcs.json')throw Error('source');
 for(const [kind,rows] of [[1,x.npcs],[2,x.objects]])for(const [id,v]of Object.entries(rows||{}))for(const [q,e]of Object.entries(v.takes||{})){
  const s=qmap.get(q);if(!s)continue;const a=s.a,side={Alliance:1,Horde:2}[v.side]||0;
  if(kind!==1||+id!==a[4]||v.name&&v.name!==a[6]||a[5]&&side&&side!==a[5]||names.get(q)!==e.title){s.bad=true;continue}
  if(a[6]!==v.name)continue;
  for(const z of v.positions||[]){
   if(z.uiMap!==a[0]||![0,1,2991].includes(z.instance)||!Number.isFinite(z.worldX)||!Number.isFinite(z.worldY)||!(z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1))continue;
   if(s.r.some(r=>Math.hypot(z.mapX-r[1],z.mapY-r[2])<.000075))s.base.set(z.instance+':'+z.worldX+':'+z.worldY,z);
   s.candidates.push(z);
  }
 }
}
const rows=[];
for(const [q,s]of qmap){if(s.bad||s.base.size<s.r.length)continue;const keep=[],all=[...s.base.values()];
 if(s.candidates.some(z=>all.some(b=>z.instance!==b.instance)))continue;
 for(const z of s.candidates){
  if(all.some(b=>Math.hypot(z.worldX-b.worldX,z.worldY-b.worldY)<88)||keep.some(b=>Math.hypot(z.worldX-b.worldX,z.worldY-b.worldY)<55))continue;
  keep.push(z);if(keep.length===8)break;
 }
 if(keep.length)rows.push([+q,s.a,keep]);
}
const lines=['-- Additional witnessed finisher sightings, exclusively for validating a current live unit position.','-- Never use these positions as a static route destination. Efficient Games Forever, CC BY 4.0.','-- https://efficient.games | https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf | https://creativecommons.org/licenses/by/4.0/','local _,AT=...','local db=AT.NQTDB','if not db then return end','db.LiveFinisherSightChecks={'];
for(const[q,a,ps]of rows)lines.push(' ['+q+']={'+[a[0],a[4],a[5]].join(',')+',{'+ps.map(z=>'{'+[z.mapX,z.mapY].join(',')+'}').join(',')+'}},');
lines.push('}','');const result=lines.join('\n');
if(out==='--bundle'){
 const file=p.join(addon,'NQTDB.lua'),old=fs.readFileSync(file,'utf8'),base=old.replace(/\r\n/g,'\n'),key='mobile finisher sight checks',begin='-- BEGIN NQTDB '+key+' (generated)',end='-- END NQTDB '+key;
 const i=base.indexOf(begin),j=base.indexOf(end);if((i<0)!==(j<0)||i>=0&&(j<=i||base.indexOf(begin,i+1)!==-1||base.indexOf(end,j+1)!==-1))throw Error('invalid block');
 const block=begin+'\n'+lines.slice(0,3).join('\n')+'\n'+result.slice(result.indexOf('db.LiveFinisherSightChecks={'))+end+'\n';
 const t=i<0?base.trimEnd()+'\n'+block:base.slice(0,i)+block+base.slice(j+end.length).replace(/^\n/,'');const x=old.includes('\r\n')?t.replace(/\n/g,'\r\n'):t;if(x!==old)fs.writeFileSync(file,x);
}else fs.writeFileSync(out,result);
console.log(rows.length+' quests with additional finite identity-check anchors; '+rows.reduce((n,x)=>n+x[2].length,0)+' disambiguation positions (not targets)');

