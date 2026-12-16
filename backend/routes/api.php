<?php

use App\Http\Controllers\Admin;
use App\Http\Controllers\ApplicationController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\CatalogController;
use App\Http\Controllers\Customer;
use App\Http\Controllers\Driver;
use App\Http\Controllers\Store;
use Illuminate\Support\Facades\Route;

/*
| All routes are prefixed with /api/v1 (see bootstrap/app.php).
| Audience prefixes: /customer, /store, /driver, /admin — see docs/ARCHITECTURE.md §6.
*/

// ── Auth ───────────────────────────────────────────────────────────────
Route::prefix('auth')->group(function () {
    Route::post('otp/request', [AuthController::class, 'requestOtp'])->middleware('throttle:otp');
    Route::post('otp/verify', [AuthController::class, 'verifyOtp'])->middleware('throttle:otp');
    Route::post('google', [AuthController::class, 'google'])->middleware('throttle:20,1');
    Route::post('login', [AuthController::class, 'login'])->middleware('throttle:10,1');
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::post('logout', [AuthController::class, 'logout']);
        Route::post('device-tokens', [AuthController::class, 'registerDevice']);
        Route::post('phone/request', [AuthController::class, 'requestPhone'])->middleware('throttle:otp');
        Route::post('phone/verify', [AuthController::class, 'verifyPhone'])->middleware('throttle:otp');
        Route::post('application', [ApplicationController::class, 'store'])->middleware('throttle:10,1');
        Route::delete('account', [AuthController::class, 'deleteAccount'])->middleware('throttle:5,1');
    });
});

// ── Public catalog ─────────────────────────────────────────────────────
Route::prefix('catalog')->controller(CatalogController::class)->group(function () {
    Route::get('makes', 'makes');
    Route::get('makes/{make}/models', 'models');
    Route::get('models/{model}/engines', 'engines');
    Route::get('categories', 'categories');
    Route::get('parts', 'parts');
    Route::get('parts/{id}', 'part');
    Route::get('stores', 'stores');
    Route::get('stores/{id}', 'store');
});
Route::get('plans', [ApplicationController::class, 'plans']);
Route::get('app-config', [ApplicationController::class, 'appConfig']);

// ── Customer app ───────────────────────────────────────────────────────
Route::prefix('customer')->middleware(['auth:sanctum', 'actor:customer'])->group(function () {
    Route::get('profile', [Customer\ProfileController::class, 'show']);
    Route::put('profile', [Customer\ProfileController::class, 'update']);
    Route::apiResource('addresses', Customer\AddressController::class)->except('show');
    Route::apiResource('vehicles', Customer\GarageController::class)->except('show');
    Route::post('cart/quote', [Customer\CheckoutController::class, 'quote']);
    Route::post('checkout', [Customer\CheckoutController::class, 'store']);
    Route::get('orders', [Customer\OrderController::class, 'index']);
    Route::get('orders/{order}', [Customer\OrderController::class, 'show']);
    Route::post('orders/{order}/cancel', [Customer\OrderController::class, 'cancel']);
    Route::get('orders/{order}/tracking', [Customer\OrderController::class, 'tracking']);
    Route::get('tickets', [Customer\TicketController::class, 'index']);
    Route::post('tickets', [Customer\TicketController::class, 'store']);
    Route::get('tickets/{ticket}', [Customer\TicketController::class, 'show']);
    Route::post('tickets/{ticket}/messages', [Customer\TicketController::class, 'reply']);
    Route::get('notifications', [Customer\NotificationController::class, 'index']);
    Route::post('notifications/{id}/read', [Customer\NotificationController::class, 'read']);
});

