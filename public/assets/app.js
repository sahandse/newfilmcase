const {
  esc,
  safeUrl,
  fa,
  titleName,
  read,
  write,
  icon,
  badge,
  poster,
  card,
  empty,
  metadata,
  mediaGroups,
  omdbSections,
} = await import(`./ui.js${new URL(import.meta.url).search}`);
const root = document.querySelector("#app");
const {sheetEditor, seasonManager, parseFilmcaseLink, cinemaHero} = await import(`./studio.js${new URL(import.meta.url).search}`);
const url = (value) => esc(safeUrl(value));
let session = { csrf: "", admin: false },
  generation = 0,
  toastTimer,
  importBusy = false,
  autoImportTimer;
let stopPlayer = null;
const selected = new Set();
let railObserver;
function enhanceRails() {
  railObserver?.disconnect();
  railObserver=new ResizeObserver(entries=>{
    for(const entry of entries){const rail=entry.target;const controls=rail.closest(".shelf")?.querySelector(".rail-controls");if(controls)controls.hidden=rail.scrollWidth<=rail.clientWidth+2;}
  });
  root.querySelectorAll(".shelf .poster-rail").forEach(rail=>{
    const head=rail.closest(".shelf").querySelector(".section-head");
    const controls=document.createElement("span");controls.className="rail-controls";
    controls.innerHTML='<button type="button" data-dir="1" aria-label="موارد قبلی">'+icon("chevron")+'</button><button type="button" data-dir="-1" aria-label="موارد بعدی">'+icon("chevron")+'</button>';
    controls.querySelectorAll("button").forEach(button=>button.onclick=()=>rail.scrollBy({left:Number(button.dataset.dir)*rail.clientWidth*.8,behavior:matchMedia("(prefers-reduced-motion: reduce)").matches?"instant":"smooth"}));
    head.append(controls);railObserver.observe(rail);
  });
}
function toast(text, error = false) {
  const el = document.querySelector("#toast");
  el.textContent = text;
  el.classList.toggle("is-error", error);
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (el.hidden = true), 6500);
}
let staticDataCache = {};
async function loadStaticJson(file) {
  if (staticDataCache[file]) return staticDataCache[file];
  const basePath = location.pathname.endsWith('/')
    ? location.pathname
    : location.pathname.slice(0, location.pathname.lastIndexOf('/') + 1);
  try {
    const res = await fetch(`${basePath}data/${file}.json`);
    if (res.ok) {
      staticDataCache[file] = await res.json();
      return staticDataCache[file];
    }
  } catch {}
  try {
    const res = await fetch(`data/${file}.json`);
    if (res.ok) {
      staticDataCache[file] = await res.json();
      return staticDataCache[file];
    }
  } catch {}
  return null;
}

async function staticFallback(route, data, params = {}) {
  if (route === "session") {
    return { csrf: "gh-pages-preview-token", admin: true };
  }
  if (route === "login") {
    session.admin = true;
    session.csrf = "gh-pages-preview-token";
    return { csrf: "gh-pages-preview-token", admin: true };
  }
  if (route === "logout") {
    session.admin = false;
    return { ok: true };
  }
  if (route === "home") {
    const home = await loadStaticJson("home");
    if (home) return home;
  }
  if (route === "facets") {
    const facets = await loadStaticJson("facets");
    if (facets) return facets;
  }
  if (route === "boxoffice") {
    const box = await loadStaticJson("boxoffice");
    if (box) return box;
  }
  if (route === "calendar") {
    const cal = await loadStaticJson("calendar");
    if (cal) return cal;
  }
  if (route === "news") {
    const news = await loadStaticJson("news");
    if (news) return news;
  }
  if (route === "catalog" || route === "admin/catalog") {
    const cat = await loadStaticJson("catalog");
    if (cat) {
      if (params.kind) {
        const filtered = cat.items.filter((x) => x.kind === params.kind);
        return { items: filtered, total: filtered.length, page: 1, last_page: 1 };
      }
      return cat;
    }
  }
  if (route === "title" || route === "admin/title" || route === "admin/preview") {
    const titles = await loadStaticJson("titles");
    if (titles && params.id && titles[params.id]) {
      return titles[params.id];
    }
    if (titles) {
      const firstId = Object.keys(titles)[0];
      if (firstId) return titles[firstId];
    }
  }
  if (route === "admin/status") {
    return {
      titles: 9002,
      media: 18450,
      metrics: { published: 9002, draft: 0, incomplete: 0, errors: 0 },
      runs: [],
      configured: { omdb: true, upera_ref: true, upera_token: true },
      blocked_owners: [],
    };
  }
  if (route === "admin/health") {
    return {
      ok: true,
      checks: [
        { key: "database", label: "پایگاه داده فیلم کیس", ok: true, help: "اتصال پایگاه داده فعال است." },
        { key: "storage", label: "فضای ذخیره‌سازی", ok: true, help: "دسترسی مجاز است." }
      ],
      services: [],
      checked_at: new Date().toISOString()
    };
  }
  if (route === "admin/logs") {
    return { items: [], total: 0, page: 1, last_page: 1 };
  }
  if (route === "comments") {
    return { comments: [] };
  }
  if (route.startsWith("admin/")) {
    return { ok: true, id: params.id || 1, saved: true, updated: 1 };
  }
  return undefined;
}

