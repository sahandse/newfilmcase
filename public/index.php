<?php
require_once __DIR__.'/_assets.php';
$assetVersion=filmcase_asset_version();
header('Cache-Control: no-store');

$ogTitle = 'فیلم کیس | فیلم و سریال';
$ogDesc = 'فیلم کیس؛ تماشای فیلم و سریال، دوبله فارسی و زیرنویس با انتخاب کیفیت پخش و دانلود.';
$ogImage = 'assets/icon.svg';
$ogUrl = './';
$targetId = (int)($_GET['title'] ?? $_GET['id'] ?? 0);
if ($targetId > 0) {
    try {
        require_once __DIR__.'/_bootstrap.php';
        $db = new \Filmcase\Database();
        $catalog = new \Filmcase\Catalog($db);
        $row = $catalog->detail($targetId);
        if ($row) {
            $name = $row['title_fa'] ?: $row['title'];
            $ogTitle = $name . ($row['year'] ? ' (' . $row['year'] . ')' : '') . ' | فیلم کیس';
            $ogDesc = mb_substr((string)($row['plot_fa'] ?: $row['plot'] ?: $ogDesc), 0, 200);
            if (!empty($row['backdrop'])) $ogImage = $row['backdrop'];
            elseif (!empty($row['poster'])) $ogImage = $row['poster'];
            $ogUrl = './#title/' . $targetId;
        }
    } catch (\Throwable) {}
}
?>
<!doctype html>
<html lang="fa" dir="rtl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
  <meta name="theme-color" content="#08080c">
  <meta name="mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
  <meta name="apple-mobile-web-app-title" content="فیلم کیس">
  <title><?= htmlspecialchars($ogTitle, ENT_QUOTES, 'UTF-8') ?></title>
  <meta name="description" content="<?= htmlspecialchars($ogDesc, ENT_QUOTES, 'UTF-8') ?>">
  <meta name="author" content="Sahand Rezvan">
  <meta property="og:type" content="video.movie">
  <meta property="og:title" content="<?= htmlspecialchars($ogTitle, ENT_QUOTES, 'UTF-8') ?>">
  <meta property="og:description" content="<?= htmlspecialchars($ogDesc, ENT_QUOTES, 'UTF-8') ?>">
  <meta property="og:image" content="<?= htmlspecialchars($ogImage, ENT_QUOTES, 'UTF-8') ?>">
  <meta property="og:url" content="<?= htmlspecialchars($ogUrl, ENT_QUOTES, 'UTF-8') ?>">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="<?= htmlspecialchars($ogTitle, ENT_QUOTES, 'UTF-8') ?>">
  <meta name="twitter:description" content="<?= htmlspecialchars($ogDesc, ENT_QUOTES, 'UTF-8') ?>">
  <meta name="twitter:image" content="<?= htmlspecialchars($ogImage, ENT_QUOTES, 'UTF-8') ?>">
  <link rel="manifest" href="manifest.webmanifest">
  <link rel="icon" href="assets/icon.svg" type="image/svg+xml">
  <link rel="apple-touch-icon" href="assets/icon.svg">
  <link rel="preload" href="assets/Vazirmatn.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="assets/app.css?v=<?= $assetVersion ?>">
  <link rel="stylesheet" href="assets/vispar-adapted.css?v=<?= $assetVersion ?>">
  <link rel="stylesheet" href="assets/vispar-pages.css?v=<?= $assetVersion ?>">
  <link rel="stylesheet" href="assets/minimal.css?v=<?= $assetVersion ?>">
  <script type="module" src="assets/app.js?v=<?= $assetVersion ?>"></script>
