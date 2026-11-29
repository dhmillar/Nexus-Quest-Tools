"use strict";
// Reconcile a rebuilt dry component index with the previous index without
// changing connectivity. Signed proof rows refer to component labels at fixed
// geographic anchors, so gratuitous scan-order renumbering breaks good routes.
const fs = require("node:fs"), path = require("node:path");
const alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const worlds = [0, 1, 2991], cellSize = 67 * 67;
const digit = (n, d) => Array.from({length:d}, (_,i) => alphabet[(n >> (6*(d-i-1))) & 63]).join("");
function labelMapping(oldTiles, nextTiles) {
  let max = 0;
  const priorOwners = new Map(), next = new Map();
  for (const tile of oldTiles.values()) for (const id of tile) max = Math.max(max, id);
  for (const [key, nextTile] of nextTiles) {
    const oldTile = oldTiles.get(key);
    for (let i = 0; i < nextTile.length; i++) {
      const id = nextTile[i], old = oldTile?.[i] || 0;
      if (!id) continue;
      let r = next.get(id);
      if (!r) { r={id, count:0, common:0, old:0, merged:false}; next.set(id,r); }
      r.count++;
      if (old) {
        r.common++;
        if (r.old && r.old !== old) r.merged = true;
        if (!r.old) r.old = old;
      }
    }
  }
  for (const r of next.values()) {
    if (!r.old || r.merged) continue;
    const incumbent=priorOwners.get(r.old);
    if (!incumbent || r.common>incumbent.common || (r.common===incumbent.common && r.id<incumbent.id)) priorOwners.set(r.old,r);
  }
  const mapping=new Map([[0,0]]);
  for (const r of [...next.values()].sort((a,b)=>a.id-b.id)) {
    const mapped=priorOwners.get(r.old)===r ? r.old : ++max;
    if(mapped>262143) throw Error("stable component label exceeds encoding");
    mapping.set(r.id,mapped);
  }
  if(new Set(mapping.values()).size!==mapping.size) throw Error("noninjective stable component map");
  return {mapping, next, priorOwners};
}
function decode(content) {
  const root=new Map(); let tiles;
  for(const line of content.split(/\r?\n/)) {
    const world=/^ \[(\d+)\]=\{$/.exec(line);
    if(world) {
      const key=+world[1]; if(root.has(key)||!worlds.includes(key)) throw Error("unexpected index world");
      tiles=new Map(); root.set(key,tiles); continue;
    }
    if(line===" },") { tiles=undefined; continue; }
    const m=/^  \[(\d+)\]="([A-Za-z0-9+/]+)",$/.exec(line);
    if(!m) { if(tiles) throw Error("unrecognized component entry"); continue; }
    if(!tiles||tiles.has(+m[1])||m[2].length%5) throw Error("unexpected tile");
    const tile=new Uint32Array(cellSize);
    let offset=0;
    for(let i=0;i<m[2].length;i+=5) {
      const [a,b,c,d,e]=[...m[2].slice(i,i+5)].map(k=>alphabet.indexOf(k));
      const end=offset+a*64+b;
      if(end<=offset || end>cellSize) throw Error("component run extent");
      tile.fill(c*4096+d*64+e,offset,end); offset=end;
    }
    if(offset!==cellSize) throw Error("short component tile");
    tiles.set(+m[1],tile);
  }
  if(root.size!==3||tiles) throw Error("incomplete component index");
  return root;
}
function geometry(root, world) {
  const file=world===2991?"NQTDBRouteTiles.lua":"NQTDBRouteWorld"+world+".lua";
  const header=fs.readFileSync(path.join(root,file),"utf8").slice(0,4000);
  return ["tx","ty","nx","ny","cells"].map(key=>{
    const n=Number(header.match(new RegExp("\\b"+key+"=(-?\\d+)"))?.[1]);
    if(!Number.isSafeInteger(n)) throw Error("invalid route grid header: "+key);
    return n;
  }).join("/");
}
function encode(tile, mapping) {
  let previous=-1,count=0,out="";
  for (const id of tile) {
    const p=mapping.get(id);
    if (p===undefined) throw Error("unmapped component label");
    if (p===previous && count<4095) count++;
    else { if(count)out+=digit(count,2)+digit(previous,3);previous=p;count=1; }
  }
  if(count)out+=digit(count,2)+digit(previous,3);
  return out;
}
function main(args) {
  const [oldRoot,nextRoot,output]=args;
  if(!output||args.length!==3) throw Error("usage: node stabilize-nqtdb-components.cjs PREVIOUS_ADDON NEW_ADDON OUTPUT");
  const file="NQTDBDryComponents.lua";
  const before=decode(fs.readFileSync(path.join(oldRoot,file),"utf8"));
  const after=decode(fs.readFileSync(path.join(nextRoot,file),"utf8"));
  const content=["-- SPDX-License-Identifier: GPL-3.0-or-later","-- Reachability labels derived from NQTDB dry edges; unchanged groups retain stable labels.","local _,AT=...","AT.NQTDB.DryComponents={"];
  for(const world of worlds) {
    if(geometry(oldRoot,world)!==geometry(nextRoot,world)) throw Error("grid chart shifted: "+world);
    const tiles=after.get(world), {mapping,next,priorOwners}=labelMapping(before.get(world),tiles);
    content.push(" ["+world+"]={", ...[...tiles].map(([k,v])=>"  ["+k+"]=\""+encode(v,mapping)+"\","), " },");
    console.log(JSON.stringify({world,components:next.size,stableLabels:priorOwners.size,mergeCandidates:[...next.values()].filter(r=>r.merged).length}));
  }
  fs.writeFileSync(output,[...content,"}",""].join("\n"));
}
module.exports={labelMapping,decode};
if(require.main===module) main(process.argv.slice(2));