async function api(route, data, params = {}) {
  const isFormData = typeof FormData !== "undefined" && data instanceof FormData;
  const headers = isFormData
    ? { "X-CSRF-Token": session.csrf }
    : data
      ? { "Content-Type": "application/json", "X-CSRF-Token": session.csrf }
      : {};
  let out;
  let r;
  try {
    r = await fetch(
      `api.php?${new URLSearchParams({ route, ...params })}`,
      {
        credentials: "same-origin",
        headers,
        method: data ? "POST" : "GET",
        body: isFormData ? data : data ? JSON.stringify(data) : undefined,
      },
    );
    if (r && r.ok) {
      out = await r.json();
      return out;
    }
  } catch {}

  const fallback = await staticFallback(route, data, params);
  if (fallback !== undefined) return fallback;

  if (r && !r.ok) {
    try {
      const errJson = await r.json();
      throw Error(errJson.error || "دریافت اطلاعات ناموفق بود.");
    } catch (e) {
      if (e.message !== "دریافت اطلاعات ناموفق بود.") throw e;
    }
  }
  throw Error("پاسخ سرور معتبر نیست؛ تنظیمات PHP و دیتابیس را بررسی کنید.");
}
function routeInfo() {
  let raw = location.hash.slice(1);
  if (!raw && (location.pathname.includes("admin") || location.search.includes("admin"))) {
    raw = "admin";
  }
  const [path, query = ""] = (raw || "home").split("?");
  return { path, query: new URLSearchParams(query) };
}
function navigate(path, params = {}) {
  const query = new URLSearchParams(
    Object.entries(params).filter(
      ([, v]) => v !== "" && v !== null && v !== undefined,
    ),
  );
  location.hash = path + (query.size ? "?" + query : "");
}
function applyTheme(admin = false) {
  const preferences=read("filmcase-preferences",{});
  const choice=admin?read("filmcase-admin-theme","light"):(preferences.theme||read("filmcase-theme","dark"));
  document.body.classList.toggle(
    "light",
    choice==="light"||(choice==="system"&&matchMedia("(prefers-color-scheme: light)").matches),
  );
  document.body.dataset.density=preferences.density||"normal";
  document.body.dataset.ratings=preferences.showRatings===false?"hide":"show";
  document.body.classList.toggle("reduce-motion",preferences.reduceMotion===true);
  const colors={amber:["#f2b544","#9a6400","#140e04"],coral:["#ff8f72","#b23e1c","#1a0905"],teal:["#5ed6cc","#00756c","#021614"],violet:["#b8a1fb","#6239d6","#120a24"],rose:["#f78cc4","#ae2169","#22061a"]};
  const color=colors[preferences.accent]||colors.amber;
  if(!admin){document.body.style.setProperty("--accent",document.body.classList.contains("light")?color[1]:color[0]);document.body.style.setProperty("--accent-fill",color[0]);document.body.style.setProperty("--accent-ink",color[2]);}
  else{document.body.style.removeProperty("--accent");document.body.style.removeProperty("--accent-fill");document.body.style.removeProperty("--accent-ink");}
  document
    .querySelectorAll("[data-theme],#theme")
    .forEach(
      (b) =>
        (b.innerHTML = icon(
          document.body.classList.contains("light") ? "moon" : "sun",
        )),
    );
}
function toggleTheme() {
  const key = document.body.classList.contains("is-admin")
    ? "filmcase-admin-theme"
    : "filmcase-theme";
  write(key, document.body.classList.contains("light") ? "dark" : "light");
  if(!document.body.classList.contains("is-admin"))write("filmcase-preferences",{...read("filmcase-preferences",{}),theme:document.body.classList.contains("light")?"dark":"light"});
  applyTheme(document.body.classList.contains("is-admin"));
}
function section(title, items, href = "", cls = "") {
  return items.length
    ? `<section class="shelf ${cls}"><div class="section-head"><h2>${esc(title)}</h2>${href ? `<a class="text-link" href="${esc(href)}">مشاهده همه</a>` : ""}</div><div class="poster-rail">${items.map((t) => card(t,{resume:cls==="resume-shelf"})).join("")}</div></section>`
    : "";
}
function hero(t, detail = false) {
  return cinemaHero(t,detail,{esc,icon,poster,fa,titleName,read,safeUrl,badge});
}
function bindSave(scope = root) {
  scope.querySelectorAll("[data-save]").forEach(
    (b) =>
      (b.onclick = () => {
        const id = Number(b.dataset.save);
        let ids = read("filmcase-saved", []).filter(Number.isInteger);
        const exists = ids.includes(id);
        ids = exists ? ids.filter((x) => x !== id) : [...ids, id].slice(-100);
        write("filmcase-saved", ids);
        b.setAttribute("aria-pressed", String(!exists));
        b.querySelector("span").textContent = exists ? "نشان کردن" : "نشان شده";
        toast(exists ? "از نشان‌شده‌ها حذف شد." : "برای بعد نشان شد.");
      }),
  );
}
async function home(gen) {
  const [d,f,top]=await Promise.all([api("home"),facets().catch(()=>({genre:[],country:[]})),api("catalog",null,{sort:"rating",limit:20}).catch(()=>({items:[]}))]);
  if (gen !== generation) return;
  const history = read("filmcase-history", [])
    .filter((x) => Number.isInteger(x.id))
    .slice(0, 12);
  const resumed = (
    await Promise.all(
      history.map((x) => api("title", null, { id: x.id }).catch(() => null)),
    )
  ).filter(Boolean);
  if (gen !== generation) return;
  const prefs=read("filmcase-preferences",{}).home||{};
  const favorites=await Promise.all(read("filmcase-saved",[]).filter(Number.isInteger).slice(-20).reverse().map(id=>api("title",null,{id}).catch(()=>null)));
  if(gen!==generation)return;
  const defaultFaGenres = ["اکشن","درام","کمدی","جنایی","هیجان انگیز","علمی و تخیلی","انیمیشن","ترسناک","عاشقانه","ماجراجویی","فانتزی","مستند"];
  const rawGenres = (f.genre||[]);
  const faGenres = rawGenres.filter(g => /[\u0600-\u06FF]/.test(g));
  const genres = (faGenres.length ? faGenres : (rawGenres.length ? rawGenres : defaultFaGenres)).slice(0, 14);
  const genreAliases = {
    "اکشن": ["اکشن", "action"],
    "درام": ["درام", "drama"],
    "کمدی": ["کمدی", "comedy"],
    "جنایی": ["جنایی", "crime"],
    "هیجان انگیز": ["هیجان انگیز", "thriller"],
    "علمی و تخیلی": ["علمی و تخیلی", "sci-fi"],
    "انیمیشن": ["انیمیشن", "animation"],
    "ترسناک": ["ترسناک", "horror"],
    "عاشقانه": ["عاشقانه", "romance"],
    "ماجراجویی": ["ماجراجویی", "adventure"],
    "فانتزی": ["فانتزی", "fantasy"],
    "مستند": ["مستند", "documentary"]
  };
  const allPool = [...new Map([...(d.latest||[]), ...(d.movies||[]), ...(d.series||[]), ...(d.dubbed||[]), ...(top.items||[])].map(t => [t.id, t])).values()];
  const genreRails = genres.slice(0, 10).map(genre => {
    const keys = genreAliases[genre] || [genre.toLowerCase()];
    const items = allPool.filter(t => {
      const gList = String(t.genre || "").toLowerCase().split(",").map(x => x.trim());
      return keys.some(k => gList.includes(k));
    });
    return { genre, items };
  }).filter(row => row.items.length >= 1);
  root.innerHTML=(d.latest.length?hero(d.latest[0]):empty("هنوز اثری اضافه نشده","فیلم‌ها و سریال‌ها پس از انتشار در اینجا نمایش داده می‌شوند."))+
    (genres.length?'<nav class="genre-shortcuts" aria-label="ژانرها">'+genres.map(g=>'<a href="#movies?genre='+encodeURIComponent(g)+'">'+esc(g)+'</a>').join("")+'</nav>':'')+
    `<nav class="cinema-hub-nav" aria-label="بخش‌های سینمایی">
      <a href="#boxoffice">${icon("chart")}<strong>باکس آفیس جهانی</strong><small>جدول پرفروش‌ترین‌های هفته گیشه</small></a>
      <a href="#calendar">${icon("calendar")}<strong>تقویم تاریخ انتشار</strong><small>زمان‌بندی اکران فیلم‌ها و سریال‌ها</small></a>
      <a href="#news">${icon("newspaper")}<strong>اخبار سینما و سریال</strong><small>رویدادها و گزارش‌های معتبر سینمایی</small></a>
      <a href="https://github.com/sahandse/newfilmcase/releases" target="_blank" rel="noopener noreferrer">${icon("series")}<strong>دانلود اپلیکیشن اندروید</strong><small>دریافت مستقیم فایل APK از گیت‌هاب</small></a>
    </nav>`+
    (prefs.continueWatching!==false?section("ادامه تماشا",resumed,"#library?tab=continue","resume-shelf"):"")+
    (prefs.myList!==false?section("لیست من",favorites.filter(Boolean),"#library"):"")+
    (prefs.movies!==false?section("تازه‌ترین فیلم‌ها",d.movies,"#movies"):"")+
    (prefs.series!==false?section("سریال‌های جدید",d.series,"#series"):"")+
    (prefs.topRated!==false&&top.items.length>=4?section("برترین‌ها از نظر IMDb",top.items,"#search?sort=rating"):"")+
    (prefs.genres!==false?genreRails.map(row=>section(row.genre,row.items,"#movies?genre="+encodeURIComponent(row.genre))).join(""):"");
  const featured=d.latest.slice(0,5);
  if(featured.length>1){
    const stage=root.querySelector(".hero"), slider=document.createElement("div");
    slider.className="feature-slider";stage.replaceWith(slider);
    let index=0;
    let touchStart=null;
    slider.addEventListener("touchstart",event=>{const touch=event.touches[0];touchStart={x:touch.clientX,y:touch.clientY};},{passive:true});
    slider.addEventListener("touchend",event=>{
      if(!touchStart)return;
      const touch=event.changedTouches[0],dx=touch.clientX-touchStart.x,dy=touch.clientY-touchStart.y;touchStart=null;
      if(Math.abs(dx)>50&&Math.abs(dx)>Math.abs(dy)*1.5){index=(index+(dx<0?1:-1)+featured.length)%featured.length;show();}
    },{passive:true});
    const show=()=>{
      slider.innerHTML=hero(featured[index])+'<div class="feature-controls"><button data-prev aria-label="اثر قبلی">'+icon("chevron")+'</button><div class="feature-dots">'+featured.map((t,i)=>'<button data-feature="'+i+'" aria-label="نمایش '+esc(titleName(t))+'" aria-pressed="'+(index===i)+'"></button>').join("")+'</div><button data-next aria-label="اثر بعدی">'+icon("chevron")+'</button></div>';
      slider.querySelector("[data-prev]").onclick=()=>{index=(index-1+featured.length)%featured.length;show();};
      slider.querySelector("[data-next]").onclick=()=>{index=(index+1)%featured.length;show();};
      slider.querySelectorAll("[data-feature]").forEach(button=>button.onclick=()=>{index=Number(button.dataset.feature);show();});
      bindSave(slider);
    };show();
    let autoTimer = setInterval(() => {
      if (document.hidden) return;
      index = (index + 1) % featured.length;
      show();
    }, 6000);
    slider.addEventListener("mouseenter", () => clearInterval(autoTimer));
    slider.addEventListener("mouseleave", () => {
      clearInterval(autoTimer);
      autoTimer = setInterval(() => {
        if (document.hidden) return;
        index = (index + 1) % featured.length;
        show();
      }, 6000);
    });
  }
  bindSave();
}
let facetCache;
async function facets() {
  return (facetCache ??= await api("facets"));
}
function selectField(name, label, values, current = "", allowAll = true) {
  return `<label class="filter-field"><span>${esc(label)}</span><select name="${name}" aria-label="${esc(label)}">${allowAll ? '<option value="">همه</option>' : ""}${values
    .map((v) => {
      const [value, text] = Array.isArray(v) ? v : [v, v];
      return `<option value="${esc(value)}" ${String(current) === String(value) ? "selected" : ""}>${esc(text)}</option>`;
    })
    .join("")}</select></label>`;
}
function pagination(d, path, params = {}) {
  return d.last_page > 1
    ? `<nav class="pagination" aria-label="صفحه‌بندی">${d.page > 1 ? `<a class="quiet" href="#${path}?${esc(new URLSearchParams({ ...params, page: d.page - 1 }).toString())}">قبلی</a>` : '<button class="quiet" disabled>قبلی</button>'}<span>صفحه ${fa(d.page)} از ${fa(d.last_page)}</span>${d.page < d.last_page ? `<a class="quiet" href="#${path}?${esc(new URLSearchParams({ ...params, page: d.page + 1 }).toString())}">بعدی</a>` : '<button class="quiet" disabled>بعدی</button>'}</nav>`
    : "";
}
async function catalog(view, gen) {
  const q = Object.fromEntries(routeInfo().query);
  const kind =
    view === "movies" ? "movie" : view === "series" ? "series" : q.kind || "";
  const [data, f] = await Promise.all([
    api("catalog", null, { ...q, kind }),
    facets(),
  ]);
  if (gen !== generation) return;
  const filterCount = ["genre", "country", "year", "language", "access"].filter(
    (k) => q[k],
  ).length;
  root.innerHTML = `<div class="page-intro"><div><div class="eyebrow">دنیای فیلم کیس</div><h1>${view === "movies" ? "فیلم‌ها" : view === "series" ? "سریال‌ها" : "جستجو و کشف"}</h1><p class="muted">فیلم بعدی‌ات را با سلیقه خودت پیدا کن.</p></div><span class="result-count">${fa(data.total)} عنوان</span></div><form id="browse-form" class="browse-form"><div class="search-box">${icon("search")}<input name="q" type="search" aria-label="جستجوی فیلم، سریال یا بازیگر" placeholder="نام فیلم، سریال، بازیگر یا IMDb…" value="${esc(q.q || "")}"><button type="submit" class="primary">جستجو</button></div><details class="filter-drawer" ${filterCount ? "open" : ""}><summary>${icon("filter")}فیلترها ${filterCount ? badge(fa(filterCount), "lime") : ""}</summary><div class="filter-grid">${
    view === "search"
      ? selectField(
          "kind",
          "نوع محتوا",
          [
            ["movie", "فیلم"],
            ["series", "سریال"],
            ["episode", "قسمت سریال"],
          ],
          kind,
        )
      : ""
  }${selectField("genre", "ژانر", f.genre, q.genre)}${selectField("country", "کشور", f.country, q.country)}${selectField("year", "سال", f.year, q.year)}${selectField(
    "language",
    "زبان نسخه",
    [
      ["dubbed", "دوبله فارسی"],
      ["subtitled", "زیرنویس فارسی"],
    ],
    q.language,
  )}${selectField(
    "access",
    "نوع دسترسی",
    [
      ["free", "رایگان"],
      ["paid", "خرید تک‌عنوان"],
    ],
    q.access,
  )}${selectField(
    "sort",
    "مرتب‌سازی",
    [
      ["latest", "تازه افزوده‌شده"],
      ["updated", "تازه به‌روز‌شده"],
      ["rating", "بالاترین امتیاز"],
      ["year", "جدیدترین سال"],
    ],
    q.sort || "latest",
  )}</div><div class="actions"><button type="submit" class="primary compact">اعمال فیلترها</button><a href="#${view}" class="quiet compact">پاک کردن فیلترها</a></div></details></form>${data.items.length ? `<div class="grid">${data.items.map((t) => card(t)).join("")}</div>` : empty("نتیجه‌ای پیدا نشد", "نام یا فیلترهای دیگری را امتحان کن.", '<a href="#' + view + '" class="quiet">پاک کردن فیلترها</a>')}${pagination(data, view, q)}`;
  const browseForm = document.querySelector("#browse-form");
  let browseDebounceTimer;
  browseForm.onsubmit = (e) => {
    e.preventDefault();
    clearTimeout(browseDebounceTimer);
    navigate(view, Object.fromEntries(new FormData(e.target)));
  };
  browseForm.querySelectorAll("select").forEach((sel) => {
    sel.onchange = () => navigate(view, Object.fromEntries(new FormData(browseForm)));
  });
  const qInput = browseForm.querySelector("input[name=q]");
  if (qInput) {
    qInput.addEventListener("input", () => {
      clearTimeout(browseDebounceTimer);
      browseDebounceTimer = setTimeout(() => {
        navigate(view, Object.fromEntries(new FormData(browseForm)));
      }, 400);
    });
  }
  if (view === "search")
    document.querySelector("input[name=q]")?.focus({ preventScroll: true });
}
function cast(t) {
  const names = String(t.omdb?.Actors || "")
    .split(",")
    .map((x) => x.trim())
    .filter((x) => x && x !== "N/A");
  if (!names.length) return "";
  return `<section class="panel"><div class="section-head"><div><div class="eyebrow">هنرمندان و ستارگان</div><h2>بازیگران</h2></div><span class="muted">${fa(names.length)} بازیگر</span></div><div class="cast-rail">${names
    .map(
      (name) => {
        const initials = name
          .split(/\s+/)
          .slice(0, 2)
          .map((x) => x[0])
          .join("");
        return `<a class="cast-person" href="#person/${encodeURIComponent(name)}" data-person-name="${esc(name)}"><div class="cast-avatar-wrap"><img class="cast-avatar-img" alt="${esc(name)}" loading="lazy" style="display:none;"><span class="avatar">${esc(initials)}</span></div><div class="cast-info"><strong dir="auto">${esc(name)}</strong><small>مشاهده بیوگرافی و آثار</small></div></a>`;
      },
    )
    .join("")}</div></section>`;
}
function episodes(t) {
  const seasons = [...new Set(t.episodes.map((x) => String(x.season)))];
  return `<section class="panel episodes-panel" id="episodes"><div class="section-head"><div><div class="eyebrow">ادامه داستان</div><h2>فصل‌ها و قسمت‌ها</h2></div>${seasons.length ? `<div class="season-controls"><div class="season-pills" role="tablist" aria-label="انتخاب فصل">${seasons.map((s, idx) => `<button type="button" class="season-pill-btn ${idx === 0 ? "active" : ""}" data-season-select="${esc(s)}" role="tab" aria-selected="${idx === 0 ? "true" : "false"}">فصل ${fa(s)}</button>`).join("")}</div><label class="season-picker"><span>فصل</span><select id="season-picker" aria-label="انتخاب فصل">${seasons.map((s) => `<option value="${esc(s)}">فصل ${fa(s)}</option>`).join("")}</select></label></div>` : ""}</div>${seasons.length ? `<div class="episode-list">${t.episodes.map((ep) => `<a class="episode" href="#title/${ep.id}" data-season="${ep.season}" ${String(ep.season) !== seasons[0] ? "hidden" : ""}><div class="episode-thumb">${safeUrl(ep.backdrop || ep.poster) ? `<img src="${url(ep.backdrop || ep.poster)}" alt="" loading="lazy">` : icon("series")}<span>${icon("play")}</span></div><div class="episode-info"><span class="eyebrow">قسمت ${fa(ep.episode)}</span><h3>${esc(titleName(ep))}</h3><p>${esc(ep.plot_fa || ep.plot || "")}</p></div><div class="episode-actions-preview"><span class="episode-runtime">${esc(ep.omdb?.Runtime || "")}</span><div class="episode-btn-chips"><span class="chip-play">${icon("play")}پخش آنلاین</span><span class="chip-dl">${icon("download")}دانلود</span></div></div></a>`).join("")}</div>` : empty("هنوز قسمتی وارد نشده", "قسمت‌های این سریال پس از همگام‌سازی نمایش داده می‌شوند.")}</section>`;
}
function commentsSection(t) {
  return `<section class="panel comments-panel" id="comments">
    <div class="section-head">
      <div>
        <div class="eyebrow">دیدگاه مخاطبان</div>
        <h2>نظرات و نقد کاربران</h2>
      </div>
      <span class="muted" id="comments-count">۰ دیدگاه</span>
    </div>
    <form class="comment-form" id="comment-form">
      <div class="comment-form-row">
        <input type="text" name="author" placeholder="نام شما (اختیاری)" maxlength="40">
        <select name="rating">
          <option value="10">امتیاز: ۱۰ از ۱۰ (شاهکار)</option>
          <option value="9">امتیاز: ۹ از ۱۰ (عالی)</option>
          <option value="8" selected>امتیاز: ۸ از ۱۰ (خیلی خوب)</option>
          <option value="7">امتیاز: ۷ از ۱۰ (خوب)</option>
          <option value="6">امتیاز: ۶ از ۱۰ (متوسط)</option>
          <option value="5">امتیاز: ۵ از ۱۰ (ضعیف)</option>
        </select>
      </div>
      <textarea name="text" placeholder="دیدگاه یا تجربه تماشای این اثر را بنویسید…" rows="3" required maxlength="800"></textarea>
      <div class="comment-form-footer">
        <button type="submit" class="primary compact">${icon("comment")}<span>ارسال دیدگاه</span></button>
      </div>
    </form>
    <div class="comments-list" id="comments-list">
      <div class="muted">در حال بارگذاری دیدگاه‌ها…</div>
    </div>
  </section>`;
}
function inlineTrailerHtml(t) {
  const rawUrl = safeUrl(t.trailer) || "";
  if (!rawUrl) return "";
  if (rawUrl.includes("aparat.com")) {
    if (rawUrl.endsWith(".mp4") || rawUrl.includes(".mp4?")) {
      return `<video controls playsinline preload="metadata" poster="${esc(url(t.backdrop || t.poster))}" style="width:100%;max-height:56vh;border-radius:12px;background:#000;"><source src="${esc(rawUrl)}" type="video/mp4">مرورگر شما از ویدیو پشتیبانی نمی‌کند.</video>`;
    }
    const match = rawUrl.match(/\/v\/([a-zA-Z0-9]+)/);
    const vid = match ? match[1] : "";
    return `<iframe src="https://www.aparat.com/video/video/embed/videohash/${vid}/vt/frame" allowFullScreen="true" style="width:100%;aspect-ratio:16/9;border:0;border-radius:12px;"></iframe>`;
  }
  if (rawUrl.includes("youtube.com") || rawUrl.includes("youtu.be")) {
    let ytid = "";
    if (rawUrl.includes("youtu.be/")) ytid = rawUrl.split("youtu.be/")[1]?.split("?")[0];
    else if (rawUrl.includes("v=")) ytid = new URL(rawUrl).searchParams.get("v");
    return `<iframe src="https://www.youtube-nocookie.com/embed/${esc(ytid)}" allow="encrypted-media; fullscreen" allowfullscreen style="width:100%;aspect-ratio:16/9;border:0;border-radius:12px;"></iframe>`;
  }
  return `<video controls playsinline preload="metadata" poster="${esc(url(t.backdrop || t.poster))}" style="width:100%;max-height:56vh;border-radius:12px;background:#000;"><source src="${esc(rawUrl)}" type="video/mp4">مرورگر شما از ویدیو پشتیبانی نمی‌کند.</video>`;
}
function detailSections(t) {
  const genreLinks=String(t.genre||"").split(",").map(v=>v.trim()).filter(Boolean).map(g=>'<a href="#search?genre='+encodeURIComponent(g)+'">'+esc(g)+'</a>').join("");
  const o = t.omdb || {};
  const specs = [
    { label: "نوع اثر", val: t.kind === "series" ? "سریال تلویزیونی" : "فیلم سینمایی", icon: "film" },
    { label: "سال ساخت", val: t.year, icon: "calendar" },
    { label: "امتیاز IMDb", val: t.rating ? `★ ${t.rating} / 10` : null, icon: "star" },
    { label: "مدت زمان", val: t.runtime || o.Runtime, icon: "clock" },
    { label: "رده سنی", val: o.Rated, icon: "shield" },
    { label: "کشور سازنده", val: o.Country, icon: "globe" },
    { label: "زبان اصلی", val: o.Language, icon: "subtitle" },
    { label: "کارگردان", val: o.Director, icon: "user" },
    { label: "نویسنده", val: o.Writer, icon: "edit" },
    { label: "متاسکور", val: o.Metascore && o.Metascore !== "N/A" ? `${o.Metascore} از ۱۰۰` : null, icon: "award" },
    { label: "جوایز و افتخارات", val: o.Awards && o.Awards !== "N/A" ? o.Awards : null, icon: "award" },
  ].filter((s) => s.val && s.val !== "N/A");

  const myRating = read("filmcase-rating-" + t.id, 0);
  const ratingBox = `
    <div class="sidebar-user-rating">
      <div class="user-rating-header">
        <span>امتیاز شما به این اثر</span>
        <strong class="user-rating-val">${myRating ? fa(myRating) + " از ۱۰" : "ثبت نشده"}</strong>
      </div>
      <div class="star-rating-row" data-title-id="${t.id}">
        ${[1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((star) => `<button type="button" class="star-btn ${star <= myRating ? "active" : ""}" data-star="${star}" title="${star} از ۱۰">${icon("star")}</button>`).join("")}
      </div>
    </div>
  `;

  const specsPanel = specs.length ? `
    <section class="panel vispar-specs-panel" id="specs">
      <div class="section-head">
        <div>
          <div class="eyebrow">مشخصات اثر · TECHNICAL SPECS</div>
          <h2>اطلاعات و شناسنامه فنی اثر</h2>
        </div>
        <span class="muted">${fa(specs.length)} مشخصه ثبت‌شده</span>
      </div>
      <div class="vispar-specs-grid">
        ${specs.map((s) => `
          <div class="vispar-spec-item">
            <div class="spec-head">
              <span class="spec-icon">${icon(s.icon || "film")}</span>
              <span class="spec-label">${esc(s.label)}</span>
            </div>
            <strong class="spec-val" dir="auto">${esc(s.val)}</strong>
          </div>
        `).join("")}
      </div>
    </section>
  ` : "";

  const userRatingPanel = `
    <section class="panel user-rating-panel">
      ${ratingBox}
    </section>
  `;

  const trailerPanel = t.trailer ? `
    <section class="panel trailer-panel" id="trailer-panel">
      <div class="section-head">
        <div>
          <div class="eyebrow">TRAILER & PREVIEW</div>
          <h2>${icon("play")}تیزر و پیش‌نمایش ویدئویی</h2>
        </div>
        <button type="button" class="quiet compact" data-trailer="${esc(t.trailer)}">${icon("play")}پخش تمام‌صفحه</button>
      </div>
      <div class="inline-trailer-wrap">
        ${inlineTrailerHtml(t)}
      </div>
    </section>
  ` : "";

  const storyPanel = `
    <section class="panel synopsis">
      <div class="section-head">
        <h2>داستان</h2>
      </div>
      <p dir="auto">${esc(t.plot_fa||t.plot||"توضیحی ثبت نشده است.")}</p>
      <div class="genre-tags">${genreLinks}</div>
    </section>
  `;

  const sidebarQuickCard = `
    <section class="panel sidebar-quick-card">
      <div class="sidebar-poster-wrap">
        ${poster(t, true)}
      </div>
      <div class="sidebar-quick-info">
        <h3 class="sidebar-title" dir="auto">${esc(titleName(t))}</h3>
        <div class="sidebar-meta-pills">
          ${badge(t.kind === "series" ? "سریال تلویزیونی" : "فیلم سینمایی", "glass")}
          ${t.year ? `<span class="pill-year">${esc(t.year)}</span>` : ""}
          ${t.rating ? `<span class="pill-rating">${icon("star")}${esc(t.rating)}</span>` : ""}
        </div>
      </div>
      <div class="sidebar-quick-actions">
        <a class="primary full-width" href="#${t.kind === "series" ? "episodes" : "versions"}" data-scroll="${t.kind === "series" ? "episodes" : "versions"}">${icon("play")}<span>${t.kind === "series" ? "انتخاب قسمت و تماشا" : "پخش و دانلود مستقیم"}</span></a>
        <div class="sidebar-dual-buttons">
          <button type="button" class="quiet hero-save" data-save="${t.id}" aria-label="نشان کردن">${icon("bookmark")}<span>نشان کردن</span></button>
          <button type="button" class="quiet" data-share="${t.id}" aria-label="اشتراک‌گذاری">${icon("link")}<span>اشتراک</span></button>
        </div>
      </div>
    </section>
  `;

  const fullDetails = Object.keys(t.omdb || {}).length
    ? `<section class="panel"><details class="full-details"><summary>اطلاعات کامل اثر ${icon("down")}</summary>${metadata(t.omdb)}</details></section>`
    : "";

  return `<div class="detail-grid"><div class="detail-main-col">${storyPanel}${specsPanel}${t.kind === "series" ? episodes(t) : mediaGroups(t)}${cast(t)}${commentsSection(t)}</div><aside class="detail-sidebar-col">${trailerPanel}${sidebarQuickCard}${userRatingPanel}${omdbSections(t)}${fullDetails}</aside></div>`;
}
async function detail(id, gen) {
  const t = await api("title", null, { id });
  if (gen !== generation) return;
  if (t.id !== id) {
    location.hash = "title/" + t.id;
    return;
  }
  root.innerHTML = `<div class="breadcrumbs"><a href="#home">خانه</a>${icon("chevron")}<a href="#${t.kind === "series" ? "series" : "movies"}">${t.kind === "series" ? "سریال‌ها" : "فیلم‌ها"}</a>${t.parent ? `${icon("chevron")}<a href="#title/${t.parent.id}">${esc(titleName(t.parent))}</a>` : ""}</div>${hero(t, true)}${detailSections(t)}${section("پیشنهادهای بیشتر", t.similar || [], "#" + (t.kind === "series" ? "series" : "movies"))}`;
  bindSave();
  const story=root.querySelector(".synopsis");if(story)story.id="story";
  root.querySelectorAll("[data-share]").forEach(button=>button.onclick=async()=>{
    const url=location.origin+location.pathname+"?title="+t.id+"#title/"+t.id;
    try{if(navigator.share)await navigator.share({title:titleName(t),url});else{await navigator.clipboard.writeText(url);toast("لینک صفحه کپی شد.");}}catch(error){if(error.name!=="AbortError")toast("اشتراک‌گذاری انجام نشد.",true);}
  });
  if((t.plot_fa||t.plot||"").length>240){
    const more=document.createElement("button");more.className="text-link synopsis-more";more.textContent="بیشتر بخوانید";more.setAttribute("aria-expanded","false");
    story.append(more);more.onclick=()=>{const expanded=more.getAttribute("aria-expanded")!=="true";more.setAttribute("aria-expanded",String(expanded));story.classList.toggle("expanded",expanded);more.textContent=expanded?"کمتر":"بیشتر بخوانید";};
  }
  const castList=root.querySelector(".cast-rail");if(castList)castList.closest("section").id="cast";
  const trailerNav=t.trailer?'<a href="#trailer-panel" data-scroll="trailer-panel">تیزر</a>':'';
  const specsNav=root.querySelector("#specs")?'<a href="#specs" data-scroll="specs">مشخصات</a>':'';
  root.querySelector(".detail-grid").insertAdjacentHTML("beforebegin",'<nav class="detail-jump-links" aria-label="بخش‌های اثر"><a href="#story" data-scroll="story">درباره اثر</a>'+specsNav+trailerNav+'<a href="#'+(t.kind==="series"?"episodes":"versions")+'" data-scroll="'+(t.kind==="series"?"episodes":"versions")+'">'+(t.kind==="series"?"قسمت‌ها":"پخش و دانلود")+'</a>'+(castList?'<a href="#cast" data-scroll="cast">بازیگران</a>':'')+'</nav>');
  root.querySelectorAll("[data-omdb-section]").forEach(section=>{
    section.id="omdb-"+section.dataset.omdbSection;
    const label={crew:"عوامل",ratings:"امتیازها"}[section.dataset.omdbSection];
    if(label)root.querySelector(".detail-jump-links").insertAdjacentHTML("beforeend",'<a href="#'+section.id+'" data-scroll="'+section.id+'">'+label+'</a>');
  });
  bindVersions(root, t);
  if (t.kind === "series") {
    const selection=document.createElement("section");selection.className="panel selected-episode";selection.hidden=true;
    root.querySelector("#episodes").after(selection);
    let episodeRequest=0;
    root.querySelectorAll("#episodes a.episode").forEach(link=>link.onclick=async event=>{
      event.preventDefault();const request=++episodeRequest;
      root.querySelectorAll("#episodes a.episode").forEach(item=>{item.classList.toggle("selected",item===link);if(item===link)item.setAttribute("aria-current","true");else item.removeAttribute("aria-current");});
      selection.hidden=false;selection.textContent="در حال دریافت نسخه‌های قسمت…";
      try{
        const episode=await api("title",null,{id:Number(link.hash.split("/")[1])});
        if(gen!==generation||request!==episodeRequest)return;
        selection.innerHTML='<div class="section-head"><h2>'+esc(titleName(episode))+'</h2><a href="#title/'+episode.id+'">جزئیات قسمت</a></div>'+mediaGroups(episode);
        bindVersions(selection,episode);selection.scrollIntoView({behavior:"smooth",block:"start"});
      }catch(error){if(request===episodeRequest)selection.textContent=error.message;}
    });
    root.insertAdjacentHTML("beforeend",'<a class="mobile-watch" href="#episodes" data-scroll="episodes">'+icon("play")+'انتخاب قسمت و تماشا</a>');
  } else root.insertAdjacentHTML("beforeend",'<a class="mobile-watch" href="#versions" data-scroll="versions">'+icon("play")+'انتخاب کیفیت و تماشا</a>');
  const seasonSelect = root.querySelector("#season-picker");
  const seasonPills = root.querySelectorAll("[data-season-select]");
  if (seasonSelect) {
    seasonSelect.addEventListener("change", (e) => {
      const val = e.target.value;
      root.querySelectorAll("[data-season]").forEach((el) => (el.hidden = el.dataset.season !== val));
      seasonPills.forEach((btn) => {
        const active = btn.dataset.seasonSelect === val;
        btn.classList.toggle("active", active);
        btn.setAttribute("aria-selected", String(active));
      });
    });
  }
  seasonPills.forEach((btn) => {
    btn.onclick = () => {
      if (seasonSelect) {
        seasonSelect.value = btn.dataset.seasonSelect;
        seasonSelect.dispatchEvent(new Event("change", { bubbles: true }));
      }
    };
  });
  if(routeInfo().query.get("watch")==="1")root.querySelector(t.kind==="series"?"#episodes":"#versions")?.scrollIntoView({block:"start"});
  root.querySelectorAll("[data-scroll]").forEach(
    (a) =>
      (a.onclick = (e) => {
        e.preventDefault();
        if(a.dataset.scroll==="versions"&&(a.classList.contains("primary")||a.classList.contains("mobile-watch"))){openQualitySheet(t);return;}
        document.getElementById(a.dataset.scroll)?.scrollIntoView({
          behavior: matchMedia("(prefers-reduced-motion: reduce)").matches
            ? "instant"
            : "smooth",
        });
      }),
  );
  root.querySelectorAll("[data-trailer]").forEach((btn) => {
    btn.onclick = () => openTrailer(t);
  });
  root.querySelectorAll(".star-btn").forEach((btn) => {
    btn.onclick = () => {
      const star = Number(btn.dataset.star);
      write("filmcase-rating-" + t.id, star);
      root.querySelectorAll(".star-btn").forEach((b) => b.classList.toggle("active", Number(b.dataset.star) <= star));
      const valEl = root.querySelector(".user-rating-val");
      if (valEl) valEl.textContent = fa(star) + " از ۱۰";
      toast(`امتیاز شما (${fa(star)} از ۱۰) با موفقیت ثبت شد.`);
    };
  });
  loadComments(t.id);
  const commentForm = root.querySelector("#comment-form");
  if (commentForm) {
    commentForm.onsubmit = async (e) => {
      e.preventDefault();
      const fd = new FormData(commentForm);
      const text = String(fd.get("text") || "").trim();
      if (!text) return;
      const author = String(fd.get("author") || "").trim();
      const rating = Number(fd.get("rating") || 8);
      const submitBtn = commentForm.querySelector("button[type=submit]");
      if (submitBtn) submitBtn.disabled = true;
      try {
        await api("comments", { title_id: t.id, author, text, rating });
        toast("دیدگاه شما با موفقیت ثبت شد.");
        commentForm.reset();
        loadComments(t.id);
      } catch (err) {
        toast(err.message || "خطا در ثبت دیدگاه", true);
      } finally {
        if (submitBtn) submitBtn.disabled = false;
      }
    };
  }
  loadCastPhotos(root);
}
function openTrailer(t) {
  let dialog = document.querySelector("#trailer-dialog");
  if (!dialog) {
    dialog = document.createElement("dialog");
    dialog.id = "trailer-dialog";
    dialog.className = "preview-dialog";
    dialog.innerHTML = '<div class="player-toolbar"><h2 id="trailer-heading">پیش‌نمایش و تریلر</h2><button id="close-trailer" class="quiet">بستن</button></div><div id="trailer-content" class="trailer-content"></div>';
    document.body.append(dialog);
  }
  const content = dialog.querySelector("#trailer-content");
  const heading = dialog.querySelector("#trailer-heading");
  let rawUrl = "";
  if (typeof t === "string") {
    rawUrl = safeUrl(t) || "";
    if (heading) heading.textContent = "پیش‌نمایش و تیزر ویدیویی";
  } else if (t && typeof t === "object") {
    rawUrl = safeUrl(t.trailer || t.url || "") || "";
    if (heading) heading.textContent = `پیش‌نمایش و تیزر: ${titleName(t)}`;
  }
  if (!rawUrl) {
    toast("تریلر این اثر هنوز ثبت نشده است.", true);
    return;
  }
  let playerHtml = "";
  if (rawUrl.includes("aparat.com")) {
    if (rawUrl.endsWith(".mp4") || rawUrl.includes(".mp4?")) {
      playerHtml = `<video controls autoplay playsinline style="width:100%;max-height:72vh;border-radius:12px;background:#000;"><source src="${esc(rawUrl)}" type="video/mp4">مرورگر شما از ویدیو پشتیبانی نمی‌کند.</video>`;
    } else {
      const match = rawUrl.match(/\/v\/([a-zA-Z0-9]+)/);
      const vid = match ? match[1] : "";
      playerHtml = `<iframe src="https://www.aparat.com/video/video/embed/videohash/${vid}/vt/frame" allowFullScreen="true" style="width:100%;aspect-ratio:16/9;border:0;border-radius:12px;"></iframe>`;
    }
  } else if (rawUrl.includes("youtube.com") || rawUrl.includes("youtu.be")) {
    let ytid = "";
    if (rawUrl.includes("youtu.be/")) ytid = rawUrl.split("youtu.be/")[1]?.split("?")[0];
    else if (rawUrl.includes("v=")) ytid = new URL(rawUrl).searchParams.get("v");
    playerHtml = `<iframe src="https://www.youtube-nocookie.com/embed/${esc(ytid)}?autoplay=1" allow="autoplay; encrypted-media; fullscreen" allowfullscreen style="width:100%;aspect-ratio:16/9;border:0;border-radius:12px;"></iframe>`;
  } else {
    playerHtml = `<video controls autoplay playsinline style="width:100%;max-height:72vh;border-radius:12px;background:#000;"><source src="${esc(rawUrl)}" type="video/mp4">مرورگر شما از ویدیو پشتیبانی نمی‌کند.</video>`;
  }
  content.innerHTML = playerHtml;
  dialog.querySelector("#close-trailer").onclick = () => {
    content.innerHTML = "";
    dialog.close();
  };
  dialog.onclick = (e) => {
    if (e.target === dialog) {
      content.innerHTML = "";
      dialog.close();
    }
  };
  dialog.showModal();
}
async function loadComments(titleId) {
  const container = document.querySelector("#comments-list");
  const countEl = document.querySelector("#comments-count");
  if (!container) return;
  try {
    const res = await api("comments", null, { title_id: titleId });
    const list = res.comments || [];
    if (countEl) countEl.textContent = `${fa(list.length)} دیدگاه`;
    if (!list.length) {
      container.innerHTML = `<div class="empty-comments muted">هنوز دیدگاهی ثبت نشده است. اولین نفری باشید که نظر خود را ثبت می‌کند!</div>`;
      return;
    }
    container.innerHTML = list.map((c) => `
      <div class="comment-card">
        <div class="comment-card-header">
          <div class="comment-author-wrap">
            <span class="comment-avatar">${esc((c.author || "ک")[0])}</span>
            <div>
              <strong class="comment-author">${esc(c.author || "کاربر مهمان")}</strong>
              <small class="comment-date muted">${esc(c.at || "")}</small>
            </div>
          </div>
          <span class="comment-rating-badge">${icon("star")} ${fa(c.rating || 10)} / ۱۰</span>
        </div>
        <p class="comment-text" dir="auto">${esc(c.text)}</p>
      </div>
    `).join("");
  } catch (err) {
    if (container) container.innerHTML = `<div class="muted">دیدگاهی ثبت نشده است.</div>`;
  }
}
async function person(name, gen) {
  name = name.trim();
  if (!name) { location.hash = "home"; return; }
  const catalogData = await api("catalog", null, { q: name, limit: 36 });
  if (gen !== generation) return;

  const items = catalogData.items || [];
  const followed = read("filmcase-followed-actors", []).includes(name);

  root.innerHTML = `
    <div class="breadcrumbs">
      <a href="#home">خانه</a>${icon("chevron")}
      <a href="#search?q=${encodeURIComponent(name)}">هنرمندان</a>${icon("chevron")}
      <span aria-current="page">${esc(name)}</span>
    </div>
    <div class="person-hero panel">
      <div class="person-hero-inner">
        <div class="person-avatar-wrap">
          <img class="person-hero-img" alt="${esc(name)}" style="display:none;" />
          <span class="avatar person-avatar-fallback">${esc(name.split(/\s+/).slice(0, 2).map((x) => x[0]).join(""))}</span>
        </div>
        <div class="person-hero-details">
          <div class="person-title-row">
            <div>
              <h1 class="person-name" dir="auto">${esc(name)}</h1>
              <span class="person-fa-name muted" dir="rtl"></span>
            </div>
            <button type="button" class="btn-follow-person ${followed ? "primary" : "quiet"}" data-person-name="${esc(name)}">
              ${icon(followed ? "check" : "plus")}<span>${followed ? "دنبال شده" : "دنبال کردن هنرمند"}</span>
            </button>
          </div>
          <div class="person-bio-box">
            <div class="bio-loading muted">در حال دریافت زندگینامه از دانشنامه فارسی…</div>
            <p class="person-bio-text" dir="rtl" style="display:none;"></p>
            <a class="person-wiki-link text-link" target="_blank" rel="noopener noreferrer" style="display:none;">مطالعه کامل در دانشنامه ${icon("link")}</a>
          </div>
        </div>
      </div>
    </div>
    <section class="person-filmography">
      <div class="section-head">
        <div>
          <div class="eyebrow">فیلم‌شناسی در فیلم‌کیس</div>
          <h2>آثار ${esc(name)}</h2>
        </div>
        <span class="muted">${fa(items.length)} عنوان اثر</span>
      </div>
      ${items.length ? `<div class="grid">${items.map((t) => card(t)).join("")}</div>` : empty("اثری پیدا نشد", "در حال حاضر اثری از این هنرمند در آرشیو ثبت نشده است.")}
    </section>
  `;

  const followBtn = root.querySelector(".btn-follow-person");
  if (followBtn) {
    followBtn.onclick = () => {
      let list = read("filmcase-followed-actors", []);
      const isNowFollowed = !list.includes(name);
      list = isNowFollowed ? [...list, name] : list.filter((n) => n !== name);
      write("filmcase-followed-actors", list);
      followBtn.className = `btn-follow-person ${isNowFollowed ? "primary" : "quiet"}`;
      followBtn.innerHTML = `${icon(isNowFollowed ? "check" : "plus")}<span>${isNowFollowed ? "دنبال شده" : "دنبال کردن هنرمند"}</span>`;
      toast(isNowFollowed ? `«${name}» به لیست بازیگران محبوب اضافه شد.` : `«${name}» از لیست دنبال‌شده‌ها حذف شد.`);
    };
  }

  if (typeof location !== "undefined" && location.hostname !== "filmcase.example.test") {
    loadPersonDetails(name, root);
  }
}
async function loadPersonDetails(name, scope) {
  const img = scope.querySelector(".person-hero-img");
  const fallback = scope.querySelector(".person-avatar-fallback");
  const faNameEl = scope.querySelector(".person-fa-name");
  const bioLoading = scope.querySelector(".bio-loading");
  const bioText = scope.querySelector(".person-bio-text");
  const wikiLink = scope.querySelector(".person-wiki-link");

  const cacheKey = "filmcase_person_wiki_" + name.toLowerCase();
  let cached = null;
  try { cached = JSON.parse(sessionStorage.getItem(cacheKey)); } catch (_) {}

  if (cached) {
    applyPersonData(cached);
    return;
  }

  try {
    const searchUrl = `https://fa.wikipedia.org/w/api.php?action=query&list=search&srsearch=${encodeURIComponent(name)}&format=json&origin=*`;
    const searchRes = await fetch(searchUrl);
    const searchData = await searchRes.json();
    const firstHit = searchData?.query?.search?.[0];
    const faTitle = firstHit?.title;

    let bio = "";
    let photo = "";
    let faName = "";
    let pageUrl = "";

    if (faTitle) {
      faName = faTitle;
      pageUrl = `https://fa.wikipedia.org/wiki/${encodeURIComponent(faTitle)}`;
      const detailUrl = `https://fa.wikipedia.org/w/api.php?action=query&prop=extracts|pageimages&exintro=1&explaintext=1&titles=${encodeURIComponent(faTitle)}&format=json&pithumbsize=400&origin=*`;
      const detailRes = await fetch(detailUrl);
      const detailData = await detailRes.json();
      const page = Object.values(detailData?.query?.pages || {})[0];
      if (page) {
        bio = page.extract || "";
        photo = page.thumbnail?.source || "";
      }
    }

    if (!photo) {
      const enUrl = `https://en.wikipedia.org/w/api.php?action=query&titles=${encodeURIComponent(name)}&prop=pageimages|extracts&exintro=1&explaintext=1&format=json&pithumbsize=400&origin=*`;
      const enRes = await fetch(enUrl);
      const enData = await enRes.json();
      const enPage = Object.values(enData?.query?.pages || {})[0];
      if (enPage?.thumbnail?.source) photo = enPage.thumbnail.source;
      if (!bio && enPage?.extract) {
        bio = enPage.extract;
        pageUrl = `https://en.wikipedia.org/wiki/${encodeURIComponent(name)}`;
      }
    }

    const result = { faName, bio, photo, pageUrl };
    try { sessionStorage.setItem(cacheKey, JSON.stringify(result)); } catch (_) {}
    applyPersonData(result);
  } catch (err) {
    if (bioLoading) bioLoading.textContent = "اطلاعات بیوگرافی در دسترس نیست.";
  }

  function applyPersonData(data) {
    if (data.photo && img) {
      img.src = data.photo;
      img.onload = () => {
        img.style.display = "block";
        if (fallback) fallback.style.display = "none";
      };
    }
    if (data.faName && faNameEl) {
      faNameEl.textContent = `نام فارسی: ${data.faName}`;
    }
    if (bioLoading) bioLoading.style.display = "none";
    if (data.bio && bioText) {
      bioText.textContent = data.bio;
      bioText.style.display = "block";
    } else if (bioLoading) {
      bioLoading.textContent = "خلاصه‌ای برای این هنرمند در دانشنامه یافت نشد.";
      bioLoading.style.display = "block";
    }
    if (data.pageUrl && wikiLink) {
      wikiLink.href = data.pageUrl;
      wikiLink.style.display = "inline-flex";
    }
  }
}
async function loadCastPhotos(scope = root) {
  const personEls = scope.querySelectorAll(".cast-person[data-person-name]");
  if (!personEls.length) return;
  if (typeof location !== "undefined" && location.hostname === "filmcase.example.test") return;
  const names = Array.from(personEls).map((el) => el.getAttribute("data-person-name")).filter(Boolean);
  if (!names.length) return;
  const cacheKey = "filmcase_cast_photos";
  let photoCache = {};
  try { photoCache = JSON.parse(sessionStorage.getItem(cacheKey) || "{}"); } catch (_) {}
  const missing = [];
  personEls.forEach((el) => {
    const name = el.getAttribute("data-person-name");
    const cachedUrl = photoCache[name.toLowerCase()];
    if (cachedUrl) {
      const img = el.querySelector(".cast-avatar-img");
      const av = el.querySelector(".avatar");
      if (img) {
        img.src = cachedUrl;
        img.style.display = "block";
        if (av) av.style.display = "none";
      }
    } else {
      missing.push(name);
    }
  });
  if (!missing.length) return;
  try {
    const titles = [...new Set(missing)].slice(0, 12).map((n) => encodeURIComponent(n)).join("|");
    const res = await fetch(`https://en.wikipedia.org/w/api.php?action=query&titles=${titles}&prop=pageimages&format=json&pithumbsize=280&origin=*`);
    if (!res.ok) return;
    const data = await res.json();
    const pages = Object.values(data?.query?.pages || {});
    let updated = false;
    for (const page of pages) {
      if (page.title && page.thumbnail?.source) {
        const photoUrl = page.thumbnail.source;
        photoCache[page.title.toLowerCase()] = photoUrl;
        updated = true;
        personEls.forEach((el) => {
          const elName = el.getAttribute("data-person-name");
          if (elName && elName.toLowerCase() === page.title.toLowerCase()) {
            const img = el.querySelector(".cast-avatar-img");
            const av = el.querySelector(".avatar");
            if (img) {
              img.src = photoUrl;
              img.style.display = "block";
              if (av) av.style.display = "none";
            }
          }
        });
      }
    }
    if (updated) {
      try { sessionStorage.setItem(cacheKey, JSON.stringify(photoCache)); } catch (_) {}
    }
  } catch (_) {}
}
function bindVersions(scope, t, prefix="") {
  const tabs = [...scope.querySelectorAll("[data-version]")];
  const activate = (b, focus = false) => {
    for (const tab of tabs) {
      const active = tab === b;
      tab.setAttribute("aria-selected", String(active));
      tab.tabIndex = active ? 0 : -1;
      scope.querySelector("#"+prefix+"version-" + tab.dataset.version).hidden = !active;
    }
    if (focus) b.focus();
  };
  tabs.forEach((b, i) => {
    b.onclick = () => activate(b);
    b.onkeydown = (e) => {
      if (["ArrowLeft", "ArrowRight", "Home", "End"].includes(e.key)) {
        e.preventDefault();
        activate(
          tabs[
            e.key === "Home"
              ? 0
              : e.key === "End"
                ? tabs.length - 1
                : (i + 1) % tabs.length
          ],
          true,
        );
      }
    };
  });
  if (!t.groups?.dubbed?.length && t.groups?.subtitled?.length && tabs[1])
    activate(tabs[1]);
  scope
    .querySelectorAll("[data-play]")
    .forEach(
      (b) => (b.onclick = () => {document.querySelector("#quality-dialog")?.close();play(b.dataset.play, t, b.dataset.media);}),
    );
  if(!prefix){
    const heading=scope.querySelector("#versions .section-head");
    if(heading&&!heading.querySelector("[data-quality-sheet]")){
      const button=document.createElement("button");button.className="quiet compact";button.dataset.qualitySheet="";button.textContent="انتخاب سریع کیفیت";
      button.onclick=()=>openQualitySheet(t);heading.append(button);
      const reportBtn=document.createElement("button");reportBtn.className="quiet compact text-link report-broken-btn";reportBtn.textContent="گزارش خرابی لینک";
      reportBtn.onclick=async()=>{
        if(confirm("آیا مایل به ارسال گزارش خرابی در لینک‌های این اثر هستید؟")){
          try{const res=await api("report-broken-link",{title_id:t.id});toast(res.message||"گزارش با موفقیت ثبت شد.");}catch(err){toast(err.message,true);}
        }
      };
      heading.append(reportBtn);
    }
  }
}
function openQualitySheet(t){
  let dialog=document.querySelector("#quality-dialog");
  if(!dialog){dialog=document.createElement("dialog");dialog.id="quality-dialog";dialog.setAttribute("aria-labelledby","quality-heading");document.body.append(dialog);dialog.onclick=event=>{if(event.target===dialog)dialog.close();};}
  const groups=mediaGroups(t).replace(/id="([^"]+)"/g,'id="sheet-$1"').replace(/aria-labelledby="([^"]+)"/g,'aria-labelledby="sheet-$1"').replace(/aria-controls="([^"]+)"/g,'aria-controls="sheet-$1"');
  dialog.innerHTML='<div class="quality-sheet-handle" aria-hidden="true"></div><div class="quality-sheet-heading"><div><small>انتخاب نسخه</small><h2 id="quality-heading">'+esc(titleName(t))+'</h2></div><button class="icon-button" aria-label="بستن انتخاب کیفیت">'+icon("close")+'</button></div>'+groups;
  dialog.querySelector(".quality-sheet-heading button").onclick=()=>dialog.close();
  bindVersions(dialog,t,"sheet-");dialog.showModal();
}
function play(src, t, media) {
  const video = document.querySelector("#player"),
    dialog = document.querySelector("#player-dialog");
  document.querySelector("#player-title").textContent = titleName(t);
  const key = `filmcase-position-${t.id}-${media}`;
  if (window._filmcaseHls) { window._filmcaseHls.destroy(); window._filmcaseHls = null; }
  if (String(src).includes(".m3u8") && !video.canPlayType("application/vnd.apple.mpegurl")) {
    const startHls = () => {
      if (window.Hls && window.Hls.isSupported()) {
        const hls = new window.Hls();
        hls.loadSource(src);
        hls.attachMedia(video);
        window._filmcaseHls = hls;
        hls.on(window.Hls.Events.MANIFEST_PARSED, () => video.play().catch(() => {}));
      } else {
        video.src = src;
      }
    };
    if (window.Hls) startHls();
    else {
      const s = document.createElement("script");
      s.src = "https://cdn.jsdelivr.net/npm/hls.js@1/dist/hls.min.js";
      s.onload = startHls;
      s.onerror = () => { video.src = src; };
      document.head.appendChild(s);
    }
  } else {
    video.src = src;
  }
  video.onloadedmetadata = () => {
    if(Number.isFinite(video.duration)&&video.duration>0)write(`filmcase-duration-${t.id}-${media}`,video.duration);
    const pos = read(key, 0);
    if (pos > 0 && pos < video.duration - 10) video.currentTime = pos;
  };
  let last = 0;
  const save = () => {
    write(key, video.currentTime);
    if(Number.isFinite(video.duration)&&video.duration>0)write(`filmcase-duration-${t.id}-${media}`,video.duration);
    const list = read("filmcase-history", []).filter((x) => x.id !== t.id);
    if (!video.ended)
      list.unshift({ id: t.id, media: Number(media), at: Date.now() });
    write("filmcase-history", list.slice(0, 30));
  };
  stopPlayer = () => {
    if (!video.ended && video.currentTime > 0) save();
  };
  video.ontimeupdate = () => {
    if (Date.now() - last > 5000) {
      save();
      last = Date.now();
    }
    if (nextEp && !nextDismissed && video.duration > 30 && (video.duration - video.currentTime <= 15)) {
      if (nextOverlay && nextOverlay.hidden) {
        nextOverlay.hidden = false;
        if (nextEpTitle) nextEpTitle.textContent = "قسمت بعدی: " + titleName(nextEp);
      }
      const rem = Math.max(1, Math.ceil(video.duration - video.currentTime));
      if (nextTimerSpan) nextTimerSpan.textContent = fa(rem);
    } else if (nextOverlay && !nextOverlay.hidden && (video.duration - video.currentTime > 15)) {
      nextOverlay.hidden = true;
    }
  };
  video.onpause = () => {
    if (video.currentTime > 0) save();
  };
  video.onended = () => {
    write(key, 0);
    write(
      "filmcase-history",
      read("filmcase-history", []).filter((x) => x.id !== t.id),
    );
    if (nextEp && !nextDismissed) advanceToNext();
  };
  video.onerror = () =>
    toast(
      "این فایل در مرورگر پخش نشد؛ لینک دانلود را در پخش‌کننده دستگاه باز کن.",
      true,
    );
  const speedSel = document.querySelector("#player-speed");
  if (speedSel) {
    speedSel.value = "1";
    speedSel.onchange = () => { video.playbackRate = Number(speedSel.value) || 1; };
  }
  const pipBtn = document.querySelector("#player-pip");
  if (pipBtn) {
    pipBtn.onclick = async () => {
      try {
        if (document.pictureInPictureElement) await document.exitPictureInPicture();
        else if (video.requestPictureInPicture) await video.requestPictureInPicture();
      } catch { toast("تصویر در تصویر پشتیبانی نمی‌شود.", true); }
    };
  }
  const nextOverlay = document.querySelector("#player-next-overlay");
  const nextEpTitle = document.querySelector("#next-ep-title");
  const nextTimerSpan = document.querySelector("#next-timer");
  const btnPlayNext = document.querySelector("#btn-play-next");
  const btnCancelNext = document.querySelector("#btn-cancel-next");
  let nextEp = null, nextDismissed = false;
  if (nextOverlay) nextOverlay.hidden = true;
  if (t.kind === "episode" && t.parent?.episodes) {
    const eps = t.parent.episodes;
    const idx = eps.findIndex(e => e.id === t.id);
    if (idx !== -1 && idx + 1 < eps.length) nextEp = eps[idx + 1];
  }
  const advanceToNext = async () => {
    if (!nextEp) return;
    try {
      const nextDetail = await api("title", null, { id: nextEp.id });
      const stream = nextDetail.groups?.dubbed?.[0]?.stream_url || nextDetail.groups?.subtitled?.[0]?.stream_url;
      const mediaId = nextDetail.groups?.dubbed?.[0]?.id || nextDetail.groups?.subtitled?.[0]?.id;
      if (stream) play(stream, nextDetail, mediaId);
    } catch { toast("پخش قسمت بعدی انجام نشد.", true); }
  };
  if (btnCancelNext) btnCancelNext.onclick = () => { nextDismissed = true; if (nextOverlay) nextOverlay.hidden = true; };
  if (btnPlayNext) btnPlayNext.onclick = advanceToNext;
  const skipBack = document.querySelector("#player-backward");
  const skipFwd = document.querySelector("#player-forward");
  if (skipBack) skipBack.onclick = () => { video.currentTime = Math.max(0, video.currentTime - 10); };
  if (skipFwd) skipFwd.onclick = () => { video.currentTime = Math.min(video.duration || 999999, video.currentTime + 10); };
  dialog.onkeydown = (e) => {
    if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA") return;
    if (e.code === "Space") {
      e.preventDefault();
      if (video.paused) video.play().catch(() => {}); else video.pause();
    } else if (e.code === "ArrowRight") {
      e.preventDefault();
      video.currentTime = Math.min(video.duration || 999999, video.currentTime + 10);
    } else if (e.code === "ArrowLeft") {
      e.preventDefault();
      video.currentTime = Math.max(0, video.currentTime - 10);
    } else if (e.code === "KeyF") {
      e.preventDefault();
      if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
      else video.requestFullscreen?.().catch(() => {});
    } else if (e.code === "KeyM") {
      e.preventDefault();
      video.muted = !video.muted;
    }
  };
  dialog.showModal();
  video.play().catch(() => {});
}
document.querySelector("#close-player").onclick = () =>
  document.querySelector("#player-dialog").close();
