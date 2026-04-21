# Laravel 13 + PostgreSQL — Production-Ready Docker Setup

## Stack

| Layer        | Technology             |
|--------------|------------------------|
| Application  | Laravel 13 / PHP 8.3   |
| Web server   | Nginx                  |
| PHP runtime  | PHP-FPM                |
| Database     | PostgreSQL 16          |
| DB UI (dev)  | pgAdmin 4              |
| Process mgr  | Supervisor             |

---

## Development

```bash
docker compose up --build
```

| Service  | URL                          | Credentials          |
|----------|------------------------------|----------------------|
| Laravel  | http://localhost:8000        | —                    |
| pgAdmin  | http://localhost:5050        | admin@admin.com / admin |
| Postgres | localhost:5432               | laravel / secret     |

On subsequent starts (no Dockerfile changes):

```bash
docker compose up
```

---

## Production

Copy and fill in `.env`:

```bash
cp backend/.env.example backend/.env
# Edit DB credentials, APP_KEY, APP_URL …
```

Build and start:

```bash
docker compose -f docker-compose.prod.yml up --build -d
```

The production compose file:
- Bakes code into the image (no volume mounts)
- Does **not** expose PostgreSQL port externally
- Enables Laravel config/route/view/event caching via entrypoint
- Applies memory limits via `deploy.resources`

---

## Dockerfile overview

| Stage      | Base image           | Purpose                              |
|------------|----------------------|--------------------------------------|
| `vendor`   | `composer:2.8`       | Install PHP deps (no dev)            |
| `production`| `php:8.3-fpm-alpine`| Final image: Nginx + PHP-FPM + app   |

OPcache is pre-configured for production (`validate_timestamps=0`).  
Supervisor manages both Nginx and PHP-FPM as a single PID-1 process.

---

## Useful commands

```bash
# Run artisan inside the running container
docker compose exec app php artisan <command>

# Tail application logs
docker compose logs -f app

# Connect to Postgres directly
docker compose exec postgres psql -U laravel -d laravel
```
