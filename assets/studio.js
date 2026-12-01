// Shared controls for the content studio. No third party browser dependencies.
export function cinemaHero(t, detail, ui) {
  const {esc,icon,poster,fa,titleName,read,safeUrl,badge}=ui;
  const a=t.availability||{}, image=safeUrl(t.backdrop||t.poster);
  const saved=read("filmcase-saved",[]).includes(t.id);
  const genres=detail&&t.genre?String(t.genre).split(",").map(v=>v.trim()).filter(Boolean):[];
  const duration=t.runtime||t.omdb?.Runtime;
  const hasDubbed=Boolean(a.dubbed||(t.groups?.dubbed&&t.groups.dubbed.length>0));
  const hasSubtitled=Boolean(a.subtitled||(t.groups?.subtitled&&t.groups.subtitled.length>0));
  const hasTrailer=Boolean(t.trailer);
  const coverBadges=(hasDubbed?'<span class="badge-cover-dubbed">'+icon("volume")+'دوبله فارسی</span>':'')+
    (hasSubtitled?'<span class="badge-cover-subtitled">'+icon("subtitle")+'زیرنویس فارسی</span>':'');
  const posterHtml=detail?'<div class="detail-poster-wrap">'+poster(t,true)+(coverBadges?'<div class="poster-cover-badges">'+coverBadges+'</div>':'')+'</div>':'';
  const heroContent='<div class="hero-content"><div class="cinema-kicker"><span></span>'+(detail?'فیلم کیس · '+(t.kind==="series"?'سریال':'فیلم'):'تازه در فیلم کیس')+'</div><h1>'+esc(titleName(t))+'</h1>'+(t.title!==titleName(t)?'<div class="original-title" dir="auto">'+esc(t.title)+'</div>':'')+'<div class="meta">'+badge(t.kind==="series"?"سریال":t.kind==="episode"?'فصل '+fa(t.season)+' · قسمت '+fa(t.episode):"فیلم","glass")+'<span>'+esc(t.year)+'</span>'+(duration&&duration!=="N/A"?'<span class="hero-duration">'+esc(duration)+'</span>':'')+(t.rating?'<span class="hero-rating">'+icon("star")+esc(t.rating)+' <small>IMDb</small></span>':'')+'</div>'+(genres.length?'<div class="genre-tags">'+genres.map(g=>'<a href="#search?genre='+encodeURIComponent(g)+'">'+esc(g)+'</a>').join("")+'</div>':'')+'<p>'+esc(t.plot_fa||t.plot||"")+'</p><div class="actions">'+
    (detail?'<a class="primary" href="'+(t.kind==="series"?'#episodes':'#versions')+'" data-scroll="'+(t.kind==="series"?'episodes':'versions')+'">'+icon("play")+(t.kind==="series"?'انتخاب قسمت':'انتخاب کیفیت و تماشا')+'</a>'+(t.trailer?'<button type="button" class="quiet hero-trailer" data-trailer="'+esc(t.trailer)+'">'+icon("play")+'<span>مشاهده تیزر</span></button>':''):'<a class="primary" href="#title/'+t.id+'?watch=1">'+icon("play")+'تماشا</a><a class="quiet" href="#title/'+t.id+'">جزئیات اثر '+icon("chevron")+'</a>')+
    '<button class="hero-save quiet" data-save="'+t.id+'" aria-pressed="'+saved+'">'+icon("bookmark")+'<span>'+(saved?'نشان شده':'نشان کردن')+'</span></button>'+(detail?'<button type="button" class="quiet" data-share="'+t.id+'" aria-label="اشتراک‌گذاری اثر">'+icon("link")+'<span>اشتراک</span></button>':'')+'</div><div class="hero-tags">'+(a.dubbed?'<span>'+icon("volume")+'دوبله فارسی</span>':'')+(a.subtitled?'<span>'+icon("subtitle")+'زیرنویس فارسی</span>':'')+(a.free?'<span>تماشای رایگان</span>':a.paid?'<span>خرید تک‌عنوان</span>':'')+'</div></div>';
  return '<section class="hero cinema-hero '+(detail?'detail-hero':'')+'">'+(image?'<img class="cinema-backdrop" src="'+esc(image)+'" alt="" fetchpriority="high">':'')+
    (detail?'<div class="detail-hero-inner">'+posterHtml+heroContent+'</div>':heroContent)+'</section>';
}
export function referenceDetailHeader(t,ui){
  const {esc,icon,poster,fa,titleName,read,safeUrl,badge}=ui;
  const image=safeUrl(t.backdrop||t.poster),series=t.kind==="series",saved=read("filmcase-saved",[]).includes(t.id);
  const versions=[...(t.groups?.dubbed||[]),...(t.groups?.subtitled||[])],available=series?t.episodes?.length:versions.length;
  const metadata=[t.year,t.runtime||t.omdb?.Runtime,t.omdb?.Country].filter(v=>v&&v!=="N/A").join(" · ");
  const genres=String(t.genre||"").split(",").map(v=>v.trim()).filter(Boolean);
  const hasDubbed=Boolean(t.availability?.dubbed||(t.groups?.dubbed&&t.groups.dubbed.length>0));
  const hasSubtitled=Boolean(t.availability?.subtitled||(t.groups?.subtitled&&t.groups.subtitled.length>0));
  const hasTrailer=Boolean(t.trailer);
  const coverBadges=(hasDubbed?'<span class="badge-cover-dubbed">'+icon("volume")+'دوبله فارسی</span>':'')+
    (hasSubtitled?'<span class="badge-cover-subtitled">'+icon("subtitle")+'زیرنویس فارسی</span>':'');
  return '<section class="reference-detail-header">'+(image?'<img class="reference-backdrop" src="'+esc(image)+'" alt="">':'')+
    '<div class="reference-detail-inner"><div class="reference-detail-poster">'+poster(t,true)+(coverBadges?'<div class="poster-cover-badges">'+coverBadges+'</div>':'')+'</div><div class="reference-detail-content">'+(series?badge("سریال"):'')+'<h1>'+esc(titleName(t))+'</h1><p class="reference-meta" dir="auto">'+esc(metadata)+'</p><div class="reference-score-row">'+(t.rating?'<span class="reference-imdb">IMDb '+esc(t.rating)+'</span>':'')+(series&&t.episodes?.length?'<span class="reference-meta">'+fa(new Set(t.episodes.map(e=>e.season)).size)+' فصل · '+fa(t.episodes.length)+' قسمت</span>':'')+'</div><div class="reference-genres">'+genres.map(g=>'<a href="#search?genre='+encodeURIComponent(g)+'">'+esc(g)+'</a>').join("")+'</div><div class="reference-detail-actions">'+
    (available?'<a class="primary" href="#'+(series?"episodes":"versions")+'" data-scroll="'+(series?"episodes":"versions")+'">'+icon("play")+(series?"انتخاب قسمت":"پخش و انتخاب کیفیت")+'</a>':'<button class="primary" disabled>'+icon("play")+(series?"هنوز قسمتی ثبت نشده":"لینک پخش موجود نیست")+'</button>')+
    '<button class="quiet hero-save" data-save="'+t.id+'" aria-pressed="'+saved+'" aria-label="'+(saved?"حذف از لیست من":"افزودن به لیست من")+'">'+icon("bookmark")+'<span>'+(saved?"نشان شده":"نشان کردن")+'</span></button><button class="quiet" data-share="'+t.id+'" aria-label="اشتراک‌گذاری اثر">'+icon("link")+'</button></div></div></div></section>';
}
export function parseFilmcaseLink(value) {
  try {
    const url=new URL(value);
    if(url.protocol!=="https:"||url.hostname.toLowerCase()!=="filmcase.upera.tv"||url.username||url.password||url.port&&url.port!=="443")return null;
    const match=decodeURIComponent(url.pathname.split("/").pop()).match(/^(\d+)-(11|0)-(480|720|1080|HQ_1080|BLURAY)(?:\.(?:mp4|mkv|m3u8))?$/i);
    return match?{code:match[1]+"-"+match[2]+"-"+match[3].toUpperCase(),language:match[2]==="11"?"subtitled":"dubbed",quality:match[3].toUpperCase()}:null;
  } catch { return null; }
}
export function sheetEditor(host, initial, upload, esc, fa) {
  let data=initial, page=0, dirty=false, busy=false;
  const columns=[["season","فصل"],["episode","قسمت"],["title","نام قسمت"],["language","زبان"],["quality","کیفیت"],["stream_url","پخش"],["download_url","دانلود"],["size_label","حجم"]];
  const options={language:[["dubbed","دوبله"],["subtitled","زیرنویس"]],quality:["480","720","1080","HQ_1080","BLURAY"].map(v=>[v,v])};
  function draw() {
    host.innerHTML='<div class="sheet-summary"><strong>'+fa(data.rows.length)+' نسخه</strong><span>'+fa(data.errors.length)+' خطا</span><span>'+(dirty?"ویرایش‌ها نیازمند بررسی هستند":"نتیجه بررسی فایل")+'</span></div><p>سلول‌ها را همین‌جا اصلاح کن؛ خطای هر ردیف کنار آن نمایش داده می‌شود. همه ردیف‌ها پیش از ذخیره بررسی می‌شوند.</p><div class="table-wrap"><table class="content-table sheet-table"><thead><tr><th>ردیف</th>'+columns.map(([,label])=>'<th>'+label+'</th>').join("")+'<th>خطا</th></tr></thead><tbody>'+data.rows.slice(page*25,page*25+25).map((r,i)=>{
      const index=page*25+i,error=data.errors.find(e=>e.row===r._row);
      return '<tr class="'+(error?"sheet-error":"")+'"><td>'+fa(r._row)+'</td>'+columns.map(([key,label])=>{
        const attrs=' data-cell="'+index+':'+key+'" aria-label="'+label+'، ردیف '+r._row+'"';
        return '<td>'+(options[key]?'<select disabled'+attrs+'><option value="">از کد لینک</option>'+options[key].map(([v,l])=>'<option value="'+v+'" '+(r[key]===v?'selected':'')+'>'+l+'</option>').join("")+'</select>':'<input'+attrs+' value="'+esc(r[key]??'')+'" '+(key.endsWith("_url")?'dir="ltr"':'')+'>')+'</td>';
      }).join("")+'<td class="sheet-message">'+esc(error?.error||"آماده")+'</td></tr>';
    }).join("")+'</tbody></table></div><div class="actions"><button data-page="-1" '+(page===0?'disabled':'')+'>صفحه قبل</button><span>'+fa(page+1)+' / '+fa(Math.ceil(data.rows.length/25))+'</span><button data-page="1" '+((page+1)*25>=data.rows.length?'disabled':'')+'>صفحه بعد</button><button data-review class="quiet">بررسی ویرایش‌ها</button><button data-commit class="primary" '+(dirty||data.errors.length?'disabled':'')+'>تأیید و ذخیره همه نسخه‌ها</button></div><p data-message role="status"></p>';
    host.querySelectorAll("[data-cell]").forEach(el=>el.oninput=()=>{
      const [index,key]=el.dataset.cell.split(":"); data.rows[Number(index)][key]=el.value; dirty=true;
      if(key==="stream_url"||key==="download_url"){
        const parsed=parseFilmcaseLink(el.value);
        if(parsed)for(const field of ["language","quality"]){data.rows[Number(index)][field]=parsed[field];host.querySelector('[data-cell="'+index+':'+field+'"]').value=parsed[field];}
      }
      host.querySelector("[data-commit]").disabled=true;
      host.querySelector("[data-message]").textContent="برای اعمال اصلاحات، بررسی ویرایش‌ها را بزن.";
    });
    host.querySelectorAll("[data-page]").forEach(el=>el.onclick=()=>{if(!busy){page+=Number(el.dataset.page);draw();}});
    host.querySelector("[data-review]").onclick=()=>send("review");
    host.querySelector("[data-commit]").onclick=()=>send("commit");
  }
  async function send(action) {
    if(busy)return;busy=true;host.querySelectorAll("button,input,select").forEach(el=>el.disabled=true);
    try{
      const body=new FormData();body.set("action",action);body.set("token",data.token);
      if(action==="review")body.set("rows",JSON.stringify(data.rows));
      const response=await upload(body);
      if(action==="commit"){host.textContent=fa(response.saved)+" نسخه ذخیره شد.";return;}
      data=response;dirty=false;
    }catch(error){draw();host.querySelector("[data-message]").textContent=error.message;return;}
    finally{busy=false;}
    draw();
  }
  draw();
}

