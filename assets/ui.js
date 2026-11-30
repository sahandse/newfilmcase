export const esc = (value) =>
  String(value ?? "").replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
export const safeUrl = (value) => {
  if (!value || typeof value !== "string") return "";
  const v = value.trim();
  if (v.startsWith("uploads/") || v.startsWith("/uploads/")) {
    return v.startsWith("/") ? v.slice(1) : v;
  }
  try {
    const u = new URL(v);
    return u.protocol === "https:" && !u.username && !u.password ? u.href : "";
  } catch {
    return "";
  }
};
export const fa = (value) => Number(value || 0).toLocaleString(read("filmcase-preferences",{}).digits==="en"?"en-US":"fa-IR");
export const titleName = (t) => t.title_fa || t.title || "بدون عنوان";
export const read = (key, fallback) => {
  try {
    const value = JSON.parse(localStorage.getItem(key));
    return value ?? fallback;
  } catch {
    return fallback;
  }
};
export const write = (key, value) => {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {}
};
const paths = {
  home: '<path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1z"/>',
  search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5"/>',
  film: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 4v16M17 4v16M3 9h4M3 15h4M17 9h4M17 15h4"/>',
  series:
    '<rect x="3" y="6" width="18" height="14" rx="3"/><path d="m8 2 4 4 4-4m-6 9 5 3-5 3z"/>',
  bookmark: '<path d="M6 4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v17l-6-4-6 4z"/>',
  play: '<path d="m9 5 11 7-11 7z"/>',
  download: '<path d="M12 3v12m-5-5 5 5 5-5M4 16v4h16v-4"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  check: '<path d="m5 12 4 4L19 6"/>',
  close: '<path d="m6 6 12 12M6 18 18 6"/>',
  chevron: '<path d="m9 5 7 7-7 7"/>',
  down: '<path d="m6 9 6 6 6-6"/>',
  menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
  moon: '<path d="M20 13a8 8 0 0 1-9-9 8 8 0 1 0 9 9z"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1"/>',
  dashboard:
    '<rect x="3" y="3" width="7" height="7" rx="2"/><rect x="14" y="3" width="7" height="11" rx="2"/><rect x="3" y="14" width="7" height="7" rx="2"/><rect x="14" y="18" width="7" height="3" rx="1"/>',
  settings:
    '<path d="M4 6h16M4 12h16M4 18h16"/><circle cx="8" cy="6" r="2"/><circle cx="16" cy="12" r="2"/><circle cx="10" cy="18" r="2"/>',
  refresh:
    '<path d="M20 7v5h-5M4 17v-5h5"/><path d="M6 7a7 7 0 0 1 12-2l2 3M4 16l2 3a7 7 0 0 0 12-2"/>',
  alert: '<path d="m12 3 10 18H2zM12 9v4m0 4h.01"/>',
  eye: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12"/><circle cx="12" cy="12" r="3"/>',
  logout: '<path d="M10 4H4v16h6m4-12 4 4-4 4M8 12h13"/>',
  layers: '<path d="m12 3 10 5-10 5L2 8zm-10 9 10 5 10-5M2 16l10 5 10-5"/>',
  edit: '<path d="m15 5 4 4M4 20l4-1L20 7a3 3 0 0 0-4-4L4 15z"/>',
  trash: '<path d="M3 6h18M9 6V3h6v3M5 6l1 15h12l1-15M10 10v7m4-7v7"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  star: '<path d="m12 3 2.8 5.8 6.4.9-4.6 4.5 1.1 6.3-5.7-3-5.7 3 1.1-6.3L2.8 9.7l6.4-.9z"/>',
  link: '<path d="m9 15 6-6M8 11l-2 2a4 4 0 0 0 6 6l2-2M10 7l2-2a4 4 0 0 1 6 6l-2 2"/>',
  cloud:
    '<path d="M6 18a5 5 0 0 1-1-10 7 7 0 0 1 13-1 5 5 0 0 1 0 11M12 12v9m-3-3 3 3 3-3"/>',
  shield:
    '<path d="m12 3 8 3v6c0 5-8 9-8 9s-8-4-8-9V6z"/><path d="m8 12 3 3 5-6"/>',
  volume:
    '<path d="m11 4-6 5H2v6h3l6 5zM15 8a6 6 0 0 1 0 8m3-11a10 10 0 0 1 0 14"/>',
  subtitle:
    '<rect x="2" y="4" width="20" height="16" rx="3"/><path d="M5 12h5m3 0h6M5 16h3m3 0h8"/>',
  grid: '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  table:
    '<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 9h18M9 9v12M3 15h18"/>',
  copy: '<rect x="8" y="8" width="13" height="13" rx="2"/><path d="M16 8V3H3v13h5"/>',
  filter: '<path d="M3 4h18l-7 8v8l-4-2v-6z"/>',
  calendar: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
  globe: '<circle cx="12" cy="12" r="9"/><path d="M3.6 9h16.8M3.6 15h16.8M12 3a15 15 0 0 1 0 18M12 3a15 15 0 0 0 0 18"/>',
  award: '<circle cx="12" cy="8" r="6"/><path d="m15.4 12.8 3 7.2-6.4-3.5L5.6 20l3-7.2"/>',
  user: '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  chart: '<path d="M18 20V10M12 20V4M6 20v-6"/><path d="M3 20h18"/>',
  newspaper: '<path d="M4 22h16a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v16a2 2 0 0 1-2 2Zm0 0a2 2 0 0 1-2-2v-9c0-1.1.9-2 2-2h2"/><path d="M18 14h-8M15 18h-5M10 6h8v4h-8z"/>',
  trophy: '<path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6M18 9h1.5a2.5 2.5 0 0 0 0-5H18M4 22h16M10 14.66V17c0 .55-.45 1-1 1H8v4h8v-4h-1c-.55 0-1-.45-1-1v-2.34M18 4H6v7a6 6 0 0 0 12 0V4z"/>',
};
export const icon = (name, cls = "") =>
  `<svg class="icon ${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths[name] || paths.film}</svg>`;
