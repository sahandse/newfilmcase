# نصب فیلم کیس روی سرور

این بسته شامل Laravel 13، پنل مدیر با Blade، وب React و پیش‌نمایش وبِ فلاتر است. APK آزمایشی جداگانه به همان API متصل می‌شود. GitHub Pages فقط میزبان پیش‌نمایش استاتیک قبلی است و PHP/Laravel اجرا نمی‌کند.

## دریافت از GitHub

در Actions گردش‌کار **Filmcase Laravel and Android test package** را اجرا کنید. ورودی `server_url` اختیاری و فقط دامنهٔ HTTPS است؛ مانند `https://filmcase.ir`. خروجی `filmcase-connected-test-package` شامل بستهٔ سرور و APK آزمایشی است. APK برای تست است و نسخه فروشگاهی نیست.

## سرور یا cPanel

PHP 8.4، افزونه‌های curl، mbstring، XML، PDO MySQL، zip و MySQL 8 یا MariaDB سازگار لازم است. بسته vendor را دارد؛ نصب Node یا Flutter روی سرور لازم نیست.

۱. ZIP را خارج از پوشه عمومی باز کنید. مسیر document root دامنه را فقط روی `filmcase-server/public` قرار دهید. در cPanel این کار را برای دامنه یا زیردامنه انجام دهید.
۲. `.env.example` را به `.env` کپی کنید. `APP_ENV=production`، `APP_DEBUG=false`، `APP_URL=https://دامنه`، `DB_CONNECTION=mysql` و اطلاعات DB را تنظیم کنید. فایل کامل برنامه را داخل public_html قرار ندهید.
۳. پوشه‌های `storage` و `bootstrap/cache` باید برای کاربر وب قابل نوشتن باشند. از مجوز 777 استفاده نکنید.
۴. در Terminal اجرا کنید:

```bash
php artisan key:generate
php artisan migrate --force
php artisan filmcase:admin admin@example.com
php artisan config:cache
php artisan view:cache
php artisan filmcase:cinema-sync
```

رمز مدیر هنگام اجرای فرمان پرسیده می‌شود؛ حساب یا رمز پیش‌فرض وجود ندارد. دیتابیس جدید Laravel از دیتابیس سرویس PHP قبلی جدا باشد؛ مهاجرت حساب‌های قدیمی خودکار انجام نمی‌شود.

۵. HTTPS را فعال کنید. برای Nginx نمونه در `deploy/nginx.conf` است؛ برای Apache فایل public/.htaccess همراه بسته است و mod_rewrite باید فعال باشد.
۶. cron:

```cron
* * * * * cd /absolute/path/filmcase-server && php artisan schedule:run >> /dev/null 2>&1
```

## نشانی‌ها

- `/admin`: ورود مدیر و مدیریت متمرکز واقعی
- `/site/`: وب متصل به Laravel
- `/site/#catalog`: فیلم و سریال منتشرشده
- `/site/app/`: اجرای وب همان رابط Flutter
- `/api/v1/catalog`: کاتالوگ عمومی
- `/api/v1/cinema`: باکس‌آفیس، اکران و اخبار منتشرشده
- `/up`: سلامت اجرای Laravel (آزمون آماده‌بودن APIهای بیرونی نیست)

## OMDb و Upera

در `.env`، `OMDB_API_KEY`، `UPERA_REF` (شناسه ناشر)، `UPERA_TOKEN` (اگر قرارداد لازم دارد) و `UPERA_API_URL=https://seeko.film/api/v1` را وارد کنید. کلیدها وارد APK یا JavaScript نمی‌شوند. پس از تغییر، `php artisan config:cache` را اجرا کنید.

در پنل شناسه IMDb مثل `tt1375666` را وارد کنید. متادیتای کامل OMDb در DB نگهداری می‌شود؛ نام و خلاصه فارسی، owner، ID و تصاویر Upera تطبیق داده می‌شوند. خطای یکی از سرویس‌ها مانع ایجاد رکورد ناقص می‌شود. اثر پیش‌نویس است؛ پس از بررسی فارسی و حقوق نشر، منتشر کنید تا در وب و اندروید ظاهر شود.

