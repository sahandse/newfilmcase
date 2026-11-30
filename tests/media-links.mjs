import assert from "node:assert/strict";
import {parseFilmcaseLink} from "../public/assets/studio.js";
assert.deepEqual(parseFilmcaseLink("https://filmcase.upera.tv/3086132-11-720"),{code:"3086132-11-720",language:"subtitled",quality:"720"});
assert.deepEqual(parseFilmcaseLink("https://filmcase.upera.tv/3087506-0-720"),{code:"3087506-0-720",language:"dubbed",quality:"720"});
assert.equal(parseFilmcaseLink("https://filmcase.upera.tv/videos/3086132-11-HQ_1080.mkv?token=sample").quality,"HQ_1080");
for(const url of [
  "https://example.com/3086132-11-720",
  "https://filmcase.upera.tv.evil.test/3086132-11-720",
  "https://filmcase.upera.tv@evil.test/3086132-11-720",
  "http://filmcase.upera.tv/3086132-11-720",
  "https://filmcase.upera.tv:444/3086132-11-720",
  "https://filmcase.upera.tv/3086132-22-720",
  "https://filmcase.upera.tv/3086132-0-999",
  "https://filmcase.upera.tv/%ZZ",
])assert.equal(parseFilmcaseLink(url),null,url);
console.log("11 Filmcase link parser checks passed.");