document.querySelector("#player-dialog").addEventListener("close", () => {
  const v = document.querySelector("#player");
  const d = document.querySelector("#player-dialog");
  if (d) d.onkeydown = null;
  stopPlayer?.();
  stopPlayer = null;
  v.ontimeupdate =
    v.onpause =
    v.onended =
    v.onerror =
    v.onloadedmetadata =
      null;
  v.pause();
  v.removeAttribute("src");
  v.load();
});
document.querySelector("#close-preview").onclick = () =>
  document.querySelector("#preview-dialog").close();
async function libraryView(gen) {
  const requested=routeInfo().query.get("tab")||"list",tab=["list","continue","history"].includes(requested)?requested:"list";
  const ids=read("filmcase-saved",[]).filter(Number.isInteger).slice(-100).reverse();
  const history=read("filmcase-history",[]).filter(item=>Number.isInteger(item.id)).slice(0,30);
  const records=await Promise.all([...new Set([...ids,...history.map(item=>item.id)])].map(id=>api("title",null,{id}).catch(()=>null)));
  if(gen!==generation)return;
  const byId=new Map(records.filter(Boolean).map(item=>[item.id,item]));
  const continuing=history.filter(item=>{
    const position=Number(read(`filmcase-position-${item.id}-${item.media}`,0))||0;
    const duration=Number(read(`filmcase-duration-${item.id}-${item.media}`,0))||0;
    return position>0&&(!duration||position<duration*.95)&&byId.has(item.id);
  });
  const list=tab==="list"?ids.map(id=>byId.get(id)).filter(Boolean):(tab==="continue"?continuing:history).map(item=>byId.get(item.id)).filter(Boolean);
  root.innerHTML=pageHeading("کتابخانه")+'<nav class="library-tabs" aria-label="بخش‌های کتابخانه">'+[["list","لیست من",ids.length],["continue","ادامه تماشا",continuing.length],["history","تاریخچه",history.length]].map(([key,label,count])=>'<a href="#library?tab='+key+'" '+(tab===key?'aria-current="page"':'')+'>'+label+(key!=="history"?' · '+fa(count):'')+'</a>').join("")+'</nav>'+
    (list.length?'<div class="'+(tab==="list"?"grid":tab==="continue"?"continue-grid":"history-list")+'">'+list.map(t=>tab==="history"?'<div class="history-row"><a href="#title/'+t.id+'?watch=1"><div class="history-art">'+poster(t)+'</div><div><strong>'+esc(titleName(t))+'</strong><small>ادامه از آخرین موقعیت ذخیره‌شده</small></div></a><button class="icon-button" data-forget="'+t.id+'" aria-label="حذف '+esc(titleName(t))+' از تاریخچه">'+icon("close")+'</button></div>':card(t,{resume:tab==="continue"})).join("")+'</div>':empty(tab==="list"?"لیست شما خالی است":tab==="continue"?"چیزی برای ادامه نیست":"تاریخچه خالی است",tab==="list"?"با دکمه نشانک روی هر فیلم یا سریال، آن را به این لیست اضافه کنید.":"هر اثری را تماشا کنید، اینجا نمایش داده می‌شود."));
  root.querySelectorAll("[data-forget]").forEach(button=>button.onclick=()=>{write("filmcase-history",read("filmcase-history",[]).filter(item=>item.id!==Number(button.dataset.forget)));render();});
}
async function publicSettings() {
  const p=read("filmcase-preferences",{}),home=p.home||{};
  root.innerHTML=pageHeading("تنظیمات")+'<form id="appearance-form" class="appearance-form"><section><h2>'+icon("sun")+'ظاهر</h2><div class="settings-surface"><fieldset><legend>تم برنامه</legend><div class="theme-options">'+[["system","سیستم"],["light","روشن"],["dark","تیره"]].map(([key,label])=>'<label class="theme-option theme-'+key+'"><input type="radio" name="theme" value="'+key+'" '+((p.theme||read("filmcase-theme","dark"))===key?"checked":"")+'><span class="theme-swatch"></span><strong>'+label+'</strong></label>').join("")+'</div></fieldset><fieldset><legend>رنگ اصلی</legend><div class="accent-options">'+[["amber","کهربایی","#f2b544"],["coral","مرجانی","#ff7a59"],["teal","فیروزه‌ای","#3fc9be"],["violet","بنفش","#a78bfa"],["rose","صورتی","#f472b6"]].map(([key,label,color])=>'<label><input type="radio" name="accent" value="'+key+'" '+((p.accent||"amber")===key?"checked":"")+'><span style="background:'+color+'"></span>'+label+'</label>').join("")+'</div></fieldset><label class="settings-row">اندازه پوسترها<select name="density">'+[["compact","کوچک"],["normal","معمولی"],["large","بزرگ"]].map(([key,label])=>'<option value="'+key+'" '+((p.density||"normal")===key?"selected":"")+'>'+label+'</option>').join("")+'</select></label><label class="settings-row">ارقام<select name="digits"><option value="fa" '+(p.digits!=="en"?"selected":"")+'>فارسی</option><option value="en" '+(p.digits==="en"?"selected":"")+'>انگلیسی</option></select></label><label class="settings-row">نمایش امتیاز روی پوسترها<input type="checkbox" name="showRatings" '+(p.showRatings!==false?"checked":"")+'></label><label class="settings-row">کاهش حرکت و انیمیشن<input type="checkbox" name="reduceMotion" '+(p.reduceMotion?"checked":"")+'></label></div></section><section><h2>'+icon("home")+'صفحه خانه</h2><div class="settings-surface">'+[["continueWatching","ادامه تماشا"],["myList","لیست من"],["movies","تازه‌ترین فیلم‌ها"],["series","سریال‌های جدید"],["topRated","برترین‌ها از نظر IMDb"],["genres","ردیف ژانرها"]].map(([key,label])=>'<label class="settings-row">'+label+'<input type="checkbox" name="home_'+key+'" '+(home[key]!==false?"checked":"")+'></label>').join("")+'</div></section><section><h2>'+icon("link")+'همگام‌سازی بین دستگاه‌ها</h2><div class="settings-surface"><p class="settings-hint">با تولید کد یا وارد کردن کد قبلی، لیست نشان‌شده‌ها و تاریخچه تماشا را بین دستگاه‌های خود منتقل کنید. کد ۱۲ کاراکتری است و هر کد فقط تا ۱۰ بار در ساعت ساخته می‌شود.</p><div class="actions" style="margin-bottom:12px"><button type="button" class="primary compact" id="btn-sync-export">تولید کد همگام‌سازی ابری</button></div><div style="display:flex;gap:8px;align-items:center"><input type="text" id="sync-code-input" placeholder="کد ۱۲ کاراکتری" maxlength="12" autocomplete="off" autocapitalize="characters" spellcheck="false" style="max-width:200px" dir="ltr"><button type="button" class="quiet compact" id="btn-sync-import">بازیابی از کد</button></div></div></section><p class="settings-hint" role="status">تغییرات در همین مرورگر ذخیره می‌شوند.</p><a class="quiet" href="#admin">'+icon("shield")+'ورود به پنل مدیریت</a></form>';
  const form=root.querySelector("#appearance-form");
  const btnExport = root.querySelector("#btn-sync-export");
  const btnImport = root.querySelector("#btn-sync-import");
  const codeInput = root.querySelector("#sync-code-input");
  if (btnExport) {
    btnExport.onclick = async () => {
      try {
        const payload = {
          saved: read("filmcase-saved", []),
          history: read("filmcase-history", []),
          preferences: read("filmcase-preferences", {})
        };
        const res = await api("sync-save", { data: payload });
        codeInput.value = res.code;
        toast("کد همگام‌سازی شما: " + res.code);
      } catch (err) { toast(err.message, true); }
    };
  }
  if (btnImport) {
    btnImport.onclick = async () => {
      const code = codeInput.value.trim().toUpperCase();
      if (!code) { toast("لطفاً کد همگام‌سازی را وارد کنید.", true); return; }
      try {
        const res = await api("sync-load", null, { code });
        if (res.data) {
          if (Array.isArray(res.data.saved)) write("filmcase-saved", res.data.saved);
          if (Array.isArray(res.data.history)) write("filmcase-history", res.data.history);
          if (res.data.preferences) write("filmcase-preferences", res.data.preferences);
          applyTheme();
          toast("داده‌ها با موفقیت همگام‌سازی شدند.");
        }
      } catch (err) { toast(err.message, true); }
    };
  }
  form.onchange=()=>{
    const data=new FormData(form),next={theme:data.get("theme"),accent:data.get("accent"),density:data.get("density"),digits:data.get("digits"),showRatings:data.has("showRatings"),reduceMotion:data.has("reduceMotion"),home:{}};
    for(const key of ["continueWatching","myList","movies","series","topRated","genres"])next.home[key]=data.has("home_"+key);
    write("filmcase-preferences",next);applyTheme();root.querySelector('[role="status"]').textContent="تغییرات ذخیره شد.";
  };
}
async function savedView(gen) {
  const ids = read("filmcase-saved", [])
    .filter(Number.isInteger)
    .slice(-100)
    .reverse();
  const records = (
    await Promise.all(
      ids.map((id) => api("title", null, { id }).catch(() => null)),
    )
  ).filter(Boolean);
  if (gen !== generation) return;
  root.innerHTML = `<div class="page-intro"><div><div class="eyebrow">برای وقت مناسب</div><h1>نشان‌شده‌های من</h1><p class="muted">انتخاب‌هایت در همین دستگاه ذخیره می‌شوند.</p></div><span class="result-count">${fa(records.length)} عنوان</span></div>${records.length ? `<div class="grid">${records.map((t) => card(t)).join("")}</div>` : empty("داستانی برای بعد نگه دار", "از صفحه هر فیلم یا سریال، دکمه نشان کردن را بزن.", '<a class="primary" href="#home">کشف فیلم‌ها</a>')}`;
}

