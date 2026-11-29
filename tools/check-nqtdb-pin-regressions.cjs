"use strict";
// Release gate for the exact native-pin replay. Nothing is approved by a
// totals-only match: fixture identity, outcome, and geometry metrics are checked.
const fs=require("node:fs");
const fields=["case","mode","faction","origin","end","straightYards","state","pathYards","vertices","charts","callbacks","minimapLines","meter"];
const expectedStates=new Set(["routed","unreachable","hostile_settlement","budget","offmesh","projection","position"]);
const keyFor=r=>[r.case,r.mode,r.faction].join("|");
const identity=["case","mode","faction","origin","end","straightYards"];
function records(content) {
  const rows=content.replace(/^\uFEFF/,"").split(/\r?\n/);
  if(rows[0]!==fields.join("\t")) throw Error("Unexpected census schema");
  rows.shift();
  if(rows.at(-1)==="")rows.pop();
  const result=new Map();
  for(const [index,line] of rows.entries()){
    const data=line.split("\t");
    if(data.length!==fields.length)throw Error("Invalid census row "+(index+2));
    const r=Object.fromEntries(fields.map((field,i)=>[field,data[i]]));
    const key=keyFor(r);
    if(!r.case||r.case.includes("|")||!r.mode||r.mode.includes("|")||!["Horde","Alliance"].includes(r.faction)
      ||!expectedStates.has(r.state)||result.has(key))throw Error("Invalid or duplicate case: "+key);
    for(const field of ["origin","end","vertices","callbacks","minimapLines"]){
      if(!/^\d+$/.test(r[field])||!Number.isSafeInteger(+r[field]))throw Error("Invalid "+field+" for "+key);
    }
    const yards=field=>/^\d+(?:\.\d+)?$/.test(r[field])&&Number.isFinite(+r[field]);
    if(!yards("straightYards")||r.state==="routed"&&(!yards("pathYards")||+r.vertices<1))throw Error("Invalid route geometry for "+key);
    result.set(key,r);
  }
  if(!result.size)throw Error("Empty census");
  return result;
}
function compare(base,candidate,improvements=[]){
  const a=records(base),b=records(candidate),approved=new Set(improvements),changed=[],errors=[]; let identical=0;
  if(approved.size!==improvements.length)throw Error("Duplicate approved improvement");
  for(const [key,old] of a){
    const row=b.get(key);
    if(!row||identity.some(f=>row[f]!==old[f])){errors.push(key+": absent or changed fixture");continue;}
    const diffs=fields.filter(f=>row[f]!==old[f]);
    if(!diffs.length){identical++;continue;}
    if(approved.has(key)&&old.state==="unreachable"&&row.state==="routed"){
      approved.delete(key);
      changed.push({key,yards:+row.pathYards,callbacks:+row.callbacks});
    }else errors.push(key+": "+old.state+" -> "+row.state+" ["+diffs.join(",")+"]");
  }
  for(const key of b.keys())if(!a.has(key))errors.push(key+": unexpected new fixture");
  for(const key of approved)errors.push(key+": approved improvement was not observed");
  return {cases:a.size,identical,changed,errors};
}
module.exports={compare};
if(require.main===module){
 const [a,b,allow]=process.argv.slice(2);
 if(!a||!b||process.argv.length>5)throw Error("usage: node tools/check-nqtdb-pin-regressions.cjs BASELINE CANDIDATE [APPROVED_JSON_KEYS]");
 const options=allow?JSON.parse(fs.readFileSync(allow,"utf8")):[];
 if(!Array.isArray(options)||options.some(x=>typeof x!=="string"))throw Error("Invalid approved improvement list");
 const result=compare(fs.readFileSync(a,"utf8"),fs.readFileSync(b,"utf8"),options);
 console.log(JSON.stringify(result,null,2));
 if(result.errors.length)process.exitCode=1;
}
