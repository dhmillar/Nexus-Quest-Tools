"use strict";
// A recorded bag gain alone is not a farming spot. Collocate the player's quest progress with a
// real, same-build, matching corpse + item drop. Does not recompute rates or claim exact spawns.
const fs=require('node:fs'),p=require('node:path'),h=require('node:crypto'),{readWorld,locate}=require('./audit-nqtdb-ground-coverage.cjs');
const [obs,loot,old,addon='NQT',out='NQTDBCorroboratedLootWalkSpots.lua',lockFile='tools/nqtdb-loot-walk-source-lock.json',mode='corpse',prior]=process.argv.slice(2);
if(!['corpse','object'].includes(mode))throw Error('unknown mode');
if(!old)throw Error('OBS_DIR LOOT_DIR HISTORICAL_QUEST_DIR ADDON OUTPUT LOCK');
const ext=process.env.NQT_EXTENDED_WALK_SOURCES==='1';
const locks=Object.assign({},...['tools/nqtdb-historical-walk-source-lock.json',lockFile,...(ext?['tools/nqtdb-extended-walk-source-lock.json']:[])].map(f=>JSON.parse(fs.readFileSync(f,'utf8'))));
function get(d,f,tag){
 const s=fs.readFileSync(p.join(d,f),'utf8').replace(/\r\n/g,'\n');
 if(h.createHash('sha256').update(s).digest('hex')!==locks[f])throw Error('wrong source '+f);
 const j=JSON.parse(s),m=j.meta;
 if(m.clientBuild!==f.split('-')[0]||m.product!=='wowf'||m.license!=='CC BY 4.0'||m.dataset!==tag||m.schemaVersion!==1||tag==='quests'&&m.locale!=='enUS')throw Error('bad metadata '+f);
 return j;
}
const cat=new Map(),ids=v=>Number.isSafeInteger(v)&&v>0;
for(const l of fs.readFileSync(p.join(addon,'LevelGuideData.lua'),'utf8').split(/\r?\n/)){
 const m=l.match(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),\{(.*)\}\},/);
 if(m)cat.set(m[1],{title:JSON.parse(m[2]),obj:[...m[3].matchAll(/\{(\d+),(-?\d+),(\d+)\}/g)].map(m=>m.slice(1).map(Number))});
}
if(cat.size<5500)throw Error('catalogue parse');
const db=fs.readFileSync(p.join(addon,'NQTDB.lua'),'utf8').replace(/\r\n/g,'\n'),existing=new Set();
for(const k of ['ObjectiveSpots','ObjectPickupApproaches','TargetedItemApproaches','ExactDuplicateApproaches']){
 const s=db.split('db.'+k+'={')[1];if(!s)throw Error(k);
 for(const m of s.split('\n}',1)[0].matchAll(/^\s*\[(\d+)\]=\{(.*)/gm))for(const i of m[2].matchAll(/\[(\d+)\]=/g))existing.add(m[1]+':'+i[1]);
}
if(mode==='object'){
 if(!prior)throw Error('require previous generated corpse-witness input');
 const s=fs.readFileSync(prior,'utf8');if(!s.includes('-- Actual player collection approaches: matching item/quest corpse evidence'))throw Error('unexpected prior data');
 for(const m of s.matchAll(/^\s*\[(\d+)\]=\{(.*)/gm))for(const i of m[2].matchAll(/\[(\d+)\]=/g))existing.add(m[1]+':'+i[1]);
}
const builds=[...(ext?[70532,70790,70840]:[]),70862,70888,70938,70959,71037,71091,71139].map(n=>'1.60.1.'+n);
const sourceQ=new Map(),templates=new Map(),blocked=new Set();
const world=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)])),good=v=>v&&world.has(v.instance)&&v.uiMap>=1400&&v.uiMap<10000&&Number.isFinite(v.worldX)&&Number.isFinite(v.worldY)&&v.mapX>0&&v.mapX<1&&v.mapY>0&&v.mapY<1;
for(const build of builds){
 const qs=get(build.endsWith('.71139')?loot:old,build+'-quests.enUS.json','quests').quests;
 const byQuest=new Map();sourceQ.set(build,byQuest);
 for(const [q,r]of Object.entries(qs)){
  const c=cat.get(q);if(!c||!r.objectives)continue;
  for(let i=1;i<=c.obj.length;i++){
   const key=q+':'+i,[type,t,n]=c.obj[i-1],raw=r.objectives[i-1];
   if(type!==2||existing.has(key)||!ids(t)||!ids(n))continue;
   if(r.title!==c.title||raw?.type!=='item'||raw.objectId!==t||!ids(raw.id)||raw.storageIndex!==i-1||raw.amount!==n||r.objectives.filter(a=>a.type==='item'&&a.objectId===t&&a.amount===n).length!==1){blocked.add(key);continue}
   let a=templates.get(key);if(!a)templates.set(key,a={q,i,t,n,obj:raw.id,builds:0,hits:[],unique:c.obj.filter(o=>o[0]===type&&o[2]===n).length===1});
   if(a.obj!==raw.id){blocked.add(key);continue}a.builds++;byQuest.set(key,a);
  }
 }
}
let stats={};const evidence=new Map(),entityEvidence=new Map();
const marker=(q,item,npc)=>[mode==='corpse'?q:'*',item,npc].join(':');
function sourceWitness(q,item,target,build,pts){const key=marker(q,item,target),s=evidence.get(key)||[];evidence.set(key,s);s.push({build,pts});}
for(const file of Object.keys(locks).filter(f=>f.endsWith('-loot.json')).sort()){
 const build=file.split('-')[0],data=get(loot,file,'loot'),os=get(obs,build+'-objectives.json','objectives').quests;
 if(data.format!==3)throw Error('loot format');
 const sources=new Map();
 for(const [key,r]of Object.entries(data.sources||{})){
  const entityKey=mode==='corpse'?/^npc:(\d+)(?:\||$)/:/^object:(\d+)(?:\||$)/;
  const entity=key.match(entityKey), locs=(r.positions||[]).filter(good);
  if(entity&&locs.length&&ids(r.sources)&&ids(r.windows)){
   const k=+entity[1],records=entityEvidence.get(k)||[];entityEvidence.set(k,records);records.push({build,locs});
  }
  const m=mode==='corpse'?key.match(/^npc:(\d+)\|quest(?:\|group)?$/):key.match(/^object:(\d+)\|spell:(\d+)(?:\|group)?$/);if(!m)continue;
  const pts=(r.positions||[]).filter(good);if(!pts.length)continue;
  if(mode==='object'){
   for(const [t,k]of Object.entries(r.items||{})){
    if(k.quest!==true||!ids(k.drops)||!ids(r.windows)||k.drops>r.windows||(k.shared||0)!==0||!ids(r.sources))continue;
    sourceWitness(null,t,+m[1],build,pts);
    const shelf=sources.get(t)||[];sources.set(t,shelf);shelf.push({npc:+m[1],pts,uniqueCredit:pts.length===1,reliable:k.drops>=2&&r.sources>=2});
   }
   continue;
  }
  for(const [q,qs]of Object.entries(r.quests||{}))for(const [t,k]of Object.entries(qs.items||{})){
   if(!ids(k.drops)||!ids(qs.windows)||k.drops>qs.windows||(k.shared||0)!==0||!ids(qs.sources))continue;
   sourceWitness(q,t,+m[1],build,pts);
   const k2=q+':'+t,v=sources.get(k2)||[];sources.set(k2,v);v.push({npc:+m[1],pts,uniqueCredit:pts.length===1&&r.items?.[t]?.quest===true,reliable:k.drops>=2&&qs.sources>=2});
  }
 }
 for(const [q,rows]of Object.entries(os))for(const [is,w]of Object.entries(rows)){
  const key=q+':'+is,tpl=templates.get(key);if(blocked.has(key)||!tpl||w.type!=='item'||w.required!==tpl.n||!ids(w.gains)||!ids(w.sources))continue;
  // Outside the build-paired template window, require corroboration from two complete typed templates
  // and a unique objective signature; never infer which equal-count item was progressed.
  if(!sourceQ.get(build)?.has(key)&&!(tpl.unique&&tpl.builds>=2))continue;
  const ss=sources.get(mode==='corpse'?q+':'+tpl.t:String(tpl.t));if(!ss)continue;
  for(const a of (w.positions||[]).filter(good)){
   // A witness at an indoor/obstructed/off-grid position can corroborate the source and item,
   // never its walkability. Only select certified dry cells below for publishing.
   const walkable=locate(world,a).status==='dryCell';
   for(const s of ss){
    const b=s.pts.find(z=>z.instance===a.instance&&z.uiMap===a.uiMap&&Math.hypot(z.worldX-a.worldX,z.worldY-a.worldY)<=(mode==='corpse'?12:5));
    if(b)tpl.hits.push({a,walkable,build,npc:s.npc,sole:s.uniqueCredit&&w.positions.length===1&&Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY)<=5,reliable:s.reliable&&w.sources>=2&&w.gains>=2});
   }
  }
 }
}
const outq=new Map();let count=0,points=0;
for(const [k,t]of templates){
 const kept=[];
 for(const m of t.hits.slice().reverse()){
  if(!m.walkable)continue;
  const z=m.a;
  const independent=t.hits.some(v=>v.build!==m.build&&v.npc===m.npc&&v.a.instance===z.instance&&v.a.uiMap===z.uiMap&&Math.hypot(v.a.worldX-z.worldX,v.a.worldY-z.worldY)<=90);
  // A separate sample of the exact same source producing precisely the same quest item at this
  // coordinate also corroborates it, even when that reporter did not independently log the objective event.
  const matchedSource=(evidence.get(marker(t.q,t.t,m.npc))||[]).some(v=>v.build!==m.build&&v.pts.some(b=>b.instance===z.instance&&b.uiMap===z.uiMap&&Math.hypot(b.worldX-z.worldX,b.worldY-z.worldY)<=(mode==='corpse'?12:5)));
  // For a one-off rare drop, require an unambiguous same-build one-position pickup and
  // an independent build's actual interaction with that precise entity within 20 yards.
  const confirmedEntity=m.sole&&(entityEvidence.get(m.npc)||[]).some(s=>s.build!==m.build&&s.locs.some(b=>b.instance===z.instance&&b.uiMap===z.uiMap&&Math.hypot(b.worldX-z.worldX,b.worldY-z.worldY)<=20));
  if(!m.reliable&&!independent&&!matchedSource&&!confirmedEntity)continue;
  if(kept.some(v=>v.uiMap===z.uiMap&&v.instance===z.instance&&Math.hypot(v.worldX-z.worldX,v.worldY-z.worldY)<=38))continue;
  kept.push(z);if(kept.length===6)break
 }
 if(kept.length){let rs=outq.get(+t.q)||[];outq.set(+t.q,rs);rs.push([t.i,t.t,t.n,kept,t.obj]);count++;points+=kept.length}
}
const lines=[mode==='corpse'?'-- Actual player collection approaches: matching item/quest corpse evidence and objective progress in the same build.':'-- Actual player collection approaches: quest-flagged item from a specific object and an objective gain within five yards in the same build.','-- Efficient Games Forever observations, CC BY 4.0: https://efficient.games','-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf | https://creativecommons.org/licenses/by/4.0/','-- Source hashes: tools/nqtdb-loot-walk-source-lock.json and tools/nqtdb-historical-walk-source-lock.json.','local _,AT=...','local db=AT.NQTDB','if not db or not db.ExactDuplicateApproaches then return end','local supplemental={'];
for(const[q,rs]of [...outq].sort((a,b)=>a[0]-b[0]))lines.push(' ['+q+']={'+rs.map(([i,t,n,ps,o])=>'['+i+']={"item",'+t+','+n+',{'+ps.map(z=>'{'+[z.uiMap,z.mapX,z.mapY].join(',')+'}').join(',')+'},nil,'+o+'}').join(',')+'},');
lines.push('}','for q,rs in pairs(supplemental) do',' local prev=db.ExactDuplicateApproaches[q]',' if not prev then db.ExactDuplicateApproaches[q]=rs else','  for index,r in pairs(rs) do if not prev[index] then prev[index]=r end end',' end','end','');fs.writeFileSync(out,lines.join('\n'));console.log({quests:outq.size,objectiveRows:count,dryPoints:points});

