# Rabbish (الرابش) — System Architecture

Salvage auto-parts e-commerce + store-owned fleet logistics for the Libyan market.

```
rabsh/
├── docs/ARCHITECTURE.md      ← this file (architecture, ERD, roles, workflows, API)
├── backend/                  ← Laravel 12 + MySQL + Sanctum — the single shared API
├── admin-dashboard/          ← React (Vite) central admin dashboard
├── mobile/
│   ├── packages/rabbish_core ← shared Flutter package: design system, models, API client, i18n
│   ├── customer_app/         ← Flutter — customers
│   ├── store_app/            ← Flutter — store owner / manager / inventory / sales
│   └── driver_app/           ← Flutter — store-employed drivers (internal fleet tool)
└── src/ …                    ← legacy single-page prototype (kept untouched)
```

---

## 1. System architecture

```
 ┌───────────────┐ ┌───────────────┐ ┌───────────────┐ ┌────────────────────┐
 │ Customer App  │ │  Store App    │ │  Driver App   │ │ Admin Dashboard    │
 │ Flutter       │ │  Flutter      │ │  Flutter      │ │ React              │
 └──────┬────────┘ └──────┬────────┘ └──────┬────────┘ └─────────┬──────────┘
        │ /api/v1/customer │ /api/v1/store   │ /api/v1/driver     │ /api/v1/admin
        └──────────────────┴────────┬────────┴────────────────────┘
                                    ▼  HTTPS + Bearer token (Sanctum)
                ┌──────────────────────────────────────────────┐
                │ Laravel API                                  │
                │  Middleware: auth:sanctum → actor.type →     │
                │              store.scope → permission:<key>  │
                │  Controllers (per audience) → Services →     │
                │  Eloquent models (BelongsToStore global scope)│
                │  Events → Listeners → FCM / Broadcast         │
                └───┬───────────────┬───────────────┬──────────┘
                    ▼               ▼               ▼
                 MySQL 8        Redis (queue,     S3-compatible
                                cache, OTP TTL)   object storage (images,
                                                  proof-of-delivery)
                    ▲
         Firebase Cloud Messaging (push) · Google Maps (geocoding, map tiles)
```

**Key principles**

| Concern | Decision |
|---|---|
| One backend | All four clients hit one versioned REST API (`/api/v1`), split by audience prefix. |
| Auth | Sanctum personal access tokens. Customers: phone + OTP. Staff & drivers: phone + password (accounts created by admin / store). Admin: email + password. Token `abilities` carry the actor type. |
| Tenancy | Row-level: every store-owned table has `store_id`. A `BelongsToStore` trait adds a global scope resolved from the authenticated staff/driver account, so a store query can never leak rows of another store. Admin bypasses the scope explicitly. |
| RBAC | Fixed actor types (`customer`, `store_staff`, `driver`, `admin`) + store roles (`owner`, `manager`, `inventory`, `sales`) mapped to permission keys in `config/rabbish.php`. Checked by `permission:` middleware and Policies. |
| Inventory safety | Stock is **reserved** at checkout inside a DB transaction with `SELECT … FOR UPDATE`; reservation is **committed** when the store confirms, **released** on reject/cancel/expiry. `quantity_available = quantity_on_hand − quantity_reserved` can never go negative. Every change writes a `stock_movements` row. |
| Delivery | Delivery is a separate aggregate (`deliveries`) owned by the store, assigned to one of *its* drivers + vehicles. Drivers never see unassigned work — there is no order pool. |
| Files | Uploaded to S3 disk; DB stores the key; API returns signed/public URLs. |
| Notifications | Domain events (`OrderPlaced`, `OrderStatusChanged`, `DeliveryAssigned`, `StockLow` …) → queued listeners → FCM to the right device tokens + `notifications` table (in-app inbox). |
| i18n | API returns `name_ar` / `name_en` pairs for catalog data; clients choose by locale. Clients ship AR (RTL) + EN (LTR). |
| Money | Stored as integer **dirhams** (1 LYD = 1000 dirham) to avoid float errors; displayed as LYD. |

---

## 2. Database design (MySQL)

### 2.1 Entity–relationship overview

