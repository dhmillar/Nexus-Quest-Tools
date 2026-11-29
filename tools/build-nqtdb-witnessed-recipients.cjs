"use strict";
// Usage: node SCRIPT observationDirectory datedEnglishQuestJson chartExportTSV addonDirectory [outputNQTDB]
// Emits exact sampled player hand-in approaches, not NPC spawn coordinates. No new runtime dependencies.
const fs=require("node:fs"),p=require("node:path"),h=require("node:crypto");
const [obs,typed,charts,addon="NQT",output=p.join(addon,"NQTDB.lua")]=process.argv.slice(2);
const {readWorld,locate}=require("./audit-nqtdb-ground-coverage.cjs");
const txt=f=>fs.readFileSync(f,"utf8").replace(/\r\n/g,"\n"),digest=t=>h.createHash("sha256").update(t).digest("hex");
const file=f=>txt(p.join(addon,f)),sec=(s,k)=>{const a=s.split(k+"={");if(a.length!==2)throw Error("missing or duplicate "+k);return a[1].split("\n}",1)[0]};
const refs=file("ForeverQuestFacts.lua").split("-- BEGIN generated ATT quest finisher references")[1].split("-- END generated ATT quest finisher references")[0],Q=txt(typed),C=txt(charts);
if(digest(refs)!=="6e95323d79a333777769651735c64e07ba09b0173482ad097875f41c7aa503dd"||digest(Q)!=="f9ae9af83c72285e024a83943cf365f1751545c8dce047d1359d30c295b4a621"||digest(C)!=="c24332d91add43f228b98d86a12f810459fba4fb4a6589c1025a71883087ba31")throw Error("locked ATT, Forever quest text, or verified world charts changed");
const db=file("NQTDB.lua"),pins=file("ForeverTownPins.lua"),known=file("ForeverVerifiedEndpoints.lua"),seen=new Set;
for(const [s,k]of [[db,"db.VerifiedCompletionTurnIns"],[pins,"AT.ObservedQuestTurnIns"],[known,"AT.ForeverVerifiedEndpointReferences"],[known,"AT.ForeverSupplementalTurnInReferences"],[db,"db.TurnIns"]])for(const m of sec(s,k).matchAll(/^\s*\[(\d+)\]\s*=/gm))seen.add(m[1]);
const cat=new Map([...file("LevelGuideData.lua").matchAll(/^\s*\[(\d+)\]=\{\d+,\d+,-?\d+,\d+,"[^"]+",\d+,[\d.]+,\d+,("(?:\\.|[^"\\])*"),/gm)].map(r=>[r[1],JSON.parse(r[2])]));
const ws=new Map([0,1,2991].map(w=>[w,readWorld(w,addon)])),ct=new Map(C.trim().split("\n").slice(1).map(l=>l.split("\t").map(Number)).map(r=>[r[0],r])),book=JSON.parse(Q).quests;
const cfg=JSON.parse(txt(p.join(__dirname,"nqtdb-stationary-handin-source-lock.json")).replace(/^\uFEFF/,"")),prof=new Map,takes=new Map,side={Alliance:1,Horde:2,Neutral:0};
function push(m,k,v){if(!m.has(k))m.set(k,[]);m.get(k).push(v)}
for(const [f,hash]of Object.entries(cfg)){const T=txt(p.join(obs,f));if(digest(T)!==hash)throw Error("source "+f);const D=JSON.parse(T),m=D.meta;if(m.dataset!=="npcs"||m.product!=="wowf"||m.license!=="CC BY 4.0"||m.schemaVersion!==1||f!==m.clientBuild+"-npcs.json")throw Error("metadata "+f);
 for(const [kind,ts]of [[1,D.npcs],[2,D.objects]])for(const [id,n]of Object.entries(ts||{})){const record={kind,id:+id,name:n.name,side:side[n.side],pos:n.positions||[],f};if(kind===1)push(prof,+id,record);for(const [q,t]of Object.entries(n.takes||{}))push(takes,q,{...record,title:t.title})}}
const out=[];for(const m of sec(refs,"AT.ForeverATTQuestNPCReferences").matchAll(/^\s*\[(\d+)\]=\{\{(\d+),([\d.]+),([\d.]+),1,(\d+),([012]),("(?:\\.|[^"\\])*")\}\},/gm)){
 const [q,map,u,v,id,s,name]=[m[1],+m[2],+m[3],+m[4],+m[5],+m[6],JSON.parse(m[7])],c=ct.get(map),t=book[q],raw=takes.get(q),all=prof.get(id);
 if(seen.has(q)||!c||c[2]!==3||!raw?.length||!all?.length||!s||!name||t?.title!==cat.get(q)||typeof t?.objectivesText!=="string"||!t.objectivesText.includes(name))continue;
 if(raw.some(r=>r.kind!==1||r.id!==id||r.name!==name||r.title!==t.title||r.side!==s)||all.some(r=>r.name!==name||r.side!==s))continue;
 const truth=(a,b)=>Math.hypot(a.worldX-b.worldX,a.worldY-b.worldY),pos=all.flatMap(r=>r.pos),Z=(u,v)=>({instance:c[1],uiMap:map,worldX:c[6]-(c[6]-c[4])*v,worldY:c[7]-(c[7]-c[5])*u}),A=Z(u,v);
 if(!pos.length||pos.some(z=>z.uiMap!==map||z.instance!==c[1]||!(z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1)||!Number.isFinite(z.worldX)||!Number.isFinite(z.worldY)||truth(z,Z(z.mapX,z.mapY))>1.1||truth(z,A)>10||pos.some(b=>truth(z,b)>12)))continue;
 const approaches=raw.flatMap(r=>r.pos).filter(z=>locate(ws,z).status==="dryCell"&&locate(ws,Z(z.mapX,z.mapY)).status==="dryCell").sort((a,b)=>truth(a,A)-truth(b,A)||a.worldX-b.worldX||a.worldY-b.worldY);
 if(approaches.length){const z=approaches[0];out.push([+q,map,z.mapX,z.mapY,id,s,name])}}
if(!out.some(r=>r[0]===94679))throw Error("lost witnessed Snargl's Snout");
const begin="-- BEGIN NQTDB individually witnessed reference recipients (generated)",end="-- END NQTDB individually witnessed reference recipients",payload=[begin,"-- ATT (MIT, see README) supplied comparison coordinates; actual player hand-in positions:","-- Efficient Games (https://efficient.games), CC BY 4.0. Corroborated names, IDs, factions and dry positions.","do"," local observed={",...out.sort((a,b)=>a[0]-b[0]).map(([q,m,x,y,i,s,n])=>"  ["+q+"]={{"+[m,x,y,1,i,s,JSON.stringify(n)].join(",")+"}},")," }"," for q,rows in pairs(observed) do if not db.VerifiedCompletionTurnIns[q] then db.VerifiedCompletionTurnIns[q]=rows end end","end",end].join("\n");
const base=db.includes(begin)?db.slice(0,db.indexOf(begin))+db.slice(db.indexOf(end)+end.length):db;const final=base.trimEnd()+"\n\n"+payload+"\n";const src=fs.readFileSync(p.join(addon,"NQTDB.lua"),"utf8");fs.writeFileSync(output,src.includes("\r\n")?final.replace(/\n/g,"\r\n"):final);console.log(out.length,JSON.stringify(out));
