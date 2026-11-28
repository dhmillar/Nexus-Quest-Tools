"use strict";
// Import independently corroborated NPC identities as explicitly historical fallback locations.
// node tools/import-classic-town-reference.cjs <classic.sql.gz> <npcs-dir> <creatures/data/wowf> [--write] [scout-corroboration.json]
const fs=require("node:fs"),path=require("node:path"),zlib=require("node:zlib"),crypto=require("node:crypto");
const [source,npcs,profiles,mode,scoutFile]=process.argv.slice(2);
if(!profiles)throw Error("Expected Classic SQL, Forever NPC exports, and Forever creature profile exports");
const packed=path.join(__dirname,"../NQT/ForeverTownPins.lua"),before=fs.readFileSync(packed,"utf8");
const gz=fs.readFileSync(source);
const expected="4f92db520868ab4e566726f68b5b2e380ae781209beaf22237b4f7f04600d0c0";
if(crypto.createHash("sha256").update(gz).digest("hex")!==expected)throw Error("Wrong pinned CMaNGOS SQL revision");
const sql=zlib.gunzipSync(gz).toString("utf8");
const safeName=s=>typeof s==="string"&&s.length>0&&s.length<120&&!/[\x00-\x1f|;]/.test(s);
const clean=s=>safeName(s)?s.toLowerCase().replace(/[\x27\u2019]/g,"").trim():"";
function* records(table){
 const pattern=new RegExp("^INSERT INTO "+String.fromCharCode(96)+table+String.fromCharCode(96)+" VALUES (.*);$","gm");
 for(const raw of sql.matchAll(pattern)){
  const fields=[];
  const lexer=/'(?:[^'\\]|\\.)*'|NULL|[-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?|[(),]/g;
  for(const [v] of raw[1].matchAll(lexer)){
   if(v==="(")fields.length=0;
   else if(v===")")yield fields.slice();
   else if(v!==",")fields.push(v[0]==="'"?v.slice(1,-1).replace(/\\(['\\])/g,"$1"):v==="NULL"?null:Number(v));
  }
 }
}
const upper=fs.readdirSync(npcs).filter(f=>/^\d+\.\d+\.\d+\.\d+-npcs\.json$/.test(f)).sort();
if(upper.length<12)throw Error("Partial Forever NPC dataset");
const caps={1453:1,1454:2,1455:1,1456:2,1457:1,1458:2};
const special={2492:"portal",5957:"portal",5958:"portal",2879:"pet",3702:"pet",258930:"pet",4773:"riding",7953:"riding",2818:"Cooking"};
const classes=["Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock","Warrior"];
const profs=["Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","First Aid","Fishing","Herbalism","Leatherworking","Mining","Skinning","Tailoring"];
const group=(s,list)=>list.find(x=>new RegExp("\\b"+x+"\\b","i").test(s||""));
// The NPC subtitle can name the occupation rather than the skill.
const tradeAlias=[["Alchemy",/\balchemist\b/i],["Blacksmithing",/\bblacksmith\b/i],
 ["Enchanting",/\benchanter\b/i],["Engineering",/\bengineer\b/i],["Leatherworking",/\bleatherworker\b/i],
 ["Tailoring",/\btailor\b/i],["Herbalism",/\bherbalist\b/i],["Mining",/\bminer\b/i],["Skinning",/\bskinner\b/i]];
const tradeTitle=s=>tradeAlias.find(([,re])=>re.test(s))?.[0];
const nativeRole={4:"vendor",8:"flight",128:"innkeeper",256:"bank",512:"guild",2048:"battlemaster",4096:"auction",8192:"stable",16384:"repair"};
const atlas=new Map(),current=new Map(),sides=new Map(),factionIDs=new Map(),contemporary=new Map();
const points=p=>p&&[0,1].includes(p.instance)&&p.uiMap>=1400&&p.uiMap<=1459&&p.mapX>0&&p.mapX<1&&p.mapY>0&&p.mapY<1&&Number.isFinite(p.worldX)&&Number.isFinite(p.worldY);
for(const f of upper){
 const d=JSON.parse(fs.readFileSync(path.join(npcs,f),"utf8"));
 if(d.meta?.product!=="wowf"||d.meta?.dataset!=="npcs"||d.meta?.license!=="CC BY 4.0"||d.meta?.clientBuild!==f.split("-")[0])throw Error("Unexpected NPC data "+f);
 for(const [id,n] of Object.entries(d.npcs??{})){
  if(n.side==="Alliance"||n.side==="Horde"||n.side==="Neutral")(sides.get(+id)??sides.set(+id,new Set()).get(+id)).add(n.side==="Alliance"?1:n.side==="Horde"?2:0);
  const observed=(n.positions??[]).filter(p=>[0,1,2991].includes(p.instance)&&Number.isFinite(p.worldX)&&Number.isFinite(p.worldY));
  if(observed.length)contemporary.set(+id,observed);
  for(const p of n.positions??[]) if(points(p)){
   const r=atlas.get(p.uiMap)??atlas.set(p.uiMap,[]).get(p.uiMap);r.push(p);
  }
 }
 for(const n of Object.values(d.objects??{}))for(const p of n.positions??[]) if(points(p)){
  const r=atlas.get(p.uiMap)??atlas.set(p.uiMap,[]).get(p.uiMap);r.push(p);
 }
}
for(const b of fs.readdirSync(profiles).sort()){
 const p=path.join(profiles,b,"creature_details.enUS.json");if(!fs.existsSync(p))continue;
 const d=JSON.parse(fs.readFileSync(p,"utf8"));
 if(d.meta?.locale!=="enUS"||d.meta?.product!=="wowf"||d.meta?.clientBuild!==b||d.meta?.license!=="CC BY 4.0")throw Error("Unexpected creature profiles");
 for(const [id,r] of Object.entries(d.creatures??{})){
  if(r.type===7&&safeName(r.name)&&(r.flags?.[0]&0x02000000)===0&&r.displays?.some(x=>x.scale>0&&![1126,11686,52318].includes(x.displayId)))current.set(+id,r);
  else current.delete(+id);
 }
}
const middle=v=>v.sort((a,b)=>a-b)[Math.floor(v.length/2)];
function fit(p,axis,world){
 const good=[...new Map(p.map(r=>[r[axis],r])).values()].sort((a,b)=>a[axis]-b[axis]);
 if(good.length<7||good.at(-1)[axis]-good[0][axis]<.055)return;
 const subset=Array.from({length:Math.min(good.length,30)},(_,i)=>good[Math.round(i*(good.length-1)/(Math.min(good.length,30)-1))]);
 const slopes=[];
 for(let i=0;i<subset.length;i++)for(let j=i+1;j<subset.length;j++){
  const gap=subset[j][axis]-subset[i][axis];if(gap>.035)slopes.push((subset[j][world]-subset[i][world])/gap);
 }
 if(slopes.length<6)return;
 const d=middle(slopes),c=middle(good.map(r=>r[world]-r[axis]*d));
 if(!Number.isFinite(d)||d>=-80||d<=-22000||good.filter(r=>Math.abs(r[world]-r[axis]*d-c)<.65).length/good.length<.92)return;
 return [c,d];
}
const charts=[];
for(const [map,ps] of atlas){
 const instances=new Set(ps.map(p=>p.instance)); if(instances.size!==1)continue;
 const [x,y]=[fit(ps,"mapX","worldY"),fit(ps,"mapY","worldX")];
 if(x&&y)charts.push({map,continent:ps[0].instance,x,y,area:Math.abs(x[1]*y[1])});
}
charts.sort((a,b)=>a.area-b.area);
const corroborated=new Map();
if(scoutFile)for(const r of JSON.parse(fs.readFileSync(scoutFile,"utf8"))){
 if(!Number.isInteger(r.id)||!caps[r.map]&&!(r.map>=1400&&r.map<=1458)||!safeName(r.name))throw Error("Invalid corroboration");
 const rows=corroborated.get(r.id)??[];rows.push(r);corroborated.set(r.id,rows);
}
const who=new Map;
for(const c of records("creature_template")){
 if(c.length<26||!Number.isSafeInteger(c[0]))throw Error("Classic creature schema mismatch");
 if(!safeName(c[1]))continue;
 if(sides.has(c[0])){
  const sidesForFaction=factionIDs.get(c[9])??factionIDs.set(c[9],new Map()).get(c[9]);
  for(const side of sides.get(c[0]))(sidesForFaction.get(side)??sidesForFaction.set(side,new Set()).get(side)).add(c[0]);
 }
 const r=current.get(c[0]), observed=corroborated.get(c[0])?.filter(o=>clean(o.name)===clean(c[1]))??[];
 if((r&&clean(r.name)===clean(c[1])||observed.length)&&c[12]===7&&(c[17]&0x02010000)===0&&!(c[19]&128)&&c[16]>1){
  if(!r||clean(r.name)!==clean(c[1]))c.scout=observed;
  who.set(c[0],c);
 }
}
const idsPresent=new Map;
for(const m of before.split("-- BEGIN NQT Classic town service references (generated)")[0].matchAll(/\{map=(\d+),id=(\d+),name="(?:\\.|[^"\\])*",role="([a-z]+)"/g)){
 (idsPresent.get(+m[2])??idsPresent.set(+m[2],new Set()).get(+m[2])).add(m[3]);
}
for(const [id,roles] of [[7736,["vendor","innkeeper","food"]],[7942,["vendor","general"]],[10293,["vendor","repair"]]])idsPresent.set(id,new Set(roles));
for(const [id,p] of who){
 const faction=sides.get(id)??new Set(), fs=factionIDs.get(p[9]);
 if(faction.size>1||fs&&fs.size>1){who.delete(id);continue;}
 if(faction.size===1) p.side=[...faction][0];
 else if(fs?.size===1&&[...fs.values()][0].size>=2) p.side=[...fs.keys()][0];
 else if(!p.scout&&!corroborated.has(id)){who.delete(id);continue;}
}
const refs=[], matches=new Map(),conflicts=new Set();
for(const c of records("creature")){
 const [guid,id,world,,wx,wy,,]=c;
 if(![0,1].includes(world)||!who.has(id)||!Number.isFinite(wx)||!Number.isFinite(wy))continue;
 const matching=charts.map(o=>({...o,u:(wy-o.x[0])/o.x[1],v:(wx-o.y[0])/o.y[1]})).filter(o=>o.continent===world&&o.u>.015&&o.u<.985&&o.v>.015&&o.v<.985);
 if(!matching.length)continue;
 const seen=contemporary.get(id);
 // Latest observed interaction is at the player, not at the NPC. Allow a
 // small interaction radius; reject different continents and real moves.
 if(seen&&!seen.some(p=>p.instance===world&&Math.hypot(p.worldX-wx,p.worldY-wy)<=45)){
  conflicts.add(id);continue;
 }
 const n=who.get(id), fresher=current.get(id), text=fresher?.title||n[2]||"", fl=n[16];
 const evidence=n.scout??corroborated.get(id);
 const ch=n.scout||n.side===undefined?matching.find(m=>evidence?.some(o=>o.map===m.map)):matching[0];
 if(!ch)continue;
 const faction=n.side??caps[ch.map];
 if(faction===undefined||caps[ch.map]&&faction!==0&&faction!==caps[ch.map])continue;
 const row=[];
 for(const [bit,role] of Object.entries(nativeRole))if(fl&bit)row.push([role]);
 if(fl&4){
  if(/\b(food|drink|baker|butcher|bread|cheese|fruit|bartender|meat vendor|innkeeper)\b/i.test(text))row.push(["food"]);
  if(/\bgeneral (goods|supplies|merchandise|provisions)\b/i.test(text))row.push(["general"]);
  if(/\b(reagents?|reagent supplies)\b/i.test(text))row.push(["reagent"]);
 }
 if(fl&16){
  const klass=group(text,classes), prof=group(text,profs)||tradeTitle(text), extra=special[id];
  if(/weapon (trainer|master)/i.test(text))row.push(["weapon"]);
  else if(/\bportal trainer\b/i.test(text))row.push(["portal"]);
  else if(/\bpet trainer\b/i.test(text))row.push(["pet"]);
  else if(/\briding (trainer|instructor)\b/i.test(text))row.push(["riding"]);
  else if(extra&&/^(portal|pet|riding)$/.test(extra))row.push([extra]);
  else if(prof||extra==="Cooking")row.push(["profession",prof||extra]);
  else if(klass)row.push(["class",klass]);
 }
 for(const [role,group] of row){
  if(idsPresent.get(id)?.has(role)||n.scout&&!n.scout.some(r=>r.map===ch.map&&r.role===role))continue;
  const key=id+":"+role+":"+ch.map;
  if(!matches.has(key))matches.set(key,{id,role,group,map:ch.map,side:faction,name:fresher?.name??n[1],x:ch.u,y:ch.v});
 }
}
refs.push(...matches.values());
refs.sort((a,b)=>a.map-b.map||a.id-b.id||a.role.localeCompare(b.role));
const control=charts.find(x=>x.map===1444);
const a="-- BEGIN NQT Classic town service references (generated)",b="-- END NQT Classic town service references";
const lines=[a,"-- Historical spawn references from CMaNGOS Classic DB 1.12 (GPL-3.0; see ClassicDB.LICENSE.md and ClassicDB.COPYRIGHT.md).",
 "-- https://github.com/cmangos/classic-db ; Forever names and map chart observations Efficient Games, CC BY 4.0.",
 "-- Reprojection uses validated chart scale/offset. Identity and supported faction cross-checked; the waypoint itself is a historical spawn, not a current sighting.",
 "AT.TownServiceClassicReference={"];
if(scoutFile)lines.splice(4,0,"-- Exact additional ID/zone/role corroboration: Forever Scout players (CC BY 4.0), https://guide.wow4ever.se/en/npc.");
for(const r of refs){
 const x=r.x.toFixed(4),y=r.y.toFixed(4);
 lines.push(" {map="+r.map+",id="+r.id+",name="+JSON.stringify(r.name)+",role="+JSON.stringify(r.role)+",x="+x+",y="+y+",faction="+r.side+(r.group?",group="+JSON.stringify(r.group):"")+"},");
}
lines.push("}",b);
if(mode==="--write"){
 if(refs.length<200||charts.length<26||!control)throw Error("Unexpectedly small reference corpus");
 const old=before.replace(/\r\n/g,"\n"),i=old.indexOf(a),j=old.indexOf(b);
 if((i<0)!==(j<0)||i>=0&&j<i)throw Error("Broken generated boundaries");
 const replaced=i<0?old.trimEnd()+"\n\n"+lines.join("\n")+"\n":old.slice(0,i)+lines.join("\n")+old.slice(j+b.length);
 fs.writeFileSync(packed,replaced.replace(/\n/g,before.includes("\r\n")?"\r\n":"\n"));
}
console.log(JSON.stringify({charts:charts.map(x=>x.map).sort((a,b)=>a-b),feralas:control,refs:refs.length,conflictingSpawnsOmitted:conflicts.size,ids:new Set(refs.map(x=>x.id)).size,maps:new Set(refs.map(x=>x.map)).size,roles:Object.fromEntries([...new Set(refs.map(x=>x.role))].map(r=>[r,refs.filter(x=>x.role===r).length])),cities:Object.fromEntries(Object.keys(caps).map(m=>[m,[...new Set(refs.filter(x=>x.map===Number(m)).map(r=>r.role))]]))},null,2));

