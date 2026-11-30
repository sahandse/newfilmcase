const M=[["شب‌های سرد","درام","#ff6a00","#3b1200",8.4,"زنی که پس از ده سال به شهر کودکی‌اش برمی‌گردد و با رازی قدیمی روبه‌رو می‌شود."],["ردپای آبی","هیجان","#1e6bff","#06122e",7.9,"تعقیبی نفس‌گیر در بندری که هیچ‌کس در آن اسم واقعی‌اش را نمی‌گوید."],["باغ آینه","عاشقانه","#e0457b","#2a0716",8.1,"دو غریبه، یک باغ قدیمی و نامه‌هایی که هرگز ارسال نشدند."],["پایتخت ۷","کمدی","#ffb703","#3a2600",7.6,"ماجراهای تازه یک خانواده شلوغ در یک ماه پر از اتفاق."],["سیاره تنها","علمی‌تخیلی","#7c3aed","#0f0626",8.7,"آخرین ایستگاه فضایی سیگنالی از زمین می‌گیرد؛ سیگنالی که نباید وجود داشته باشد."],["کوچه رازها","معمایی","#10b981","#02261b",8.0,"کارآگاهی بازنشسته، یک پرونده بسته‌شده و یک کوچه بن‌بست."],["بادبان","ماجرایی","#06b6d4","#032a33",7.8,"سفری دریایی برای یافتن گنجی که شاید فقط افسانه باشد."],["آخرین ایستگاه","درام","#ef4444","#2b0707",8.2,"یک شب، یک قطار و تصمیمی که زندگی چند نفر را عوض می‌کند."]];
const $=s=>document.querySelector(s);
const P=(m,x='')=>`<div class="poster ${x}" style="--a:${m[2]};--b:${m[3]}"><span>${m[0]}</span></div>`;
const card=i=>`<div class="c" data-i="${i}">${P(M[i])}<small>${M[i][1]} • ★ ${M[i][4]}</small></div>`;
const cont=i=>`<div class="c">${P(M[i],'w')}<div class="bar"><b style="width:${30+i*8}%"></b></div><small>${M[i][0]}</small></div>`;
const tp=i=>`<div class="c"><em>${i+1}</em>${P(M[i])}</div>`;
const row=(t,f,n=8,cls='')=>`<h3>${t}</h3><div class="sc ${cls}">${[...Array(n).keys()].map(f).join('')}</div>`;
const rot=a=>a.slice(3).concat(a.slice(0,3));
const hero=(m,btn)=>`<div class="hero" style="--a:${m[2]};--b:${m[3]}"><div><span class="chip">${m[1]} • ★ ${m[4]}</span><h2>${m[0]}</h2><p>${m[5]}</p>${btn}</div></div>`;
const B='<button class="btn">▶ تماشا</button> <button class="btn g">+ لیست من</button>';
/* web */
$('#web').innerHTML=`<div class="nav"><span class="logo">نا<i>رنج</i></span><a class="on">خانه</a><a>فیلم</a><a>سریال</a><a>انیمیشن</a><a>جامعه</a><span class="sp"></span><a>⌕ جستجو</a><a href="/admin" target="_blank" style="color:#ff6a00;font-weight:700;margin-right:12px;text-decoration:none">⚙️ پنل ادمین</a><span class="av"></span></div>${hero(M[0],B)}<div class="body">${row('ادامه تماشا',cont,4,'wide')}<div class="t10">${row('۱۰ تای برتر امروز',tp,8)}</div>${row('تازه‌ها',card)}
<h3>جامعه نارنج</h3><div class="com"><div><b>گفتگوی داغ: پایان «شب‌های سرد»</b>۲٬۴۰۰ نظر امروز؛ شما چه فکر می‌کنید؟</div><div><b>نقد برتر هفته</b>نقدکننده سطح طلایی <span class="badge" style="background:#ffb703">★</span></div><div><b>بج‌های شما</b>تماشاگر <span class="badge" style="background:#cd7f32">۱</span><span class="badge" style="background:#c0c0c0">۲</span><span class="badge" style="background:#ffb703">۳</span></div></div></div>`;
/* phone */
const tabs='<div class="chip" style="background:#ff6a00;color:#fff">همه</div> <div class="chip">فیلم</div> <div class="chip">سریال</div> <div class="chip">انیمیشن</div> <div class="chip">کودک</div>';
const eps=[...Array(5).keys()].map(i=>`<div class="ep">${P(M[(i+2)%8],'w')}<div><b>قسمت ${i+1}</b><br><small>${44+i} دقیقه</small></div></div>`).join('');
$('#phone').innerHTML=`<div class="in" id="home"><div class="hd"><span class="logo">نا<i>رنج</i></span><span style="font-size:20px">⌕</span></div><div style="margin-bottom:6px">${tabs}</div>${hero(M[4],'<button class="btn" id="go">▶ تماشا</button>')}${row('ادامه تماشا',cont,4,'wide')}<div class="t10">${row('۱۰ تای برتر امروز',tp,8)}</div>${row('پیشنهاد برای شما',card)}</div>
<div class="in" id="det" style="display:none"><div style="position:relative">${P(M[4]).replace('poster"','poster" ')}<button class="back" id="bk" style="position:absolute;top:10px;right:10px;z-index:3">›</button></div><h2 style="margin:14px 0 4px;font-weight:900">${M[4][0]}</h2><span class="chip">${M[4][1]} • ★ ${M[4][4]} • ۲ فصل</span><p style="color:var(--m);font-size:12px;line-height:1.9;margin:10px 0">${M[4][5]}</p><button class="btn" style="width:100%;margin-bottom:8px">▶ پخش قسمت ۱</button><div style="display:flex;gap:8px;margin-bottom:6px"><button class="btn g" style="flex:1">+ لیست من</button><button class="btn g" style="flex:1">⬇ دانلود</button></div><h3>قسمت‌ها</h3>${eps}</div>
<div class="btm"><div class="on"><i>⌂</i>خانه</div><div><i>▦</i>دسته‌ها</div><div><i>⌕</i>جستجو</div><div><i>☰</i>جامعه</div><div><i>●</i>پروفایل</div></div>`;
$('#go').onclick=()=>{$('#home').style.display='none';$('#det').style.display='block'};
$('#bk').onclick=()=>{$('#det').style.display='none';$('#home').style.display='block'};
/* tv */
const R=[M,rot(M)],T=['تازه‌ها','پرطرفدار'];let fr=0,fi=0;
$('#tv').innerHTML=`<div class="side"><span class="logo" style="font-size:18px">ن</span><span class="on">⌂</span><span>⌕</span><span>▦</span><span>☰</span><span>●</span></div><div id="th"></div><div class="rows">${R.map((r,k)=>`<h3>${T[k]}</h3><div class="sc">${r.map((m,i)=>`<div class="c" data-r="${k}" data-i="${i}">${P(m)}</div>`).join('')}</div>`).join('')}</div>`;
function tvf(){document.querySelectorAll('#tv .c').forEach(e=>e.classList.toggle('f',+e.dataset.r===fr&&+e.dataset.i===fi));
const m=R[fr][fi];$('#th').innerHTML=hero(m,'<button class="btn">▶ تماشا</button>');}
document.querySelectorAll('#tv .c').forEach(e=>e.onclick=()=>{fr=+e.dataset.r;fi=+e.dataset.i;tvf()});
document.addEventListener('keydown',e=>{if(!$('#s-v').classList.contains('on'))return;
const k=e.key;if(k=='ArrowLeft')fi=Math.min(7,fi+1);else if(k=='ArrowRight')fi=Math.max(0,fi-1);else if(k=='ArrowDown')fr=1;else if(k=='ArrowUp')fr=0;else return;e.preventDefault();tvf()});
tvf();
/* tabs + fit */
function fit(id,w,h){const f=$(id),a=f.firstElementChild,s=Math.min(1,f.clientWidth/w);a.style.transform=`scale(${s})`;a.style.width=w+'px';f.style.height=(h||a.scrollHeight)*s+'px'}
function layout(){fit('#fw',1100);fit('#ft',960,540)}
document.querySelectorAll('.seg button').forEach(b=>b.onclick=()=>{document.querySelectorAll('.seg button').forEach(x=>x.classList.toggle('on',x===b));
['w','p','v'].forEach(t=>$('#s-'+t).classList.toggle('on',t===b.dataset.t));layout()});
window.addEventListener('resize',layout);document.fonts&&document.fonts.ready.then(layout);layout();