export const badge = (text, tone = "neutral") =>
  `<span class="badge tone-${tone}">${esc(text)}</span>`;
export const placeholder = () =>
  `<div class="poster-placeholder">${icon("film")}<span>پوستر موجود نیست</span></div>`;
export const poster = (t, eager = false) =>
  safeUrl(t.poster)
    ? `<img src="${esc(safeUrl(t.poster))}" alt="پوستر ${esc(titleName(t))}" ${eager ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async">`
    : placeholder();
export function card(t, options = {}) {
  const a = t.availability || {};
  const episode = t.kind === "episode";
  const favorite=read("filmcase-saved",[]).includes(t.id);
  const history=read("filmcase-history",[]).find(item=>item.id===t.id);
  const position=history?Math.max(0,Number(read(`filmcase-position-${t.id}-${history.media}`,0))||0):0;
  const duration=history?Number(read(`filmcase-duration-${t.id}-${history.media}`,0))||0:0;
  const progress=duration>0?Math.min(100,Math.max(0,position/duration*100)):0;
  const progressBar=progress>0?'<span class="watch-progress" role="progressbar" aria-label="پیشرفت تماشا" aria-valuemin="0" aria-valuemax="100" aria-valuenow="'+Math.round(progress)+'"><span style="width:'+progress.toFixed(2)+'%"></span></span>':'';
  const hasDubbed = Boolean(a.dubbed || (t.groups?.dubbed && t.groups.dubbed.length > 0));
  const hasSubtitled = Boolean(a.subtitled || (t.groups?.subtitled && t.groups.subtitled.length > 0));
  const hasTrailer = Boolean(t.trailer);
  return `<article class="movie-card ${options.resume ? "continue-card" : ""}" data-tint="${Math.abs(Number(t.id)||0)%6}"><a href="#title/${t.id}${options.resume ? "?watch=1" : ""}" class="card-link" aria-label="${esc(titleName(t))}"><div class="poster">${poster(t)}${favorite ? `<span class="card-favorite" aria-label="در نشان‌شده‌ها">${icon("bookmark")}</span>` : ""}<div class="poster-top">${t.rating ? `<span class="poster-rating">${icon("star")}${esc(t.rating)}</span>` : ""}${t.year ? badge(esc(t.year), "glass") : ""}${a.paid && !a.free ? badge("خریدی", "glass") : ""}</div><div class="poster-bottom">${hasDubbed ? `<span class="badge-dubbed">${icon("volume")}دوبله</span>` : ""}${hasSubtitled ? `<span class="badge-subtitled">${icon("subtitle")}زیرنویس</span>` : ""}</div><span class="poster-play">${icon("play")}</span>${progressBar}</div><h3>${esc(titleName(t))}</h3><div class="card-meta"><span>${episode ? `فصل ${fa(t.season)} · قسمت ${fa(t.episode)}` : t.kind === "series" ? "سریال" : "فیلم"}</span><span>${esc(t.year)}</span></div></a>${options.resume ? `<span class="resume-note">${position>0 ? `ادامه از دقیقه ${fa(Math.floor(position/60))}` : "ادامه تماشا"}</span>` : ""}</article>`;
}
export const empty = (heading, description, action = "") =>
  `<section class="empty"><span class="empty-symbol">${icon("film")}</span><h2>${esc(heading)}</h2><p>${esc(description)}</p>${action}</section>`;
