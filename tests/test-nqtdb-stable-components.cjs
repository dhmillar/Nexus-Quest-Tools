"use strict";
const assert = require("node:assert/strict");
const {labelMapping} = require("../tools/stabilize-nqtdb-components.cjs");
const tiles=(...a)=>new Map(a.map((row,i)=>[i+1,Uint32Array.from(row)]));
function check(old, next) {
  const {mapping}=labelMapping(old,next);
  assert.equal(mapping.get(0),0);
  assert.equal(new Set(mapping.values()).size,mapping.size);
  return mapping;
}
// Scan-order labels reverse and old 10 spans two geographic tiles.
let r=check(tiles([10,10,0,21],[10,21,21,0]),tiles([2,2,0,1],[2,1,1,0]));
assert.equal(r.get(2),10); assert.equal(r.get(1),21);
// A split retains only one identity; the smaller component cannot falsely
// satisfy an old anchor or query simply by sharing its label.
r=check(tiles([41,41,41,41,0,0]),tiles([2,1,1,0,0,3]));
assert.equal(r.get(1),41); assert(r.get(2)>41); assert(r.get(3)>41);
// A merge matches two old components, so it does not claim either label.
r=check(tiles([51,0,62,62]),tiles([1,1,1,1]));
assert(r.get(1)>62);
// Equal descendants have a deterministic winner. Unknown base tiles never
// borrow a label even if their scan-order number happens to match.
r=check(tiles([11,11,11,11]),tiles([7,7,5,5],[11,0,0,0]));
assert.equal(r.get(5),11); assert(r.get(7)>11); assert(r.get(11)>11);
console.log("PASS NQT component scan-order, split, merge and new tile identity guards");
