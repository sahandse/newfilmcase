# نارنج

رابط فارسی و RTL فیلم و سریال، برای وب، Android و Android TV با Flutter؛ مطابق طراحی `film-app-ui.html`، تم تاریک ثابت و فونت محلی وزیرمتن (مجوز در assets/fonts/OFL.txt).

## اجرا

Flutter 3.50.1 و برای اندروید JDK 17 و Android SDK لازم است.

```sh
bash scripts/bootstrap.sh
flutter run -d chrome
flutter run -d android
flutter run -d android --dart-define=TV=true
```

دستور آخر شناسهٔ دستگاه خود را به‌جای android می‌پذیرد. روی تلویزیون واقعی، حالت TV خودکار از Android شناسایی می‌شود. تعریف TV برای شبیه‌ساز و مرورگر نیز قابل استفاده است. کلیدهای جهت‌نما حرکت، Enter/Select انتخاب و Back بازگشت را انجام می‌دهند.

## ساختار

- `lib/theme.dart`: تنها منبع رنگ‌ها، فونت‌ها و شکل دکمه‌ها.
- `lib/fa.dart`: واژه‌های مشترک فارسی و تبدیل اعداد.
- `lib/components.dart`: PosterCard، WideCard، Top10Card، HeroBanner و SectionRow.
- `lib/catalog.dart`: Movie، Episode و CatalogRepository با دادهٔ Mock و نگاشت OMDb.
- `lib/store.dart`: دریافت کاتالوگ از repository و ذخیرهٔ محلی لیست من و حساب آزمایشی.
- `lib/screens.dart`: جزئیات، قسمت‌ها، جستجو با نوع/ژانر/امتیاز، دسته‌ها، جامعه، پروفایل، OTP و اشتراک.
- `lib/player.dart`: پخش واقعی URL، تعویض کیفیت با حفظ موقعیت و سرعت، زیرنویس SRT، رد تیتراژ و قسمت بعدی.

## وضعیت نسخه

این نسخه پیش‌نمایش با ۱۰ اثر نمونه است. پیشرفت ادامهٔ تماشا، بج‌ها و محتوای جامعه نمونه‌اند. نظرهای آزمایشی فقط در نشست جاری می‌مانند. OTP با کد آشکار ۱۲۳۴۵۶، بدون پیامک و بدون احراز هویت واقعی، برای بررسی رابط است. طرح‌های اشتراک به سرویس خرید وصل نیستند و پرداخت غیرفعال است. لیست من پس از بستن برنامه حفظ می‌شود.

فیلم‌های نمونه لینک پخش و دانلود ندارند؛ در پخش‌کننده می‌توان یک لینک HTTPS مجاز به فایل ویدیو وارد کرد. پخش مرورگر به codec و CORS میزبان وابسته است. منابع واقعی و متن SRT باید از API محتوای مجاز تأمین شوند. OMDb تنها metadata می‌دهد؛ کلید API را در برنامهٔ کلاینت قرار ندهید، یک سرویس واسط بسازید و CatalogRepository را جایگزین کنید. تبدیل خودکار متن انگلیسی OMDb به فارسی هنوز انجام نمی‌شود.

## بررسی و خروجی

```sh
flutter analyze --no-fatal-infos
flutter test --update-goldens
flutter build web --release --base-href /newfilmcase/
flutter build apk --debug
flutter build apk --debug --dart-define=TV=true
```

GitHub Actions خروجی وب، APK آزمایشی موبایل و تی‌وی و تصاویر رندرشدهٔ ۳۶۰، ۱۱۰۰ و ۹۶۰×۵۴۰ را در Artifacts ذخیره می‌کند. دستور `--update-goldens` تصاویر فعلی را تولید می‌کند؛ این تصاویر تا زمان ثبت baseline ثابت، آزمون تطبیق با HTML محسوب نمی‌شوند. آزمون‌ها سرریز چیدمان، D-pad، جستجو، لیست من و OTP را بررسی می‌کنند. تأیید روی دستگاه فیزیکی و امضای انتشار هنوز لازم است؛ APKهای CI نسخهٔ انتشار فروشگاهی نیستند.