async function boxOfficeView(gen) {
  const data = await api("boxoffice").catch(() => ({ items: [], weekend_label: "" }));
  if (gen !== generation) return;
  const items = data.items || [];
  const top3 = items.slice(0, 3);
  const remaining = items.slice(3);

  // Helper to parse currency into number
  const parseGross = (v) => {
    if (!v) return 0;
    const n = parseFloat(String(v).replace(/[^0-9.]/g, ""));
    return isNaN(n) ? 0 : n;
  };

  const maxGross = Math.max(...items.map(m => parseGross(m.weekend_gross)), 1);
  const totalWeekendGross = items.reduce((acc, m) => acc + parseGross(m.weekend_gross), 0);

  // Trend pill helper
  const trendBadge = (change, weeks) => {
    if (weeks === 1 || !change || change === "-" || change === "new") {
      return `<span class="trend-badge trend-new">${icon("star")} اکران تازه</span>`;
    }
    const isDown = String(change).startsWith("-");
    return `<span class="trend-badge ${isDown ? 'trend-down' : 'trend-up'}"><span class="trend-arrow">${isDown ? '▼' : '▲'}</span> ${esc(change)}</span>`;
  };

  // Reorder top 3 for Olympic podium: Rank 2 on the right, Rank 1 elevated in middle, Rank 3 on left
  const podiumOrder = [];
  if (top3[1]) podiumOrder.push({ ...top3[1], podiumSlot: 2 });
  if (top3[0]) podiumOrder.push({ ...top3[0], podiumSlot: 1 });
  if (top3[2]) podiumOrder.push({ ...top3[2], podiumSlot: 3 });

  root.innerHTML = pageHeading("باکس آفیس جهانی", "جدول و آمار رسمی پرفروش‌ترین فیلم‌های سینمای جهان بر اساس گزارش‌های معتبر IMDb و Box Office Mojo") +
    `<div class="cinema-section-container">
      <div class="bo-hero-bar panel">
        <div class="bo-hero-stat">
          <span class="bo-hero-icon">${icon("chart")}</span>
          <div>
            <small>بازه زمانی گزارش گیشه</small>
            <strong>${esc(data.weekend_label || "آخرین گزارش گیشه سینماها")}</strong>
          </div>
        </div>
        <div class="bo-hero-stat">
          <span class="bo-hero-icon gold">${icon("trophy")}</span>
          <div>
            <small>صدرنشین جدول فروش</small>
            <strong>${top3[0] ? esc(top3[0].title_fa || top3[0].title) : "-"}</strong>
          </div>
        </div>
        <div class="bo-hero-stat">
          <span class="bo-hero-icon">${icon("film")}</span>
          <div>
            <small>مجموع فروش ۱۰ فیلم برتر</small>
            <strong dir="ltr">$${fa(Math.round(totalWeekendGross).toLocaleString())}</strong>
          </div>
        </div>
        <div class="bo-hero-actions">
          <button id="refresh-bo" class="quiet compact">${icon("refresh")} به‌روزرسانی جدول</button>
        </div>
      </div>` +
    (items.length ? `
      <!-- CREATIVE PODIUM -->
      <section class="bo-podium-section">
        <div class="section-head bo-podium-head">
          <div>
            <div class="eyebrow">۳ اثر برتر گیشه این هفته</div>
            <h2>سکوی برترین‌های باکس آفیس</h2>
          </div>
          <span class="badge tone-primary">${icon("award")}سکوی افتخار سینما</span>
        </div>
        <div class="bo-creative-podium">
          ${podiumOrder.map((m) => {
            const pct = Math.min(100, Math.round((parseGross(m.weekend_gross) / maxGross) * 100));
            const rankLabel = m.rank === 1 ? 'مقام اول / طلایی' : m.rank === 2 ? 'مقام دوم / نقره‌ای' : 'مقام سوم / برنزی';
            const rankBadgeIcon = m.rank === 1 ? icon("trophy") : m.rank === 2 ? icon("award") : icon("star");
            return `
              <div class="bo-podium-card rank-${m.rank} slot-${m.podiumSlot}">
                <div class="podium-crown-badge rank-${m.rank}">
                  ${rankBadgeIcon}
                  <span>${rankLabel}</span>
                  <span class="rank-number">${fa(m.rank)}</span>
                </div>
                <div class="podium-poster-wrap">
                  ${m.poster ? `<img src="${esc(safeUrl(m.poster))}" alt="${esc(m.title)}" loading="lazy">` : `<div class="poster-placeholder">${icon("film")}</div>`}
                  <div class="podium-poster-overlay"></div>
                  ${m.rating ? `<span class="poster-rating">${icon("star")}${fa(m.rating)}</span>` : ""}
                  ${trendBadge(m.gross_change, m.weeks)}
                </div>
                <div class="podium-info">
                  <h3 dir="auto">${esc(m.title)}</h3>
                  ${m.title_fa ? `<p class="title-fa">${esc(m.title_fa)}</p>` : ""}
                  <div class="podium-revenue-box">
                    <div class="podium-rev-row">
                      <span class="podium-rev-label">فروش این هفته:</span>
                      <strong class="podium-rev-val text-accent" dir="ltr">${esc(m.weekend_gross)}</strong>
                    </div>
                    <div class="podium-progress-bar">
                      <div class="podium-progress-fill rank-${m.rank}" style="width: ${pct}%"></div>
                    </div>
                    <div class="podium-rev-sub">
                      <span>${fa(pct)}٪ از فروش صدرنشین</span>
                    </div>
                  </div>
                  <div class="bo-stats-grid">
                    <div><small>مجموع فروش کل</small><strong dir="ltr">${esc(m.total_gross)}</strong></div>
                    <div><small>هفته‌های اکران</small><span>${fa(m.weeks)} هفته</span></div>
                    <div><small>سینماها</small><span>${fa(m.theaters || "-")}</span></div>
                    <div><small>توزیع‌کننده</small><span>${esc(m.distributor || "-")}</span></div>
                  </div>
                  <div class="podium-actions">
                    ${m.local_id ? `<a class="primary compact full-width" href="#title/${m.local_id}">${icon("play")}تماشا در فیلم‌کیس</a>` : (m.imdb_id ? `<a class="quiet compact full-width" href="https://www.imdb.com/title/${m.imdb_id}/" target="_blank" rel="noopener">${icon("link")}شناسنامه در IMDb</a>` : "")}
                  </div>
                </div>
              </div>
            `;
          }).join("")}
        </div>
      </section>

      <!-- CREATIVE LEADERBOARD FOR RANKS 4-15 -->
      <section class="bo-leaderboard-section panel">
        <div class="section-head">
          <div>
            <div class="eyebrow">جدول کامل فروش گیشه</div>
            <h2>رتبه‌های بعدی جدول باکس آفیس (۴ تا ${fa(items.length)})</h2>
          </div>
          <span class="muted">${fa(remaining.length)} فیلم دیگر در حال اکران</span>
        </div>
        <div class="bo-leaderboard-list">
          ${remaining.map(m => {
            const pct = Math.min(100, Math.round((parseGross(m.weekend_gross) / maxGross) * 100));
            return `
              <div class="bo-leaderboard-card">
                <div class="bo-lb-rank">
                  <span class="rank-pill">${fa(m.rank)}</span>
                </div>
                <div class="bo-lb-poster">
                  ${m.poster ? `<img src="${esc(safeUrl(m.poster))}" alt="${esc(m.title)}" loading="lazy">` : `<div class="bo-lb-poster-ph">${icon("film")}</div>`}
                </div>
                <div class="bo-lb-info">
                  <div class="bo-lb-title-wrap">
                    <strong class="bo-lb-title" dir="auto">${esc(m.title)}</strong>
                    ${m.title_fa ? `<span class="bo-lb-title-fa">${esc(m.title_fa)}</span>` : ""}
                  </div>
                  <div class="bo-lb-distributor muted"><small>${esc(m.distributor || "-")}</small></div>
                </div>
                <div class="bo-lb-share">
                  <div class="bo-share-labels">
                    <strong class="bo-share-gross text-accent" dir="ltr">${esc(m.weekend_gross)}</strong>
                    <span class="bo-share-pct muted">${fa(pct)}٪</span>
                  </div>
                  <div class="bo-share-bar">
                    <div class="bo-share-fill" style="width: ${pct}%"></div>
                  </div>
                </div>
                <div class="bo-lb-trend">
                  ${trendBadge(m.gross_change, m.weeks)}
                </div>
                <div class="bo-lb-stats">
                  <div><small class="muted">مجموع:</small> <span dir="ltr">${esc(m.total_gross)}</span></div>
                  <div><small class="muted">اکران:</small> <span>${fa(m.weeks)} هفته</span></div>
                </div>
                <div class="bo-lb-action">
                  ${m.local_id ? `<a class="primary compact" href="#title/${m.local_id}">${icon("play")}تماشا</a>` : (m.imdb_id ? `<a class="quiet compact" href="https://www.imdb.com/title/${m.imdb_id}/" target="_blank" rel="noopener">IMDb</a>` : "")}
                </div>
              </div>
            `;
          }).join("")}
        </div>
      </section>
    ` : empty("اطلاعات باکس آفیس دریافت نشد", "لطفاً دقایقی بعد دوباره تلاش کنید.")) +
    `</div>`;

  const btnRefresh = root.querySelector("#refresh-bo");
  if (btnRefresh) {
    btnRefresh.onclick = async () => {
      btnRefresh.disabled = true;
      try {
        await api("boxoffice", null, { refresh: 1 });
        await boxOfficeView(gen);
      } catch (e) { toast(e.message, true); btnRefresh.disabled = false; }
    };
  }
}

async function calendarView(gen) {
  const data = await api("calendar").catch(() => ({ groups: [] }));
  if (gen !== generation) return;
  const groups = data.groups || [];

  // Countdown helper
  const countdownFa = (dateStr) => {
    if (!dateStr) return "به‌زودی";
    const d = new Date(dateStr);
    if (isNaN(d.getTime())) return "به‌زودی";
    const now = new Date();
    const diffTime = d.getTime() - now.getTime();
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
    if (diffDays <= 0) return "امروز / در حال اکران";
    if (diffDays === 1) return "فردا";
    if (diffDays < 7) return `${fa(diffDays)} روز مانده`;
    if (diffDays < 30) return `${fa(Math.ceil(diffDays / 7))} هفته مانده`;
    return `${fa(Math.ceil(diffDays / 30))} ماه دیگر`;
  };

  // Shamsi date helper
  const shamsiDate = (dateStr) => {
    if (!dateStr) return "";
    const d = new Date(dateStr);
    if (isNaN(d.getTime())) return "";
    return d.toLocaleDateString("fa-IR", { weekday: "long", day: "numeric", month: "long", year: "numeric" });
  };

  // Extract month labels for pills
  const monthMap = new Map();
  groups.forEach((g, idx) => {
    const d = new Date(g.date);
    if (!isNaN(d.getTime())) {
      const monthKey = d.toLocaleDateString("fa-IR", { month: "long", year: "numeric" });
      if (!monthMap.has(monthKey)) monthMap.set(monthKey, idx);
    }
  });

  const totalMovies = groups.reduce((acc, g) => acc + (g.count || g.movies?.length || 0), 0);

  root.innerHTML = pageHeading("تقویم تاریخ انتشار", "جدول و نوار زمان اکران فیلم‌ها و سریال‌های آینده سینمای جهان بر اساس تقویم رسمی IMDb") +
    `<div class="cinema-section-container">
      <div class="calendar-hero-bar panel">
        <div class="cal-hero-stat">
          <span class="cal-hero-icon">${icon("calendar")}</span>
          <div>
            <small>بازه اکران‌های ثبت‌شده</small>
            <strong>${fa(groups.length)} موعد اکران آینده</strong>
          </div>
        </div>
        <div class="cal-hero-stat">
          <span class="cal-hero-icon gold">${icon("film")}</span>
          <div>
            <small>کل آثار مورد انتظار</small>
            <strong>${fa(totalMovies)} فیلم و انیمیشن جدید</strong>
          </div>
        </div>
        <div class="cal-hero-actions">
          <button id="refresh-cal" class="quiet compact">${icon("refresh")} به‌روزرسانی تقویم</button>
        </div>
      </div>` +
    (groups.length ? `
      <!-- MONTH QUICK NAV TABS -->
      ${monthMap.size > 1 ? `
        <div class="calendar-months-nav" aria-label="فیلتر بر اساس ماه اکران">
          <span class="cal-nav-label">${icon("filter")} پرش به ماه:</span>
          <div class="cal-month-pills">
            <button type="button" class="cal-month-pill active" data-month-target="all">همه (${fa(groups.length)})</button>
            ${Array.from(monthMap.entries()).map(([monthName, groupIdx]) => `
              <button type="button" class="cal-month-pill" data-month-target="group-${groupIdx}">${esc(monthName)}</button>
            `).join("")}
          </div>
        </div>
      ` : ""}

      <!-- INTERACTIVE VERTICAL TIMELINE -->
      <div class="calendar-timeline-wrapper">
        <div class="timeline-line-track"></div>
        <div class="timeline-nodes-list">
          ${groups.map((g, gIdx) => {
            const faDate = shamsiDate(g.date);
            const countdown = countdownFa(g.date);
            return `
              <section class="timeline-milestone" id="group-${gIdx}" data-group-index="${gIdx}">
                <div class="timeline-milestone-marker">
                  <span class="timeline-pulse-node">${icon("calendar")}</span>
                  <div class="timeline-milestone-line"></div>
                </div>
                <div class="timeline-milestone-content">
                  <header class="timeline-milestone-header">
                    <div class="timeline-date-box">
                      <div class="timeline-date-fa">${faDate ? esc(faDate) : esc(g.date)}</div>
                      <div class="timeline-date-en muted" dir="ltr"><small>${esc(g.date)}</small></div>
                    </div>
                    <div class="timeline-header-badges">
                      <span class="badge tone-primary timeline-countdown-badge">${icon("clock")} ${countdown}</span>
                      <span class="badge tone-neutral">${fa(g.count)} عنوان اثر</span>
                    </div>
                  </header>
                  <div class="timeline-cards-grid">
                    ${g.movies.map(m => `
                      <article class="timeline-movie-card">
                        <div class="tl-poster-wrap">
                          ${m.poster ? `<img src="${esc(safeUrl(m.poster))}" alt="${esc(m.title)}" loading="lazy">` : `<div class="poster-placeholder">${icon("film")}</div>`}
                          <div class="tl-poster-overlay"></div>
                          ${m.scale ? `<span class="cal-scale-badge ${m.scale === 'Wide' ? 'scale-wide' : 'scale-limited'}">${m.scale === 'Wide' ? 'اکران سراسری' : 'اکران محدود'}</span>` : ""}
                        </div>
                        <div class="tl-movie-info">
                          <h4 class="tl-title" dir="auto">${esc(m.title)}</h4>
                          ${m.title_fa ? `<p class="title-fa">${esc(m.title_fa)}</p>` : ""}
                          <div class="tl-meta-tags">
                            ${m.genre ? `<span class="tl-genre-pill">${esc(m.genre)}</span>` : ""}
                            ${m.distributor ? `<span class="tl-dist-pill"><small>توزیع:</small> ${esc(m.distributor)}</span>` : ""}
                          </div>
                          <div class="tl-card-actions">
                            ${m.local_id ? `<a class="primary compact full-width" href="#title/${m.local_id}">${icon("play")}مشاهده اثر</a>` : (m.imdb_id ? `<a class="quiet compact full-width" href="https://www.imdb.com/title/${m.imdb_id}/" target="_blank" rel="noopener">${icon("link")}شناسنامه IMDb</a>` : "")}
                          </div>
                        </div>
                      </article>
                    `).join("")}
                  </div>
                </div>
              </section>
            `;
          }).join("")}
        </div>
      </div>
    ` : empty("اطلاعات تقویم اکران دریافت نشد", "لطفاً دقایقی بعد دوباره امتحان کنید.")) +
    `</div>`;

  const btnRefresh = root.querySelector("#refresh-cal");
  if (btnRefresh) {
    btnRefresh.onclick = async () => {
      btnRefresh.disabled = true;
      try {
        await api("calendar", null, { refresh: 1 });
        await calendarView(gen);
      } catch (e) { toast(e.message, true); btnRefresh.disabled = false; }
    };
  }

  // Month navigation click events
  root.querySelectorAll(".cal-month-pill").forEach(btn => {
    btn.onclick = () => {
      root.querySelectorAll(".cal-month-pill").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      const target = btn.dataset.monthTarget;
      if (target === "all") {
        root.querySelectorAll(".timeline-milestone").forEach(el => el.style.display = "");
      } else {
        root.querySelectorAll(".timeline-milestone").forEach(el => {
          if (el.id === target) {
            el.style.display = "";
            el.scrollIntoView({ behavior: "smooth", block: "start" });
          } else {
            el.style.display = "none";
          }
        });
      }
    };
  });
}

