"use strict";
// Usage: node SCRIPT locked-NPC-observation-dir output-NQTDB.lua locked-71139-English-quest-export
// Offline provenance only. The map bounds and observations are not guard aggression radii.
const fs=require("node:fs"),p=require("node:path"),h=require("node:crypto");
const [src,target,questFile]=process.argv.slice(2);
const text=f=>fs.readFileSync(f,"utf8").replace(/\r\n/g,"\n"),hash=s=>h.createHash("sha256").update(s).digest("hex");
const charts=text(p.join(__dirname,"nqtdb-faction-hazard-charts.tsv"));
if(hash(charts)!=="c24332d91add43f228b98d86a12f810459fba4fb4a6589c1025a71883087ba31")throw Error("chart export hash");
const C=new Map(charts.trim().split("\n").slice(1).map(l=>l.split("\t").map(Number)).map(r=>[r[0],r]));
const sources=JSON.parse(text(p.join(__dirname,"nqtdb-stationary-handin-source-lock.json")).replace(/^\uFEFF/,""));
const npc=new Map;
for(const [f,digest]of Object.entries(sources)){const raw=text(p.join(src,f));if(hash(raw)!==digest)throw Error("locked source "+f);const d=JSON.parse(raw),m=d.meta;if(m.dataset!=="npcs"||m.product!=="wowf"||m.schemaVersion!==1||m.license!=="CC BY 4.0"||m.clientBuild+"-npcs.json"!==f)throw Error("metadata "+f);
 for(const [id,n]of Object.entries(d.npcs??{})){if(!npc.has(+id))npc.set(+id,[]);npc.get(+id).push(n)}}
const cities=[
 [1453,1,"Stormwind"],[1455,1,"Ironforge"],[1457,1,"Darnassus"],
 [1454,2,"Orgrimmar"],[1456,2,"Thunder Bluff"],[1458,2,"Undercity"],
];
// Each selected identity is a verified guard, same-faction innkeeper, or flightmaster within a known settlement.
// Broad zones are never annotated as hazardous. No neutral settlements, reputation guesses, or name substring matches.
const towns=[
 [1429,1,"Goldshire",[240,295]], [1438,1,"Dolanaar",[2081,6736]], [1433,1,"Lakeshire",[859,6727]],
 [1432,1,"Thelsamar",[1340,6734]], [1440,1,"Astranaar",[4079,4267]], [1424,1,"Southshore",[2263,2352]],
 [1417,1,"Refuge Pointe",[14983,2835]],
 [1411,2,"Razor Hill",[5953,6928]], [1420,2,"Brill",[1496,1518,1742,5688]], [1421,2,"The Sepulcher",[6389,6739,2226]],
 [1424,2,"Tarren Mill",[2418,2419,2388,2389]], [1413,2,"Crossroads",[3934,3615,3489]],
 [1413,2,"Camp Taurajo",[5911,7714]], [1412,2,"Bloodhoof Village",[3222,6747]],
 // Blizzard's Classic faction-only flight stations, matched to Forever NPCs; never use shared taxi hubs.
 [1431,1,"Darkshire",[2409,265,273]], [1436,1,"Sentinel Hill",[523,878,8931]],
 [1437,1,"Menethil Harbor",[1571,1464,1457]], [1439,1,"Auberdine",[3841,6737,4200]],
 [1417,2,"Hammerfall",[2851,9501,2792]], [1418,2,"Kargath",[2861,9356,2908]],
 [1434,2,"Grom'gol Base Camp",[1387,5814,2464]], [1435,2,"Stonard",[6026,6930,7623]],
 [1440,2,"Zoram Strand outpost",[11901,12962,12717]], [1440,2,"Splintertree Post",[12616,12196,12696]],
 [1441,2,"Freewind Post",[4317,11116,10537]], [1442,2,"Sun Rock Retreat",[4312,7731,4082]],
 [1443,2,"Shadowprey Village",[6726,11106,12031]], [1444,2,"Camp Mojache",[8020,7737,8143]],
 [1445,2,"Brackenwall Village",[11899,4791,4926]], [1447,2,"Valormok",[8610,8587,8576]],
];
const byWorld=new Map,R=60;
const Q=text(questFile);
if(hash(Q)!=="f9ae9af83c72285e024a83943cf365f1751545c8dce047d1359d30c295b4a621")throw Error("quest locale/Forever build source lock");
const qbook=JSON.parse(Q);
if(qbook.meta.clientBuild!=="1.60.1.71139"||qbook.meta.locale!=="enUS"||qbook.meta.product!=="wowf"||qbook.meta.dataset!=="quests")throw Error("quest evidence metadata");
const frontier=[
 [2548,2,"Rog'mar",[256418,255993,256675],[[95141,256418,"Krom'rosh"]]],
 [2548,1,"Southern Watch",[259051,259353],[[94999,259051,"Watcher Fredericks"],[94679,259353,"Cedric Dalton"]]],
 [2548,1,"Farholde Keep",[257558,257591,260070,262031,263089,263613],[[95059,257558,"Demar Brant"],[95943,260070,"Bertrand Ironbrow"],[95613,262031,"Sister Rowland"]]],
];
for(const [map,s,name,ids,checks]of frontier){
  for(const [q,id,label]of checks){const t=qbook.quests[q];const raw=npc.get(id)||[];
    if(!t?.objectivesText?.includes(name)||!t.objectivesText.includes(label)||!raw.some(n=>n.name===label&&n.side===(s===1?"Alliance":"Horde")&&n.takes?.[q]?.title===t.title&&n.positions?.some(z=>z.uiMap===map)))throw Error("Missing paired confirmed quest and recipient "+name+":"+q);
  }
  towns.push([map,s,name,ids]);
}
function add(map,s,name,geometry){const w=C.get(map)?.[1];if(w!==0&&w!==1)throw Error("bad continent "+map);if(!byWorld.has(w))byWorld.set(w,[]);byWorld.get(w).push({map,s,name,geometry})}
for(const [i,s,n]of cities){const c=C.get(i);if(!c||c[2]!==3||c[8]<25||c[9]>1)throw Error("city chart "+i);add(i,s,n,[Math.floor(c[4])-30,Math.floor(c[5])-30,Math.ceil(c[6])+30,Math.ceil(c[7])+30])}
for(const [m,s,n,ids]of towns){const c=C.get(m),all=[];if(!c||c[2]!==3||c[9]>1||ids.length<2)throw Error("town chart "+n);
 for(const id of ids){const records=npc.get(id)??[],a=records.filter(r=>r.side===(s===1?"Alliance":"Horde")).flatMap(r=>r.positions??[]).filter(z=>z.uiMap===m&&z.instance===c[1]&&Number.isFinite(z.worldX)&&Number.isFinite(z.worldY)&&z.mapX>0&&z.mapX<1&&z.mapY>0&&z.mapY<1&&Math.hypot(z.worldX-(c[6]-(c[6]-c[4])*z.mapY),z.worldY-(c[7]-(c[7]-c[5])*z.mapX))<=2);
 if(!a.length||records.some(r=>r.side&&r.side!==(s===1?"Alliance":"Horde")))throw Error("missing faction witness "+n+" "+id);
 if(a.some(v=>a.some(b=>Math.hypot(v.worldX-b.worldX,v.worldY-b.worldY)>(id===5953?215:id===1742?150:id===3222?80:65))))throw Error("spread identity "+n+" "+id);
 all.push(...a)}
 const x=all.map(z=>z.worldX),y=all.map(z=>z.worldY),bounds=[Math.floor(Math.min(...x))-R,Math.floor(Math.min(...y))-R,Math.ceil(Math.max(...x))+R,Math.ceil(Math.max(...y))+R];
 const limit=n==="Farholde Keep"?370:330;
 if(bounds[2]-bounds[0]>limit||bounds[3]-bounds[1]>limit)throw Error("spread town "+n);
 add(m,s,n,bounds)}
