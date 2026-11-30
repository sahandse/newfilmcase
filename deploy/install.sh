#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../filmcase-server"
if [[ ! -f .env ]]; then cp .env.example .env; echo 'Edit .env with domain, database and API keys, then run this script again.'; exit 1; fi
php -r 'exit(version_compare(PHP_VERSION,"8.4.0",">=")?0:1);'
if [[ ! -f vendor/autoload.php ]]; then composer install --no-dev --prefer-dist --optimize-autoloader; fi
if ! grep -q '^APP_KEY=base64:' .env; then php artisan key:generate --force; fi
php artisan migrate --force
php artisan optimize:clear
php artisan config:cache
php artisan view:cache
echo 'Run: php artisan filmcase:admin your@email.com'
echo 'Cron: * * * * * cd /absolute/path/filmcase-server && php artisan schedule:run >> /dev/null 2>&1'