export function seasonManager(host, episodes, esc, fa) {
  const seasons=[...new Set(episodes.map(e=>Number(e.season)))].sort((a,b)=>a-b);
  host.innerHTML='<section class="panel season-manager"><div class="section-head"><h2>مدیریت فصل‌ها و قسمت‌ها</h2><span>'+fa(episodes.length)+' قسمت</span></div>'+(!seasons.length?'<p>هنوز قسمتی ثبت نشده؛ اکسل وارد کن یا منابع را از Upera دریافت کن.</p>':seasons.map((season,i)=>'<details '+(i===0?'open':'')+'><summary>فصل '+fa(season)+' <span>'+fa(episodes.filter(e=>Number(e.season)===season).length)+' قسمت</span></summary><div class="season-rows">'+episodes.filter(e=>Number(e.season)===season).map(e=>'<a class="season-row" href="#edit/'+e.id+'?pane=links"><span>قسمت '+fa(e.episode)+'</span><strong>'+esc(e.title_fa||e.title)+'</strong><span>'+fa(e.availability?.versions||0)+' کیفیت / نسخه</span><span>'+(e.availability?.versions?"منابع ثبت شده":"لینک ناقص")+'</span><small>'+(e.published?"منتشرشده":"پیش‌نویس")+'</small></a>').join("")+'</div></details>').join(""))+'</section>';
}