const raw=fs.readFileSync(target,"utf8"),base=raw.replace(/\r\n/g,"\n"),b="-- BEGIN NQTDB opposing faction settlement avoidance (generated)",e="-- END NQTDB opposing faction settlement avoidance";
const lines=[b,"-- Faction ownership: Blizzard WoW Classic Primer / Getting Around Azeroth / Forever world charts.",
"-- Riverglades town anchors also require matching names/faction in exact Forever quest hand-in observations.",
"-- Town footprints: selected settlement anchors, Efficient Games (https://efficient.games), CC BY 4.0.",
"-- Dated NPC inputs: https://github.com/JIVESCORP/eg-link-output-wowf/tree/main/data/wowf",
"-- World-space boxes with safety buffers, not precise political boundaries or aggression ranges.",
"-- faction, min world X/Y, max world X/Y. Faction is 1 Alliance, 2 Horde.",
"db.FactionSettlementHazards={"];
for(const [i,rows]of [...byWorld].sort((a,b)=>a[0]-b[0])){lines.push(" ["+i+"]={");for(const {s,name,map,geometry}of rows)lines.push("  {"+[s,...geometry].join(",")+"}, -- "+name+" ("+map+")");lines.push(" },")}
lines.push("}",e);const start=base.indexOf(b),stop=base.indexOf(e);if((start>=0)!==(stop>start))throw Error("unmatched faction section");const block=lines.join("\n");let result=start>=0?base.slice(0,start)+block+base.slice(stop+e.length):base.trimEnd()+"\n\n"+block+"\n";if(raw.includes("\r\n"))result=result.replace(/\n/g,"\r\n");fs.writeFileSync(target,result);console.log(cities.length+" cities; "+towns.length+" towns");