```
users ─┬─< customer_addresses
       ├─< customer_vehicles >── vehicle_models >── makes ; engines
       ├─< store_staff >── stores ──┬─< parts ──┬─< part_images
       │                            │           ├─< part_compatibilities >── vehicle_models
       ├─1 drivers >────────────────┤           ├── donor_vehicles
       │                            │           ├── categories
       │                            │           └─< stock_movements
       │                            ├─< donor_vehicles
       │                            ├─< fleet_vehicles ─< vehicle_inspections / vehicle_issues
       │                            ├─< orders ─< order_items >── parts
       │                            │      └─1 deliveries ─< delivery_events / location_pings
       │                            └─< payments (cash collection)
       ├─< device_tokens
       └─< notifications
checkouts ─< orders    (one checkout splits into one order per store)
support_tickets ─< ticket_messages   (customer ↔ store / platform)
platform_settings (key/value)
```

### 2.2 Tables

| Table | Key columns | Notes |
|---|---|---|
| `users` | id, name, phone (unique), email, password (nullable), type `enum(customer,store_staff,driver,admin)`, locale, status `enum(active,suspended)`, last_login_at | One identity table for every actor. |
| `otp_codes` | phone, code_hash, purpose, expires_at, attempts | 5-minute TTL, 5 attempts. |
| `stores` | id, owner_user_id, name_ar, name_en, slug, phone, city, address, lat, lng, logo_key, status `enum(pending,active,suspended)`, commission_rate_bp, delivery_base_fee, delivery_per_km_fee, cancellation_window_min, approved_at | |
| `store_staff` | id, store_id, user_id (unique), role `enum(owner,manager,inventory,sales)` | A staff account belongs to exactly one store. |
| `drivers` | id, store_id, user_id (unique), license_no, license_expiry, status `enum(off_duty,available,on_delivery,suspended)`, current_vehicle_id, last_lat, last_lng, last_seen_at | Created by owner/manager only. |
| `fleet_vehicles` | id, store_id, plate_no, type `enum(motorcycle,car,pickup,van,truck)`, make, model, year, color, registration_expiry, status `enum(available,in_use,maintenance,out_of_service)`, odometer_km | |
| `vehicle_assignments` | id, store_id, driver_id, fleet_vehicle_id, assigned_at, released_at | History of driver↔vehicle. |
| `vehicle_inspections` | id, store_id, fleet_vehicle_id, driver_id, phase `enum(pre_shift,post_shift)`, odometer_km, fuel_level, checklist json, notes, photo_keys json | |
| `vehicle_issues` | id, store_id, fleet_vehicle_id, driver_id, kind `enum(mechanical,fuel,tyre,accident,other)`, severity, description, status `enum(open,acknowledged,resolved)` | |
| `driver_shifts` | id, store_id, driver_id, started_at, ended_at | Working hours. |
| `makes` | id, name_ar, name_en, logo_key, country | Global catalog (admin). |
| `vehicle_models` | id, make_id, name_ar, name_en, body_type, year_from, year_to | |
| `engines` | id, vehicle_model_id, code, displacement_cc, fuel `enum(petrol,diesel,hybrid,electric)`, cylinders | |
| `categories` | id, parent_id, name_ar, name_en, icon, sort | Two-level tree: e.g. Engine → Turbochargers. |
| `customer_vehicles` | id, user_id, vehicle_model_id, year, engine_id, vin, nickname, is_default | "My garage". |
| `customer_addresses` | id, user_id, label, city, district, street, landmark, lat, lng, is_default | |
| `donor_vehicles` | id, store_id, vehicle_model_id, year, engine_id, vin/chassis_no, color, mileage_km, acquired_at, damage_notes | The salvaged car parts came from. |
| `parts` | id, store_id, category_id, donor_vehicle_id, sku, title_ar, title_en, description_ar, description_en, oem_number, condition `enum(like_new,excellent,good,fair,needs_inspection)`, side `enum(none,left,right,front,rear)`, price, quantity_on_hand, quantity_reserved, low_stock_threshold, warranty_days, status `enum(draft,active,archived)` | Indexes: (store_id,status), oem_number, FULLTEXT(title_ar,title_en,oem_number). |
| `part_images` | id, part_id, path, sort | |
| `part_compatibilities` | id, part_id, vehicle_model_id, year_from, year_to, engine_id | Drives "fits my car". |
| `stock_movements` | id, store_id, part_id, type `enum(intake,adjustment,reserve,release,sale,return,write_off)`, quantity (signed), reference_type, reference_id, user_id, note | Immutable ledger. |
| `checkouts` | id, user_id, address_id, payment_method `enum(cash_on_delivery,card,wallet)`, subtotal, delivery_total, grand_total | Groups the per-store orders from one cart. |
| `orders` | id, number, checkout_id, store_id, customer_id, address snapshot json, status (see §4), payment_method, payment_status `enum(unpaid,paid,refunded)`, subtotal, delivery_fee, commission_amount, total, cancel_reason, placed_at, accepted_at, ready_at, completed_at, cancelled_at, reservation_expires_at | |
| `order_items` | id, order_id, part_id, title snapshot, oem_number, unit_price, quantity, line_total | |
| `order_status_history` | id, order_id, from_status, to_status, actor_user_id, note | Audit trail. |
| `deliveries` | id, store_id, order_id (unique), driver_id, fleet_vehicle_id, status (see §5), confirmation_code_hash, assigned_by, assigned_at, acknowledged_at, picked_up_at, delivered_at, failed_reason, attempts, proof_photo_key, notes, cash_collected | |
| `delivery_events` | id, delivery_id, status, lat, lng, note, user_id, created_at | Timeline. |
| `location_pings` | id, store_id, driver_id, delivery_id, lat, lng, speed, heading, recorded_at | Only while a delivery is active. Partition/prune after 90 days. |
| `payments` | id, store_id, order_id, method, amount, status, collected_by_driver_id, collected_at, settled_at | Cash collection & reconciliation. |
| `support_tickets` | id, customer_id, store_id (nullable), order_id (nullable), part_id (nullable), kind `enum(inquiry,order_problem,general)`, subject, status | |
| `ticket_messages` | id, ticket_id, sender_user_id, body, attachments json | |
| `notifications` | id, user_id, type, title, body, data json, read_at | In-app inbox. |
| `device_tokens` | id, user_id, app `enum(customer,store,driver)`, token, platform | FCM. |
| `announcements` | id, store_id, author_user_id, title, body | Manager → drivers. |
| `platform_settings` | key, value json | Delivery config, commission, policies. |
| `personal_access_tokens` | Sanctum | |

