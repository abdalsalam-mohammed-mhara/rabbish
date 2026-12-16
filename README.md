# Rabbish · رابش

Salvage auto-parts marketplace and logistics platform for Libya. Customers buy genuine used parts from salvage stores ("Rabbish"), and **each store delivers with its own fleet and its own drivers**. There is no open driver marketplace.

| Part | Path | Stack | Status |
|---|---|---|---|
| Architecture, ERD, roles, workflows, API | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | — | ✅ |
| Shared backend API | [`backend/`](backend/README.md) | Laravel 12, MySQL, Sanctum, S3, FCM | ✅ 22 feature tests pass |
| Central admin dashboard | [`admin-dashboard/`](admin-dashboard/) | React 19 + Vite | ✅ runs on mock or live API |
| Customer app | [`mobile/customer_app/`](mobile/README.md) | Flutter | ✅ compiles, verified in browser |
| Store app | [`mobile/store_app/`](mobile/README.md) | Flutter | ✅ compiles, verified in browser |
| Driver & fleet app | [`mobile/driver_app/`](mobile/README.md) | Flutter | ✅ compiles, verified in browser |
| Legacy prototype | `src/`, `index.html`, `firebase.json` | React | untouched |

## Android apps

Ready-to-install APKs are on the [`apk` branch](https://github.com/abdalsalam-mohammed-mhara/rabbish/tree/apk): `demo` runs alone on sample data, `local` needs the API on the developer's network.

## Quick start

```bash
# Admin dashboard (mock data, no backend needed) → http://localhost:5173  (sample login: admin@rabbish.ly / password; production seeding requires your own)
cd admin-dashboard && npm install && npm run dev

# Backend
cd backend && composer install && cp .env.example .env && php artisan key:generate
php artisan migrate --seed && php artisan serve
# then run the dashboard against it:
VITE_API_URL=http://localhost:8000/api/v1 npm --prefix admin-dashboard run dev

# Mobile (each app)
cd mobile/customer_app && flutter run          # without API_URL the app runs on built-in sample data (code 123456)
# Connected build: copy mobile/config/production.example.json, fill it, then
flutter build apk --release --no-tree-shake-icons --target-platform android-arm,android-arm64 --dart-define-from-file=../config/production.json
```

## Non-negotiable business rules (and where they are enforced)

| Rule | Enforcement |
|---|---|
| Store data isolation | `BelongsToStore` global scope + `ResolveStoreContext` middleware (runs before route-model binding) |
| Role permissions (owner / manager / inventory / sales) | `config/rabbish.php` + `permission:` middleware; mirrored in the Store app's tabs |
| Store owners and drivers are approved by the platform | Google sign-in + phone code → application → admin approval with a subscription plan (`OnboardingService`) |
| Drivers belong to one store | Added by the store, or linked to one when the admin approves them; `/driver/*` only returns the driver's own deliveries |
| A store goes live only with a subscription | `Admin\StoreController::approve`, `SubscriptionService::grant`, `EnsureSubscribed` middleware |
| Platform admin uses the web dashboard only | `AuthController::login` pins every account type to its own client |
| No overselling | `InventoryService` reserves stock with row locks at checkout; accept → sale, reject/cancel/expiry → release |
| One order per store from a mixed cart | `CheckoutService::place` |
| Delivery hand-over proof | 6-digit customer code (or photo + notes when the store allows it) |
| Location privacy | Pings accepted only while a delivery is `picked_up` / `on_the_way` |