OMDb متادیتا می‌دهد؛ لینک پخش از Upera هنگام درخواست کاربر گرفته می‌شود. `traffic=1` به getaffiliatelinks و محتوای فروشی به GetLink با شماره تأییدشده کاربر فرستاده می‌شود. GetLink فقط خرید موجود و معتبر نزد Upera را بازیابی می‌کند؛ ایجاد خرید جدید و اتصال درگاه در این بسته تکمیل نشده است. اطلاعات تک‌فروشی هرگز با لینک رایگان جایگزین نمی‌شود. `UPERA_BLOCKED_OWNERS` فهرست شناسه‌های owner محدود با کاما است.

مستندات Upera نمونهٔ پاسخ لینک ندارد؛ مبدل فعلی stream/download/quality و لینک‌های HTTPS را می‌شناسد و روی ساختار ناشناخته خطای صریح می‌دهد. تست نهایی قرارداد لینک با شناسه ناشر واقعی لازم است. API عمومی متادیتای Upera بررسی زنده شده است؛ OMDb و لینک‌ها بدون کلید خصوصی حساب قابل تأیید زنده نیستند.

منابع: [OMDb](https://www.omdbapi.com/)، [راهنمای Upera](https://panel.upera.tv/upera-content-publishing-api.pdf)، [ترافیکی](https://documenter.getpostman.com/view/11705060/TVeiEBTs)، [خرید](https://documenter.getpostman.com/view/11705060/TVejiApc). مجوز اعلامی داده OMDb، CC BY-NC 4.0 است؛ استفاده تجاری باید با مجوز مناسب حساب هماهنگ باشد.

## ورود مشتری و تلویزیون

ملی‌پیامک: `MELIPAYAMAK_USERNAME`، `MELIPAYAMAK_PASSWORD` و `MELIPAYAMAK_BODY_ID` الگوی یک پارامتر کد. ایمیل: MAIL_MAILER=smtp و تنظیمات SMTP معتبر. گوگل: GOOGLE_CLIENT_ID و GOOGLE_CLIENT_SECRET؛ callback دقیق `https://دامنه/auth/google/callback`. کلیدها فقط سمت سرور هستند. محیط log/array پیامک یا ایمیل واقعی را وانمود نمی‌کند.

OTP دو دقیقه، پنج تلاش، یک بار مصرف؛ نشست API به صورت hash با عمر ۳۰ روز در DB ذخیره می‌شود. QR پنج دقیقه و نیازمند تأیید حساب واردشده در گوشی است. رمز مدیر جدا از ورود کاربران است. ساخت مدیر از API عمومی ممکن نیست.

## اتصال APK

APK را نصب کنید؛ پروفایل ← «اتصال به سرور فیلم کیس» ← دامنهٔ HTTPS را وارد کنید. اگر کاتالوگ خالی باشد دکمهٔ تنظیم سرور در همان صفحه وجود دارد. بعد از انتشار اثر در ادمین، در اپ «دریافت دوباره» را بزنید یا برنامه را دوباره باز کنید. کلیدهای API را در برنامه وارد نکنید.

## آزمون هماهنگی

۱. یک اثر را در Laravel وارد و پیش‌نویس ذخیره کنید؛ نباید در API عمومی دیده شود.
۲. منتشر کنید؛ عنوان و خلاصه یکسان در `/site/#catalog` و APK دیده شوند.
۳. عنوان فارسی را ویرایش کنید؛ وب را تازه و اپ را دوباره باز کنید.
۴. پخش و دانلود را با حساب و قرارداد Upera خود امتحان کنید. مرورگر ممکن است HLS را بدون پخش‌کننده اختصاصی نپذیرد؛ لینک بازکردن در پخش‌کننده دستگاه ارائه می‌شود.
۵. پیش‌نویس/حذف کنید؛ با تازه‌سازی از کاتالوگ هر دو حذف شود.

تحریریه با cron هر ۶ ساعت از خوراک عمومی موجود دریافت می‌شود؛ ویرایش دستی مدیر حفظ می‌شود. منابع جایگزین IMDb صریح‌اند و تاریخ هر رکورد ملاک تازگی است. لیست شخصی و پیشرفت تماشا هنوز محلی دستگاه هستند؛ همگام‌سازی حساب برای آن‌ها در این بسته پیاده‌سازی نشده است.