// ── Store app (staff; data scoped to the staff member's store) ─────────
Route::prefix('store')->middleware(['auth:sanctum', 'actor:store_staff', 'store.scope'])->group(function () {
    Route::get('dashboard', Store\DashboardController::class)->middleware('permission:dashboard.view');

    Route::middleware('permission:inventory.view')->group(function () {
        Route::get('parts', [Store\PartController::class, 'index']);
        Route::get('parts/{part}', [Store\PartController::class, 'show']);
        Route::get('parts/{part}/movements', [Store\PartController::class, 'movements']);
        Route::get('donor-vehicles', [Store\DonorVehicleController::class, 'index']);
    });
    Route::middleware(['permission:inventory.manage', 'subscribed'])->group(function () {
        Route::post('parts', [Store\PartController::class, 'store']);
        Route::put('parts/{part}', [Store\PartController::class, 'update']);
        Route::post('parts/{part}/archive', [Store\PartController::class, 'archive']);
        Route::post('parts/{part}/images', [Store\PartController::class, 'uploadImages']);
        Route::delete('parts/{part}/images/{image}', [Store\PartController::class, 'deleteImage'])->whereNumber('image');
        Route::post('parts/{part}/stock', [Store\PartController::class, 'adjustStock']);
        Route::post('donor-vehicles', [Store\DonorVehicleController::class, 'store']);
        Route::put('donor-vehicles/{donorVehicle}', [Store\DonorVehicleController::class, 'update']);
    });

    Route::get('orders', [Store\OrderController::class, 'index'])->middleware('permission:orders.view');
    Route::get('orders/{order}', [Store\OrderController::class, 'show'])->middleware('permission:orders.view');
    Route::middleware('permission:orders.manage')->group(function () {
        foreach (['accept', 'reject', 'prepare', 'ready', 'complete', 'cancel'] as $action) {
            Route::post("orders/{order}/{$action}", [Store\OrderController::class, $action]);
        }
    });
    Route::middleware('permission:deliveries.assign')->group(function () {
        Route::post('orders/{order}/delivery', [Store\DeliveryController::class, 'assign']);
        Route::put('deliveries/{delivery}', [Store\DeliveryController::class, 'reassign']);
    });

    Route::middleware('permission:fleet.view')->group(function () {
        Route::get('fleet/live', [Store\FleetController::class, 'live']);
        Route::get('fleet/deliveries', [Store\FleetController::class, 'deliveries']);
        Route::get('fleet/vehicles', [Store\FleetController::class, 'vehicles']);
        Route::get('fleet/drivers', [Store\FleetController::class, 'drivers']);
        Route::get('fleet/issues', [Store\FleetController::class, 'issues']);
    });
    Route::middleware('permission:fleet.manage')->group(function () {
        Route::post('fleet/vehicles', [Store\FleetController::class, 'storeVehicle'])->middleware('subscribed');
        Route::put('fleet/vehicles/{vehicle}', [Store\FleetController::class, 'updateVehicle']);
        Route::post('fleet/drivers', [Store\FleetController::class, 'storeDriver'])->middleware('subscribed');
        Route::put('fleet/drivers/{driver}', [Store\FleetController::class, 'updateDriver']);
        Route::post('fleet/drivers/{driver}/assign-vehicle', [Store\FleetController::class, 'assignVehicle']);
        Route::put('fleet/issues/{issue}', [Store\FleetController::class, 'updateIssue']);
        Route::post('announcements', [Store\FleetController::class, 'announce']);
    });

    Route::middleware('permission:finance.view')->prefix('finance')->group(function () {
        Route::get('summary', [Store\FinanceController::class, 'summary']);
        Route::get('payments', [Store\FinanceController::class, 'payments']);
        Route::get('cash', [Store\FinanceController::class, 'cash']);
        Route::post('cash/{payment}/settle', [Store\FinanceController::class, 'settle']);
        Route::post('cash/driver/{driver}/settle', [Store\FinanceController::class, 'settleDriver']);
    });

    Route::middleware('permission:staff.manage')->group(function () {
        Route::get('staff', [Store\StaffController::class, 'index']);
        Route::post('staff', [Store\StaffController::class, 'store']);
        Route::put('staff/{staff}', [Store\StaffController::class, 'update']);
        Route::delete('staff/{staff}', [Store\StaffController::class, 'destroy']);
    });

    Route::get('notifications', [Customer\NotificationController::class, 'index']);
    Route::post('notifications/{id}/read', [Customer\NotificationController::class, 'read']);
    Route::get('settings', [Store\SettingsController::class, 'show']);
    Route::put('settings', [Store\SettingsController::class, 'update'])->middleware('permission:store.settings');

    Route::middleware('permission:support.reply')->group(function () {
        Route::get('tickets', [Store\TicketController::class, 'index']);
        Route::get('tickets/{ticket}', [Store\TicketController::class, 'show']);
        Route::post('tickets/{ticket}/messages', [Store\TicketController::class, 'reply']);
    });
});