async function newsView(gen) {
  const currentFilter = routeInfo().query.get("filter") || "all";
  const data = await api("news", null, { filter: currentFilter }).catch(() => ({ items: [] }));
  if (gen !== generation) return;
  const items = data.items || [];
  const featured = items[0] || null;
  const list = items.slice(1);

  // Persian relative time helper
  const timeAgoFa = (dateInput) => {
    if (!dateInput) return "";
    const d = new Date(dateInput);
    if (isNaN(d.getTime())) return "";
    const diffSec = Math.floor((Date.now() - d.getTime()) / 1000);
    if (diffSec < 60) return "هم‌اکنون";
    if (diffSec < 3600) return `${fa(Math.floor(diffSec / 60))} دقیقه پیش`;
    if (diffSec < 86400) return `${fa(Math.floor(diffSec / 3600))} ساعت پیش`;
    if (diffSec < 86400 * 2) return "دیروز";
    if (diffSec < 86400 * 7) return `${fa(Math.floor(diffSec / 86400))} روز پیش`;
    return d.toLocaleDateString("fa-IR", { year: "numeric", month: "long", day: "numeric" });
  };

  root.innerHTML = pageHeading("اخبار و رویدادهای سینما", "تازه‌ترین رویدادها، تریلرها، گزارش‌های باکس‌آفیس و معرفی فیلم‌ها و سریال‌های روز ایران و جهان به زبان فارسی") +
    `<div class="cinema-section-container">
      <nav class="admin-content-tabs news-filter-tabs" aria-label="دسته‌بندی اخبار">
        <a href="#news?filter=all" class="${currentFilter === 'all' ? 'active' : ''}">${icon("newspaper")} همه اخبار</a>
        <a href="#news?filter=world" class="${currentFilter === 'world' || currentFilter === 'international' ? 'active' : ''}">${icon("globe")} سینمای جهان و هالیوود</a>
        <a href="#news?filter=iran" class="${currentFilter === 'iran' || currentFilter === 'persian' ? 'active' : ''}">${icon("award")} سینمای ایران و جشنواره‌ها</a>
        <a href="#news?filter=series" class="${currentFilter === 'series' ? 'active' : ''}">${icon("series")} سریال‌ها و تریلرها</a>
      </nav>
      <div class="cinema-feed-meta">
        <span class="badge tone-primary">${icon("newspaper")}${fa(items.length)} خبر و گزارش آماده مطالعه</span>
        <span class="muted">به‌روزرسانی خودکار از خبرگزاری‌ها و منابع سینمایی معتبر فارسی</span>
        <button id="refresh-news" class="quiet compact">${icon("refresh")}به‌روزرسانی اخبار</button>
      </div>` +
    (items.length ? `
      ${featured ? `
        <article class="news-featured-card">
          ${featured.image ? `
            <div class="news-featured-img">
              <img src="${esc(safeUrl(featured.image))}" alt="${esc(featured.title)}">
              <div class="news-featured-badge">${icon("star")} گزارش ویژه</div>
            </div>
          ` : ""}
          <div class="news-featured-body">
            <div class="news-meta-row">
              <span class="badge tone-accent">${esc(featured.category_fa || "سینمای جهان")}</span>
              <span class="news-date-tag muted">${icon("clock")} ${timeAgoFa(featured.date)}</span>
            </div>
            <h2><a href="${esc(safeUrl(featured.link))}" target="_blank" rel="noopener">${esc(featured.title)}</a></h2>
            <p>${esc(featured.summary)}</p>
            <div class="news-footer">
              <span class="news-source"><small class="muted">منبع گزارش:</small> <strong>${esc(featured.source || "سینما")}</strong></span>
              <a class="primary compact" href="${esc(safeUrl(featured.link))}" target="_blank" rel="noopener">${icon("link")} مطالعه کامل خبر در منبع</a>
            </div>
          </div>
        </article>
      ` : ""}
      <div class="news-grid">
        ${list.map(a => `
          <article class="news-card">
            ${a.image ? `
              <div class="news-card-thumb">
                <img src="${esc(safeUrl(a.image))}" alt="${esc(a.title)}" loading="lazy">
                <span class="news-thumb-category">${esc(a.category_fa || "خبر")}</span>
              </div>
            ` : `<div class="news-card-placeholder">${icon("newspaper")}</div>`}
            <div class="news-card-content">
              <div class="news-card-meta">
                <span class="news-date-tag muted"><small>${timeAgoFa(a.date)}</small></span>
                <small class="news-source-tag muted">${esc(a.source)}</small>
              </div>
              <h3><a href="${esc(safeUrl(a.link))}" target="_blank" rel="noopener">${esc(a.title)}</a></h3>
              <p>${esc(a.summary)}</p>
              <div class="news-card-bottom">
                <a class="text-link" href="${esc(safeUrl(a.link))}" target="_blank" rel="noopener">ادامه خبر و جزئیات ←</a>
              </div>
            </div>
          </article>
        `).join("")}
      </div>
    ` : empty("خبری یافت نشد", "لطفاً دقایقی بعد دوباره تلاش کنید.")) +
    `</div>`;

  const btnRefresh = root.querySelector("#refresh-news");
  if (btnRefresh) {
    btnRefresh.onclick = async () => {
      btnRefresh.disabled = true;
      try {
        await api("news", null, { filter: currentFilter, refresh: 1 });
        await newsView(gen);
      } catch (e) { toast(e.message, true); btnRefresh.disabled = false; }
    };
  }
}
function adminShell(path) {
  document.body.classList.add("is-admin");
  applyTheme(true);
  const currentHash = location.hash.replace(/^#/, "");
  const item = (to, name, label) =>
    `<a href="#${to}" class="${currentHash === to || (to === "admin/content" && currentHash === "admin/content") || (to === "add" && currentHash.startsWith("add/")) ? "active" : ""}">${icon(name)}<span>${label}</span></a>`;
  document.querySelector("#admin-chrome").innerHTML =
    `<aside class="admin-sidebar" id="admin-sidebar" aria-label="منوی مدیریت"><a class="brand" href="#admin"><span class="brand-icon">F<span>c</span></span><strong>فیلم کیس<small>CONTENT STUDIO</small></strong></a><div class="sidebar-caption">فضای مدیریت</div><nav>${item("admin", "dashboard", "نمای کلی")}${item("admin/content?kind=movie", "film", "فیلم‌های سینمایی")}${item("admin/content?kind=series", "series", "سریال‌های تلویزیونی")}${item("admin/content", "grid", "همه عناوین")}${item("add", "plus", "افزودن (IMDb و Upera)")}${item("admin/import", "cloud", "همگام‌سازی Upera")}${item("admin/logs", "clock", "گزارش‌ها")}${item("admin/health", "shield", "سلامت هاست")}${item("admin/settings", "settings", "تنظیمات سرویس‌ها")}</nav><div class="sidebar-bottom"><a class="quiet" href="#home">${icon("eye")}نمایش وب‌سایت</a><button id="logout" class="sidebar-logout">${icon("logout")}خروج از حساب</button><small>طراحی و توسعه</small><strong dir="ltr">Sahand Rezvan</strong></div></aside><button id="sidebar-backdrop" class="sidebar-backdrop" aria-label="بستن منو" hidden></button><header class="admin-topbar"><div><button class="icon-button admin-menu" id="admin-menu" aria-controls="admin-sidebar" aria-expanded="false" aria-label="باز کردن منو">${icon("menu")}</button><span class="studio-title">فیلم کیس <span>/</span> مدیریت محتوا</span></div><div class="header-tools"><button class="icon-button" data-theme aria-label="تغییر تم">${icon("sun")}</button><span class="admin-avatar">SR</span></div></header>`;
  const menu = document.querySelector("#admin-menu"),
    side = document.querySelector("#admin-sidebar"),
    back = document.querySelector("#sidebar-backdrop");
  const close = () => {
    side.classList.remove("open");
    back.hidden = true;
    menu.setAttribute("aria-expanded", "false");
  };
  menu.onclick = () => {
    const opened = side.classList.toggle("open");
    back.hidden = !opened;
    menu.setAttribute("aria-expanded", String(opened));
  };
  back.onclick = close;
  side.querySelectorAll("a").forEach((a) => a.addEventListener("click", close));
  document.querySelector("[data-theme]").onclick = toggleTheme;
  document.querySelector("#logout").onclick = async () => {
    try {
      await api("logout", {});
      session = await api("session");
      render();
    } catch (e) {
      toast(e.message, true);
    }
  };
}
function pageHeading(title, subtitle = "", action = "") {
  return `<div class="page-intro"><div><div class="eyebrow">FILMCASE STUDIO</div><h1>${esc(title)}</h1>${subtitle ? `<p class="muted">${esc(subtitle)}</p>` : ""}</div>${action}</div>`;
}
async function login(gen) {
  root.innerHTML = `<section class="login-layout"><div class="login-story"><span class="eyebrow">FILMCASE STUDIO</span><h1>داستان‌ها از اینجا<br>شروع می‌شوند.</h1><p>فیلم‌ها، سریال‌ها و نسخه‌ها را در یک فضای منظم مدیریت کن.</p><span class="credit" dir="ltr">Sahand Rezvan</span></div><div class="panel login"><span class="login-mark">${icon("shield")}</span><h2>ورود به مدیریت</h2><p class="muted">به فضای مدیریت فیلم کیس خوش آمدی.</p><form id="login" class="stack"><label>ایمیل مدیر<input name="email" type="email" autocomplete="username" required dir="ltr" placeholder="you@example.com"></label><label>رمز عبور<input name="password" type="password" autocomplete="current-password" required></label><button type="submit" class="primary">ورود به پنل</button><p id="login-error" class="error" role="alert" hidden></p></form><a href="#home" class="text-link">بازگشت به وب‌سایت</a></div></section>`;
  document.querySelector("#login").onsubmit = async (e) => {
    e.preventDefault();
    const b = e.target.querySelector("button");
    b.disabled = true;
    try {
      session = {
        ...session,
        ...(await api("login", Object.fromEntries(new FormData(e.target)))),
      };
      if (gen === generation) render();
    } catch (error) {
      const el = document.querySelector("#login-error");
      if (el) {
        el.textContent = error.message;
        el.hidden = false;
      }
      b.disabled = false;
    }
  };
}
async function formSubmit(form, route, convert, after) {
  form.onsubmit = async (e) => {
    e.preventDefault();
    const b = form.querySelector("button[type=submit]");
    b.disabled = true;
    try {
      const fd = new FormData(form),
        result = await api(
          route,
          convert ? convert(fd) : Object.fromEntries(fd),
        );
      facetCache = null;
      toast("تغییرات ذخیره شد.");
      if (after) await after(result);
      else await render();
    } catch (error) {
      toast(error.message, true);
      if (b.isConnected) b.disabled = false;
    }
  };
}
function logList(runs) {
  return runs.length
    ? `<div class="activity-list">${runs.map((r) => `<details class="activity-item"><summary><span class="activity-symbol ${r.status === "error" ? "danger" : r.status === "success" ? "success" : ""}">${icon(r.status === "error" ? "alert" : r.status === "success" ? "check" : "refresh")}</span><span><strong>${esc(r.operation)}</strong><small>${esc(new Date(r.started_at).toLocaleString("fa-IR"))}</small></span>${badge(r.status === "error" ? "ناموفق" : r.status === "success" ? "انجام شده" : "در حال اجرا", r.status === "error" ? "danger" : r.status === "success" ? "success" : "neutral")}${icon("down")}</summary><pre class="raw">${esc(prettyMessage(r.message))}</pre></details>`).join("")}</div>`
    : empty(
        "گزارشی ثبت نشده",
        "نتیجه دریافت اطلاعات و لینک‌ها اینجا ثبت می‌شود.",
      );
}
function prettyMessage(value) {
  try {
    return JSON.stringify(JSON.parse(value), null, 2);
  } catch {
    return value;
  }
}
async function dashboard(gen) {
  const [s, recent, incomplete] = await Promise.all([
    api("admin/status"),
    api("admin/catalog", null, { limit: 5 }),
    api("admin/catalog", null, { status: "incomplete", limit: 5 }),
  ]);
  if (gen !== generation) return;
  root.innerHTML =
    pageHeading(
      "نمای کلی",
      "همه چیز برای مدیریت داستان‌های فیلم کیس.",
      '<a href="#add" class="primary">' + icon("plus") + "افزودن با IMDb</a>",
    ) +
    `<div class="metric-grid">${[
      ["published", "منتشرشده", "eye", "success"],
      ["draft", "پیش‌نویس", "edit", "neutral"],
      ["incomplete", "لینک ناقص", "link", "warning"],
      ["errors", "خطای همگام‌سازی", "alert", "danger"],
    ]
      .map(
        ([key, label, name, tone]) =>
          `<a class="metric-card" href="#${key === "errors" ? "admin/logs?status=error" : "admin/content?status=" + key}"><span class="metric-icon tone-${tone}">${icon(name)}</span><span>${label}</span><strong>${fa(s.metrics[key])}</strong><small>${key === "errors" ? "مشاهده گزارش خطاها" : "مشاهده عنوان‌ها"}</small></a>`,
      )
      .join(
        "",
      )}</div><div class="dashboard-grid"><section class="panel"><div class="section-head"><h2>آخرین عنوان‌ها</h2><a class="text-link" href="#admin/content">همه محتوا</a></div>${recent.items.length ? `<div class="recent-list">${recent.items.map((t) => `<a class="recent-item" href="#edit/${t.id}"><div class="mini-poster">${poster(t)}</div><div><strong>${esc(titleName(t))}</strong><small>${esc(t.title)} · ${esc(t.year)}</small></div>${badge(t.published ? "منتشرشده" : "پیش‌نویس", t.published ? "success" : "neutral")}</a>`).join("")}</div>` : empty("اولین عنوان را اضافه کن", "فقط شناسه IMDb فیلم یا سریال را وارد کن.", '<a class="primary compact" href="#add">افزودن عنوان</a>')}</section><section class="panel"><div class="section-head"><h2>وضعیت اتصال سرویس‌ها</h2>${icon("settings")}</div><div class="service-list">${[
      ["omdb", "OMDb", "اطلاعات کامل فیلم و سریال"],
      ["upera_ref", "Upera", "لینک‌های پخش و دانلود"],
      ["upera_token", "توکن Upera", "دسترسی اختصاصی قرارداد"],
    ]
      .map(
        ([key, label, description]) =>
          `<div class="service-row"><span class="service-logo">${key === "omdb" ? "O" : "U"}</span><div><strong>${label}</strong><small>${description}</small></div>${badge(s.configured[key] ? "تنظیم شده" : "تنظیم نشده", s.configured[key] ? "success" : "warning")}</div>`,
      )
      .join(
        "",
      )}</div><a class="quiet" href="#admin/settings">تنظیم اتصال‌ها</a><div class="notice">${icon("layers")}<span>${fa(s.titles)} عنوان و قسمت · ${fa(s.media)} نسخه پخش، دانلود یا خرید</span></div></section><section class="panel wide"><div class="section-head"><h2>فعالیت‌های اخیر</h2><a class="text-link" href="#admin/logs">همه گزارش‌ها</a></div>${logList(s.runs.slice(0, 5))}</section></div>`;
  root.insertAdjacentHTML("beforeend", '<section class="panel attention-list"><div class="section-head"><h2>نیازمند تکمیل منابع</h2><a href="#admin/content?status=incomplete">همه موارد</a></div>' + (incomplete.items.length ? incomplete.items.map(t=>'<a class="season-row" href="#edit/'+t.id+'?pane=links"><strong>'+esc(titleName(t))+'</strong><span>افزودن لینک و کیفیت</span>'+icon("chevron")+'</a>').join("") : '<p>اثری با منابع ناقص وجود ندارد.</p>') + '</section>');
}
async function contentDesk(gen) {
  const q = Object.fromEntries(routeInfo().query);
  const c = await api("admin/catalog", null, q);
  if (gen !== generation) return;
  const headingTitle = q.kind === "movie" ? "مدیریت فیلم‌های سینمایی" : q.kind === "series" ? "مدیریت سریال‌های تلویزیونی" : "فیلم‌ها و سریال‌ها";
  const headingDesc = q.kind === "movie" ? "فهرست، ویرایش، کیفیت‌ها و انتشار فیلم‌های سینمایی." : q.kind === "series" ? "فهرست، فصل‌ها، قسمت‌ها و وضعیت سریال‌های تلویزیونی." : "نمایش، ویرایش و انتشار محتوا از یک فهرست.";
  root.innerHTML =
    pageHeading(
      headingTitle,
      headingDesc,
      '<a class="primary" href="#add">' + icon("plus") + "افزودن عنوان</a>",
    ) +
    `<div class="tabs admin-content-tabs" style="margin-bottom:16px"><a href="#admin/content" class="${!q.kind ? "active" : ""}">${icon("grid")}همه عناوین</a><a href="#admin/content?kind=movie" class="${q.kind === "movie" ? "active" : ""}">${icon("film")}فیلم‌های سینمایی</a><a href="#admin/content?kind=series" class="${q.kind === "series" ? "active" : ""}">${icon("series")}سریال‌های تلویزیونی</a></div><section class="panel content-panel"><form id="content-filters" class="content-filters"><div class="search-box">${icon("search")}<input name="q" type="search" aria-label="جستجو در محتوا" placeholder="عنوان یا IMDb…" value="${esc(q.q || "")}"></div>${selectField(
      "kind",
      "نوع",
      [
        ["movie", "فیلم"],
        ["series", "سریال"],
        ["episode", "قسمت"],
      ],
      q.kind,
    )}${selectField(
      "status",
      "وضعیت",
      [
        ["published", "منتشرشده"],
        ["draft", "پیش‌نویس"],
        ["incomplete", "لینک ناقص"],
      ],
      q.status,
    )}<button type="submit" class="quiet">اعمال</button><a class="text-link" href="#admin/content">پاک کردن</a></form><div class="desk-toolbar"><span>${fa(c.total)} عنوان</span><div class="view-switch" aria-label="نوع نمایش"><button class="icon-button" data-view="table" aria-label="نمایش جدولی" aria-pressed="true">${icon("table")}</button><button class="icon-button" data-view="grid" aria-label="نمایش کارت‌ها" aria-pressed="false">${icon("grid")}</button></div></div><div class="bulk-toolbar" id="bulk-toolbar" hidden><strong id="bulk-count"></strong><button class="primary compact" data-bulk="publish">انتشار انتخاب‌شده‌ها</button><button class="quiet compact" data-bulk="hide">تبدیل به پیش‌نویس</button><button class="quiet compact text-danger" data-bulk="delete">${icon("trash")}حذف انتخاب‌شده‌ها</button><button class="text-button" id="clear-selection">لغو انتخاب</button></div>${c.items.length ? `<div class="table-wrap" id="content-table"><table class="content-table"><thead><tr><th><input type="checkbox" id="select-all" aria-label="انتخاب همه عنوان‌های این صفحه"></th><th>عنوان</th><th>نوع</th><th>وضعیت</th><th>نسخه‌ها</th><th>آخرین تغییر</th><th>مدیریت</th></tr></thead><tbody>${c.items.map((t) => `<tr><td><input type="checkbox" data-select="${t.id}" aria-label="انتخاب ${esc(titleName(t))}"></td><td><a href="#edit/${t.id}" class="table-title"><div class="mini-poster">${poster(t)}</div><span><strong>${esc(titleName(t))}</strong><small dir="auto">${esc(t.imdb_id || t.title)}</small></span></a></td><td>${t.kind === "series" ? "سریال" : t.kind === "episode" ? "قسمت" : "فیلم"}</td><td>${badge(t.published ? "منتشرشده" : "پیش‌نویس", t.published ? "success" : "neutral")}</td><td>${t.availability?.versions ? `<div class="availability-icons">${t.availability.dubbed ? `<span title="دوبله فارسی">${icon("volume")}</span>` : ""}${t.availability.subtitled ? `<span title="زیرنویس فارسی">${icon("subtitle")}</span>` : ""}${badge(fa(t.availability.versions))}</div>` : badge("لینک ناقص", "warning")}</td><td class="date-cell">${esc(new Date(t.updated_at).toLocaleDateString("fa-IR"))}</td><td><a class="icon-button" href="#edit/${t.id}" aria-label="ویرایش ${esc(titleName(t))}">${icon("edit")}</a><button class="icon-button" data-preview="${t.id}" aria-label="پیش‌نمایش ${esc(titleName(t))}">${icon("eye")}</button><button class="icon-button btn-delete-title text-danger" data-delete-title="${t.id}" data-title-name="${esc(titleName(t))}" aria-label="حذف ${esc(titleName(t))}">${icon("trash")}</button></td></tr>`).join("")}</tbody></table></div><div class="admin-card-grid" id="content-grid" hidden>${c.items.map((t) => `<a href="#edit/${t.id}" class="admin-media-card"><div class="poster">${poster(t)}</div><strong>${esc(titleName(t))}</strong>${badge(t.published ? "منتشرشده" : "پیش‌نویس", t.published ? "success" : "neutral")}</a>`).join("")}</div>` : empty("عنوانی با این شرایط نیست", "فیلترها را تغییر بده یا یک عنوان جدید اضافه کن.", '<a class="primary compact" href="#add">افزودن عنوان</a>')}${pagination(c, "admin/content", q)}</section>`;
  document.querySelector("#content-filters").onsubmit = (e) => {
    e.preventDefault();
    navigate("admin/content", Object.fromEntries(new FormData(e.target)));
  };
  selected.clear();
  const syncSelection = () => {
    const boxes = [...root.querySelectorAll("[data-select]")];
    const all = document.querySelector("#select-all");
    if (all) {
      all.checked = boxes.length > 0 && selected.size === boxes.length;
      all.indeterminate = selected.size > 0 && selected.size < boxes.length;
    }
    document.querySelector("#bulk-toolbar").hidden = !selected.size;
    document.querySelector("#bulk-count").textContent =
      fa(selected.size) + " عنوان انتخاب شده";
  };
  root.querySelectorAll("[data-select]").forEach(
    (b) =>
      (b.onchange = () => {
        b.checked
          ? selected.add(Number(b.dataset.select))
          : selected.delete(Number(b.dataset.select));
        syncSelection();
      }),
  );
  document.querySelector("#select-all")?.addEventListener("change", (e) => {
    root.querySelectorAll("[data-select]").forEach((b) => {
      b.checked = e.target.checked;
      e.target.checked
        ? selected.add(Number(b.dataset.select))
        : selected.delete(Number(b.dataset.select));
    });
    syncSelection();
  });
  document.querySelector("#clear-selection").onclick = () => {
    selected.clear();
    root.querySelectorAll("[data-select]").forEach((b) => (b.checked = false));
    syncSelection();
  };
  root.querySelectorAll("[data-bulk]").forEach(
    (b) =>
      (b.onclick = async () => {
        b.disabled = true;
        if (b.dataset.bulk === "delete") {
          if (!confirm(`آیا از حذف کامل ${fa(selected.size)} عنوان انتخاب‌شده اطمینان دارید؟ تمام قسمت‌ها و لینک‌ها پاک خواهند شد.`)) {
            b.disabled = false;
            return;
          }
          try {
            for (const id of selected) {
              await api("admin/delete-title", { id });
            }
            toast(`${fa(selected.size)} عنوان با موفقیت حذف شدند.`);
            selected.clear();
            render();
          } catch (e) {
            toast(e.message, true);
            b.disabled = false;
          }
          return;
        }
        try {
          await api("admin/bulk-publish", {
            ids: [...selected],
            published: b.dataset.bulk === "publish",
          });
          toast("وضعیت " + fa(selected.size) + " عنوان ذخیره شد.");
          render();
        } catch (e) {
          toast(e.message, true);
          b.disabled = false;
        }
      }),
  );
  root.querySelectorAll("[data-delete-title]").forEach((btn) => {
    btn.onclick = async () => {
      const delId = Number(btn.dataset.deleteTitle);
      const delName = btn.dataset.titleName || "این عنوان";
      if (confirm(`آیا از حذف کامل «${delName}» اطمینان دارید؟ تمام نسخه‌ها، قسمت‌ها و لینک‌های این اثر برای همیشه حذف خواهند شد.`)) {
        btn.disabled = true;
        try {
          const res = await api("admin/delete-title", { id: delId });
          if (res.ok) {
            toast("اثر با موفقیت حذف شد.");
            render();
          }
        } catch (err) {
          toast(err.message || "خطا در حذف اثر", true);
          btn.disabled = false;
        }
      }
    };
  });
  root.querySelectorAll("[data-view]").forEach(
    (b) =>
      (b.onclick = () => {
        const grid = b.dataset.view === "grid";
        document.querySelector("#content-grid").hidden = !grid;
        document.querySelector("#content-table").hidden = grid;
        root
          .querySelectorAll("[data-view]")
          .forEach((el) => el.setAttribute("aria-pressed", String(el === b)));
      }),
  );
  bindPreviewButtons();
}
function bindPreviewButtons() {
  root.querySelectorAll("[data-preview]").forEach(
    (b) =>
      (b.onclick = async () => {
        b.disabled = true;
        try {
          const t = await api("admin/preview", null, { id: b.dataset.preview });
          const area = document.querySelector("#preview-content");
          area.innerHTML =
            hero(t, true) +
            `<div class="preview-readonly">${detailSections(t)}</div>`;
          area.querySelectorAll("[data-scroll]").forEach(
            (a) =>
              (a.onclick = (e) => {
                e.preventDefault();
                area.querySelector("#" + a.dataset.scroll)?.scrollIntoView();
              }),
          );
          area.querySelectorAll("[data-save]").forEach((b) => b.remove());
          bindVersions(area, t);
          area
            .querySelector("#season-picker")
            ?.addEventListener("change", (e) =>
              area
                .querySelectorAll("[data-season]")
                .forEach(
                  (el) => (el.hidden = el.dataset.season !== e.target.value),
                ),
            );
          document.querySelector("#preview-dialog").showModal();
        } catch (e) {
          toast(e.message, true);
        } finally {
          b.disabled = false;
        }
      }),
  );
}
async function settings(gen) {
  const s = await api("admin/status");
  if (gen !== generation) return;
  root.innerHTML =
    pageHeading(
      "تنظیمات سرویس‌ها",
      "اتصال‌ها و دسترسی‌های واردسازی را از اینجا مدیریت کن.",
    ) +
    `<div class="settings-grid"><section class="panel"><div class="section-head"><h2>کلیدها و شناسه همکاری</h2>${icon("shield")}</div><p class="muted">مقادیر ذخیره‌شده نمایش داده نمی‌شوند. کادر خالی، مقدار قبلی را حفظ می‌کند.</p><form id="settings" class="stack"><label>کلید OMDb ${badge(s.configured.omdb ? "تنظیم شده" : "نیاز به تنظیم", s.configured.omdb ? "success" : "warning")}<input name="omdb_key" type="password" autocomplete="new-password" dir="ltr" placeholder="OMDb API key"></label><label>شناسه همکاری Upera ${badge(s.configured.upera_ref ? "تنظیم شده" : "نیاز به تنظیم", s.configured.upera_ref ? "success" : "warning")}<input name="upera_ref" dir="ltr" inputmode="numeric" pattern="[0-9]+" placeholder="ref"></label><label>توکن اختصاصی Upera ${badge(s.configured.upera_token ? "تنظیم شده" : "اختیاری طبق قرارداد")}<input name="upera_token" type="password" autocomplete="new-password" dir="ltr"></label><label>شناسه صاحبان محتوای مسدود<input name="blocked_owners" value="${esc(s.blocked_owners.join(","))}" dir="ltr" placeholder="123,456"><small>شناسه‌ها را با کاما جدا کنید.</small></label><button type="submit" class="primary">ذخیره تنظیمات</button></form></section><aside><section class="panel"><span class="panel-symbol">${icon("cloud")}</span><h2>اطلاعات از کجا می‌آید؟</h2><p>OMDb اطلاعات کامل اثر را فراهم می‌کند. نام و توضیحات فارسی، تصاویر و لینک‌های موجود از Upera دریافت می‌شوند.</p><p class="muted">در صورت نبود کلید یا تغییر پاسخ سرویس، خطا در همان مرحله نمایش داده می‌شود.</p><a href="#add" class="quiet">افزودن با IMDb</a></section><section class="panel"><h2>اعتبار سازنده</h2><strong dir="ltr">Sahand Rezvan</strong><p class="muted">Filmcase Web & Content Studio</p></section></aside></div>`;
  formSubmit(document.querySelector("#settings"), "admin/settings", (fd) => ({
    ...Object.fromEntries(fd),
    blocked_owners: fd
      .get("blocked_owners")
      .split(",")
      .map((x) => x.trim())
      .filter(Boolean),
  }));
}
async function syncPage(gen) {
  root.innerHTML =
    pageHeading(
      "همگام‌سازی Upera",
      "دریافت فهرست محتوا یا به‌روزرسانی عنوان‌های موجود.",
    ) +
    `<div class="settings-grid"><section class="panel"><span class="panel-symbol">${icon("cloud")}</span><h2>دریافت فهرست محتوا</h2><p class="muted">هر بار یک صفحه دریافت می‌شود. برای دریافت یک عنوان مشخص، از افزودن با IMDb استفاده کن.</p><form id="import" class="stack">${selectField(
      "kind",
      "نوع محتوا",
      [
        ["movie", "فیلم"],
        ["series", "سریال"],
      ],
      "movie",
      false,
    )}${selectField(
      "traffic",
      "نوع دسترسی",
      [
        ["1", "رایگان ترافیکی"],
        ["0", "تک‌فروشی"],
      ],
      "1",
      false,
    )}<label>شماره صفحه<input type="number" name="page" value="1" min="1" required></label><button class="primary" type="submit">دریافت یک صفحه</button><p class="form-result" id="page-result" role="status"></p></form></section><section class="panel"><span class="panel-symbol">${icon("refresh")}</span><h2>دریافت تغییرات اخیر</h2><p class="muted">عنوان‌ها و قسمت‌های تازه یا به‌روزشده را از Upera دریافت کن.</p><form id="changes" class="stack">${selectField(
      "traffic",
      "نوع دسترسی",
      [
        ["1", "رایگان ترافیکی"],
        ["0", "تک‌فروشی"],
      ],
      "1",
      false,
    )}<label>بازه زمانی، ساعت<input type="number" name="hours" min="1" max="168" value="24" required></label><button class="primary" type="submit">همگام‌سازی تغییرات</button><p class="form-result" id="changes-result" role="status"></p></form><a href="#admin/logs" class="text-link">مشاهده گزارش عملیات</a></section></div>`;
  formSubmit(
    document.querySelector("#import"),
    "admin/import-page",
    (fd) => ({
      kind: fd.get("kind") || "movie",
      page: Number(fd.get("page")),
      traffic: Number(fd.get("traffic")),
    }),
    (r) => {
      const el = document.querySelector("#page-result");
      if (el)
        el.textContent = `${fa(r.imported)} عنوان دریافت شد. صفحه ${fa(r.page)} از ${fa(r.last_page)}.${r.errors.length ? " " + fa(r.errors.length) + " مورد نیازمند بررسی در گزارش‌ها است." : ""}`;
      document.querySelector("#import button").disabled = false;
    },
  );
  formSubmit(
    document.querySelector("#changes"),
    "admin/changes",
    (fd) => ({
      traffic: Number(fd.get("traffic")),
      hours: Number(fd.get("hours")),
    }),
    (r) => {
      const el = document.querySelector("#changes-result");
      if (el) el.textContent = fa(r.updated) + " عنوان/قسمت به‌روز شد.";
      document.querySelector("#changes button").disabled = false;
    },
  );
}
async function logsPage(gen) {
  const query = Object.fromEntries(routeInfo().query);
  const data = await api("admin/logs", null, query);
  if (gen !== generation) return;
  const filter = query.status || "";
  root.innerHTML =
    pageHeading(
      "گزارش همگام‌سازی",
      "نتیجه دریافت داده‌ها و لینک‌ها؛ هر گزارش را برای دیدن جزئیات باز کن.",
    ) +
    `<div class="tabs log-tabs"><a href="#admin/logs" class="${!filter ? "active" : ""}">همه</a><a href="#admin/logs?status=success" class="${filter === "success" ? "active" : ""}">موفق</a><a href="#admin/logs?status=error" class="${filter === "error" ? "active" : ""}">ناموفق</a><a href="#admin/logs?status=running" class="${filter === "running" ? "active" : ""}">در حال اجرا</a></div><section class="panel">${logList(data.items)}${pagination(data, "admin/logs", query)}</section>`;
}
async function healthPage(gen) {
  const report=await api('admin/health');if(gen!==generation)return;
  root.innerHTML=pageHeading('سلامت هاست','وضعیت محیط نصب و اتصال‌های فیلم کیس.')+`<div class="settings-grid"><section class="panel"><div class="section-head"><h2>آمادگی محیط</h2>${badge(report.ok?'آماده':'نیازمند بررسی',report.ok?'success':'warning')}</div><div class="health-checks">${report.checks.map(c=>`<div class="health-row"><span class="health-state ${c.ok?'success':'warning'}">${icon(c.ok?'check':'alert')}</span><div><strong>${esc(c.label)}</strong>${c.help?`<small>${esc(c.help)}</small>`:''}</div>${badge(c.ok?'برقرار':'بررسی شود',c.ok?'success':'warning')}</div>`).join('')}</div><p class="help">آخرین بررسی: ${esc(new Date(report.checked_at).toLocaleString('fa-IR'))}</p><button id="recheck-health" class="quiet">${icon('refresh')}بررسی دوباره</button></section><section class="panel"><h2>اتصال سرویس‌های محتوا</h2>${report.services.map(s=>`<div class="service-row"><strong>${esc(s.label)}</strong>${badge(s.configured?'تنظیم شده':'نیاز به تنظیم',s.configured?'success':'warning')}</div>`).join('')}<p class="help">وضعیت تنظیم‌شده یعنی مقدار اتصال ذخیره شده است. صحت دریافت داده در فرم افزودن با IMDb بررسی می‌شود.</p><a href="#admin/settings" class="primary">تنظیم سرویس‌ها</a></section></div>`;
  document.querySelector('#recheck-health').onclick=render;
}
function editorPreview(t) {
  return `<div class="live-preview-card"><div class="poster">${poster(t, true)}</div><div><span class="eyebrow">پیش‌نمایش کارت فیلم</span><h3>${esc(titleName(t))}</h3><p dir="auto">${esc(t.title)}</p><div class="meta"><span>${esc(t.year)}</span>${t.rating ? `<span>${icon("star")}${esc(t.rating)}</span>` : ""}${t.trailer ? `<span class="badge success" style="margin-right:auto">${icon("play")}دارای تیزر</span>` : ""}</div></div></div><div class="live-page-preview">${safeUrl(t.backdrop) ? `<img src="${url(t.backdrop)}" alt="">` : ""}<div><span>پیش‌نمایش صفحه</span><h3>${esc(titleName(t))}</h3><p>${esc(t.plot_fa || t.plot || "")}</p></div></div>`;
}
function qualityMatrix(t) {
  const qualities = ["480", "720", "1080", "HQ_1080", "BLURAY"];
  return `<div class="media-matrix">${[
    ["dubbed", "دوبله فارسی", "volume"],
    ["subtitled", "زیرنویس فارسی", "subtitle"],
  ]
    .map(
      ([key, label, name]) =>
        `<section class="language-panel"><h3>${icon(name)}${label} ${badge(fa(t.groups[key].length))}</h3><div class="table-wrap"><table class="quality-table"><thead><tr><th>کیفیت</th><th>حجم / وضعیت</th><th>عملیات</th></tr></thead><tbody>${qualities
          .map((q) => {
            const versions = t.groups[key].filter((m) => m.quality === q);
            return versions.length
              ? versions
                  .map(
                    (m) =>
                      `<tr><td><b dir="ltr">${esc(q)}</b></td><td>${esc(m.size_label || "")}<small>${m.access_mode === "paid" ? "لینک خرید" : m.stream_url && m.download_url ? "پخش و دانلود" : m.stream_url ? "فقط پخش" : "فقط دانلود"}</small></td><td><div class="actions">${m.access_mode === "paid" ? badge("خریدی", "warning") : badge("رایگان", "success")}<button type="button" class="icon-button danger-button" data-delete="${m.id}" aria-label="حذف نسخه ${esc(q)} ${label}">${icon("trash")}</button></div></td></tr>`,
                  )
                  .join("")
              : `<tr class="missing-quality"><td dir="ltr">${q}</td><td>موجود نیست</td><td><button class="icon-button" data-add-quality="${key}:${q}" aria-label="افزودن ${label} ${q}">${icon("plus")}</button></td></tr>`;
          })
          .join("")}</tbody></table></div></section>`,
    )
    .join("")}</div>`;
}
async function edit(id, gen) {
  const t = await api("admin/title", null, { id });
  if (gen !== generation) return;
  if (t.id !== id) {
    location.hash = "edit/" + t.id;
    return;
  }
  root.innerHTML =
    `<div class="breadcrumbs"><a href="#admin/content">محتوا</a>${icon("chevron")}<span>ویرایش عنوان</span></div>` +
    pageHeading(
      titleName(t),
      `${t.imdb_id || "IMDb ثبت نشده"} · ${t.kind === "series" ? "سریال" : t.kind === "episode" ? "قسمت سریال" : "فیلم"}`,
      `<div class="actions">${t.kind === "series" ? `<a class="quiet" href="#edit/${id}?pane=links">افزودن منابع سریال</a>` : ""}<button class="quiet" data-preview="${id}">${icon("eye")}پیش‌نمایش کامل</button><button class="primary" id="publish">${icon(t.published ? "edit" : "check")}${t.published ? "تبدیل به پیش‌نویس" : "انتشار در وب"}</button></div>`,
    ) +
    `<div class="edit-status">${badge(t.published ? "منتشرشده" : "پیش‌نویس", t.published ? "success" : "neutral")}<span id="save-state" role="status">همه تغییرات ذخیره شده‌اند.</span><button class="quiet compact mobile-live-preview" id="live-preview-mobile" type="button">پیش‌نمایش تغییرات</button>${t.published ? `<a class="text-link" href="#title/${id}">دیدن در وب‌سایت</a>` : ""}</div><div class="tabs editor-tabs" role="tablist" aria-label="بخش‌های ویرایش">${[
      ["information", "اطلاعات اثر", "film"],
      ["links", "کیفیت‌ها و لینک‌ها", "link"],
      ["sources", "منابع و همگام‌سازی", "refresh"],
    ]
      .map(
        ([key, label, name], i) =>
          `<button type="button" data-edit-tab="${key}" id="edit-tab-${key}" role="tab" aria-controls="edit-pane-${key}" aria-selected="${i === 0}" tabindex="${i === 0 ? 0 : -1}">${icon(name)}${label}</button>`,
      )
      .join(
        "",
      )}</div><section data-edit-pane="information" id="edit-pane-information" role="tabpanel" aria-labelledby="edit-tab-information"><div class="editor-layout"><section class="panel"><div class="section-head"><h2>اطلاعات نمایش در وب</h2>${icon("edit")}</div><form id="title-fields" class="form-grid">${[
      ["title_fa", "عنوان فارسی"],
      ["title", "عنوان اصلی (انگلیسی)"],
      ["year", "سال انتشار / تولید"],
      ["genre", "ژانرها (با کاما)"],
      ["rating", "امتیاز (IMDb)"],
      ["runtime", "مدت زمان"],
      ["rated", "رده سنی"],
    ]
      .map(
        ([key, label]) =>
          `<label>${label}<input name="${key}" value="${esc(t[key])}" ${key === "title" ? "required" : ""}></label>`,
      )
      .join(
        "",
      )}<div class="covers-preview-bar wide"><div class="cover-preview-box"><small>پیش‌نمایش کاور عمودی (پوستر)</small><div class="preview-img-wrap poster-aspect" id="poster-thumb-wrap">${safeUrl(t.poster) ? `<img src="${url(t.poster)}" alt="کاور عمودی" id="poster-thumb">` : `<span class="muted" id="poster-thumb-empty">فاقد کاور</span>`}</div></div><div class="cover-preview-box flex-grow"><small>پیش‌نمایش کاور افقی (پس‌زمینه / هیرو وب‌سایت)</small><div class="preview-img-wrap backdrop-aspect" id="backdrop-thumb-wrap">${safeUrl(t.backdrop) ? `<img src="${url(t.backdrop)}" alt="کاور افقی" id="backdrop-thumb">` : `<span class="muted" id="backdrop-thumb-empty">فاقد کاور</span>`}</div></div></div><label class="wide"><div class="field-label-row"><span>نشانی کاور اصلی عمودی (پوستر)</span><label class="btn-upload-file quiet compact" role="button" tabindex="0">${icon("cloud")}<span>بارگذاری از گوشی یا PC</span><input type="file" accept="image/*" class="hidden-file-input" data-upload-target="poster"></label></div><input name="poster" value="${esc(t.poster || "")}" type="text" dir="ltr" placeholder="https://... یا نشانی تصویر آپلود شده"></label><label class="wide"><div class="field-label-row"><span>نشانی کاور افقی هیرو (پس‌زمینه وب‌سایت)</span><label class="btn-upload-file quiet compact" role="button" tabindex="0">${icon("cloud")}<span>بارگذاری از گوشی یا PC</span><input type="file" accept="image/*" class="hidden-file-input" data-upload-target="backdrop"></label></div><input name="backdrop" value="${esc(t.backdrop || "")}" type="text" dir="ltr" placeholder="https://... یا نشانی تصویر آپلود شده"></label><label class="wide"><div class="field-label-row"><span>نشانی تیزر یا تریلر (لینک مستقیم MP4، آپارات، نماشا یا یوتیوب)</span><div style="display:flex;gap:6px;align-items:center;flex-wrap:wrap;"><label class="btn-upload-file quiet compact" role="button" tabindex="0">${icon("cloud")}<span>بارگذاری ویدیو از گوشی / PC</span><input type="file" accept="video/mp4,video/webm,video/*" class="hidden-file-input" data-upload-target="trailer"></label><button type="button" class="btn-test-trailer quiet compact" id="btn-test-trailer" ${t.trailer ? "" : "disabled"}>${icon("play")}تست و پخش تیزر</button></div></div><input name="trailer" value="${esc(t.trailer || "")}" type="text" dir="ltr" placeholder="https://... یا نشانی ویدیوی آپلود شده"><small class="muted">با وارد کردن لینک ویدیو یا آپلود مستقیم از گوشی/کامپیوتر، دکمه «تماشای تیزر و تریلر» در صفحه فیلم/سریال و نشانگر آن روی کاور فعال می‌شود.</small></label><label class="wide">خلاصه فارسی<textarea name="plot_fa" dir="rtl">${esc(t.plot_fa)}</textarea></label><label class="wide">خلاصه اصلی<textarea name="plot">${esc(t.plot)}</textarea></label><div class="sticky-save wide"><span>اصلاحات شما در دریافت خودکار بعدی حفظ می‌شوند.</span><button type="submit" class="primary">${icon("check")}ذخیره تغییرات</button><button type="button" class="quiet text-danger btn-delete-title" data-delete-title="${id}" data-title-name="${esc(titleName(t))}">${icon("trash")}حذف کامل این اثر</button></div></form></section><aside class="preview-aside"><div class="panel live-preview"><div class="section-head"><h2>پیش‌نمایش زنده</h2>${badge("بدون انتشار")}</div><div id="live-preview">${editorPreview(t)}</div><p class="help">تغییرات فرم، پیش از ذخیره اینجا دیده می‌شوند.</p><button class="quiet mobile-preview-button" data-preview="${id}">پیش‌نمایش ذخیره‌شده</button></div></aside></div><section class="panel"><details class="full-details"><summary>تمام اطلاعات دریافت‌شده از OMDb ${icon("down")}</summary>${Object.keys(t.omdb).length ? metadata(t.omdb) : '<p class="muted">اطلاعات OMDb هنوز دریافت نشده است.</p>'}</details></section></section><section data-edit-pane="links" id="edit-pane-links" role="tabpanel" aria-labelledby="edit-tab-links" hidden><section class="panel"><div class="section-head"><div><h2>کیفیت‌ها و نسخه‌ها</h2><p class="muted">هر زبان و کیفیت، لینک و وضعیت مستقل دارد.</p></div></div>${qualityMatrix(t)}</section><section class="panel" id="media-form-panel"><h2>افزودن نسخه</h2><form id="media" class="form-grid"><label class="wide">کد نسخه یا لینک حاوی کد<input name="code" required dir="ltr" placeholder="3086132-11-HQ_1080"><small id="media-destination">با واردکردن کد، بخش دوبله یا زیرنویس تشخیص داده می‌شود.</small></label><label>منبع<select name="source_id"><option value="manual">ثبت توسط مدیر</option>${t.sources.map((s) => `<option value="${esc(s.provider_id)}">${esc(s.provider_id)}</option>`).join("")}</select></label><label>نوع دسترسی<select name="access_mode"><option value="free">رایگان</option><option value="paid">خرید تک‌عنوان با لینک</option></select></label><label data-media-free>لینک پخش<input name="stream_url" type="url" dir="ltr" placeholder="https://…"></label><label data-media-free>لینک دانلود<input name="download_url" type="url" dir="ltr" placeholder="https://…"></label><label data-media-paid hidden>لینک خرید<input name="purchase_url" type="url" dir="ltr" placeholder="https://…"></label><label>حجم فایل<input name="size_label" dir="ltr" placeholder="1.2 GB"></label><div class="wide"><button type="submit" class="primary">${icon("plus")}ثبت نسخه</button></div></form></section></section><section data-edit-pane="sources" id="edit-pane-sources" role="tabpanel" aria-labelledby="edit-tab-sources" hidden><div class="settings-grid"><section class="panel"><h2>اطلاعات خودکار</h2>${t.imdb_id ? `<a class="primary" href="#add/${esc(t.imdb_id)}">${icon("refresh")}دریافت مجدد اطلاعات و لینک‌ها</a>` : ""}<form id="imdb" class="stack"><label>شناسه IMDb<input name="imdb_id" value="${esc(t.imdb_id)}" pattern="tt[0-9]{7,10}" required dir="ltr"></label><button class="quiet" type="submit">ثبت شناسه</button></form><button class="quiet" id="enrich">تکمیل همه فیلدها از OMDb</button></section><section class="panel"><h2>اتصال مستقیم با شناسه Upera</h2><form id="upera-direct-form" class="stack"><label>شناسه یا UUID اثر در Upera<input name="upera_id" dir="ltr" placeholder="f03fba60-e7fc-11f1-87c7-616eb8d882eb یا شناسه عددی" required></label><button class="primary" type="submit">${icon("cloud")}اتصال منبع Upera و دریافت لینک‌ها</button></form></section><section class="panel"><h2>منابع Upera متصل</h2>${t.sources.length ? t.sources.map((s) => `<div class="source-item"><div class="source-heading">${badge(Number(s.traffic) === 1 ? "رایگان ترافیکی" : "تک‌فروشی", Number(s.traffic) === 1 ? "success" : "warning")}<small>صاحب محتوا: ${esc(s.owner || "ثبت نشده")}</small></div><code>${esc(s.provider_id)}</code><div class="actions">${t.kind !== "episode" ? `<button class="quiet compact" data-detail="${esc(s.provider_id)}">دریافت جزئیات ${t.kind === "series" ? "و قسمت‌ها" : ""}</button>` : ""}${t.kind !== "series" && Number(s.traffic) === 1 ? `<button class="quiet compact" data-links="${esc(s.provider_id)}">دریافت لینک‌ها</button>` : ""}</div></div>`).join("") : '<p class="muted">هنوز منبع Upera متصل نشده است.</p>'}</section></div><section class="panel"><details><summary>داده خام سرویس‌ها</summary><pre class="raw">${esc(JSON.stringify(t.raw, null, 2))}</pre></details></section></section>`;
  const tabs = [...root.querySelectorAll("[data-edit-tab]")];
  const activate = (button) => {
    tabs.forEach((b) => {
      const chosen = b === button;
      b.setAttribute("aria-selected", String(chosen));
      b.tabIndex = chosen ? 0 : -1;
      root.querySelector("[data-edit-pane=" + b.dataset.editTab + "]").hidden =
        !chosen;
    });
  };
  tabs.forEach((b, i) => {
    b.onclick = () => activate(b);
    b.onkeydown = (e) => {
      if (["ArrowLeft", "ArrowRight"].includes(e.key)) {
        e.preventDefault();
        const target = tabs[(i + 1) % tabs.length];
        activate(target);
        target.focus();
      }
    };
  });
  if (routeInfo().query.get("pane") === "links") activate(tabs.find(b => b.dataset.editTab === "links"));
  if (routeInfo().query.get("pane") === "sources") activate(tabs.find(b => b.dataset.editTab === "sources"));
  if (t.kind === "series") {
    const sheetHost = document.createElement("section");
    root.querySelector("#edit-pane-links").prepend(sheetHost);
    await seriesExcel(gen, t, sheetHost);
    const seasonsHost = document.createElement("section");
    root.querySelector("#edit-pane-links").prepend(seasonsHost);
    seasonManager(seasonsHost, t.episodes, esc, fa);
  }
  root.querySelector("#edit-pane-information").insertAdjacentHTML("beforeend",omdbSections(t));
  const form = document.querySelector("#title-fields");
  const posterInput = form.querySelector('input[name="poster"]');
  const backdropInput = form.querySelector('input[name="backdrop"]');
  const trailerInput = form.querySelector('input[name="trailer"]');
  const btnTestTrailer = form.querySelector("#btn-test-trailer");
  const posterWrap = form.querySelector("#poster-thumb-wrap");
  const backdropWrap = form.querySelector("#backdrop-thumb-wrap");

  const syncThumbnails = () => {
    const pUrl = posterInput ? posterInput.value.trim() : "";
    const bUrl = backdropInput ? backdropInput.value.trim() : "";
    const tUrl = trailerInput ? trailerInput.value.trim() : "";

    if (posterWrap) {
      if (safeUrl(pUrl)) {
        posterWrap.innerHTML = `<img src="${url(pUrl)}" alt="کاور عمودی" id="poster-thumb">`;
      } else {
        posterWrap.innerHTML = `<span class="muted" id="poster-thumb-empty">فاقد کاور</span>`;
      }
    }
    if (backdropWrap) {
      if (safeUrl(bUrl)) {
        backdropWrap.innerHTML = `<img src="${url(bUrl)}" alt="کاور افقی" id="backdrop-thumb">`;
      } else {
        backdropWrap.innerHTML = `<span class="muted" id="backdrop-thumb-empty">فاقد کاور</span>`;
      }
    }
    if (btnTestTrailer) {
      btnTestTrailer.disabled = !tUrl;
    }
  };

  if (btnTestTrailer && trailerInput) {
    btnTestTrailer.onclick = () => {
      const u = trailerInput.value.trim();
      if (u) {
        openTrailer(u);
      } else {
        toast("ابتدا یک لینک برای تیزر وارد کنید.", true);
      }
    };
  }

  form.querySelectorAll(".hidden-file-input").forEach((fileInput) => {
    fileInput.onchange = async () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      const targetName = fileInput.dataset.uploadTarget;
      const targetInput = form.querySelector(`input[name="${targetName}"]`);
      toast("در حال بارگذاری فایل از دستگاه...");
      try {
        const fd = new FormData();
        fd.append("file", file);
        const res = await api("admin/upload", fd);
        if (res.ok && res.url) {
          if (targetInput) {
            targetInput.value = res.url;
            targetInput.dispatchEvent(new Event("input", { bubbles: true }));
          }
          toast("فایل با موفقیت بارگذاری شد.");
        }
      } catch (err) {
        toast(err.message || "خطا در بارگذاری فایل", true);
      } finally {
        fileInput.value = "";
      }
    };
  });

  const setupDrop = (el, targetName) => {
    if (!el) return;
    el.title = "می‌توانید تصویر را بکشید و اینجا رها کنید.";
    el.addEventListener("dragover", (e) => { e.preventDefault(); el.classList.add("drag-over"); });
    el.addEventListener("dragleave", () => el.classList.remove("drag-over"));
    el.addEventListener("drop", async (e) => {
      e.preventDefault();
      el.classList.remove("drag-over");
      const file = e.dataTransfer?.files?.[0];
      if (!file) return;
      toast("در حال بارگذاری تصویر رها شده...");
      try {
        const fd = new FormData();
        fd.append("file", file);
        const res = await api("admin/upload", fd);
        if (res.ok && res.url) {
          const targetInput = form.querySelector(`input[name="${targetName}"]`);
          if (targetInput) {
            targetInput.value = res.url;
            targetInput.dispatchEvent(new Event("input", { bubbles: true }));
          }
          toast("تصویر با موفقیت بارگذاری و جایگزین شد.");
        }
      } catch (err) {
        toast(err.message || "خطا در بارگذاری", true);
      }
    });
  };
  setupDrop(posterWrap, "poster");
  setupDrop(backdropWrap, "backdrop");

  form.addEventListener("input", () => {
    syncThumbnails();
    const preview = { ...t, ...Object.fromEntries(new FormData(form)) };
    document.querySelector("#live-preview").innerHTML = editorPreview(preview);
    document.querySelector("#save-state").textContent = "تغییرات ذخیره‌نشده";
    document.querySelector("#save-state").classList.add("unsaved");
  });
  document.querySelector("#live-preview-mobile").onclick = () => {
    const preview = { ...t, ...Object.fromEntries(new FormData(form)) };
    const area = document.querySelector("#preview-content");
    area.innerHTML = hero(preview, true) + detailSections(preview);
    area.querySelectorAll("[data-save]").forEach((el) => el.remove());
    area.querySelectorAll("[data-scroll]").forEach(
      (a) =>
        (a.onclick = (e) => {
          e.preventDefault();
          area.querySelector("#" + a.dataset.scroll)?.scrollIntoView();
        }),
    );
    bindVersions(area, preview);
    area
      .querySelector("#season-picker")
      ?.addEventListener("change", (e) =>
        area
          .querySelectorAll("[data-season]")
          .forEach((el) => (el.hidden = el.dataset.season !== e.target.value)),
      );
    document.querySelector("#preview-dialog").showModal();
  };
  formSubmit(form, "admin/update-title", (fd) => ({
    id,
    ...Object.fromEntries(fd),
  }));
  formSubmit(document.querySelector("#imdb"), "admin/imdb", (fd) => ({
    id,
    imdb_id: fd.get("imdb_id"),
  }));
  formSubmit(document.querySelector("#media"), "admin/media", (fd) => ({
    title_id: id,
    ...Object.fromEntries(fd),
  }));
  root.querySelectorAll('#media input[name="stream_url"],#media input[name="download_url"]').forEach(input=>input.addEventListener("input",()=>{
    const parsed=parseFilmcaseLink(input.value);
    const code=root.querySelector('#media input[name="code"]');
    if(parsed){code.value=parsed.code;code.dispatchEvent(new Event("input",{bubbles:true}));}
  }));
  const action = (el, route, data) => {
    el.onclick = async () => {
      el.disabled = true;
      try {
        await api(route, data);
        facetCache = null;
        toast("اطلاعات ذخیره شد.");
        render();
      } catch (e) {
        toast(e.message, true);
        el.disabled = false;
      }
    };
  };
  action(document.querySelector("#enrich"), "admin/enrich", { id });
  action(document.querySelector("#publish"), "admin/publish", {
    id,
    published: !t.published,
  });
  root.querySelectorAll("[data-detail]").forEach((b) =>
    action(b, "admin/import-detail", {
      kind: t.kind,
      provider_id: b.dataset.detail,
    }),
  );
  root
    .querySelectorAll("[data-links]")
    .forEach((b) =>
      action(b, "admin/links", { kind: t.kind, provider_id: b.dataset.links }),
    );
  root.querySelectorAll("[data-delete]").forEach(
    (b) =>
      (b.onclick = async () => {
        if (!confirm("این نسخه از لینک‌های اثر حذف شود؟")) return;
        b.disabled = true;
        try {
          await api("admin/delete-media", { id: Number(b.dataset.delete) });
          toast("نسخه حذف شد.");
          await render();
          root.querySelector("[data-edit-tab=links]")?.click();
        } catch (e) {
          toast(e.message, true);
          b.disabled = false;
        }
      }),
  );
  root.querySelectorAll("[data-add-quality]").forEach(
    (b) =>
      (b.onclick = () => {
        const [language, quality] = b.dataset.addQuality.split(":");
        const input = document.querySelector("#media input[name=code]");
        input.placeholder = `شناسه-${language === "dubbed" ? "0" : "11"}-${quality}`;
        document.querySelector("#media-form-panel").scrollIntoView();
        input.focus();
        toast(
          "کد نسخه " +
            quality +
            " " +
            (language === "dubbed" ? "دوبله" : "زیرنویس") +
            " را وارد کن.",
        );
      }),
  );
  const access = document.querySelector("#media select[name=access_mode]");
  access.onchange = () => {
    const paid = access.value === "paid";
    root.querySelectorAll("[data-media-free]").forEach((el) => {
      el.hidden = paid;
      el.querySelector("input").disabled = paid;
    });
    root.querySelector("[data-media-paid]").hidden = !paid;
    root.querySelector("input[name=purchase_url]").required = paid;
  };
  document.querySelector("#media input[name=code]").oninput = (e) => {
    const match = e.target.value.match(
      /(?:^|\/)(\d+)-(0|11)-(480|720|1080|HQ_1080|BLURAY)(?:\.|\?|$)/i,
    );
    document.querySelector("#media-destination").textContent = match
      ? `این نسخه در بخش ${match[2] === "0" ? "دوبله فارسی" : "زیرنویس فارسی"} با کیفیت ${match[3].toUpperCase()} ثبت می‌شود.`
      : "فرمت: شناسه، کد زبان و کیفیت؛ برای نمونه 3086132-11-720";
  };
  const uperaForm = root.querySelector("#upera-direct-form");
  if (uperaForm) {
    uperaForm.onsubmit = async (e) => {
      e.preventDefault();
      const uid = uperaForm.querySelector("input[name=upera_id]").value.trim();
      if (!uid) return;
      const btn = uperaForm.querySelector("button");
      btn.disabled = true;
      btn.textContent = "در حال دریافت و اتصال…";
      try {
        await api("admin/import-upera", { upera_id: uid, title_id: id, kind: t.kind });
        toast("منبع Upera با موفقیت متصل شد و لینک‌ها ذخیره شدند.");
        await render();
        root.querySelector("[data-edit-tab=sources]")?.click();
      } catch (err) {
        toast(err.message || "خطا در اتصال منبع", true);
        btn.disabled = false;
        btn.textContent = "اتصال منبع Upera و دریافت لینک‌ها";
      }
    };
  }
  root.querySelectorAll("[data-delete-title]").forEach((btn) => {
    btn.onclick = async () => {
      const delId = Number(btn.dataset.deleteTitle);
      const delName = btn.dataset.titleName || "این اثر";
      if (confirm(`آیا از حذف کامل «${delName}» اطمینان دارید؟ تمام نسخه‌ها، قسمت‌ها و لینک‌های این اثر پاک خواهند شد.`)) {
        btn.disabled = true;
        try {
          const res = await api("admin/delete-title", { id: delId });
          if (res.ok) {
            toast("اثر با موفقیت حذف شد.");
            navigate("admin/content");
          }
        } catch (err) {
          toast(err.message || "خطا در حذف اثر", true);
          btn.disabled = false;
        }
      }
    };
  });
  bindPreviewButtons();
}
async function addImdb(gen) {
  const status = await api("admin/status");
  if (gen !== generation) return;
  const initial = routeInfo().path.split("/")[1] || "";
  root.innerHTML =
    pageHeading(
      "افزودن فیلم و سریال",
      "یک شناسه؛ اطلاعات کامل و نسخه‌های مرتب.",
    ) +
    `<ol class="import-stepper" aria-label="مراحل دریافت">${[
      ["OMDb", "اطلاعات اثر"],
      ["Upera", "تطبیق محتوا"],
      ["نسخه‌ها", "کیفیت‌ها و لینک‌ها"],
      ["نمایش وب", "آماده انتشار"],
    ]
      .map(
        ([name, label], i) =>
          `<li data-phase="${i}" class="${i === 0 ? "current" : ""}"><span class="step-symbol">${i === 0 ? icon("film") : i === 1 ? icon("cloud") : i === 2 ? icon("layers") : icon("eye")}</span><div><strong>${name}</strong><small>${label}</small></div><span class="phase-status">${i === 0 ? "منتظر شناسه" : ""}</span></li>`,
      )
      .join(
        "",
      )}</ol><div class="import-layout"><section class="panel imdb-card"><span class="imdb-mark">IMDb / Upera</span><h2>از کدام داستان شروع کنیم؟</h2><p class="muted">شناسه IMDb (مانند tt33043892) یا شناسه / UUID اثر در Upera را وارد کنید.</p><form id="add-imdb" class="stack"><label>شناسه اثر (IMDb یا Upera)<input id="imdb-input" name="imdb_id" dir="ltr" placeholder="tt33043892 یا f03fba60-e7fc-11f1-87c7-616eb8d882eb" value="${esc(initial)}" autocomplete="off" required></label><label class="check-label"><input name="publish" type="checkbox" checked>نمایش در وب پس از دریافت اطلاعات</label><button type="submit" class="primary">${icon("cloud")}دریافت اطلاعات و لینک‌ها</button></form>${!status.configured.omdb ? '<div class="notice tone-warning">ابتدا کلید OMDb را در <a href="#admin/settings">تنظیمات سرویس‌ها</a> وارد کن.</div>' : ""}${!status.configured.upera_ref ? '<p class="help">برای دریافت لینک‌های اختصاصی، شناسه همکاری Upera را در تنظیمات وارد کن.</p>' : ""}<p class="help">با واردکردن شناسه کامل، دریافت خودکار آغاز می‌شود.</p></section><section class="panel import-monitor"><div class="section-head"><h2>وضعیت دریافت</h2><span id="import-percent">۰٪</span></div><p id="import-step" role="status">منتظر شناسه اثر…</p><progress id="import-progress" max="100" value="0"></progress><div id="import-log" class="import-log" role="log" aria-live="polite"><p class="muted">نتیجه هر مرحله اینجا نمایش داده می‌شود.</p></div></section></div><section id="import-preview"></section>`;
  const form = document.querySelector("#add-imdb"),
    input = document.querySelector("#imdb-input");
  root.querySelector(".import-stepper").insertAdjacentHTML("beforebegin",'<nav class="studio-flow" aria-label="مسیر افزودن اثر">'+[["add-imdb","دریافت اطلاعات"],["import-preview","بررسی مشخصات"],["import-sources","افزودن منابع"],["import-preview","پیش‌نمایش و انتشار"]].map(([id,label],i)=>'<a href="#'+id+'" data-flow="'+id+'"><span>'+fa(i+1)+'</span>'+label+'</a>').join("")+'</nav>');
  root.querySelectorAll("[data-flow]").forEach(link=>link.onclick=event=>{
    event.preventDefault();const area=document.getElementById(link.dataset.flow);
    if(area&&area.textContent.trim())area.scrollIntoView({behavior:"smooth"});else toast("ابتدا اطلاعات اثر را دریافت کن.");
  });
  input.addEventListener("input", () => {
    clearTimeout(autoImportTimer);
    if (/^tt\d{7,10}$/.test(input.value.trim()) || /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i.test(input.value.trim()))
      autoImportTimer = setTimeout(() => {
        if (form.isConnected && !importBusy) form.requestSubmit();
      }, 1200);
  });
  form.onsubmit = async (e) => {
    e.preventDefault();
    if (importBusy) return;
    clearTimeout(autoImportTimer);
    const rawInput = input.value.trim();
    const uperaUuidMatch = rawInput.match(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i);
    const isUperaNumeric = /^\d{5,9}$/.test(rawInput);
    const uperaId = uperaUuidMatch ? uperaUuidMatch[0] : (isUperaNumeric ? rawInput : null);
    if (uperaId) {
      importBusy = true;
      document.querySelector("#import-sources")?.remove();
      root.querySelector(".retry-import")?.remove();
      const publish = new FormData(form).get("publish") === "on";
      [...form.elements].forEach((el) => (el.disabled = true));
      const log = document.querySelector("#import-log"),
        step = document.querySelector("#import-step"),
        progress = document.querySelector("#import-progress");
      log.replaceChildren();
      try {
        step.textContent = "در حال ارتباط با سرور Upera و دریافت کیفیت‌ها…";
        progress.value = 35;
        document.querySelector("#import-percent").textContent = "۳۵٪";
        const res = await api("admin/import-upera", { upera_id: uperaId, publish });
        progress.value = 100;
        document.querySelector("#import-percent").textContent = "۱۰۰٪";
        const titleObj = res.title || {};
        const p = document.createElement("p");
        p.className = "import-line";
        p.innerHTML = `<span>${icon("check")}</span><span>عنوان «${esc(titleObj.title_fa || titleObj.title || uperaId)}» و تمام لینک‌های کیفیت آن از Upera با موفقیت دریافت و ذخیره شدند.</span>`;
        log.append(p);
        step.textContent = "دریافت از Upera کامل شد.";
        document.querySelector("#import-preview").innerHTML = `<section class="panel import-result">${editorPreview(titleObj)}<div class="actions" style="margin-top:16px"><a class="primary" href="#title/${res.id}">${icon("eye")}مشاهده در سایت</a><a class="quiet" href="#edit/${res.id}">${icon("edit")}ویرایش اثر و کیفیت‌ها</a></div></section>`;
        return;
      } catch (err) {
        const p = document.createElement("p");
        p.className = "import-line error";
        p.innerHTML = `<span>${icon("alert")}</span><span>${esc(err.message || "خطا در دریافت از Upera")}</span>`;
        log.append(p);
        step.textContent = "خطا در دریافت از Upera";
        [...form.elements].forEach((el) => (el.disabled = false));
        importBusy = false;
        return;
      }
    }
    const imdbMatch = rawInput.match(/tt\d{7,10}/i);
    const imdb = imdbMatch ? imdbMatch[0].toLowerCase() : rawInput;
    if (!/^tt\d{7,10}$/.test(imdb)) {
      toast("لطفاً شناسه معتبر IMDb (مانند tt33043892) یا شناسه Upera را وارد کنید.", true);
      return;
    }
    importBusy = true;
    document.querySelector("#import-sources")?.remove();
    root.querySelector(".retry-import")?.remove();
    const publish = new FormData(form).get("publish") === "on";
    [...form.elements].forEach((el) => (el.disabled = true));
    const log = document.querySelector("#import-log"),
      step = document.querySelector("#import-step"),
      progress = document.querySelector("#import-progress");
    log.replaceChildren();
    const failures = [];
    const retryTasks = new Map();
    const failedPhases = new Set();
    let activePhase = 0;
    const current = () => gen === generation && form.isConnected;
    const report = (text, bad = false, phaseIndex = activePhase) => {
      if (bad) {
        failedPhases.add(phaseIndex);
        const el = root.querySelector(`[data-phase="${phaseIndex}"]`);
        el?.classList.add("has-warning");
      }
      const p = document.createElement("p");
      p.className = bad ? "import-line error" : "import-line";
      const symbol = document.createElement("span");
      symbol.innerHTML = icon(bad ? "alert" : "check");
      const message = document.createElement("span");
      message.textContent = text;
      p.append(symbol, message);
      log.append(p);
      log.scrollTop = log.scrollHeight;
    };
    const phase = (index) => {
      activePhase = index;
      root.querySelectorAll("[data-phase]").forEach((el, i) => {
        el.classList.toggle("current", i === index);
        el.classList.toggle("done", i < index);
        el.querySelector(".phase-status").textContent = failedPhases.has(i)
          ? "نیازمند بررسی"
          : i < index
            ? "دریافت شد"
            : i === index
              ? "در حال دریافت"
              : "";
        if (i === index) el.setAttribute("aria-current", "step");
        else el.removeAttribute("aria-current");
      });
    };
    const task = async (label, route, payload, percent, index) => {
      if (!current())
        throw Error("دریافت متوقف شد؛ اطلاعات دریافت‌شده ذخیره شده‌اند.");
      step.textContent = label;
      progress.value = percent;
      document.querySelector("#import-percent").textContent = fa(percent) + "٪";
      phase(index);
      try { return await api(route, payload); }
      catch(error) {
        if(route !== "admin/resolve-imdb")retryTasks.set(route+JSON.stringify(payload),{label,route,payload,index});
        throw error;
      }
    };
    let id;
    try {
      const resolved = await task(
        "دریافت اطلاعات کامل اثر از OMDb…",
        "admin/resolve-imdb",
        { imdb_id: imdb },
        5,
        0,
      );
      id = resolved.id;
      if (!current()) return;
      report("اطلاعات اثر ذخیره شد: " + (resolved.title.title_fa || resolved.title.title));
      
      document.querySelector("#import-preview").innerHTML =
        `<section class="panel import-result">${editorPreview(resolved.title)}<p class="muted">در حال تطبیق خودکار با سرورهای Upera و دریافت لینک‌های کیفیت…</p></section>`;
      for (const traffic of [1, 0]) {
        try {
          const matched = await task(
            traffic === 1
              ? "جستجوی محتوای رایگان Upera…"
              : "جستجوی محتوای تک‌فروشی Upera…",
            "admin/discover-imdb",
            { id, traffic },
            traffic === 1 ? 15 : 25,
            1,
          );
          if (!current()) return;
          report(
            `${fa(matched.matched)} نتیجه متناظر ${traffic === 1 ? "رایگان" : "فروشی"} دریافت شد.`,
          );
          for (const w of matched.warnings) {
            report(w.message, true);
            failures.push(w.message);
          }
        } catch (error) {
          if (!current()) throw error;
          failures.push(error.message);
          report(error.message, true);
        }
      }
      let plan = await api("admin/import-plan", null, { id });
      if (!current()) return;
      if (!plan.tasks.length) {
        const warning = "محتوای متناظر یا لینک آماده‌ای در Upera یافت نشد.";
        failures.push(warning);
        report(warning, true);
      }
      for (const t of plan.tasks.filter((t) => t.action === "detail")) {
        try {
          await task(
            t.label,
            "admin/import-detail",
            { kind: t.kind, provider_id: t.provider_id },
            35,
            1,
          );
          if (!current()) return;
          report("جزئیات Upera و قسمت‌های موجود ذخیره شدند.");
        } catch (error) {
          if (!current()) throw error;
          failures.push(error.message);
          report(error.message, true);
        }
      }
      plan = await api("admin/import-plan", null, { id });
      if (!current()) return;
      const remaining = plan.tasks.filter((t) => t.action !== "detail");
      if (
        !status.configured.upera_ref &&
        remaining.some((t) => t.action === "links")
      ) {
        failures.push("لینک‌ها منتظر شناسه همکاری Upera هستند.");
        report("لینک‌ها منتظر شناسه همکاری Upera هستند.", true, 2);
      }
      for (let i = 0; i < remaining.length; i++) {
        const t = remaining[i];
        if (t.action === "links" && !status.configured.upera_ref) continue;
        try {
          const result = await task(
            t.label,
            t.action === "links" ? "admin/links" : "admin/enrich",
            t.action === "links"
              ? { kind: t.kind, provider_id: t.provider_id }
              : { id: t.id },
            40 + Math.round((50 * (i + 1)) / Math.max(1, remaining.length)),
            2,
          );
          if (!current()) return;
          report(
            t.label +
              " ذخیره شد" +
              (result.saved ? ` (${fa(result.saved)} لینک)` : "") +
              ".",
          );
        } catch (error) {
          if (!current()) throw error;
          failures.push(error.message);
          report(t.label + ": " + error.message, true);
        }
      }
      if (publish)
        await task(
          "هماهنگ‌سازی نمایش وب…",
          "admin/publish",
          { id, published: true },
          95,
          3,
        );
      const t = await api("admin/title", null, { id });
      if (!current()) return;
      facetCache = null;
      progress.value = 100;
      document.querySelector("#import-percent").textContent = "۱۰۰٪";
      step.textContent = failures.length
        ? "اطلاعات ذخیره شد؛ موارد نیازمند بررسی در گزارش دریافت مشخص‌اند."
        : "اطلاعات و تمام لینک‌ها دریافت و با موفقیت ذخیره شدند.";
      root.querySelectorAll("[data-phase]").forEach((el) => {
        el.classList.remove("current");
        el.classList.add("done");
        el.querySelector(".phase-status").textContent =
          el.dataset.phase === "3"
            ? publish
              ? "نمایش در وب"
              : "پیش‌نویس"
            : "پایان مرحله";
      });
      for (const index of failedPhases) {
        const el = root.querySelector(`[data-phase="${index}"]`);
        el.classList.add("has-warning");
        el.querySelector(".phase-status").textContent = "نیازمند بررسی";
      }
      const links = t.availability?.versions ?? [...t.groups.dubbed, ...t.groups.subtitled].length;
      
      const allQualities = Array.from(new Set([...t.groups.dubbed, ...t.groups.subtitled].map(m => m.quality))).filter(Boolean);
      const hasDub = t.groups.dubbed.length > 0;
      const hasSub = t.groups.subtitled.length > 0;

      document.querySelector("#import-preview").innerHTML =
        `<section class="import-result-hero">
          ${t.backdrop ? `<img class="result-backdrop" src="${url(t.backdrop)}" alt="">` : ""}
          <div class="import-result-content">
            <img class="import-result-poster" src="${url(t.poster || 'assets/icon.svg')}" alt="${esc(titleName(t))}">
            <div class="import-result-meta">
              <div class="section-head" style="margin:0">
                <h2>${esc(titleName(t))}</h2>
                ${badge(t.kind === "series" ? "سریال" : "فیلم")}
              </div>
              <p dir="ltr" style="margin:0;color:var(--muted);font-weight:600">${esc(t.title)} (${esc(t.year)})</p>
              <div class="import-result-pills">
                ${t.rating ? `<span class="import-result-pill rating">${icon("star")} ${esc(t.rating)}</span>` : ""}
                ${t.runtime ? `<span class="import-result-pill">${icon("clock")} ${esc(t.runtime)}</span>` : ""}
                ${t.rated ? `<span class="import-result-pill">${esc(t.rated)}</span>` : ""}
                ${hasDub ? `<span class="import-result-pill" style="color:var(--accent);border-color:rgba(242,181,68,0.4)">دوبله فارسی اختصاصی</span>` : ""}
                ${hasSub ? `<span class="import-result-pill">زیرنویس هماهنگ</span>` : ""}
                ${allQualities.map(q => `<span class="import-result-pill quality">${esc(q)}</span>`).join("")}
              </div>
              <p class="import-result-plot">${esc(t.plot_fa || t.plot || "خلاصه داستانی برای این اثر ثبت نشده است.")}</p>
              ${t.omdb?.Director ? `<p style="font-size:0.83rem;margin:0;color:var(--muted)"><strong>کارگردان:</strong> ${esc(t.omdb.Director)}</p>` : ""}
              ${t.omdb?.Actors ? `<p style="font-size:0.83rem;margin:0;color:var(--muted)"><strong>بازیگران:</strong> ${esc(t.omdb.Actors)}</p>` : ""}
              <div class="notice tone-success" style="margin:8px 0;padding:10px 16px;border-radius:12px;font-size:0.85rem">
                ✓ اثر با ${fa(links)} نسخه کیفیت و ${fa(t.episodes.length)} قسمت با موفقیت در سیستم ذخیره و منتشر شد.
              </div>
              <div class="import-result-actions">
                ${t.published ? `<a href="#title/${t.id}" class="primary">${icon("eye")} تماشا در وب‌سایت</a>` : `<button class="primary" id="finish-publish">انتشار اثر در وب</button>`}
                <a href="#edit/${t.id}" class="quiet">${icon("edit")} بازکردن فرم مدیریت کامل</a>
                <button class="quiet" data-preview="${t.id}">${icon("film")} پیش‌نمایش خصوصی</button>
              </div>
              <details style="margin-top:16px"><summary style="cursor:pointer;color:var(--accent);font-size:0.84rem">مشاهده تمامی اطلاعات و فراداده‌های OMDb</summary>${metadata(t.omdb)}</details>
              <details style="margin-top:8px"><summary style="cursor:pointer;color:var(--muted);font-size:0.84rem">مدیریت پیشرفته منابع و فایل‌های دریافتی</summary><div id="import-sources" style="margin-top:12px"></div></details>
            </div>
          </div>
        </section>`;

      let sourcesHost = document.querySelector("#import-sources");
      if (sourcesHost) {
        if (t.kind === "series") await seriesExcel(gen, t, sourcesHost);
        else movieSources(t, sourcesHost);
      }

      bindPreviewButtons();
      const publishButton=root.querySelector("#finish-publish");
      if(publishButton)publishButton.onclick=async()=>{
        publishButton.disabled=true;
        try{await api("admin/publish",{id:t.id,published:true});publishButton.textContent="منتشر شد";toast("اثر در وب منتشر شد.");}
        catch(error){toast(error.message,true);publishButton.disabled=false;}
      };
    } catch (error) {
      if (current()) {
        report(error.message, true);
        step.textContent = "دریافت کامل نشد؛ می‌توانی دوباره امتحان کنی.";
        if (id) report("شناسه داخلی ذخیره‌شده: " + id);
      }
    } finally {
      importBusy = false;
      if(current() && retryTasks.size) {
        const retry=document.createElement("button");retry.className="quiet retry-import";retry.textContent="تلاش مجدد فقط برای درخواست‌های ناموفق";log.after(retry);
        retry.onclick=async()=>{
          retry.disabled=true;[...form.elements].forEach(el=>el.disabled=true);importBusy=true;
          try {
            for(const [key,failed] of [...retryTasks]) {
              if(!current())return;
              try{await api(failed.route,failed.payload);retryTasks.delete(key);report(failed.label+" با موفقیت انجام شد.",false,failed.index);}
              catch(error){report(error.message,true,failed.index);}
            }
            retry.textContent=retryTasks.size?"تلاش مجدد برای "+fa(retryTasks.size)+" درخواست ناموفق":"درخواست‌های ناموفق انجام شدند";
          } finally {importBusy=false;retry.disabled=!retryTasks.size;if(form.isConnected)[...form.elements].forEach(el=>el.disabled=false);}
        };
      }
      if (form.isConnected)
        [...form.elements].forEach((el) => (el.disabled = false));
    }
  };
}
function movieSources(t, host) {
  host.innerHTML = '<section class="panel stack"><h2>افزودن منابع فیلم: ' + esc(titleName(t)) + '</h2><p>اطلاعات اثر دریافت شده؛ کیفیت، زبان و لینک نسخه را ثبت کن.</p><form class="form-grid"><label>کیفیت<select name="quality">' + ["480","720","1080","HQ_1080","BLURAY"].map(q => '<option>' + q + '</option>').join("") + '</select></label><label>نوع نسخه<select name="language"><option value="11">زیرنویس فارسی</option><option value="0">دوبله فارسی</option></select></label><label>لینک پخش و دانلود<input name="link" type="url" required placeholder="https://…" dir="ltr"></label><label>حجم فایل<input name="size_label" dir="ltr"></label><button class="primary">ثبت منبع فیلم</button></form><p role="status"></p><a class="text-link" href="#edit/' + t.id + '?pane=links">مدیریت همه نسخه‌ها و لینک خرید</a></section>';
  const form = host.querySelector("form"), message = host.querySelector('[role="status"]');
  form.querySelector('[name="link"]').addEventListener("input",event=>{
    const parsed=parseFilmcaseLink(event.target.value);
    if(parsed){
      form.querySelector('[name="quality"]').value=parsed.quality;
      form.querySelector('[name="language"]').value=parsed.language==="subtitled"?"11":"0";
      message.textContent=parsed.quality+" · "+(parsed.language==="subtitled"?"زیرنویس فارسی":"دوبله فارسی");
    }else message.textContent="لینک باید از filmcase.upera.tv و دارای کد شناسه-11/0-کیفیت باشد.";
  });
  if(t.kind==="movie"){
    host.insertAdjacentHTML("afterbegin",sourceChoices(t));form.dataset.sourceArea="manual";
    host.querySelector("[data-source-jump=manual]").onclick=()=>form.scrollIntoView({behavior:"smooth"});
  }
  if (t.kind === "series") {
    host.querySelector("h2").textContent = "ثبت دستی قسمت و منبع";
    form.insertAdjacentHTML("afterbegin", '<label>فصل<input name="season" type="number" min="0" max="9999" required></label><label>قسمت<input name="episode" type="number" min="1" max="9999" required></label><label>عنوان قسمت<input name="title" required maxlength="500"></label><label><input type="checkbox" name="published">انتشار قسمت جدید</label>');
  }
  form.onsubmit = async (event) => {
    event.preventDefault(); const data = Object.fromEntries(new FormData(form)), button = form.querySelector("button"); button.disabled = true;
    try {
      const payload={title_id:t.id,code:"0-" + data.language + "-" + data.quality,source_id:"manual",access_mode:"free",stream_url:data.link,download_url:data.link,size_label:data.size_label};
      if(t.kind === "series") await api("admin/manual-episode", {...payload,series_id:t.id,season:data.season,episode:data.episode,title:data.title,quality:data.quality,language:data.language==="0"?"dubbed":"subtitled",published:data.published==="on"});
      else await api("admin/media",payload);
      message.textContent = "منبع ذخیره شد؛ می‌توانی نسخه بعدی را اضافه کنی.";
    } catch(error) { message.textContent = error.message; }
    finally { button.disabled = false; }
  };
}
function sourceChoices(t) {
  return '<nav class="source-choices" aria-label="روش افزودن منابع"><a href="#edit/'+t.id+'?pane=sources">'+icon("cloud")+'دریافت از Upera</a>'+(t.kind==="series"?'<button type="button" data-source-jump="sheet">'+icon("table")+'بارگذاری اکسل</button>':'')+'<button type="button" data-source-jump="manual">'+icon("plus")+'ثبت دستی</button></nav>';
}
async function seriesExcel(gen, target = null, host = root) {
  const seriesId = target?.id || routeInfo().query.get("series_id") || "";
  if (!seriesId) {
    host.innerHTML = pageHeading("افزودن منابع سریال", "ابتدا اطلاعات سریال را دریافت کن یا سریال موجود را باز کن.") + '<div class="actions"><a class="primary" href="#add">دریافت اطلاعات فیلم و سریال</a><a class="quiet" href="#admin/content?kind=series">انتخاب سریال موجود</a></div>';
    return;
  }
  if (!target) {
    target = await api("admin/title", null, {id:seriesId});
    if (gen !== generation) return;
  }
  if (target.kind !== "series") { movieSources(target,host); return; }
  host.innerHTML = pageHeading("افزودن منابع سریال: " + titleName(target), "فایل XLSX یا CSV؛ هر ردیف یک کیفیت از یک قسمت.") +
    '<section class="panel stack"><p>منابع این سریال را از فایل اکسل اضافه کن.</p><a class="text-link" href="assets/series-template.csv" download>دانلود قالب CSV قابل باز کردن با Excel</a><p dir="ltr">Episode, Title, Link, Size</p><p>Episode مانند S1E1 یعنی فصل ۱ قسمت ۱. Title توضیح کیفیت است؛ زبان و کیفیت نهایی از کد Link خوانده می‌شوند: 11 زیرنویس، 0 دوبله فارسی. Link برای پخش و دانلود و Size برای حجم فایل استفاده می‌شود. لینک‌ها باید HTTPS و از دامنه دقیق filmcase.upera.tv باشند. فصل صفر برای ویژه‌ها مجاز است. فقط برگه اول خوانده می‌شود؛ فرمول پذیرفته نیست.</p><form id="excel-form" class="stack"><input name="series_id" type="hidden" value="' + esc(seriesId) + '"><label>فایل اکسل (حداکثر ۵ مگابایت و ۱۰۰۰ ردیف)<input name="file" type="file" accept=".xlsx,.csv" required></label><label><input name="published" type="checkbox" value="1"> انتشار قسمت‌های جدید پس از ورود</label><p>قسمت‌های موجود حفظ می‌شوند؛ نسخه اکسل با همان فصل، قسمت، زبان و کیفیت به‌روزرسانی می‌شود. انتشار سریال والد از صفحه ویرایش انجام می‌شود.</p><button class="primary">بارگذاری قسمت‌ها</button></form><div id="excel-result" aria-live="polite"></div></section>';
  const form = host.querySelector("#excel-form"), result = host.querySelector("#excel-result");
  const identity = form.querySelector('[name="series_id"]');
  identity.type = "hidden";
  host.querySelector(".panel > p").textContent = "منابع برای همین سریال ثبت می‌شوند: " + titleName(target);
  form.closest(".panel").dataset.sourceArea="sheet";
  host.insertAdjacentHTML("afterbegin",sourceChoices(target));
  const manual = document.createElement("details");manual.className="panel";manual.dataset.sourceArea="manual";manual.innerHTML="<summary>ثبت دستی قسمت و لینک</summary><div></div>";host.append(manual);
  movieSources(target,manual.querySelector("div"));
  host.querySelectorAll("[data-source-jump]").forEach(button=>button.onclick=()=>{
    const area=host.querySelector('[data-source-area="'+button.dataset.sourceJump+'"]');
    if(area.tagName==="DETAILS")area.open=true;area.scrollIntoView({behavior:"smooth"});
  });
  async function upload(data) {
    const response = await fetch("series-excel.php", {method:"POST", credentials:"same-origin", headers:{"X-CSRF-Token":session.csrf}, body:data});
    let value; try { value = await response.json(); } catch { throw Error("پاسخ سرور معتبر نیست؛ محدودیت آپلود PHP را بررسی کنید."); }
    if (!response.ok) throw Error(value.error || "عملیات انجام نشد.");
    return value;
  }
  form.onchange = () => { result.replaceChildren(); };
  form.onsubmit = async (event) => {
    event.preventDefault();
    const button = form.querySelector("button"); button.disabled = true; result.textContent = "در حال بررسی و بارگذاری فایل…";
    try {
      const body=new FormData(form);body.set("action","import");
      const data = await upload(body); if (gen !== generation) return;
      if(data.errors?.length){
        result.innerHTML='<div class="upload-status upload-error"><strong>فایل ذخیره نشد؛ '+fa(data.errors.length)+' ردیف نیازمند اصلاح است.</strong><ul>'+data.errors.map(error=>'<li>ردیف '+fa(error.row)+' — '+esc(error.error)+'</li>').join("")+'</ul></div>';
      }else{
        result.innerHTML='<div class="upload-status upload-success">'+icon("check")+'<div><strong>'+fa(data.saved)+' نسخه بارگذاری شد</strong><p>فصل‌ها، قسمت‌ها و لینک‌ها برای همین سریال ذخیره شدند.</p><a class="text-link" href="#edit/'+target.id+'?pane=links">مدیریت قسمت‌های سریال</a></div></div>';
        facetCache=null;
      }
    } catch(error) { result.textContent = error.message; }
    finally { button.disabled = false; }
  };
}
async function render() {
  document.querySelector("#quality-dialog")?.close();
  railObserver?.disconnect();
  const gen = ++generation,
    { path } = routeInfo();
  const adminPath =
    path === "admin" ||
    path.startsWith("admin/") ||
    path === "add" ||
    path.startsWith("add/") ||
    path.startsWith("edit/");
  document.body.classList.toggle("is-admin", adminPath && session.admin);
  document.body.dataset.page=path.split("/")[0];
  document.querySelector("#admin-chrome").replaceChildren();
  applyTheme(adminPath && session.admin);
  document.querySelectorAll("[data-nav]").forEach((a) => {
    const active = a.dataset.nav === path;
    a.classList.toggle("active", active);
    if (active) a.setAttribute("aria-current", "page");
    else a.removeAttribute("aria-current");
  });
  root.innerHTML =
    '<div class="loading" role="status"><span class="loader"></span><span>در حال دریافت اطلاعات…</span></div>';
  try {
    if (adminPath && !session.admin) {
      await login(gen);
      return;
    }
    if (adminPath) adminShell(path);
    if (path.startsWith("title/"))
      await detail(Number(path.split("/")[1]), gen);
    else if (path.startsWith("person/"))
      await person(decodeURIComponent(path.slice("person/".length)), gen);
    else if (path.startsWith("edit/"))
      await edit(Number(path.split("/")[1]), gen);
    else if (path === "add" || path.startsWith("add/")) await addImdb(gen);
    else if (path === "admin") await dashboard(gen);
    else if (path === "admin/content") await contentDesk(gen);
    else if (path === "admin/settings") await settings(gen);
    else if (path === "admin/import") await syncPage(gen);
    else if (path === "admin/excel") await seriesExcel(gen);
    else if (path === "admin/logs") await logsPage(gen);
    else if (path === "admin/health") await healthPage(gen);
    else if (path === "saved"||path==="library") await libraryView(gen);
    else if (path === "settings") await publicSettings();
    else if (path === "boxoffice") await boxOfficeView(gen);
    else if (path === "calendar") await calendarView(gen);
    else if (path === "news") await newsView(gen);
    else if (["movies", "series", "search"].includes(path))
      await catalog(path, gen);
    else await home(gen);
    if(gen===generation)enhanceRails();
  } catch (error) {
    if (gen === generation) {
      root.innerHTML = empty(
        "دریافت اطلاعات انجام نشد",
        error.message,
        '<button id="retry" class="primary">تلاش دوباره</button>',
      );
      document.querySelector("#retry").onclick = render;
    }
  }
}
document.querySelector("#mobile-nav").innerHTML = [
  ["home", "home", "خانه"],
  ["movies", "film", "فیلم‌ها"],
  ["series", "series", "سریال‌ها"],
  ["search", "search", "جستجو"],
  ["library", "bookmark", "کتابخانه"],
]
  .map(
    ([to, name, label]) =>
      `<a href="#${to}" data-nav="${to}">${icon(name)}<span>${label}</span></a>`,
  )
  .join("");
