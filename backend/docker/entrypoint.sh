#!/bin/sh
set -e

cd /var/www/html

# Fix storage/cache permissions after volume mount overrides build-time chown
mkdir -p storage/logs \
         storage/framework/cache/data \
         storage/framework/sessions \
         storage/framework/views \
         bootstrap/cache
chown -R www-data:www-data storage bootstrap/cache
chmod -R 775 storage bootstrap/cache

# Bootstrap .env from example if absent
if [ ! -f .env ]; then
    cp .env.example .env
fi

# In development, install all deps (including dev packages like laravel/pail)
if [ "${APP_ENV}" != "production" ]; then
    composer install --no-interaction --prefer-dist
fi

# Generate app key only when not yet set
if grep -q '^APP_KEY=$' .env; then
    php artisan key:generate --force --no-interaction
fi

# Wait for PostgreSQL to be ready
echo "Waiting for PostgreSQL at ${DB_HOST:-postgres}:${DB_PORT:-5432}..."
until pg_isready -h "${DB_HOST:-postgres}" -p "${DB_PORT:-5432}" -U "${DB_USERNAME:-laravel}" -q; do
    sleep 1
done
echo "PostgreSQL is ready."

# Run migrations
php artisan migrate --force --no-interaction

# Production optimizations
if [ "${APP_ENV}" = "production" ]; then
    php artisan config:cache
    php artisan route:cache
    php artisan view:cache
    php artisan event:cache
fi

# Hand off to supervisor (nginx + php-fpm)
exec /usr/bin/supervisord -c /etc/supervisord.conf