</head>
<body>
  <a class="skip-link" href="#app">رفتن به محتوای اصلی</a>
  <header class="topbar">
    <a class="brand" href="#home" aria-label="فیلم کیس، خانه"><span class="brand-icon">F<span>c</span></span><strong>فیلم کیس<small>FILMCASE</small></strong></a>
    <nav class="desktop-nav" aria-label="منوی اصلی">
      <a href="#home" data-nav="home">خانه</a>
      <a href="#movies" data-nav="movies">فیلم‌ها</a>
      <a href="#series" data-nav="series">سریال‌ها</a>
      <a href="#boxoffice" data-nav="boxoffice">باکس آفیس</a>
      <a href="#calendar" data-nav="calendar">تقویم اکران</a>
      <a href="#news" data-nav="news">اخبار سینما</a>
      <a href="#library" data-nav="library">کتابخانه</a>
    </nav>
    <div class="header-tools"><form id="global-search" class="global-search"><input name="q" type="search" aria-label="جستجوی فیلم و سریال" placeholder="جستجوی فیلم و سریال"><button type="submit" aria-label="جستجو در آرشیو"></button></form><a href="#search" id="header-search" class="icon-button" aria-label="جستجو"></a><a href="#settings" id="public-settings" class="icon-button" aria-label="تنظیمات"></a><button id="theme" class="icon-button" aria-label="تغییر تم"></button><a class="quiet admin-link" href="#admin">مدیریت</a></div>
  </header>
  <div id="admin-chrome"></div>
  <main id="app" tabindex="-1"><div class="loading" role="status">در حال دریافت فیلم‌ها…</div></main>
  <nav id="mobile-nav" class="mobile-nav" aria-label="ناوبری موبایل"></nav>
  <div id="toast" class="toast" role="status" hidden></div>
  <dialog id="player-dialog" aria-label="پخش‌کننده فیلم"><div class="player-toolbar"><strong id="player-title">پخش فیلم</strong><div class="player-quick-controls"><select id="player-speed" class="quiet player-speed-select" aria-label="سرعت پخش"><option value="0.75">۰.۷۵x</option><option value="1" selected>۱.۰x</option><option value="1.25">۱.۲۵x</option><option value="1.5">۱.۵x</option><option value="2">۲.۰x</option></select><button id="player-pip" class="quiet player-skip-btn" type="button" aria-label="تصویر در تصویر">تصویر در تصویر</button><button id="player-backward" class="quiet player-skip-btn" type="button" aria-label="۱۰ ثانیه قبل">« ۱۰ ثانیه</button><button id="player-forward" class="quiet player-skip-btn" type="button" aria-label="۱۰ ثانیه بعد">۱۰ ثانیه »</button><button id="close-player" class="quiet">بستن پخش‌کننده</button></div></div><div class="player-video-wrap"><video id="player" controls playsinline preload="metadata"></video><div id="player-next-overlay" class="player-next-overlay" hidden><div class="next-overlay-content"><span id="next-ep-title">قسمت بعدی</span><div class="actions"><button id="btn-play-next" class="primary compact" type="button">پخش قسمت بعدی (<span id="next-timer">۱۰</span>)</button><button id="btn-cancel-next" class="quiet compact" type="button">انصراف</button></div></div></div></div><p id="player-note">اگر قالب این فایل در مرورگر پشتیبانی نمی‌شود، لینک دانلود را در پخش‌کننده دستگاه باز کن.</p></dialog>
  <dialog id="trailer-dialog" class="preview-dialog" aria-label="تریلر اثر"><div class="player-toolbar"><h2 id="trailer-heading">پیش‌نمایش و تریلر</h2><button id="close-trailer" class="quiet">بستن</button></div><div id="trailer-content" class="trailer-content"></div></dialog>
  <dialog id="preview-dialog" class="preview-dialog" aria-labelledby="preview-heading"><div class="player-toolbar"><h2 id="preview-heading">پیش‌نمایش نمایش در وب</h2><button id="close-preview" class="quiet">بستن</button></div><div id="preview-content"></div></dialog>
  <footer><div><a class="brand" href="#home">FILMCASE</a><p>فیلم و سریال، به انتخاب تو.</p></div><div><span>طراحی و توسعه</span><strong dir="ltr">Sahand Rezvan</strong></div><div><span>اطلاعات تکمیلی</span><a href="https://www.omdbapi.com/" target="_blank" rel="noopener">OMDb</a> · <a href="https://creativecommons.org/licenses/by-nc/4.0/" target="_blank" rel="noopener">CC BY-NC 4.0</a></div></footer>
  <noscript><p>برای نمایش فیلم کیس، جاوااسکریپت مرورگر را فعال کنید.</p></noscript>
  <script>
    if ('serviceWorker' in navigator && location.protocol.startsWith('http')) {
      window.addEventListener('load', () => {
        navigator.serviceWorker.register('sw.js').catch(() => {});
      });
    }
  </script>
</body>
</html>