export const labels = {
  Title: "عنوان اصلی",
  Year: "سال",
  Rated: "رده سنی",
  Released: "تاریخ انتشار",
  Runtime: "مدت",
  Genre: "ژانر",
  Director: "کارگردان",
  Writer: "نویسنده",
  Actors: "بازیگران",
  Plot: "خلاصه کامل",
  Language: "زبان اصلی",
  Country: "کشور",
  Awards: "جوایز",
  Poster: "پوستر",
  Ratings: "امتیاز منابع",
  Metascore: "متاکریتیک",
  imdbRating: "امتیاز IMDb",
  imdbVotes: "رأی‌های IMDb",
  imdbID: "شناسه IMDb",
  Type: "نوع",
  DVD: "انتشار خانگی",
  BoxOffice: "فروش گیشه",
  Production: "تولید",
  Website: "وب‌سایت",
  totalSeasons: "تعداد فصل‌ها",
  Season: "فصل",
  Episode: "قسمت",
  seriesID: "شناسه سریال",
};
export function omdbSections(t) {
  const o=t.omdb||{};
  const value=v=>typeof v==="string"&&v.trim()!==""&&v.trim().toUpperCase()!=="N/A"?v.trim():typeof v==="number"&&Number.isFinite(v)?String(v):"";
  const section=(id,title,html)=>html?'<section class="panel omdb-section" data-omdb-section="'+id+'"><div class="section-head"><h2>'+title+'</h2></div>'+html+'</section>':"";
  const people=[["Director","کارگردان"],["Writer","نویسنده"]].map(([key,label])=>{
    const names=[...new Set(value(o[key]).split(",").map(v=>v.trim()).filter(v=>value(v)))];
    return names.length?'<div class="crew-group"><h3>'+label+'</h3><div class="crew-links">'+names.map(name=>'<a href="#search?q='+encodeURIComponent(name)+'">'+icon(key==="Director"?"film":"edit")+'<span dir="auto">'+esc(name)+'</span></a>').join("")+'</div></div>':"";
  }).join("");
  const ratings=[],sources=new Set();
  if(Array.isArray(o.Ratings))for(const r of o.Ratings){
    if(!r||!value(r.Source)||!value(r.Value))continue;
    const name=value(r.Source),key=/^(?:Internet Movie Database|IMDb)$/i.test(name)?"imdb":/^(?:Metacritic)$/i.test(name)?"metacritic":name.toLowerCase();
    if(sources.has(key))continue;sources.add(key);ratings.push({name:key==="imdb"?"IMDb":name,score:value(r.Value),key});
  }
  if(!sources.has("imdb")&&value(o.imdbRating))ratings.unshift({name:"IMDb",score:value(o.imdbRating)+"/10",key:"imdb"});
  if(!sources.has("metacritic")&&value(o.Metascore))ratings.push({name:"Metacritic",score:value(o.Metascore)+"/100",key:"metacritic"});
  const votes=value(o.imdbVotes),votesText=/^[\d,]+$/.test(votes)?fa(Number(votes.replaceAll(",",""))):votes;
  const ratingsHtml=ratings.length?'<div class="omdb-ratings">'+ratings.map(r=>'<div class="omdb-rating"><span>'+esc(r.name)+'</span><strong dir="ltr">'+esc(r.score)+'</strong>'+(r.key==="imdb"&&votesText?'<small>'+esc(votesText)+' رأی</small>':'')+'</div>').join("")+'</div>':"";
  const facts=[["Released","تاریخ انتشار"],["Runtime","مدت زمان"],["Rated","رده‌بندی سنی"],["Genre","ژانر"],["Country","کشور سازنده"],["Language","زبان اصلی"],["totalSeasons","تعداد فصل‌ها"],["Season","شماره فصل"],["Episode","شماره قسمت"],["DVD","انتشار خانگی"],["Production","شرکت تولیدکننده"]];
  let factsHtml=facts.filter(([key])=>value(o[key])).map(([key,label])=>'<div><dt>'+label+'</dt><dd dir="auto">'+esc(o[key])+'</dd></div>').join("");
  const imdb=value(o.imdbID||t.imdb_id);
  if(/^tt\d{7,10}$/.test(imdb))factsHtml+='<div><dt>شناسه IMDb</dt><dd><a href="https://www.imdb.com/title/'+imdb+'/" target="_blank" rel="noopener noreferrer">'+esc(imdb)+icon("link")+'</a></dd></div>';
  if(/^tt\d{7,10}$/.test(value(o.seriesID)))factsHtml+='<div><dt>سریال اصلی در IMDb</dt><dd><a href="https://www.imdb.com/title/'+esc(o.seriesID)+'/" target="_blank" rel="noopener noreferrer">'+esc(o.seriesID)+icon("link")+'</a></dd></div>';
  if(votesText&&!ratings.length)factsHtml+='<div><dt>تعداد رأی IMDb</dt><dd>'+esc(votesText)+'</dd></div>';
  if(value(o.Website)&&safeUrl(o.Website))factsHtml+='<div><dt>وب‌سایت رسمی</dt><dd><a href="'+esc(safeUrl(o.Website))+'" target="_blank" rel="noopener noreferrer">وب‌سایت اثر '+icon("link")+'</a></dd></div>';
  const awards=[value(o.Awards)?'<div class="omdb-award">'+icon("star")+'<div><h3>جوایز و نامزدی‌ها</h3><p dir="auto">'+esc(o.Awards)+'</p></div></div>':"",value(o.BoxOffice)?'<div class="omdb-boxoffice"><span>فروش گیشه گزارش‌شده</span><strong dir="ltr">'+esc(o.BoxOffice)+'</strong></div>':""].join("");
  return section("crew","عوامل سازنده",people)+section("ratings","امتیازها",ratingsHtml)+section("awards","جوایز و فروش",awards)+section("facts","مشخصات اثر",factsHtml?'<dl class="omdb-facts">'+factsHtml+'</dl>':"");
}
export function metadata(fields) {
  return `<dl class="metadata">${Object.entries(fields || {})
    .filter(([k, v]) => k !== "Response" && v != null && v !== "" && v !== "N/A" && (!Array.isArray(v)||v.length))
    .map(
      ([k, v]) =>
        `<dt>${esc(labels[k] || k)}</dt><dd>${Array.isArray(v) ? v.map((x) => (typeof x === "object" ? esc(`${x.Source || ""}: ${x.Value || ""}`) : esc(x))).join(" · ") : typeof v === "object" ? esc(JSON.stringify(v)) : esc(v)}</dd>`,
    )
    .join("")}</dl>`;
}
export function mediaGroups(t) {
  return `<section class="panel versions" id="versions"><div class="section-head"><div><div class="eyebrow">تماشا و دریافت به انتخاب تو</div><h2>پخش آنلاین و دانلود</h2></div><span class="muted">${fa((t.groups?.dubbed?.length || 0) + (t.groups?.subtitled?.length || 0))} نسخه موجود</span></div><div class="tabs" role="tablist" aria-label="زبان نسخه"><button type="button" role="tab" id="version-tab-dubbed" aria-controls="version-dubbed" aria-selected="true" data-version="dubbed">${icon("volume")}دوبله فارسی ${badge(fa(t.groups?.dubbed?.length))}</button><button type="button" role="tab" id="version-tab-subtitled" aria-controls="version-subtitled" aria-selected="false" tabindex="-1" data-version="subtitled">${icon("subtitle")}زیرنویس فارسی ${badge(fa(t.groups?.subtitled?.length))}</button></div>${["dubbed", "subtitled"].map((key, i) => {
    const allRows = t.groups?.[key] || [];
    const seen = new Map();
    for (const m of allRows) {
      if (m.size_label === "اعلام نشده" || m.size_label === "حجم اعلام نشده") continue;
      const k = m.quality + ":" + m.access_mode;
      const ex = seen.get(k);
      if (!ex) seen.set(k, m);
      else if (!ex.size_label && m.size_label) seen.set(k, m);
    }
    const rows = Array.from(seen.values());
    return `<div id="version-${key}" role="tabpanel" aria-labelledby="version-tab-${key}" ${i ? "hidden" : ""}>${rows.length ? `<div class="quality-header"><span>کیفیت و نسخه</span><span>حجم فایل</span><span>پخش آنلاین و لینک دانلود</span></div>${rows.map((m) => {
    const playLink = safeUrl(m.stream_url) || safeUrl(m.download_url);
    const dlLink = safeUrl(m.download_url) || safeUrl(m.stream_url);
    const sizeText = (m.size_label && m.size_label !== "اعلام نشده" && m.size_label !== "حجم اعلام نشده") ? esc(m.size_label) : "";
    return `<div class="quality-row"><div class="quality-label"><span class="quality-tag">${esc(m.quality)}</span>${m.access_mode === "paid" ? "<small>خرید تک‌عنوان</small>" : "<small>دسترسی رایگان</small>"}</div><span class="file-size" dir="ltr">${sizeText}</span><div class="actions">${m.access_mode === "paid" ? (safeUrl(m.purchase_url) ? `<a class="primary compact" href="${esc(safeUrl(m.purchase_url))}" target="_blank" rel="noopener noreferrer">خرید همین عنوان</a>` : '<span class="muted">خرید در دسترس نیست</span>') : `${playLink ? `<button type="button" class="primary compact btn-play" data-play="${esc(playLink)}" data-media="${m.id}" data-title="${t.id}">${icon("play")}<span>پخش آنلاین</span></button>` : ""}${dlLink ? `<a class="quiet compact btn-download" href="${esc(dlLink)}" target="_blank" rel="noopener noreferrer" download>${icon("download")}<span>دانلود مستقیم</span></a>` : ""}`}</div></div>`;
  }).join("")}` : empty("این نسخه هنوز موجود نیست", "نسخه‌های موجود را از تب دیگر انتخاب کن.")}</div>`;
  }).join("")}</section>`;
}