---

## 3. Roles & permissions

### 3.1 Actor types
| Actor | Created by | Login | Scope |
|---|---|---|---|
| `admin` | seed / other admin | email + password | Whole platform |
| `store_staff` | admin (owner) · owner/manager (others) | phone + password | Own store only |
| `driver` | store owner/manager | phone + password | Own store, own deliveries only |
| `customer` | self-registration | phone + OTP | Own data; public catalog |

### 3.2 Store permission matrix

| Permission key | owner | manager | inventory | sales |
|---|:-:|:-:|:-:|:-:|
| `dashboard.view` | ✔ | ✔ | ✔ | ✔ |
| `inventory.view` | ✔ | ✔ | ✔ | ✔ |
| `inventory.manage` (create/edit/archive parts, donor vehicles, stock) | ✔ | ✔ | ✔ | — |
| `orders.view` | ✔ | ✔ | ✔ | ✔ |
| `orders.manage` (accept/reject/prepare/complete) | ✔ | ✔ | — | ✔ |
| `deliveries.assign` | ✔ | ✔ | — | ✔ |
| `fleet.view` / live map | ✔ | ✔ | — | ✔ |
| `fleet.manage` (vehicles, drivers, assignments) | ✔ | ✔ | — | — |
| `finance.view` | ✔ | ✔ | — | — |
| `staff.manage` | ✔ | ✔ (not owners) | — | — |
| `store.settings` | ✔ | — | — | — |
| `support.reply` | ✔ | ✔ | — | ✔ |

### 3.3 Driver abilities
View own assigned deliveries; acknowledge; update status along the allowed transitions; push location *only while a delivery is active*; record inspections and issues for the vehicle currently assigned to them; start/end shift. Never: list unassigned orders, see other drivers' data, see other stores.

