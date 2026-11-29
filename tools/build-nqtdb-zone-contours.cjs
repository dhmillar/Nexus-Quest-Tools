"use strict";
// Usage: node SCRIPT PROOF.json local-71139-terrain-root ADDON_DIRECTORY [testFixture.lua]
const fs=require("node:fs"),p=require("node:path"),h=require("node:crypto");
const [proof,terrain,addon,fixture]=process.argv.slice(2),raw=fs.readFileSync(proof,"utf8").replace(/\r\n/g,"\n");
const hash=b=>h.createHash("sha256").update(b).digest("hex");
if(hash(raw)!=="18e7667be80504cbac374fc52eba046b5acbe43293be53e56b4b0a30690034b1")throw Error("audited cohort changed");
const P=JSON.parse(raw),T=1600/3,C=T/256,U=T/67;
if(P.baseline!=="d4842fd"||P.build!=="1.60.1.71139"||P.data.length!==38)throw Error("inexact build/replay");
for(const [w,files] of Object.entries(P.sources)){
 const dir=p.join(terrain,"world-"+w+"-installed"),info=JSON.parse(fs.readFileSync(p.join(dir,"index.json")));
 if(info.build!==P.build||info.product!=="wowf"||info.version!==4)throw Error("fine source schema/build "+w);
 for(const [f,digest] of Object.entries(files))if(hash(fs.readFileSync(p.join(dir,"tiles",w,f+".nav.gz")))!==digest)throw Error("physical source hash "+w+":"+f);
}
const worlds=new Map,fixtures=[];
for(const r of P.data){
 const {sourceIndex,map,world,old,fine}=r,{start,target,ground}=r.route;
 if(!P.sources[world]||r.chart[0]!==map||r.chart[1]!==world||old-fine<24)throw Error("unproven cohort");
 const path=ground.legs.map(([tile,cell])=>{const [co,row]=tile.split("_").map(Number);return [(32-row)*T-((cell>>8)+.5)*C,(32-co)*T-((cell&255)+.5)*C]});
 if(path.length<4||path.length>160||Math.abs((path.length-1)*C-ground.yards)>.001)throw Error("invalid geometry");
 const emit=path.filter(([x,y],j)=>{const a=path[j-1],b=path[j+1];return !a||!b||Math.abs((x-a[0])*(b[1]-y)-(y-a[1])*(b[0]-x))>.01});
 const exact=[...start,...target].map(v=>Math.floor(v/U)),row=" {"+exact.join(",")+",{"+emit.map(v=>"{"+v.map(x=>x.toFixed(7)).join(",")+"}").join(",")+"}}, -- "+map+":"+sourceIndex;
 const al=worlds.get(world)||[];al.push(row);worlds.set(world,al);
 fixtures.push(" {"+[map,world,...r.chart.slice(4,8),...start,...target,old,fine].join(",")+"},");
}
const begin="-- BEGIN NQTDB survey-proved outdoor walking contours (generated)",end="-- END NQTDB survey-proved outdoor walking contours";
const payload=[begin,"-- Exact 71139 installed client geometry, reciprocal plain-floor foot links only.",
"-- Independently replayed against NQT 1.5.387, safe for both factions; see build-nqtdb-zone-contours.cjs.",
"-- These are scoped measured contours, not an all-water surface model.","db.LocalDryContours=db.LocalDryContours or {}","do","local new={",...[...worlds].map(([w,r])=>" ["+w+"]={\n"+r.join("\n")+"\n },"),"}",
"for w,rows in pairs(new) do"," local old=db.LocalDryContours[w] or {build=\"71139\",rows={}}",
" if old.build==\"71139\" then for _,r in ipairs(rows) do old.rows[#old.rows+1]=r end; db.LocalDryContours[w]=old end","end","end",end].join("\n");
const file=p.join(addon,"NQTDB.lua"),base=fs.readFileSync(file,"utf8"),EOL=base.includes("\r\n")?"\r\n":"\n",a=base.indexOf(begin),b=base.indexOf(end);
if((a>=0)!==(b>a))throw Error("broken generated block");
const contents=payload.replace(/\n/g,EOL);
fs.writeFileSync(file,a>=0?base.slice(0,a)+contents+base.slice(b+end.length):base.trimEnd()+EOL+EOL+contents+EOL);
if(fixture)fs.writeFileSync(fixture,["-- Replayed survey controls (NQT 1.5.387 and fine oracle).","return {",...fixtures,"}",""].join("\n"));
