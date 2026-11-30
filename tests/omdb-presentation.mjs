import assert from "node:assert/strict";
import {omdbSections} from "../public/assets/ui.js";
const full={imdb_id:"tt1234567",omdb:{
  Director:"Director One, Director Two",Writer:"Writer One",Released:"01 Jan 2024",
  Runtime:"120 min",Rated:"PG-13",Genre:"Drama",Country:"Iran",Language:"Persian",
  Awards:"1 win & 2 nominations.",BoxOffice:"$1,234,567",DVD:"02 Feb 2024",
  Production:"Studio",Website:"https://example.test/",totalSeasons:"3",Season:"1",Episode:"2",seriesID:"tt7654321",
  imdbRating:"8.4",imdbVotes:"123,456",Metascore:"80",
  Ratings:[{Source:"Internet Movie Database",Value:"8.4/10"},{Source:"Rotten Tomatoes",Value:"90%"},{Source:"Metacritic",Value:"80/100"}],
}};
let html=omdbSections(full);
for(const id of ["crew","ratings","awards","facts"])assert.ok(html.includes('data-omdb-section="'+id+'"'),id);
assert.ok(html.includes("#search?q=Writer%20One"));
assert.ok(html.includes("#search?q=Director%20Two"));
assert.equal(html.split("<strong dir=\"ltr\">8.4/10").length-1,1,"IMDb score is not duplicated");
assert.equal(html.split("<strong dir=\"ltr\">80/100").length-1,1,"Metacritic score is not duplicated");
assert.ok(html.includes("۱۲۳٬۴۵۶"));
assert.ok(html.includes("$1,234,567"));
assert.ok(html.includes("https://www.imdb.com/title/tt7654321/"));
assert.ok(html.includes("وب‌سایت اثر"));
assert.equal(omdbSections({omdb:{Awards:"N/A",Director:"N/A",Ratings:[],Runtime:""}}),"");
html=omdbSections({omdb:{Director:'<img src=x onerror=alert(1)>',Awards:"<script>bad</script>",Website:"javascript:alert(1)",Ratings:[{Source:"<script>",Value:"9/10"},null]}});
assert.ok(!html.includes("<script>"));
assert.ok(!html.includes("<img "));
assert.ok(!html.includes('href="javascript:'));
assert.ok(omdbSections({omdb:{imdbRating:"8",Metascore:"70"}}).includes("70/100"));
console.log("OMDb presentation checks passed: sections, people links, ratings, empty values and escaping.");
