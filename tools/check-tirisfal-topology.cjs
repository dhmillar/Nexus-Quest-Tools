"use strict";
// Verify the exact converted world file before associating the previously
// validated relay with it. Run on staged candidate only with --stage.
const fs=require("node:fs"),p=require("node:path"),h=require("node:crypto"),a=require("node:assert/strict");
const [addon,mode]=process.argv.slice(2);
a(addon && (!mode||mode==="--stage"),"usage: node seal-tirisfal-relay.cjs ADDON_PATH [--stage]");
const old="e4b6778b4deaed30575a8d05c24e5b9b9cea38113f7ab1512725bd845b2adca2";
const now="82b91bc86c642615a686c338150cfb2d57a878ea578b20e24cfbdd532ff885f4";
const world=p.join(addon,"NQTDBRouteWorld0.lua"),db=p.join(addon,"NQTDB.lua");
let mark="-- Independently revalidated Tirisfal-Silverpine relay: exact world topology, not Southern Watch.";
const raw=fs.readFileSync(world,"utf8"),src=raw.replace(/\r\n/g,"\n");
if(!src.includes(mark)&&src.includes(mark.replace("Tirisfal-Silverpine","Tirisfal\u2013Silverpine"))) mark=mark.replace("Tirisfal-Silverpine","Tirisfal\u2013Silverpine");
const stamp=mark+'\nAT.NQTDB.RouteWorlds[0].topologyProof="'+now+'"\n';

const idx=src.indexOf(mark),prefix=idx<0?src:src.slice(0,idx);
a(h.createHash("sha256").update(prefix).digest("hex")===now,"current normalized world graph digest mismatch");
if(idx>=0)a(src.slice(idx)===stamp,"unknown fingerprint content");
const data=fs.readFileSync(db,"utf8");
const relay=/^ \[0\]=\{build="71139",topology="([a-f0-9]{64})",\r?\n      faction=1,guard=\{2,1207,-117,1908,904\},component=10661,\r?\n      a=\{1420,222,168\},b=\{1421,162,157\},relay=\{1415,94,-183,82\}\},/m;
a(data.indexOf("db.MapPinGuardRelay={")>=0&&data.match(relay),"exact relay scope/guard/anchors missing");
const actual=data.match(relay)[1];
a((actual===old&&idx<0)||(actual===now&&idx>=0),"half-stamped or unknown relay");
const oldCut=data.includes('db.SouthernWatchDryCut={proof="'+old+'"');
if(!oldCut){
 a(data.includes('db.SouthernWatchDryCut={proof="'+now+'"'),"Unknown Southern Watch proof");
 require("node:child_process").execFileSync(process.execPath,[p.join(__dirname,"check-southern-watch-cut.cjs"),addon],{stdio:"inherit"});
}
if(mode&&idx<0){
 const updated=raw.includes("\r\n")?stamp.replace(/\n/g,"\r\n"):stamp;
 fs.writeFileSync(world,raw+updated);
 fs.writeFileSync(db,data.replace(relay,s=>s.replace(old,now)));
}
console.log(JSON.stringify({world:0,topology:now,relay:"Alliance 1420 to 1421 via 1415",stamp:mode||idx>=0?"present":"verified source, not stamped",SouthernWatchCut:oldCut?"stale remains inactive":"current cut independently verified"}));
