<?php

/*
|--------------------------------------------------------------------------
| Rabbish domain configuration
|--------------------------------------------------------------------------
| Store roles → permission keys. Checked by the `permission:` middleware
| (App\Http\Middleware\EnsureStorePermission) and by policies.
*/

return [

    'store_permissions' => [
        'owner' => ['*'],
        'manager' => [
            'dashboard.view', 'inventory.view', 'inventory.manage',
            'orders.view', 'orders.manage', 'deliveries.assign',
            'fleet.view', 'fleet.manage', 'finance.view',
            'staff.manage', 'support.reply',
        ],
        'inventory' => [
            'dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view',
        ],
        'sales' => [
            'dashboard.view', 'inventory.view', 'orders.view', 'orders.manage',
            'deliveries.assign', 'fleet.view', 'support.reply',
        ],
    ],

    // Stock held for an unconfirmed (pending) order before it auto-releases.
    'reservation_minutes' => 30,

    // Orders in `delivered` auto-complete after this many hours.
    'auto_complete_hours' => 24,

    // Max delivery attempts before an order is returned to the store.
    'max_delivery_attempts' => 2,

    // Driver location ping interval the apps should use (seconds).
    'location_ping_seconds' => 15,

    'otp' => [
        'driver' => env('OTP_DRIVER', 'log'),
        'ttl_minutes' => (int) env('OTP_TTL_MINUTES', 5),
        'max_attempts' => 5,
        'length' => 6,
    ],

    // First admin account, created by the seeder.
    'admin' => [
        'email' => env('ADMIN_EMAIL') ?: 'admin@rabbish.ly',
        'phone' => env('ADMIN_PHONE') ?: '+218910000000',
        'password' => env('ADMIN_PASSWORD'),
    ],

    // Identity papers of applicants; must never be a public disk.
    'private_disk' => env('PRIVATE_DISK', 'local'),

    'subscription' => [
        // Days after the end date during which nothing is blocked yet.
        'grace_days' => (int) env('SUBSCRIPTION_GRACE_DAYS', 3),
        'reminder_days' => [7, 3, 1],
    ],

    // Platform defaults; overridable per store and via platform_settings.
    'defaults' => [
        'commission_rate_bp' => 500,          // 5.00 %
        'delivery_base_fee' => 10_000,         // 10.000 LYD (money stored in dirhams)
        'delivery_per_km_fee' => 1_000,        // 1.000 LYD per km
        'delivery_max_km' => 60,
        'cancellation_window_min' => 15,
    ],
];
