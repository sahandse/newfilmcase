import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFile} from 'node:fs/promises';
const source = await readFile(new URL('../public/sw.js',import.meta.url),'utf8');
assert.equal(source, await readFile(new URL('../sw.js',import.meta.url),'utf8'));
const handlers={}, deleted=[];
vm.runInNewContext(source, {
  self:{location:{origin:'https://example.test'},addEventListener:(name,fn)=>handlers[name]=fn,
    clients:{claim:async()=>{}},skipWaiting:async()=>{}},
  caches:{keys:async()=>['filmcase-v3','filmcase-v4','other-app-cache'], delete:async(key)=>deleted.push(key)},
  URL, fetch:async()=>{throw Error('not called by excluded requests');}, console,
});
let activated;
handlers.activate({waitUntil:(promise)=>activated=promise});await activated;
assert.deepEqual(deleted,['filmcase-v3'],'cache upgrades affect only Filmcase-owned stale caches');
for(const [path,destination,method] of [['api.php?route=session','', 'GET'],['private.php','', 'GET'],
  ['movie.mp4','video','GET'],['audio.mp3','audio','GET'],['assets/app.js','script','POST']]) {
  let handled=false;
  handlers.fetch({request:{url:'https://example.test/'+path,method,destination,mode:'same-origin',headers:{get:()=>null}},respondWith:()=>{handled=true;}});
  assert.equal(handled,false,'never cache '+path);
}
console.log('Service worker checks passed: API, dynamic pages and media excluded; unrelated app caches preserved.');
