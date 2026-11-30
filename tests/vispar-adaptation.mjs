import assert from "node:assert/strict";
const stored=new Map([
  ["filmcase-saved",JSON.stringify([9])],
  ["filmcase-history",JSON.stringify([{id:9,media:3}])],
  ["filmcase-position-9-3","120"],
  ["filmcase-duration-9-3","240"],
]);
Object.defineProperty(globalThis,"localStorage",{value:{getItem:key=>stored.get(key)??null},configurable:true});
const {card}=await import("../public/assets/ui.js");
let html=card({id:9,title:"<script>unsafe</script>",kind:"movie"},{resume:true});
assert.ok(html.includes("continue-card"));
assert.ok(html.includes('aria-valuenow="50"'));
assert.ok(html.includes('href="#title/9?watch=1"'));
assert.ok(html.includes("card-favorite"));
assert.ok(!html.includes("<script>"));
stored.delete("filmcase-duration-9-3");
html=card({id:9,title:"Title",kind:"movie"},{resume:true});
assert.ok(!html.includes('role="progressbar"'),"Unknown duration never invents a progress percentage");
stored.set("filmcase-duration-9-3","60");
html=card({id:9,title:"Title",kind:"movie"},{resume:true});
assert.ok(html.includes('aria-valuenow="100"'),"Progress is bounded to 100%");
console.log("7 continue-watching adaptation checks passed.");