### 3.4 Enforcement layers
1. `auth:sanctum` → token valid.
2. `actor:store_staff` (etc.) → audience prefix matches actor type.
3. `BelongsToStore` global scope → all queries filtered by `store_id`.
4. `permission:orders.manage` → role check from `config/rabbish.php`.
5. Policies → per-row checks (e.g. driver owns this delivery).

---

## 4. Order lifecycle

```
             checkout (stock reserved, 30-min hold)
                         │
                         ▼
                  ┌─────────────┐  store rejects / hold expires   ┌───────────┐
                  │   pending   │────────────────────────────────▶│ rejected  │ (stock released)
                  └──────┬──────┘                                 └───────────┘
       customer cancels  │ store accepts (availability confirmed;
       (within window) ──┤   reservation → committed sale)
                         ▼
                  ┌─────────────┐
                  │  accepted   │
                  └──────┬──────┘ start preparing
                         ▼
                  ┌─────────────┐
                  │  preparing  │
                  └──────┬──────┘ packed
                         ▼
                  ┌─────────────┐  delivery created & assigned to store driver
                  │ready_for_   │──────────────────────┐
                  │  delivery   │                      ▼
                  └─────────────┘               ┌──────────────┐
                                                │out_for_      │ (mirrors delivery picked_up / on_the_way)
                                                │ delivery     │
                                                └──────┬───────┘
                                    delivered ─────────┼──────── failed (attempts left → back to ready_for_delivery,
                                                       ▼                     else → returned, stock returned)
                                                ┌──────────────┐
                                                │  delivered   │──▶ completed (cash reconciled / auto after 24 h)
                                                └──────────────┘
cancelled: by customer while `pending` (or `accepted` within store's cancellation window), or by store/admin before pickup. Releases or returns stock.
```

Inventory hooks
| Transition | Stock effect |
|---|---|
| checkout → `pending` | `quantity_reserved += q` (`reserve` movement). Fails with 409 if `available < q`. |
| `pending` → `accepted` | `quantity_on_hand −= q`, `quantity_reserved −= q` (`sale`). |
| `pending` → `rejected`/`cancelled`/expired | `quantity_reserved −= q` (`release`). |
| `accepted+` → `cancelled`/`returned` | `quantity_on_hand += q` (`return`). |
| Part with `available = 0` | Hidden from "in stock" filter; add-to-cart and checkout refuse it. |

---

## 5. Delivery lifecycle (store-owned fleet)

```
 assigned ──ack──▶ acknowledged ──▶ preparing ──▶ picked_up ──▶ on_the_way ──▶ delivered
     │                                                             │
     │◀──── reassigned by manager (any time before picked_up)       └──▶ failed ──▶ (manager: reattempt → assigned | return)
```

* Created **only** by store staff with `deliveries.assign`; the driver and vehicle must belong to the same store and the driver must be `available` with a vehicle in `available`/`in_use` state.
* On assignment: driver gets FCM push; a 6-digit confirmation code is generated, hashed in DB and shown to the customer in their order screen.
* `delivered` requires the customer code (or a proof photo + note when the store policy allows override). Cash-on-delivery sets `cash_collected` and creates a `payments` row attributed to the driver.
* While status ∈ {picked_up, on_the_way} the driver app sends location pings every 15 s; customer sees the vehicle on the map; manager sees all active vehicles.
* `failed` requires a reason (`customer_unreachable`, `wrong_address`, `refused`, `vehicle_issue`, `other`).

---

## 6. API (v1)

All responses: `{ "data": …, "meta": … }`; errors: `{ "message", "errors" }` with 401/403/404/409/422. Pagination: `?page=&per_page=`. Locale via `Accept-Language: ar|en`.

### Auth
| Method | Path | Who |
|---|---|---|
| POST | `/auth/otp/request` `{phone}` | customer |
| POST | `/auth/otp/verify` `{phone, code, name?}` → token | customer |
| POST | `/auth/login` `{phone|email, password, app}` → token | staff, driver, admin |
| POST | `/auth/logout` | any |
| GET | `/auth/me` | any |
| POST | `/auth/device-tokens` | any |

