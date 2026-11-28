"use strict";
// Export bounded objective facts, not quest prose or dialogue. CC BY 4.0,
// Efficient Games World of Warcraft: Forever build 1.60.1.71139 quest cache:
// https://github.com/JIVESCORP/eg-link-output-wowf/blob/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf/1.60.1.71139/quests.enUS.json
const fs=require("node:fs"),crypto=require("node:crypto");
const [input,output]=process.argv.slice(2);
if(!input||!output)throw Error("Usage: node tools/export-current-combat-objectives.cjs <pinned quests.enUS.json> <output.tsv>");
const raw=fs.readFileSync(input);
if(crypto.createHash("sha256").update(raw).digest("hex")!=="a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47")throw Error("Unexpected quest cache");
const d=JSON.parse(raw),m=d.meta;
if(m?.product!=="wowf"||m.dataset!=="quests"||m.clientBuild!=="1.60.1.71139"||m.locale!=="enUS"||m.license!=="CC BY 4.0")throw Error("Unexpected cache metadata");
const allowed=n=>Number.isSafeInteger(n)&&n>0;
const rows=[];
for(const [q,r] of Object.entries(d.quests)){
    if(!allowed(Number(q)))continue;
    for(const o of r.objectives??[]){
        if(o.type!=="monster"||!allowed(o.id)||!allowed(o.objectId)||typeof o.text!=="string")continue;
        const text=o.text.replace(/[\r\n\t ]+/g," ").trim();
        if(!text||text.length>240||/[\x00-\x1F\x7F]/.test(text))continue;
        rows.push([q,o.id,o.objectId,text].join("\t"));
    }
}
fs.writeFileSync(output,rows.join("\n")+"\n");
console.log(rows.length+" labeled monster counters");

