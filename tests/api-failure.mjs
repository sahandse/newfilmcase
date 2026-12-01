import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import vm from 'node:vm';
const publicCode = await readFile(new URL('../public/assets/app.js', import.meta.url), 'utf8');
assert.equal(await readFile(new URL('../assets/app.js', import.meta.url), 'utf8'), publicCode,
  'both distribution entry points share the same API behavior');
assert.ok(!publicCode.includes('gh-pages-preview-token'));
assert.ok(!publicCode.includes('staticFallback('));
const source = publicCode.slice(publicCode.indexOf('async function api('), publicCode.indexOf('function routeInfo()'));
function make(fetch, timer = setTimeout) {
  const session = {csrf:'session-test', admin:false};
  const api = vm.runInNewContext(source + '\napi', {
    fetch, session, URLSearchParams, AbortController, setTimeout:timer, clearTimeout,
  });
  return {api, session};
}
for (const route of ['session','login','admin/settings','admin/status','admin/health','title']) {
  let requests = 0;
  const {api, session} = make(async () => {requests++; throw Error('network offline');});
  await assert.rejects(api(route, route.includes('settings') ? {value:1} : null, {id:999}), /network offline/);
  assert.equal(requests, 1, 'no static catalog fetch or fake mutation on ' + route);
  assert.equal(session.admin, false, 'network failure cannot grant admin');
}
const denied = make(async () => ({ok:false, json:async () => ({error:'Unauthorized'})}));
await assert.rejects(denied.api('login', {email:'test'}), /Unauthorized/);
assert.equal(denied.session.admin, false);
const html = make(async () => ({ok:true, json:async () => {throw Error('HTML instead of JSON');}}));
await assert.rejects(html.api('home'), /پاسخ سرور معتبر نیست/);
const wrong = make(async () => ({ok:true, json:async () => []}));
await assert.rejects(wrong.api('catalog'), /ساختار پاسخ/);
const falseSuccess = make(async () => ({ok:true, json:async () => ({error:'Not saved'})}));
await assert.rejects(falseSuccess.api('admin/settings', {}), /Not saved/);
let signal;
const slow = make(async (_, options) => {
  signal=options.signal;
  return new Promise((_, reject) => signal.addEventListener('abort', () => {
    const error=new Error('Aborted'); error.name='AbortError'; reject(error);
  }));
}, (callback) => setTimeout(callback, 1));
await assert.rejects(slow.api('home'), /زمان اتصال/);
assert.equal(signal.aborted, true);
const good = make(async (_, options) => {
  assert.equal(options.credentials,'same-origin');
  assert.equal(options.headers['X-CSRF-Token'],'session-test');
  return {ok:true,json:async()=>({saved:true})};
});
assert.equal((await good.api('admin/settings', {value:1})).saved,true);
console.log('API failure checks passed: no fake authentication, save acknowledgements, metrics or substitute titles; timeout/JSON/HTTP errors remain failures.');