// ── Driver app (internal fleet tool — no order pool) ───────────────────
Route::prefix('driver')->middleware(['auth:sanctum', 'actor:driver', 'store.scope'])->group(function () {
    Route::get('dashboard', [Driver\DriverController::class, 'dashboard']);
    Route::post('shift/start', [Driver\DriverController::class, 'startShift']);
    Route::post('shift/end', [Driver\DriverController::class, 'endShift']);
    Route::get('deliveries', [Driver\DeliveryController::class, 'index']);
    Route::get('deliveries/{delivery}', [Driver\DeliveryController::class, 'show']);
    Route::post('deliveries/{delivery}/acknowledge', [Driver\DeliveryController::class, 'acknowledge']);
    Route::post('deliveries/{delivery}/status', [Driver\DeliveryController::class, 'status']);
    Route::post('deliveries/{delivery}/complete', [Driver\DeliveryController::class, 'complete']);
    Route::post('deliveries/{delivery}/fail', [Driver\DeliveryController::class, 'fail']);
    Route::post('location', [Driver\DeliveryController::class, 'location'])->middleware('throttle:location');
    Route::get('vehicle', [Driver\VehicleController::class, 'show']);
    Route::post('vehicle/inspections', [Driver\VehicleController::class, 'inspect']);
    Route::post('vehicle/issues', [Driver\VehicleController::class, 'reportIssue']);
    Route::get('announcements', [Driver\DriverController::class, 'announcements']);
    Route::get('notifications', [Customer\NotificationController::class, 'index']);
    Route::post('notifications/{id}/read', [Customer\NotificationController::class, 'read']);
});

// ── Central admin ──────────────────────────────────────────────────────
Route::prefix('admin')->middleware(['auth:sanctum', 'actor:admin'])->group(function () {
    Route::get('overview', Admin\OverviewController::class);
    Route::apiResource('stores', Admin\StoreController::class)->except('destroy');
    Route::post('stores/{store}/approve', [Admin\StoreController::class, 'approve']);
    Route::post('stores/{store}/suspend', [Admin\StoreController::class, 'suspend']);
    Route::post('stores/{store}/activate', [Admin\StoreController::class, 'activate']);
    Route::get('stores/{store}/performance', [Admin\StoreController::class, 'performance']);
    Route::get('users', [Admin\UserController::class, 'index']);
    Route::put('users/{user}/status', [Admin\UserController::class, 'setStatus']);
    Route::controller(Admin\CatalogController::class)->prefix('catalog')
        ->whereIn('resource', ['categories', 'makes', 'models', 'engines'])->group(function () {
            Route::get('{resource}', 'index');
            Route::post('{resource}', 'store');
            Route::put('{resource}/{id}', 'update');
            Route::delete('{resource}/{id}', 'destroy');
        });
    Route::get('orders', [Admin\OrderController::class, 'index']);
    Route::get('orders/{id}', [Admin\OrderController::class, 'show']);
    Route::get('fleet/vehicles', [Admin\FleetController::class, 'vehicles']);
    Route::get('fleet/drivers', [Admin\FleetController::class, 'drivers']);
    Route::get('fleet/live', [Admin\FleetController::class, 'live']);
    Route::get('finance/summary', [Admin\FinanceController::class, 'summary']);
    Route::get('finance/stores', [Admin\FinanceController::class, 'stores']);
    Route::get('settings', [Admin\SettingsController::class, 'show']);
    Route::put('settings', [Admin\SettingsController::class, 'update']);

    // Join requests → subscription → activation
    Route::controller(Admin\ApplicationController::class)->prefix('applications')->group(function () {
        Route::get('/', 'index');
        Route::get('{application}', 'show');
        Route::get('{application}/documents/{index}', 'document')->whereNumber('index');
        Route::post('{application}/contacted', 'contacted');
        Route::post('{application}/approve', 'approve');
        Route::post('{application}/reject', 'reject');
    });
    Route::controller(Admin\SubscriptionController::class)->group(function () {
        Route::get('plans', 'plans');
        Route::post('plans', 'storePlan');
        Route::put('plans/{plan}', 'updatePlan');
        Route::delete('plans/{plan}', 'destroyPlan');
        Route::get('subscriptions', 'index');
        Route::post('subscriptions', 'store');
        Route::post('subscriptions/{subscription}/cancel', 'cancel');
    });
    Route::get('notifications', [Customer\NotificationController::class, 'index']);
    Route::post('notifications/{id}/read', [Customer\NotificationController::class, 'read']);
});