/** Edit home configuration without copying catalog data into the UI. */
export function homeLayoutEditor(host, initial, save, esc, facets={}) {
  let config=JSON.parse(JSON.stringify(initial)), busy=false, serial=0;
  config.sections ||= []; config.slides ||= [];
  const labels={movie:'فیلم',series:'سریال',episode:'قسمت',dubbed:'دوبله',subtitled:'زیرنویس',free:'رایگان',paid:'خریدنی',latest:'جدیدترین',updated:'آخرین تغییر',rating:'امتیاز IMDb',year:'سال ساخت'};
  const options=(values,current)=>'<option value="">همه</option>'+[...new Set([...values,current].filter(Boolean))].map(v=>'<option value="'+esc(v)+'" '+(v===current?'selected':'')+'>'+esc(labels[v]||v)+'</option>').join('');
  const select=(key,values,current)=>'<label>'+esc(key[1])+'<select data-filter="'+key[0]+'">'+options(values,current||'')+'</select></label>';
  const localDate=value=>{if(!value)return '';const d=new Date(value);return new Date(d.getTime()-d.getTimezoneOffset()*60000).toISOString().slice(0,16);};
  const utcDate=value=>value?new Date(value).toISOString().replace('.000Z','Z'):null;
  const ids=value=>value.split(/[,،\s]+/).filter(Boolean).map(Number);
  function capture(){
    host.querySelectorAll('[data-section]').forEach((el,i)=>{
      const section=config.sections[i];section.title=el.querySelector('[name=title]').value;section.enabled=el.querySelector('[name=enabled]').checked;
      section.limit=Number(el.querySelector('[name=limit]').value);section.title_ids=ids(el.querySelector('[name=title_ids]').value);
      section.filters=Object.fromEntries([...el.querySelectorAll('[data-filter]')].map(input=>[input.dataset.filter,input.value]).filter(([,v])=>v));
    });
    host.querySelectorAll('[data-slide]').forEach((el,i)=>{
      const slide=config.slides[i];slide.title_id=Number(el.querySelector('[name=title_id]').value);slide.enabled=el.querySelector('[name=enabled]').checked;
      for(const field of ['image_mobile','image_web','image_tv'])slide[field]=el.querySelector('[name='+field+']').value.trim();
      for(const field of ['starts_at','ends_at'])slide[field]=utcDate(el.querySelector('[name='+field+']').value);
    });
    config.automatic_slides=host.querySelector('[name=automatic_slides]').checked;
  }
  function move(list,index,delta){const target=index+delta;if(target<0||target>=list.length)return;[list[index],list[target]]=[list[target],list[index]];}
  function draw(){
    host.innerHTML='<form class="stack"><h2>مدیریت صفحه خانه</h2><p>ترتیب، تصویر و ردیف‌های وب، موبایل و تلویزیون از این تنظیمات مشترک دریافت می‌شوند. بخش خالی یا اثر منتشرنشده نمایش داده نمی‌شود.</p><div data-sections>'+config.sections.map((s,i)=>'<fieldset data-section="'+i+'"><legend>'+esc(s.title||'بخش جدید')+'</legend><label>عنوان<input name="title" maxlength="120" required value="'+esc(s.title||'')+'"></label><label>تعداد آثار<input name="limit" type="number" min="1" max="48" required value="'+(s.limit||12)+'"></label><label><input name="enabled" type="checkbox" '+(s.enabled!==false?'checked':'')+'>نمایش بخش</label><div class="settings-grid">'+select(['kind','نوع اثر'],['movie','series','episode'],s.filters?.kind)+select(['genre','ژانر'],facets.genre||[],s.filters?.genre)+select(['country','کشور'],facets.country||[],s.filters?.country)+select(['year','سال'],(facets.year||[]).map(String),s.filters?.year)+select(['language','نسخه'],['dubbed','subtitled'],s.filters?.language)+select(['access','دسترسی'],['free','paid'],s.filters?.access)+select(['sort','ترتیب آثار'],['latest','updated','rating','year'],s.filters?.sort)+'</div><label>انتخاب دستی آثار (شناسه‌ها با کاما؛ خالی یعنی استفاده از فیلترها)<input name="title_ids" dir="ltr" value="'+esc((s.title_ids||[]).join(','))+'"></label><div class="actions"><button type="button" data-action="section-up" data-index="'+i+'" '+(!i?'disabled':'')+'>بالاتر</button><button type="button" data-action="section-down" data-index="'+i+'" '+(i===config.sections.length-1?'disabled':'')+'>پایین‌تر</button><button type="button" data-action="section-delete" data-index="'+i+'">حذف از چیدمان</button></div></fieldset>').join('')+'</div><button type="button" data-action="section-add" '+(config.sections.length>=20?'disabled':'')+'>افزودن بخش</button><h3>اسلایدر</h3><label><input name="automatic_slides" type="checkbox" '+(config.automatic_slides?'checked':'')+'>در نبود اسلایدر فعال، تازه‌ترین آثار نمایش داده شوند</label><div data-slides>'+config.slides.map((s,i)=>'<fieldset data-slide="'+i+'"><legend>اسلایدر '+(i+1)+'</legend><label>شناسه اثر<input name="title_id" type="number" min="1" required value="'+(Number(s.title_id)||'')+'"></label><label><input name="enabled" type="checkbox" '+(s.enabled!==false?'checked':'')+'>فعال</label>'+[['image_mobile','تصویر موبایل'],['image_web','تصویر وب'],['image_tv','تصویر تلویزیون']].map(([key,label])=>'<label>'+label+'<input name="'+key+'" dir="ltr" value="'+esc(s[key]||'')+'" placeholder="https://… یا uploads/…"></label>').join('')+[['starts_at','شروع نمایش'],['ends_at','پایان نمایش']].map(([key,label])=>'<label>'+label+' (زمان محلی)<input name="'+key+'" type="datetime-local" value="'+localDate(s[key])+'"></label>').join('')+'<div class="actions"><button type="button" data-action="slide-up" data-index="'+i+'" '+(!i?'disabled':'')+'>بالاتر</button><button type="button" data-action="slide-down" data-index="'+i+'" '+(i===config.slides.length-1?'disabled':'')+'>پایین‌تر</button><button type="button" data-action="slide-delete" data-index="'+i+'">حذف از چیدمان</button></div></fieldset>').join('')+'</div><button type="button" data-action="slide-add" '+(config.slides.length>=20?'disabled':'')+'>افزودن اسلایدر</button><button type="submit" class="primary">ذخیره چیدمان خانه</button><p data-message role="status"></p></form>';
    host.querySelectorAll('[data-action]').forEach(button=>button.onclick=()=>{
      if(busy)return;capture();const action=button.dataset.action,index=Number(button.dataset.index);
      if(action==='section-add')config.sections.push({id:'section-'+Date.now()+'-'+serial++,title:'بخش جدید',enabled:true,limit:12,filters:{},title_ids:[]});
      else if(action==='slide-add')config.slides.push({title_id:'',enabled:true});
      else if(action==='section-delete')config.sections.splice(index,1);
      else if(action==='slide-delete')config.slides.splice(index,1);
      else if(action.startsWith('section-'))move(config.sections,index,action.endsWith('up')?-1:1);
      else move(config.slides,index,action.endsWith('up')?-1:1);
      draw();
    });
    host.querySelector('form').onsubmit=async event=>{
      event.preventDefault();if(busy)return;capture();busy=true;
      const controls=[...host.querySelectorAll('button,input,select')], disabled=controls.map(el=>el.disabled);
      controls.forEach(el=>el.disabled=true);
      const message=host.querySelector('[data-message]');message.textContent='در حال ذخیره…';
      try{const response=await save(config);if(!response.saved)throw Error('ذخیره انجام نشد.');config=response.layout||config;draw();host.querySelector('[data-message]').textContent='چیدمان خانه ذخیره شد.';}
      catch(error){message.textContent=error.message;}
      finally{busy=false;controls.forEach((el,i)=>el.disabled=disabled[i]);}
    };
  }
  draw();
}
