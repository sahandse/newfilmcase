@extends('admin.layout')
@section('content')
<div class="heading">
  <div>
    <span class="eyebrow">مدیریت و بارگذاری محتوا</span>
    <h1>اتاق فرمان فیلم و سریال نارنج</h1>
    <p class="muted">همه فیلم‌ها و سریال‌ها، کاور، تیزر، دوبله/زیرنویس و جدول باکس‌آفیس از این پنل قابل ویرایش و بارگذاری هستند.</p>
  </div>
  <a class="button secondary" href="/site/" target="_blank">مشاهده وب‌سایت</a>
</div>

<div class="stats">
  <article><span>فیلم و سریال</span><strong>{{$titles->count()}}</strong></article>
  <article><span>منتشرشده</span><strong>{{$titles->where('status','published')->count()}}</strong></article>
  <article><span>دارای تیزر</span><strong>{{$titles->whereNotNull('trailer_url')->count()}}</strong></article>
  <article><span>سرویس‌های متصل</span><strong>OMDb + Upera</strong></article>
</div>

<!-- بخش ۱: بارگذاری و افزودن اثر تازه (از گوشی یا کامپیوتر) -->
<section class="panel">
  <h2>بارگذاری و افزودن فیلم / سریال جدید</h2>
  <p class="muted">می‌توانید کاور را از گوشی یا رایانه آپلود کنید یا آدرس اینترنتی آن را وارد نمایید. در صورت ثبت لینک تیزر، تماشای تیزر در سایت فعال می‌شود.</p>
  
  <form method="post" action="/admin/titles" enctype="multipart/form-data" class="form-grid">
    @csrf
    <label>عنوان فارسی اثر
      <input name="title" placeholder="نام فارسی فیلم یا سریال" required>
    </label>
    
    <label>نوع محتوا
      <select name="type">
        <option value="movie">فیلم سینمایی</option>
        <option value="series">سریال</option>
      </select>
    </label>

    <label>ژانر
      <input name="genre" placeholder="اکشن، درام، کمدی...">
    </label>

    <label>سال ساخت
      <input type="number" name="year" placeholder="2026" min="1900" max="2099">
    </label>

    <label>بارگذاری کاور از گوشی یا PC
      <input type="file" name="poster_file" accept="image/*">
    </label>

    <label>یا آدرس اینترنتی کاور
      <input type="url" name="poster_url" placeholder="https://.../poster.jpg" dir="ltr">
    </label>

    <label style="grid-column: 1 / -1">لینک تیزر (ویدیو یا تریلر)
      <input type="url" name="trailer_url" placeholder="https://.../trailer.mp4" dir="ltr">
      <small class="muted">در صورت وجود لینک، دکمه تماشای تیزر روی کاور نمایش داده می‌شود.</small>
    </label>

    <div style="grid-column: 1 / -1; display: flex; gap: 24px; align-items: center; background: rgba(255,255,255,0.03); padding: 12px; border-radius: 8px;">
      <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; color: #10B981; font-weight: bold;">
        <input type="checkbox" name="has_dubbed" value="1">
        <span>دوبله فارسی (نشان سبز)</span>
      </label>

      <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; color: #3B82F6; font-weight: bold;">
        <input type="checkbox" name="has_subtitle" value="1">
        <span>زیرنویس فارسی (نشان آبی)</span>
      </label>
    </div>

    <label style="grid-column: 1 / -1">خلاصه داستان
      <textarea name="synopsis" rows="3" placeholder="خلاصه داستان اثر..."></textarea>
    </label>

    <label>وضعیت انتشار
      <select name="status">
        <option value="published">منتشرشده (نمایش در سایت و اپ)</option>
        <option value="draft">پیش‌نویس (مخفی)</option>
      </select>
    </label>

    <div style="grid-column: 1 / -1">
      <button class="button primary">ذخیره و بارگذاری اثر</button>
    </div>
  </form>
</section>

