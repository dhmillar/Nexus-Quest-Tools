"use strict";
// Require every bundled, named quest to occur in exactly one assigned audit
// shard. This is an inventory gate; occurrence alone is never route proof.
const fs = require("node:fs"), path = require("node:path");
const [root = "NQT", ...files] = process.argv.slice(2);
if (files.length !== 4) throw Error("usage: node tools/check-quest-route-shards.cjs NQT q0.jsonl q1.jsonl q2.jsonl q3.tsv");
const catalog = new Set(
    [...fs.readFileSync(path.join(root,"LevelGuideData.lua"),"utf8").matchAll(/^\s*\[(\d+)\]=\{/gm)].map(row => Number(row[1]))
);
if (!catalog.size) throw Error("could not read the bundled named quest catalog");
const found = new Set(), report = [];
for (const [shard,file] of files.entries()) {
    const source = fs.readFileSync(file,"utf8").replace(/^\uFEFF/,"");
    const records = source.split(/\r?\n/).filter(Boolean);
    const isTSV = records[0]?.startsWith("id\t");
    if (isTSV) records.shift();
    const candidates = [];
    let catalogCount = 0;
    for (const line of records) {
        const raw = isTSV ? line.split("\t",1)[0] : JSON.parse(line).id;
        const id = Number(raw);
        if (!Number.isSafeInteger(id) || id<=0 || id%4!==shard) throw Error(`shard ${shard}: invalid or misassigned quest ID ${raw}`);
        if (found.has(id)) throw Error(`duplicate quest ID ${id}`);
        found.add(id);
        if (catalog.has(id)) catalogCount++;
        else candidates.push(id);
    }
    report.push({shard,catalogCount,nonCatalogCandidates:candidates.sort((a,b)=>a-b)});
}
const missing = [...catalog].filter(id => !found.has(id));
console.log(JSON.stringify({bundledCatalog:catalog.size,missingBundledIDs:missing,shards:report,
    scope:"membership verification only; no row is counted as a solved route by this check"},null,2));
if (missing.length) process.exitCode = 1;
