# Zylu People — API

Laravel 13 REST API for the employee directory. See the
[root README](../README.md) for the full project and setup instructions.

```bash
composer install
cp .env.example .env
php artisan key:generate
touch database/database.sqlite
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

Base URL: `http://127.0.0.1:8000/api/v1`

- Contract: [`spec/02-api-spec.md`](../spec/02-api-spec.md)
- Highlight rule: `app/Models/Employee.php`
- Tests: `php artisan test` (23 tests)

SQLite is the default; set `DB_CONNECTION=mysql` and the usual `DB_*` values to use
MySQL instead. Configure production CORS origins with `CORS_ALLOWED_ORIGINS`.
