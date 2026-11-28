"use strict";
// Offline audit of actual observed quest IDs and candidate route legs. Positions are
// observations, not ground truth for patrol schedules, phase, eligibility or floors.
// Sources: Efficient Games, CC BY 4.0, packaged terrain and component index (see addon notices).
const fs=require("node:fs"),p=require("node:path");
const {readWorld,locate}=require("./audit-nqtdb-ground-coverage.cjs");
const [source,addon="NQT",dest]=process.argv.slice(2);
if(!source)throw Error("usage: node tools/audit-nqtdb-route-legs.cjs OBSERVATIONS NQT [report.json]");
const worlds=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)]));
const alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const encoded=new Map(),decoded=new Map();
let world;
for(const line of fs.readFileSync(p.join(addon,"NQTDBDryComponents.lua"),"utf8").split(/\r?\n/)){
 const head=/^ \[(\d+)\]=\{/.exec(line);if(head){world=+head[1];continue}
 const m=/^  \[(\d+)\]="([A-Za-z0-9+/]+)",/.exec(line);
 if(m){const k=world+":"+m[1];if(encoded.has(k))throw Error("duplicate component tile");encoded.set(k,m[2]);}
}
function comp(w,k,at){
 const id=w+":"+k;
 if(!encoded.has(id))return null;
 let row=decoded.get(id);
 if(!row){
  const raw=encoded.get(id);row=new Uint32Array(67*67);
  if(raw.length%5)throw Error("short component run");
  let i=0;
  for(let j=0;j<raw.length;j+=5){
   const [a,b,c,d,e]=[...raw.slice(j,j+5)].map(v=>alphabet.indexOf(v)), n=a*64+b;
   if(n<=0||i+n>row.length)throw Error("bad component run");
   row.fill(c*4096+d*64+e,i,i+n);i+=n;
  }
  if(i!==row.length)throw Error("bad component length");decoded.set(id,row);
 }
 return row[at]||null;
}
const quests=new Map(),points=new Map(),observed={objective:new Set(),offer:new Set(),take:new Set()},absentTiles=new Map();
const inc=(o,k)=>o[k]=(o[k]||0)+1;
function add(q,stage,id,v){
 if(!/^\d+$/.test(q)||!Number.isInteger(v.uiMap)||!Number.isInteger(v.instance)||!Number.isFinite(v.worldX)||!Number.isFinite(v.worldY))return;
 const key=[v.instance,v.uiMap,v.worldX,v.worldY].join(":");
 let pt=points.get(key);
 if(!pt){
  const h=locate(worlds,v);
  const m=Number.isFinite(v.mapX)&&Number.isFinite(v.mapY)?[v.mapX,v.mapY]:null;
  pt={key,world:v.instance,map:v.uiMap,raw:[v.worldX,v.worldY],mapXY:m,status:h.status,
      component:h.status==="dryCell"?comp(v.instance,h.tileKey,h.offset):null};
  if(pt.status==="noDryTile"){
   const tile=v.instance+":"+h.tileX+":"+h.tileY;
   if(!absentTiles.has(tile))absentTiles.set(tile,{world:v.instance,tile:[h.tileX,h.tileY],positions:[],quests:new Set()});
   pt.missingTile=tile;absentTiles.get(tile).positions.push(key);
  }
  points.set(key,pt);
 }
 if(pt.missingTile)absentTiles.get(pt.missingTile).quests.add(q);
 const r=quests.get(q)||{offer:new Map(),objective:new Map(),take:new Map()};quests.set(q,r);
 r[stage].set(id+"@"+key,{id,point:pt});observed[stage].add(q+":"+id+"@"+key);
}
for(const f of fs.readdirSync(source).filter(f=>/^1\.60\.1\.\d+-(npcs|objectives)\.json$/.test(f)).sort()){
 const j=JSON.parse(fs.readFileSync(p.join(source,f),"utf8")),kind=f.endsWith("npcs.json")?"npcs":"objectives";
 if(j.meta?.product!=="wowf"||j.meta?.license!=="CC BY 4.0"||j.meta?.dataset!==kind)throw Error("unexpected source: "+f);
 if(kind==="objectives"){
  for(const [q,rows] of Object.entries(j.quests))for(const [id,row] of Object.entries(rows))for(const v of row.positions||[])add(q,"objective",id,v);
 }else{
  for(const [npc,row] of Object.entries(j.npcs))for(const [field,stage] of [["offers","offer"],["takes","take"]]){
   for(const q of Object.keys(row[field]||{}))for(const v of row.positions||[])add(q,stage,npc,v);
  }
 }
}
const summary={questIDs:quests.size,stageRecords:{},endpointClasses:{},legs:{},worldMapGaps:[]};
for(const kind of Object.keys(observed))summary.stageRecords[kind]=observed[kind].size;
for(const v of points.values())inc(summary.endpointClasses,v.status);
const byQuest=[],examples={};
for(const [q,r] of [...quests].sort((a,b)=>Number(a[0])-Number(b[0]))){
 const quest={quest:+q};
 for(const [stage,A,B] of [["outbound","offer","objective"],["return","objective","take"]]){
  const totals=summary.legs[stage]??={anySameComponent:0,allDryDisconnected:0,insufficientEvidence:0,missingStartObservation:0,missingEndObservation:0,pairs:{}};
  if(!r[A].size)totals.missingStartObservation++;
  if(!r[B].size)totals.missingEndObservation++;
  const counts={};let best,separated;
  for(const a of r[A].values())for(const b of r[B].values()){
   const u=a.point,v=b.point;
   const label=u.world!==v.world?"differentWorld":u.status!=="dryCell"?"start:"+u.status:v.status!=="dryCell"?"end:"+v.status:
     !u.component||!v.component?"unindexedDry":u.component!==v.component?"disconnected":"sameComponent";
   inc(counts,label);inc(totals.pairs,label);
   if(label==="sameComponent"){
    const d=Math.hypot(u.raw[0]-v.raw[0],u.raw[1]-v.raw[1]);
    if(!best||d<best.straightYards)best={a:a.id,b:b.id,u:u.key,v:v.key,straightYards:d};
   }
   if(label==="disconnected"){
    const d=Math.hypot(u.raw[0]-v.raw[0],u.raw[1]-v.raw[1]);
    if(!separated||d<separated.straightYards)separated={a:a.id,b:b.id,u:u.key,v:v.key,straightYards:d};
   }
   const id=stage+":"+label;if(!examples[id])examples[id]={q:+q,from:a,to:b};
  }
  const disposition=counts.sameComponent?"anySameComponent":counts.disconnected&&Object.keys(counts).length===1?"allDryDisconnected":"insufficientEvidence";
  totals[disposition]++;quest[stage]={disposition,counts,best,separated};
 }
 byQuest.push(quest);
}
for(const t of absentTiles.values())summary.worldMapGaps.push({...t,quests:[...t.quests].map(Number).sort((a,b)=>a-b)});
summary.worldMapGaps.sort((a,b)=>a.world-b.world||a.tile[0]-b.tile[0]||a.tile[1]-b.tile[1]);
const report={scope:"Efficient Games observed quest IDs only. Same component = offline topology only, not projection, live phase, or successful A*. Missing observation is not a missing game NPC. Distinct paired NPC and objective sites are candidates, not guaranteed interaction points.",summary,examples,byQuest};
if(dest){
 fs.writeFileSync(dest,JSON.stringify(report,null,2));
 const f=[["quest","leg","expected","world","startMap","startWorldX","startWorldY","endMap","endWorldX","endWorldY"].join("\t")];
 for(const q of byQuest)for(const leg of ["outbound","return"]){
  const j=q[leg],r=j.best||(j.disposition==="allDryDisconnected"&&j.separated);if(!r)continue;
  const [w,m,x,y]=r.u.split(":"),[,M,X,Y]=r.v.split(":");
  f.push([q.quest,leg,j.best?"connected":"disconnected",w,m,x,y,M,X,Y].join("\t"));
 }
 fs.writeFileSync(dest+".tsv",f.join("\n")+"\n");
}
console.log(JSON.stringify({...summary,worldMapGaps:summary.worldMapGaps.map(t=>({world:t.world,tile:t.tile,positions:t.positions.length,questIDs:t.quests.length}))},null,2));

