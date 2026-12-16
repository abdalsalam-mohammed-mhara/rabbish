# Rabbish API (Laravel 12)

Shared backend for the Customer, Store and Driver apps (Flutter) and the Admin dashboard (React).
Design: see [`../docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md).

## Run locally

Requires PHP 8.2+, Composer, MySQL 8.

```bash
composer install
cp .env.example .env && php artisan key:generate
# create the `rabbish` database in MySQL, then:
php artisan migrate --seed
php artisan serve            # http://localhost:8000/api/v1
php artisan queue:work       # push notifications
php artisan schedule:work    # reservation expiry, auto-complete
php artisan test             # feature tests (SQLite in-memory) — 8 tests, 39 assertions
```

Local demo without MySQL: set `DB_CONNECTION=sqlite` and `DB_DATABASE="<absolute path>/database/demo.sqlite"` in `.env`.

## Demo accounts (seeded — password `password`)

| App | Login | Role |
|---|---|---|
| Admin dashboard | `admin@rabbish.ly` | platform admin |
| Store app | `+218912000001` | owner — Al-Hadba Genuine Salvage (Tripoli) |
| Store app | `+218912000200` / `…0300` / `…0400` | manager / inventory / sales |
| Store app | `+218922000001` | owner — Swani Auto Salvage |
| Driver app | `+218912005000`, `+218912005100` | drivers of Al-Hadba |
| Customer app | `+218913456789` | OTP — in `local` the code is returned as `dev_code` and logged |

## Layout

```
app/
  Enums/            OrderStatus, DeliveryStatus (state machines)
  Models/           Eloquent models; Concerns/BelongsToStore = tenant scope
  Http/Middleware/  actor:, store.scope, permission:
  Http/Controllers/ Customer/ Store/ Driver/ Admin/ + Auth, Catalog
  Services/         CheckoutService, OrderWorkflow, DeliveryService, InventoryService, Notifier, OtpService
config/rabbish.php  role → permission matrix, business defaults
routes/api.php      every endpoint, grouped by app
tests/Feature/      store isolation + order lifecycle
```

Money is stored as integer **dirhams** (1 LYD = 1000).
