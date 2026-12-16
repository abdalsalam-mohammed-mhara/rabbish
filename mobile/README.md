# Rabbish mobile apps (Flutter)

```
mobile/
├── packages/rabbish_core/   shared: design tokens, AR/EN strings, models, API client, in-app demo backend, map, login
├── customer_app/            buy parts: garage → search/filters → part detail → multi-store cart → checkout → tracking
├── store_app/               store staff: dashboard, orders (accept → prepare → assign own driver), inventory, fleet, finance
└── driver_app/              store-employed drivers: shift, assigned tasks only, status flow, delivery code/photo, vehicle checks
```

All three apps run **without a backend** out of the box: `ApiClient` falls back to `MockServer`
(same paths and JSON as `backend/routes/api.php`, same order/delivery state machines and role permissions).

## First run

Verified with Flutter 3.50.1 (Dart 3.14): `flutter analyze` shows 0 errors / 0 warnings and `flutter build web` succeeds for all three apps. Android, iOS and web folders are already generated (org `ly.rabbish`); to regenerate:

```bash
cd mobile/customer_app   # then store_app, driver_app
flutter create --platforms=android,ios --org ly.rabbish .
flutter pub get
flutter run
```

Point an app at the Laravel API:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/v1   # Android emulator → host machine
```

## Demo logins (mock mode)

| App | Login |
|---|---|
| Customer | any Libyan mobile (default `913456789`), OTP `1234` |
| Store | tap a persona chip (Owner / Manager / Inventory / Sales) — password `password`. Each role sees different tabs and actions. |
| Driver | `+218912005000` / `password` |

## Platform setup still needed for production

- **Location (driver app):** add `ACCESS_FINE_LOCATION` (+ `ACCESS_BACKGROUND_LOCATION` if tracking with the screen off) to `AndroidManifest.xml` and `NSLocationWhenInUseUsageDescription` to `Info.plist`. Tracking starts only at *picked up* and stops at *delivered / failed*; the API rejects pings otherwise.
- **Camera (store & driver apps):** `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` for `image_picker`.
- **Push (FCM):** run `flutterfire configure`, add `firebase_core` + `firebase_messaging`, then `POST /auth/device-tokens` with the FCM token after login.
- **Maps:** dev builds use OpenStreetMap tiles via `flutter_map`. For production, use a commercial tile provider or swap `RabbishMap` for `google_maps_flutter`.
- **Uploads:** part photos and proof-of-delivery photos must be sent as multipart to `POST /store/parts/{id}/images` and `POST /driver/deliveries/{id}/complete`. `ApiClient` currently sends JSON only; add a `multipart()` method before going live.