document.querySelector("#header-search").innerHTML = icon("search");
document.querySelector("#public-settings").innerHTML = icon("settings");
document.querySelector("#global-search button").innerHTML=icon("search");
document.querySelector("#global-search").onsubmit=event=>{event.preventDefault();navigate("search",{q:new FormData(event.target).get("q")});};
let globalSearchDebounce;
const globalSearchInput = document.querySelector("#global-search input");
if (globalSearchInput) {
  globalSearchInput.addEventListener("input", () => {
    clearTimeout(globalSearchDebounce);
    const val = globalSearchInput.value.trim();
    if (val.length >= 2) {
      globalSearchDebounce = setTimeout(() => {
        navigate("search", { q: val });
      }, 450);
    }
  });
}
document.querySelector("#theme").onclick = toggleTheme;
document.querySelector(".skip-link").onclick = (e) => {
  e.preventDefault();
  root.focus();
  root.scrollIntoView();
};
window.addEventListener("hashchange", () => {
  clearTimeout(autoImportTimer);
  render();
  window.scrollTo(0, 0);
});
const topbarEl = document.querySelector(".topbar");
const backTopBtn = document.createElement("button");
backTopBtn.id = "back-to-top";
backTopBtn.type = "button";
backTopBtn.setAttribute("aria-label", "بازگشت به بالا");
backTopBtn.innerHTML = icon("chevron");
backTopBtn.querySelector("svg")?.setAttribute("style", "transform: rotate(90deg); width: 20px; height: 20px;");
backTopBtn.onclick = () => window.scrollTo({ top: 0, behavior: "smooth" });
document.body.appendChild(backTopBtn);
const syncScrollUi = () => {
  if (topbarEl) topbarEl.classList.toggle("scrolled", window.scrollY > 40);
  backTopBtn.classList.toggle("visible", window.scrollY > 500);
};
window.addEventListener("scroll", syncScrollUi, { passive: true });
syncScrollUi();
try {
  session = await api("session");
} catch (error) {
  toast(error.message, true);
}
render();

