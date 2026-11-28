"use strict";
// Alternate observed standing positions, not NPC spawns. Never route to a patrol's arbitrary coordinate.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [src,addon='NQT',lock='tools/nqtdb-stationary-handin-source-lock.json',out=p.join(addon,'NQTDBStationaryHandInApproaches.lua')]=process.argv.slice(2);
const pinned=JSON.parse(fs.readFileSync(lock,'utf8').replace(/^\uFEFF/,''));
const data=fs.readFileSync(p.join(addon,'ForeverTownPins.lua'),'utf8').replace(/\r\n/g,'\n').split('AT.ObservedQuestTurnIns={')[1].split('\n}',1)[0];
const cur=new Map(),worlds=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)]));
for(const m of data.matchAll(/^ \[(\d+)\]=\{\n ([^\n]+)\n \},/gm)){
 const a=m[2].match(/^\s*\{(\d+),([\d.]+),([\d.]+),1,(\d+),([12]),("(?:[^"\\]|\\.)*")\},$/);
 if(a&&JSON.parse(a[6]))cur.set(m[1],{m:+a[1],u:+a[2],v:+a[3],id:+a[4],side:+a[5],name:JSON.parse(a[6])});
}
const names=new Map();
for(const m of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').matchAll(/^ \[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:[^"\\]|\\.)*"),/gm))names.set(m[1],JSON.parse(m[2]));
const profiles=new Map(),same=new Map(),bad=new Set();
const side={Alliance:1,Horde:2},good=v=>v&&Number.isFinite(v.worldX)&&Number.isFinite(v.worldY)&&v.mapX>0&&v.mapX<1&&v.mapY>0&&v.mapY<1&&[0,1,2991].includes(v.instance)&&Number.isInteger(v.uiMap);
for(const file of Object.keys(pinned).sort()){
 const raw=fs.readFileSync(p.join(src,file),'utf8').replace(/\r\n/g,'\n');
 if(h.createHash('sha256').update(raw).digest('hex')!==pinned[file])throw Error('source lock '+file);
 const d=JSON.parse(raw),b=d.meta.clientBuild;if(d.meta.schemaVersion!==1||d.meta.product!=='wowf'||d.meta.license!=='CC BY 4.0'||d.meta.dataset!=='npcs'||file!==b+'-npcs.json')throw Error('source '+file);
 for(const [kind,rs]of [[1,d.npcs],[2,d.objects]])for(const [id,r]of Object.entries(rs||{})){
  const ps=r.positions||[];
  if(kind===1){let a=profiles.get(+id)||[];profiles.set(+id,a);a.push(...ps)}
  for(const [q,t]of Object.entries(r.takes||{})){
   const z=cur.get(q);if(!z)continue;
   if(kind!==1||+id!==z.id||r.name&&r.name!==z.name||side[r.side]&&side[r.side]!==z.side||t.title!==names.get(q)){bad.add(q);continue}
   if(!r.name||side[r.side]!==z.side||!ps.length||ps.some(v=>!good(v)))continue;
   const a=same.get(q)||[];same.set(q,a);a.push({b,ps});
  }
 }
}
const packed=[],stats={};const inc=k=>stats[k]=(stats[k]||0)+1;
for(const [q,rows]of same){
 if(bad.has(q)||new Set(rows.map(r=>r.b)).size<2)continue;
 const s=cur.get(q),ps=rows.flatMap(r=>r.ps),all=profiles.get(s.id)||[];
 const orig=ps.find(a=>a.uiMap===s.m&&Math.hypot(a.mapX-s.u,a.mapY-s.v)<.000071);
 if(!orig||!good(orig))continue;
 // All observations of this NPC, not just those mentioning this particular quest, must be compact.
 if(all.some(v=>!good(v)||v.uiMap!==s.m||v.instance!==orig.instance||Math.hypot(v.worldX-orig.worldX,v.worldY-orig.worldY)>12))continue;
 if(all.some(v=>all.some(z=>Math.hypot(v.worldX-z.worldX,v.worldY-z.worldY)>12)))continue;
 if(locate(worlds,orig).status==='dryCell')continue;
 const pts=[];
 for(const z of ps){if(locate(worlds,z).status!=='dryCell'||Math.hypot(orig.worldX-z.worldX,orig.worldY-z.worldY)<1||pts.some(a=>a[0]===z.mapX&&a[1]===z.mapY))continue;pts.push([z.mapX,z.mapY]);if(pts.length===4)break}
 if(pts.length){packed.push([+q,s,pts]);inc('quests');stats.points=(stats.points||0)+pts.length}
}
if(cur.size<1000)throw Error('baseline parser failed '+cur.size);
const lines=['-- Alternate standing positions witnessed on hand-ins to the same stationary NPC.','-- Efficient Games Forever observations, CC BY 4.0: https://efficient.games','-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf | https://creativecommons.org/licenses/by/4.0/','-- See tools/nqtdb-stationary-handin-source-lock.json. These never replace a native destination.','local _,AT=...','if not AT.NQTDB then return end','AT.NQTDB.StationaryHandInApproaches={'];
for(const [q,s,pts]of packed.sort((a,b)=>a[0]-b[0]))lines.push(' ['+q+']={'+[s.m,s.u,s.v,s.id,s.side].join(',')+',{'+pts.map(v=>'{'+v.join(',')+'}').join(',')+'}},');
lines.push('}','');fs.writeFileSync(out,lines.join('\n'));console.log(stats,packed.map(r=>r[0]).join(','));

