"use strict";
// node tools/audit-town-services.cjs <saved Forever Guide English NPC index HTML> [town-data.lua]
// Output is an evidence/coverage report, not a claim that unlisted NPCs do not exist.
const fs=require("node:fs");
const html=fs.readFileSync(process.argv[2],"utf8");
const source=fs.readFileSync(process.argv[3]??"NQT/ForeverTownPins.lua","utf8");
const names={"Darnassus":1457,"Stormwind City":1453,"Stormwind":1453,"Ironforge":1455,"Orgrimmar":1454,"Undercity":1458,"Thunder Bluff":1456,
"Elwynn Forest":1429,"Westfall":1436,"Redridge Mountains":1433,"Duskwood":1431,"Dun Morogh":1426,"Loch Modan":1432,"Wetlands":1437,
"Teldrassil":1438,"Darkshore":1439,"Ashenvale":1440,"Feralas":1444,"Durotar":1411,"The Barrens":1413,"Mulgore":1412,"Tirisfal Glades":1420,
"Silverpine Forest":1421,"Hillsbrad Foothills":1424,"Arathi Highlands":1417,"Alterac Mountains":1416,"Badlands":1418,"Searing Gorge":1427,
"Burning Steppes":1428,"Swamp of Sorrows":1435,"Blasted Lands":1419,"Stranglethorn Vale":1434,"The Hinterlands":1425,"Desolace":1443,
"Dustwallow Marsh":1445,"Thousand Needles":1441,"Tanaris":1446,"Azshara":1447,"Felwood":1448,"Un'Goro Crater":1449,"Moonglade":1450,
"Silithus":1451,"Winterspring":1452,"Stonetalon Mountains":1442,"Western Plaguelands":1422,"Eastern Plaguelands":1423,"Deadwind Pass":1430};
const decode=s=>s.replace(/&#x([a-f0-9]+);/gi,(_,v)=>String.fromCodePoint(parseInt(v,16))).replace(/&#(\d+);/g,(_,v)=>String.fromCodePoint(Number(v))).replace(/&amp;/g,"&").replace(/&lt;/g,"<").replace(/&gt;/g,">").replace(/&quot;/g,'"');
const split=source.split("-- BEGIN NQT Classic town service references (generated)");
if(split.length!==2)throw Error("Missing town dataset sections");
const read=s=>{
 const index=new Map();
 for(const m of s.matchAll(/\{map=(\d+),id=(\d+),name="(?:\\.|[^"\\])*",role="([^"]+)"[^}\r\n]*\}/g)){
  const rows=index.get(+m[2])??[];rows.push({map:+m[1],role:m[3],city:Number(m[0].match(/,city=(\d+)/)?.[1])||null});index.set(+m[2],rows);
 }
 return index;
};
const live=read(split[0]),classic=read(split[1]);
const roleTests=[["profession",/profession trainer/],["class",/class trainer/],["weapon",/weapon master|weapon trainer/],["pet",/pet trainer/],
["riding",/riding trainer/],["vendor",/\bvendor\b/],["innkeeper",/innkeeper/],["stable",/stable master/],["flight",/flight master|taxi/],
["bank",/banker/],["auction",/auctioneer/],["guild",/guild master|guild registrar/],["battlemaster",/battlemaster/],
["repair",/repair/],["portal",/portal trainer/],["barber",/barber/],["transmog",/transmogrifier/]];
function pointExists(set,id,role,map){return (set.get(id)??[]).some(p=>(!map||p.map===map||p.city===map)&&p.role===role);}
const totals={zones:0,npcRoleRows:0,current:0,classic:0,idMatchUnmappedZone:0,missing:0};
const zones=[],corroboration=[];
for(const block of html.matchAll(/<details[^>]*>([\s\S]*?)<\/details>/g)){
 const t=block[1], heading=t.match(/_name">([^<]+)<\/span>/)?.[1];
 if(!heading)continue;
 const zone=decode(heading),map=names[zone]??null;
 const row={zone,map,npcRoleRows:0,current:0,classic:0,idMatchUnmappedZone:0,missing:0,gaps:[]};
 for(const tr of t.matchAll(/<tr><th scope="row"><a data-tip="npc:(\d+)"[^>]*>([^<]+)<\/a>(?:<small>([\s\S]*?)<\/small>)?<\/th><td>([^<]+)<\/td><td><span[^>]+data-provenance="([^"]+)"/g)){
  const [,i,n,subtitle,roleLabel,evidence]=tr;
  const id=+i,name=decode(n),title=decode((subtitle??"").replace(/<[^>]+>/g,"")).toLowerCase();
  for(const [role,re] of roleTests){
   if(!re.test(roleLabel.toLowerCase()))continue;
   if(role==="class"&&/portal trainer/.test(title))continue;
   if(map&&evidence==="confirmed")corroboration.push({map,id,name,role});
   const a=pointExists(live,id,role,map),b=pointExists(classic,id,role,map);
   const field=a||b?(!map?"idMatchUnmappedZone":a?"current":"classic"):"missing";
   row[field]++;row.npcRoleRows++;
   if(field==="missing")row.gaps.push({id,name,role,evidence});
  }
  if(/portal trainer/.test(title)&&/class trainer/i.test(roleLabel)){
   if(map&&evidence==="confirmed")corroboration.push({map,id,name,role:"portal"});
   const a=pointExists(live,id,"portal",map),b=pointExists(classic,id,"portal",map);
   const field=a||b?(!map?"idMatchUnmappedZone":a?"current":"classic"):"missing";
   row[field]++;row.npcRoleRows++;
   if(field==="missing")row.gaps.push({id,name,role:"portal",evidence});
  }
 }
 if(!row.npcRoleRows)continue;
 totals.zones++;
 for(const k of ["npcRoleRows","current","classic","idMatchUnmappedZone","missing"])totals[k]+=row[k];
 zones.push(row);
}
if(totals.zones<40||totals.npcRoleRows<900)throw Error("Public index appears incomplete");
if(process.argv[4]==="--corroboration"){console.log(JSON.stringify(corroboration));process.exit(0);}
console.log(JSON.stringify({asOf:"2026-11-28",source:"https://guide.wow4ever.se/en/npc",
 methodology:"Exact NPC ID, service role and known chart or capital association; Classic locations are not current observations. An unmapped chart must be checked separately. Prior supplemental guide rows without NPC IDs are not counted. This audits one independent source, not the entire live server.",totals,zones},null,2));
