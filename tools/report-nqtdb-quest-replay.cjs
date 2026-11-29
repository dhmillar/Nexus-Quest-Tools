"use strict";
// Rank sampled routing failures by chart and stage without inferring that an
// observed coordinate is a complete quest, or a walkable position in this build.
const fs = require("node:fs");
const path = require("node:path");
const [root, fixtures, replay, candidate] = process.argv.slice(2);
if (!root || !fixtures || !replay) throw Error("usage: node report.cjs REPO fixtures.tsv baseline.tsv [candidate.tsv]");
const { readWorld, locate } = require(path.resolve(root, "tools/audit-nqtdb-ground-coverage.cjs"));
function read(file, fields) {
  const lines = fs.readFileSync(file, "utf8").replace(/^\uFEFF/, "").replace(/\r?\n$/, "").split(/\r?\n/);
  const header = lines.shift().split("\t");
  if (new Set(header).size !== header.length || fields.some(x => !header.includes(x))) throw Error("Invalid header: " + file);
  return lines.map((s, i) => {
    const values = s.split("\t");
    if (values.length !== header.length) throw Error("Invalid fields: " + file + ":" + (i + 2));
    return Object.fromEntries(header.map((x, j) => [x, values[j]]));
  });
}
const keys = ["quest", "leg", "world", "startMap", "endMap", "faction"];
const origins = ["startWorldX", "startWorldY"], goals = ["endWorldX", "endWorldY"];
const inputs = read(fixtures, [...keys, ...origins, ...goals, "expected"]).filter(x => x.expected === "connected");
for (const row of inputs) {
  if (!["Alliance", "Horde"].includes(row.faction) || !["return", "outbound"].includes(row.leg)
    || ["world", "quest", "startMap", "endMap", ...origins, ...goals].some(k => row[k].trim() === "" || !Number.isFinite(+row[k]))) throw Error("Invalid fixture");
}
const worlds = new Map([...new Set(inputs.map(r => +r.world))].filter(w => [0,1,2991].includes(w)).map(w => [w, readWorld(w, path.resolve(root, "NQT"))]));
function readPairs(file) {
  const r = read(file, [...keys, "poi", "status", "approx", "matchedSourceYards", "pathYards"]);
  if (r.length !== 2 * inputs.length) throw Error("Incomplete replay: " + file);
  return inputs.map((input, i) => {
    const [native, standalone] = r.slice(i * 2, i * 2 + 2);
    if (native.poi !== "native" || standalone.poi !== "standalone"
      || keys.some(k => native[k] !== input[k] || standalone[k] !== input[k])
      || [native, standalone].some(x => x.caseNumber !== undefined && +x.caseNumber !== i + 1)) throw Error("Replay identity mismatch at " + (i + 1));
    return [native, standalone];
  });
}
const ground = (r, [x, y]) => locate(worlds, {instance: +r.world, worldX: +r[x], worldY: +r[y]}).status;
function outcome(x) {
  if (x.status !== "routed") return x.status;
  if (x.matchedSourceYards === "" || x.pathYards === "" || !Number.isFinite(+x.matchedSourceYards) || !Number.isFinite(+x.pathYards)) throw Error("Incomplete route proof");
  if (x.approx === "approach") return "approach";
  if (x.approx !== "exact") throw Error("Unknown route grade");
  return +x.matchedSourceYards <= 2 ? "exactSampleSite" : "alternateSite";
}
function bump(o, key) { o[key] = (o[key] || 0) + 1; }
const baseline = readPairs(replay), after = candidate ? readPairs(candidate) : null;
const result = {fixtures: inputs.length, distinctQuestIDs: new Set(inputs.map(r => r.quest)).size,
  distinctCharts: new Set(inputs.flatMap(r => [r.startMap, r.endMap])).size, modes: {}, failureGround: {}, comparisons: {}, byChartPhase: [], nativeAvailableButStandaloneMissing: 0};
const groups = new Map();
inputs.forEach((input, i) => {
  const k = input.world + "/" + input.startMap + "->" + input.endMap + "/" + input.leg;
  if (!groups.has(k)) groups.set(k, {key:k, fixtures:0, failures:0, statuses:{}});
  const group = groups.get(k); group.fixtures++;
  if (baseline[i][0].status === "routed" && baseline[i][1].status === "objective_missing") {
    result.nativeAvailableButStandaloneMissing++; group.nativeAvailableButStandaloneMissing = (group.nativeAvailableButStandaloneMissing || 0) + 1;
  }
  baseline[i].forEach((r, j) => {
    const status = outcome(r);
    bump(result.modes[r.poi] ??= {}, status);
    if (j === 1) {
      bump(group.statuses, status);
      if (r.status !== "routed") { group.failures++; bump(result.failureGround, [status, ground(input, origins), ground(input, goals)].join("/")); }
    }
    if (after) bump(result.comparisons[r.poi] ??= {}, status + " -> " + outcome(after[i][j]));
  });
});
result.byChartPhase = [...groups.values()].sort((a,b) => b.failures - a.failures || a.key.localeCompare(b.key));
console.log(JSON.stringify(result, null, 2));
