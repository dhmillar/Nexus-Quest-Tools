"use strict";
// Offline only. Reproduces Alliance-only paths from locked 1.60.1.71139 collision evidence.
const fs=require("node:fs"),p=require("node:path"),h=require("node:crypto");
const [proof,terrain,addon,fixture]=process.argv.slice(2),raw=fs.readFileSync(proof,"utf8").replace(/\r\n/g,"\n");
const hash=b=>h.createHash("sha256").update(b).digest("hex");
if(hash(raw)!=="76897cb58095ea108e14f4f9fad175e6233b8c3afb4d7fcf28fc9e9423357a06")throw Error("stormwind source changed");
const S=JSON.parse(raw),T=1600/3,C=T/256,U=T/67;
const info=JSON.parse(fs.readFileSync(p.join(terrain,"index.json")));
if(S.base!=="b590d55"||S.build!=="1.60.1.71139"||info.build!==S.build||info.product!=="wowf"||info.version!==4||S.chart[0]!==1453||S.rows.length!==2)throw Error("exact evidence required");
for(const [k,v]of Object.entries(S.proof))if(hash(fs.readFileSync(p.join(terrain,"tiles","0",k+".nav.gz")))!==v)throw Error("tile revision "+k);
const entries=[],fixtures=[];
for(const {case:id,start,target,feet,old,fine}of S.rows){
 if(old-fine<24||feet.length<8||feet.length>40)throw Error("nonmaterial path");
 const xyz=feet.map(([tile,cell,z])=>{const [col,row]=tile.split("_").map(Number);return [(32-row)*T-((cell>>8)+.5)*C,(32-col)*T-((cell&255)+.5)*C,z]});
 const emit=xyz.filter(([x,y],i)=>{const a=xyz[i-1],b=xyz[i+1];return !a||!b||Math.abs((x-a[0])*(b[1]-y)-(y-a[1])*(b[0]-x))>.01});
 const vertices=emit.map(v=>"{"+v.slice(0,2).map(x=>x.toFixed(7)).join(",")+"}").join(",");
 entries.push(" {"+[...start,...target].map(v=>Math.floor(v/U)).join(",")+",{"+vertices+"},1}, -- 1453:"+id);
 fixtures.push(" {"+[...S.chart.slice(0,2),...S.chart.slice(4,8),...start,...target,old,fine].join(",")+"},");
}
const marker="-- BEGIN NQTDB Stormwind Alliance-only foot contours (generated)",end="-- END NQTDB Stormwind Alliance-only foot contours";
const rows=[marker,"-- Exact 71139 outdoor reciprocal ground proof. Require Alliance at runtime in addition",
"-- to the same hostile-polygon checks applied to every other contour.","do","local rows={",...entries,"}",
"local region=db.LocalDryContours and db.LocalDryContours[0]",
"if region and region.build==\"71139\" then for _,r in ipairs(rows) do region.rows[#region.rows+1]=r end end","end",end];
const f=p.join(addon,"NQTDB.lua"),original=fs.readFileSync(f,"utf8"),EOL=original.includes("\r\n")?"\r\n":"\n",a=original.indexOf(marker),b=original.indexOf(end);
if((a>=0)!==(b>a))throw Error("unpaired section");
const block=rows.join(EOL);
fs.writeFileSync(f,a>=0?original.slice(0,a)+block+original.slice(b+end.length):original.trimEnd()+EOL+EOL+block+EOL);
if(fixture)fs.writeFileSync(fixture,["-- Replayed against 1.5.392.", "return {",...fixtures,"}",""].join("\n"));