### Public catalog
| GET | `/catalog/makes`, `/catalog/makes/{id}/models`, `/catalog/models/{id}/engines`, `/catalog/categories` |
|---|---|
| GET | `/catalog/parts?q=&oem=&category_id=&make_id=&model_id=&year=&engine_id=&condition[]=&min_price=&max_price=&in_stock=1&store_id=&sort=` |
| GET | `/catalog/parts/{id}` · `/catalog/stores/{id}` |

### Customer (`/customer`, actor=customer)
| GET/PUT | `/profile` |
|---|---|
| CRUD | `/addresses`, `/vehicles` (garage) |
| POST | `/cart/quote` `{items:[{part_id,qty}], address_id}` → grouped by store with delivery fees |
| POST | `/checkout` `{items, address_id, payment_method}` → checkout + one order per store (reserves stock) |
| GET | `/orders`, `/orders/{id}` (includes delivery code & tracking) |
| POST | `/orders/{id}/cancel` |
| GET | `/orders/{id}/tracking` → latest driver location + ETA |
| CRUD | `/tickets`, POST `/tickets/{id}/messages` |
| GET | `/notifications`, POST `/notifications/{id}/read` |

### Store (`/store`, actor=store_staff, scoped)
| GET | `/dashboard` | dashboard.view |
|---|---|---|
| CRUD | `/parts` (+ `POST /parts/{id}/images`, `POST /parts/{id}/archive`, `POST /parts/{id}/stock`) | inventory.* |
| GET | `/parts/{id}/movements` | inventory.view |
| CRUD | `/donor-vehicles` | inventory.manage |
| GET | `/orders?status=` · `/orders/{id}` | orders.view |
| POST | `/orders/{id}/accept` · `/reject` · `/prepare` · `/ready` · `/complete` · `/cancel` | orders.manage |
| POST | `/orders/{id}/delivery` `{driver_id, fleet_vehicle_id}` · PUT reassign | deliveries.assign |
| CRUD | `/fleet/vehicles`, `/fleet/drivers` · POST `/fleet/drivers/{id}/assign-vehicle` | fleet.manage |
| GET | `/fleet/live` (active drivers + positions) · `/fleet/deliveries` · `/fleet/issues` | fleet.view |
| GET | `/finance/summary?from=&to=` · `/finance/payments` · `/finance/cash` | finance.view |
| CRUD | `/staff` | staff.manage |
| GET/PUT | `/settings` | store.settings |
| POST | `/announcements` | fleet.manage |
| GET | `/tickets` · POST `/tickets/{id}/messages` | support.reply |

### Driver (`/driver`, actor=driver)
| GET | `/dashboard` (today's tasks, assigned vehicle, shift) |
|---|---|
| POST | `/shift/start` · `/shift/end` · PUT `/availability` |
| GET | `/deliveries?status=` · `/deliveries/{id}` |
| POST | `/deliveries/{id}/acknowledge` · `/status` `{status, lat, lng, note}` · `/complete` `{code | proof_photo, notes, cash_collected}` · `/fail` `{reason, note}` |
| POST | `/location` `{lat, lng, speed, heading}` (rejected unless a delivery is active) |
| GET | `/vehicle` · POST `/vehicle/inspections` · POST `/vehicle/issues` |
| GET | `/announcements` · `/notifications` |

### Admin (`/admin`, actor=admin)
| GET | `/overview` |
|---|---|
| CRUD | `/stores` · POST `/stores/{id}/approve` · `/suspend` · `/activate` · GET `/stores/{id}/performance` |
| GET | `/users?type=&q=` · PUT `/users/{id}/status` |
| CRUD | `/catalog/categories`, `/catalog/makes`, `/catalog/models`, `/catalog/engines` |
| GET | `/orders?store_id=&customer_id=&driver_id=&status=&from=&to=` · `/orders/{id}` |
| GET | `/fleet/vehicles` · `/fleet/drivers` · `/fleet/live` |
| GET | `/finance/summary` · `/finance/stores` · `/finance/commissions` |
| GET/PUT | `/settings` |

The route table in `backend/routes/api.php` is the source of truth; feature tests in `backend/tests/Feature` exercise the isolation and lifecycle rules end-to-end.
