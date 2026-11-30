import test from 'node:test';
import assert from 'node:assert/strict';
import {dualDate,mergeEntries,validEntry,validateImport,publicEntries} from '../src/data.mjs';
const item={id:'x',kind:'news',title:'خبر سینما',source_url:'https://www.imdb.com/news/movie',image_url:'',status:'draft',event_date:'2026-11-30'};
test('Gregorian and Iranian dates agree at Nowruz',()=>{assert.match(dualDate('2026-03-21').jalali,/۱۴۰۵/);assert.match(dualDate('2026-03-21').jalali,/فروردین/);assert.equal(dualDate('2026-03-21').gregorian,'21 Mar 2026');});
test('Invalid calendar dates never roll over',()=>{assert.equal(dualDate('2026-02-31').gregorian,'');assert.equal(dualDate('bad').gregorian,'');});
test('Manual edits override automatic feed and deletion survives refresh',()=>{assert.equal(mergeEntries([item],[{...item,title:'ویرایش'}])[0].title,'ویرایش');assert.deepEqual(mergeEntries([item],[{...item,deleted:true}]),[]);});
test('Drafts are excluded from public content',()=>{assert.deepEqual(publicEntries([item],'news'),[]);assert.equal(publicEntries([{...item,status:'published'}],'news').length,1);});
test('Import rejects executable URLs and invalid box office values',()=>{assert.throws(()=>validateImport([{...item,source_url:'javascript:alert(1)'}]));assert.ok(validEntry({...item,kind:'boxoffice',gross_usd:-1,rank_no:1}));assert.equal(validEntry({...item,kind:'boxoffice',gross_usd:120000,rank_no:1}),null);});