<!-- بخش ۲: واردسازی هوشمند با شناسه IMDb -->
<section class="panel">
  <h2>واردسازی هوشمند اثر از IMDb (OMDb + Upera)</h2>
  <p class="muted">شناسه IMDb اثر (مثل tt1375666) را وارد کنید تا پوستر اصلی، مشخصات، بازیگران و لینک‌های کیفیت Upera خودکار دریافت شوند.</p>
  <form method="post" action="/admin/import" class="inline">
    @csrf
    <label>شناسه IMDb
      <input name="imdb_id" placeholder="tt1375666" pattern="tt[0-9]{7,10}" dir="ltr" required>
    </label>
    <label>نوع دسترسی
      <select name="traffic">
        <option value="1">رایگان ترافیکی</option>
        <option value="0">خرید تکی</option>
      </select>
    </label>
    <button class="button">دریافت خودکار از هر دو سرویس</button>
  </form>
</section>

<!-- بخش ۳: ویرایش اثر انتخاب‌شده -->
@if($editing)
<section class="panel" style="border: 2px solid #FF6A00;">
  <h2>ویرایش اثر: {{$editing->title}}</h2>
  <form method="post" action="/admin/titles/{{$editing->id}}" enctype="multipart/form-data" class="form-grid">
    @csrf
    <input type="hidden" name="revision" value="{{$editing->revision}}">
    
    <label>عنوان فارسی
      <input name="title" value="{{$editing->title}}" required>
    </label>

    <label>نوع محتوا
      <select name="type">
        <option value="movie" @selected($editing->type==='movie')>فیلم سینمایی</option>
        <option value="series" @selected($editing->type==='series')>سریال</option>
      </select>
    </label>

    <label>ژانر
      <input name="genre" value="{{$editing->genre}}">
    </label>

    <label>سال ساخت
      <input type="number" name="year" value="{{$editing->year}}">
    </label>

    <label>تغییر کاور (بارگذاری فایل از گوشی یا PC)
      <input type="file" name="poster_file" accept="image/*">
    </label>

    <label>یا ویرایش آدرس اینترنتی کاور
      <input type="url" name="poster_url" value="{{$editing->poster_url}}" dir="ltr">
    </label>

    <label style="grid-column: 1 / -1">لینک تیزر (ویدیو یا تریلر)
      <input type="url" name="trailer_url" value="{{$editing->trailer_url}}" placeholder="https://.../trailer.mp4" dir="ltr">
    </label>

    <div style="grid-column: 1 / -1; display: flex; gap: 24px; align-items: center; background: rgba(255,255,255,0.03); padding: 12px; border-radius: 8px;">
      <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; color: #10B981; font-weight: bold;">
        <input type="checkbox" name="has_dubbed" value="1" @checked($editing->has_dubbed)>
        <span>دوبله فارسی (سبز)</span>
      </label>

      <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; color: #3B82F6; font-weight: bold;">
        <input type="checkbox" name="has_subtitle" value="1" @checked($editing->has_subtitle)>
        <span>زیرنویس فارسی (آبی)</span>
      </label>
    </div>

    <label style="grid-column: 1 / -1">خلاصه
      <textarea name="synopsis" rows="4">{{$editing->synopsis}}</textarea>
    </label>

    <label>وضعیت
      <select name="status">
        <option value="published" @selected($editing->status==='published')>منتشرشده</option>
        <option value="draft" @selected($editing->status==='draft')>پیش‌نویس</option>
      </select>
    </label>

    <div style="grid-column: 1 / -1">
      <button class="button primary">ذخیره تغییرات و همگام‌سازی</button>
      <a href="/admin" class="button secondary" style="margin-right: 12px;">انصراف</a>
    </div>
  </form>
</section>
@endif

