"use strict";
// Exact, dated witnesses for historical monster objective approaches. These are not NPC spawn coordinates.
const fs=require('node:fs'),p=require('node:path'),crypto=require('node:crypto');
const [obs,old,current,addon='NQT',out=p.join(addon,'NQTDBHistoricWalkSpots.lua'),locks='tools/nqtdb-historical-walk-source-lock.json']=process.argv.slice(2);
if(!obs||!old||!current)throw Error('usage: OBS_DIR SIX_QUEST_CACHE_DIR CURRENT_QUEST_FILE [ADDON] [OUTPUT] [SOURCE_LOCK]');
const ext=process.env.NQT_EXTENDED_WALK_SOURCES==='1';
const pinned=Object.assign(JSON.parse(fs.readFileSync(locks,'utf8').replace(/^\uFEFF/,'')),ext?JSON.parse(fs.readFileSync('tools/nqtdb-extended-walk-source-lock.json','utf8')):{});
const G=ext?require('./audit-nqtdb-ground-coverage.cjs'):null,world=ext?new Map([0,1,2991].map(w=>[w,G.readWorld(w,addon)])):null;
function get(file,build,tag){
 const b=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n'),key=p.basename(file);
 if(crypto.createHash('sha256').update(b).digest('hex')!==pinned[key]) throw Error('source lock mismatch '+key);
 const j=JSON.parse(b),m=j.meta;
 if(m.clientBuild!==build||m.schemaVersion!==1||m.product!=='wowf'||m.dataset!==tag||m.license!=='CC BY 4.0'||tag==='quests'&&m.locale!=='enUS')throw Error('bad source '+key);
 return j.quests;
}
const id=n=>Number.isSafeInteger(n)&&n>0;
const cat=new Map();
for(const l of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').split(/\r?\n/)){
 const m=l.match(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),\{(.*)\}\},/);
 if(m)cat.set(m[1],{title:JSON.parse(m[2]),obj:[...m[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g)].map(m=>m.slice(1).map(Number))});
}
if(cat.size<5500)throw Error('catalogue parse failure');
const db=fs.readFileSync(p.join(addon,'NQTDB.lua'),'utf8').replace(/\r\n/g,'\n'),existing=new Set();
for(const k of ['ObjectiveSpots','ObjectPickupApproaches','TargetedItemApproaches','ExactDuplicateApproaches']){
 const s=db.split('db.'+k+'={')[1];if(!s)throw Error(k);
 for(const m of s.split('\n}',1)[0].matchAll(/^\s*\[(\d+)\]=\{(.*)/gm))for(const i of m[2].matchAll(/\[(\d+)\]=/g))existing.add(m[1]+':'+i[1]);
}
const builds=[...(ext?['70532','70790','70840']:[]),'70862','70888','70938','70959','71037','71091','71139'].map(v=>'1.60.1.'+v);
const pool=new Map(),conflicts=new Set();
for(const build of builds){
 const qs=get(build.endsWith('.71139')?current:p.join(old,build+'-quests.enUS.json'),build,'quests');
 const observed=get(p.join(obs,build+'-objectives.json'),build,'objectives');
 for(const [q,r] of Object.entries(qs)){
  const c=cat.get(q);if(!c||!r.objectives)continue;
  for(let i=1;i<=c.obj.length;i++){
   const k=q+':'+i;if(existing.has(k))continue;
   const [kind,target,count]=c.obj[i-1],a=r.objectives[i-1];
   if(kind!==1||!id(target)||!id(count))continue;
   if(r.title!==c.title||!a||a.type!=='monster'||!id(a.id)||a.objectId!==target||a.storageIndex!==i-1||a.amount!==count){conflicts.add(k);continue}
   if(r.objectives.filter(b=>b.type==='monster'&&b.objectId===target&&b.amount===count).length!==1){conflicts.add(k);continue}
   const witness=observed[q]?.[i];if(!witness||witness.type!=='monster'||witness.required!==count||!id(witness.gains)||!id(witness.sources))continue;
   const points=(witness.positions||[]).filter(z=>[0,1,2991].includes(z.instance)&&id(z.uiMap)&&z.uiMap>=1400&&z.uiMap<10000&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1&&Number.isFinite(z.worldX)&&Number.isFinite(z.worldY));
   let dest=pool.get(k);if(!dest)pool.set(k,dest={q:+q,i,id:target,count,points:[],ids:new Set()});
   dest.ids.add(a.id);
   for(const z of points)dest.points.push({build,dry:!ext||G.locate(world,z).status==='dryCell',actor:witness.sources,world:z.instance,map:z.uiMap,u:z.mapX,v:z.mapY,x:z.worldX,y:z.worldY});
  }
 }
}
const rows=new Map();let n=0,np=0;
for(const [k,d]of pool){
 if(conflicts.has(k)||d.ids.size!==1)continue;
 // Require local corroboration, not just two records anywhere: distinct source builds or a multi-reporter
 // window, physically distinct observations (>=1yd), and no more than 90yd apart on the same map.
 const keep=d.points.filter(z=>z.dry&&d.points.some(b=>b.map===z.map&&b.world===z.world&&(b.build!==z.build||b.actor>=2&&z.actor>=2)&&Math.hypot(b.x-z.x,b.y-z.y)>=1&&Math.hypot(b.x-z.x,b.y-z.y)<=90));
 const kept=[];for(const z of keep.slice().reverse()){
  if(kept.some(b=>b.map===z.map&&b.world===z.world&&Math.hypot(b.x-z.x,b.y-z.y)<40))continue;
  kept.push(z);if(kept.length===8)break;
 }
 if(!kept.length)continue;
 (rows.get(d.q)||rows.set(d.q,[]).get(d.q)).push([d.i,d.id,d.count,kept,[...d.ids][0]]);n++;np+=kept.length;
}
const lines=['-- Historical numeric approach witnesses for exact, currently unfinished monster objectives.','-- Adapted from Efficient Games World of Warcraft: Forever observations, CC BY 4.0.','-- https://efficient.games | https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf','-- https://creativecommons.org/licenses/by/4.0/ | Pinned source/build list: tools/nqtdb-historical-walk-source-lock.json','-- Player positions at kill credit, not spawn or terrain data. Build-only source imports; no addon dependency.','local _,AT=...','local db=AT.NQTDB','if not db or not db.ExactDuplicateApproaches then return end','local supplemental={'];
for(const [q,rs] of [...rows].sort((a,b)=>a[0]-b[0])){
 lines.push(' ['+q+']={'+rs.sort((a,b)=>a[0]-b[0]).map(([i,id,c,z,objectiveID])=>'['+i+']={"monster",'+id+','+c+',{'+z.map(b=>'{'+[b.map,b.u,b.v].join(',')+'}').join(',')+'},nil,'+objectiveID+'}').join(',')+'},');
}
lines.push('}','for q,rs in pairs(supplemental) do',' local prev=db.ExactDuplicateApproaches[q]',' if not prev then db.ExactDuplicateApproaches[q]=rs else','  for index,r in pairs(rs) do if not prev[index] then prev[index]=r end end',' end','end','');
fs.writeFileSync(out,lines.join('\n'));console.log(JSON.stringify({quests:rows.size,objectives:n,points:np,discardedConflicts:conflicts.size}));

