# ─────────────────────────────────────────
# Stage 1: PHP dependencies (production-only)
# ─────────────────────────────────────────
FROM composer:2.8 AS vendor

WORKDIR /app

COPY composer.json composer.lock* ./

RUN composer install \
    --no-dev \
    --no-scripts \
    --no-autoloader \
    --prefer-dist \
    --ignore-platform-reqs

COPY . .

RUN composer dump-autoload --optimize --classmap-authoritative

# ─────────────────────────────────────────
# Stage 2: Production image
# ─────────────────────────────────────────
FROM php:8.4-fpm-alpine AS production

LABEL maintainer="laravel-app"

# libzip must stay at runtime (zip.so links against libzip.so.5)
RUN apk add --no-cache \
        nginx \
        supervisor \
        postgresql-client \
        curl \
        libzip \
    && apk add --no-cache --virtual .build-deps \
        $PHPIZE_DEPS \
        postgresql-dev \
        libzip-dev \
        oniguruma-dev \
        linux-headers \
    && docker-php-ext-install \
        pdo_pgsql \
        pgsql \
        mbstring \
        zip \
        bcmath \
        opcache \
        pcntl \
    && apk del .build-deps \
    && rm -rf /var/cache/apk/*

# Composer binary — needed so entrypoint can `composer install` in dev
COPY --from=composer:2.8 /usr/bin/composer /usr/bin/composer

# PHP config
COPY docker/php/php.ini       $PHP_INI_DIR/conf.d/app.ini
COPY docker/php/opcache.ini   $PHP_INI_DIR/conf.d/opcache.ini
COPY docker/php/php-fpm.conf  /usr/local/etc/php-fpm.d/www.conf

# Nginx config
COPY docker/nginx/default.conf /etc/nginx/http.d/default.conf

# Supervisor config
COPY docker/supervisor/supervisord.conf /etc/supervisord.conf

WORKDIR /var/www/html

# Copy application files
COPY --chown=www-data:www-data . .

# Copy vendor from Stage 1 (production deps, no dev)
COPY --chown=www-data:www-data --from=vendor /app/vendor ./vendor

# Ensure writable dirs exist with correct ownership
RUN mkdir -p \
        storage/logs \
        storage/framework/cache/data \
        storage/framework/sessions \
        storage/framework/views \
        bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

# Entrypoint
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -f http://localhost/up || exit 1

ENTRYPOINT ["/entrypoint.sh"]