<!-- بخش ۴: لیست کتابخانه فیلم و سریال -->
<section class="panel" id="titles">
  <h2>کتابخانه فیلم و سریال</h2>
  <div class="table-scroll">
    <table>
      <thead>
        <tr>
          <th>کاور و نام اثر</th>
          <th>نوع</th>
          <th>دوبله / زیرنویس</th>
          <th>تیزر</th>
          <th>وضعیت</th>
          <th>عملیات</th>
        </tr>
      </thead>
      <tbody>
        @forelse($titles as $title)
        <tr>
          <td>
            <div class="title-cell" style="display: flex; align-items: center; gap: 12px;">
              @if($title->poster_url)
                <img src="{{$title->poster_url}}" alt="" style="width: 44px; height: 62px; object-fit: cover; border-radius: 6px;">
              @else
                <div style="width: 44px; height: 62px; background: #26262C; border-radius: 6px; display: grid; place-items: center; font-size: 10px;">بدون کاور</div>
              @endif
              <div>
                <strong>{{$title->title}}</strong>
                @if($title->year)<small class="muted" style="display: block;">{{$title->year}}</small>@endif
              </div>
            </div>
          </td>
          <td>{{$title->type==='series'?'سریال':'فیلم'}}</td>
          <td>
            @if($title->has_dubbed)<span class="chip" style="background: rgba(16,185,129,0.15); color: #10B981; border: 1px solid #10B981;">دوبله</span>@endif
            @if($title->has_subtitle)<span class="chip" style="background: rgba(59,130,246,0.15); color: #3B82F6; border: 1px solid #3B82F6;">زیرنویس</span>@endif
          </td>
          <td>
            @if($title->trailer_url)
              <a href="{{$title->trailer_url}}" target="_blank" class="button secondary" style="padding: 4px 8px; font-size: 11px;">تماشای تیزر</a>
            @else
              <span class="muted" style="font-size: 12px;">ندارد</span>
            @endif
          </td>
          <td>
            <span class="chip">{{$title->status==='published'?'منتشرشده':'پیش‌نویس'}}</span>
          </td>
          <td>
            <a class="button secondary" href="/admin?edit={{$title->id}}">ویرایش</a>
            <form class="delete-form" action="/admin/titles/{{$title->id}}" method="post" style="display: inline;">
              @csrf @method('DELETE')
              <input type="hidden" name="revision" value="{{$title->revision}}">
              <button class="button danger" onclick="return confirm('آیا از حذف این اثر مطمئن هستید؟')">حذف</button>
            </form>
          </td>
        </tr>
        @empty
        <tr>
          <td colspan="6" class="muted" style="text-align: center; padding: 24px;">هنوز اثری وارد نشده است؛ از فرم بالا اولین اثر را بارگذاری کنید.</td>
        </tr>
        @endforelse
      </tbody>
    </table>
  </div>
</section>

<!-- بخش ۵: تحریریه (باکس‌آفیس، تقویم اکران و اخبار) -->
<section class="panel" id="editorial">
  <h2>{{$editEntry?'ویرایش محتوا':'افزودن محتوا به باکس‌آفیس، اکران یا اخبار'}}</h2>
  <form action="/admin/editorial" method="post" class="form-grid">
    @csrf
    @if($editEntry)
      <input type="hidden" name="id" value="{{$editEntry->id}}">
      <input type="hidden" name="revision" value="{{$editEntry->revision}}">
    @endif
    <label>بخش
      <select name="kind">
        @foreach(['boxoffice'=>'باکس‌آفیس (جدول فروش)','calendar'=>'تقویم اکران','news'=>'اخبار سینما'] as $k=>$label)
          <option value="{{$k}}" @selected($editEntry?->kind===$k)>{{$label}}</option>
        @endforeach
      </select>
    </label>
    <label>عنوان فارسی
      <input name="title" required value="{{$editEntry?->title}}">
    </label>
    <label>تاریخ رویداد
      <input type="date" name="event_date" required value="{{$editEntry?->event_date??date('Y-m-d')}}">
    </label>
    <label>منبع خبر یا اطلاعات
      <input type="url" name="source_url" required dir="ltr" value="{{$editEntry?->source_url}}">
    </label>
    <label>تصویر شاخص
      <input type="url" name="image_url" dir="ltr" value="{{$editEntry?->image_url}}">
    </label>
    <label>رتبه در باکس‌آفیس
      <input type="number" name="rank_no" min="1" max="100" value="{{$editEntry?->rank_no}}">
    </label>
    <label>فروش دلاری (باکس‌آفیس)
      <input type="number" name="gross_usd" min="0" value="{{$editEntry?->gross_usd}}">
    </label>
    <label style="grid-column: 1 / -1">توضیحات و خلاصه فارسی
      <textarea name="summary" rows="3">{{$editEntry?->summary}}</textarea>
    </label>
    <label>وضعیت انتشار
      <select name="status">
        <option value="published" @selected($editEntry?->status==='published')>منتشرشده</option>
        <option value="draft" @selected($editEntry?->status==='draft')>پیش‌نویس</option>
      </select>
    </label>
    <div style="grid-column: 1 / -1">
      <button class="button primary">ذخیره در سرور</button>
    </div>
  </form>
</section>
@endsection
