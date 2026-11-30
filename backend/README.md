# پنل Laravel و API فیلم کیس

PHP 8.4 + Laravel 13. ادمین: `/admin`؛ وب: `/site/`؛ API نسخه اول: `/api/v1`.
راهنمای کامل تنظیم سرور، OMDb، Upera و آزمون هماهنگی در [راهنمای نصب](../docs/SERVER-INSTALL.md) است.

```bash
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate
php artisan filmcase:admin admin@example.com
php artisan test
```

اطلاعات واقعی ورود و کلیدها فقط در `.env` قرار می‌گیرند. سرویس قبلی `server/` برای سازگاری تاریخچه نگهداری شده و در بسته جدید استفاده نمی‌شود.
