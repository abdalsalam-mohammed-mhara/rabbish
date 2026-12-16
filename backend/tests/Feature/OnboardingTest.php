<?php

namespace Tests\Feature;

use App\Enums\UserType;
use App\Models\AccountApplication;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Part;
use App\Models\Store;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Services\Google\GoogleIdentity;
use App\Services\Google\GoogleTokenVerifier;
use App\Services\SubscriptionService;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class OnboardingTest extends TestCase
{
    /** Google sign-in with a stubbed verifier → bearer token. */
    private function google(string $app, string $sub = 'g-1', ?string $email = 'new@gmail.com'): string
    {
        $this->mock(GoogleTokenVerifier::class)->shouldReceive('verify')->andReturn(new GoogleIdentity($sub, $email, 'مستخدم جديد'));
        $this->app['auth']->forgetGuards();

        return $this->postJson('/api/v1/auth/google', ['id_token' => 'x', 'app' => $app])->assertOk()->json('data.token');
    }

    private function api(string $token): static
    {
        $this->app['auth']->forgetGuards();

        return $this->withToken($token);
    }

    private function verifyPhone(string $token, string $phone): \Illuminate\Testing\TestResponse
    {
        $code = $this->api($token)->postJson('/api/v1/auth/phone/request', ['phone' => $phone])->assertOk()->json('data.dev_code');
        $this->assertMatchesRegularExpression('/^\d{6}$/', $code);

        return $this->api($token)->postJson('/api/v1/auth/phone/verify', ['phone' => $phone, 'code' => $code]);
    }

    private function admin(): User
    {
        return User::where('type', UserType::Admin)->firstOrFail();
    }

    private function plan(string $audience): SubscriptionPlan
    {
        return SubscriptionPlan::where('audience', $audience)->where('price', '>', 0)->orderBy('sort')->firstOrFail();
    }

    private array $storeForm = [
        'applicant_name' => 'سعيد التاجر', 'name_ar' => 'رابش الاختبار', 'name_en' => 'Test Salvage', 'city' => 'طرابلس',
        'address' => 'شارع الاختبار', 'lat' => 32.88, 'lng' => 13.19,
    ];

    public function test_store_owner_signs_up_waits_and_is_activated_with_a_subscription(): void
    {
        Storage::fake('local');
        $token = $this->google('store');
        $this->api($token)->getJson('/api/v1/auth/me')->assertJsonPath('data.onboarding', 'phone');
        // Nothing is reachable before approval.
        $this->api($token)->getJson('/api/v1/store/parts')->assertStatus(403)->assertJsonPath('code', 'awaiting_approval');
        $this->api($token)->postJson('/api/v1/auth/application', $this->storeForm)->assertStatus(403);

        $this->verifyPhone($token, '+218911112233')->assertOk()->assertJsonPath('data.user.onboarding', 'application');
        $this->api($token)->getJson('/api/v1/store/parts')->assertStatus(403)->assertJsonPath('code', 'awaiting_approval');

        $id = $this->api($token)->post('/api/v1/auth/application', $this->storeForm + [
            'plan_id' => $this->plan('store')->id, 'documents' => [UploadedFile::fake()->image('id.jpg')],
        ], ['Accept' => 'application/json'])->assertCreated()->assertJsonMissingPath('data.documents')->json('data.id');
        $this->api($token)->postJson('/api/v1/auth/application', $this->storeForm)->assertStatus(409)->assertJsonPath('code', 'already_applied');
        $this->api($token)->getJson('/api/v1/auth/me')->assertJsonPath('data.onboarding', 'pending');
        // An applicant cannot use admin endpoints to approve themselves.
        $this->api($token)->postJson("/api/v1/admin/applications/$id/approve", [])->assertStatus(403);

        $this->assertDatabaseHas('notifications', ['user_id' => $this->admin()->id, 'type' => 'application.new']);
        $this->flushHeaders()->actingAsType($this->admin());
        $this->get("/api/v1/admin/applications/$id/documents/0")->assertOk();
        $this->postJson("/api/v1/admin/applications/$id/contacted", ['note' => 'اتفقنا على الباقة'])->assertJsonPath('data.status', 'contacted');
        $this->postJson("/api/v1/admin/applications/$id/approve", ['plan_id' => $this->plan('driver')->id, 'payment_method' => 'cash'])
            ->assertStatus(422)->assertJsonPath('code', 'plan_mismatch');
        $this->assertDatabaseMissing('stores', ['name_ar' => 'رابش الاختبار']); // the failed approval rolled back
        $this->postJson("/api/v1/admin/applications/$id/approve", ['plan_id' => $this->plan('store')->id, 'payment_method' => 'cash', 'amount_paid' => 75000])
            ->assertOk()->assertJsonPath('data.status', 'approved');
        $this->postJson("/api/v1/admin/applications/$id/approve", ['plan_id' => $this->plan('store')->id, 'payment_method' => 'cash'])->assertStatus(409);

        $this->api($token)->getJson('/api/v1/auth/me')->assertJsonPath('data.onboarding', 'active')
            ->assertJsonPath('data.role', 'owner')->assertJsonPath('data.subscription.valid', true);
        $this->api($token)->getJson('/api/v1/store/parts')->assertOk()->assertJsonPath('meta.total', 0);
        $this->assertDatabaseHas('subscriptions', ['amount_paid' => 75000, 'store_id' => Store::where('name_ar', 'رابش الاختبار')->value('id')]);
    }

    public function test_driver_is_rejected_reapplies_and_is_linked_to_a_store(): void
    {
        $token = $this->google('driver');
        $this->verifyPhone($token, '+218921112233')->assertOk();
        $form = ['applicant_name' => 'سائق جديد', 'city' => 'طرابلس', 'license_no' => 'LY-1', 'license_expiry' => now()->addYear()->toDateString(),
            'vehicle_type' => 'car', 'vehicle_make' => 'Kia', 'vehicle_model' => 'Rio', 'plate_no' => '5-999'];
        $first = $this->api($token)->postJson('/api/v1/auth/application', $form)->assertCreated()->json('data.id');

        $this->flushHeaders()->actingAsType($this->admin())->postJson("/api/v1/admin/applications/$first/reject", ['reason' => 'الرخصة غير واضحة'])->assertOk();
        $this->api($token)->getJson('/api/v1/auth/me')->assertJsonPath('data.onboarding', 'rejected')->assertJsonPath('data.application.rejection_reason', 'الرخصة غير واضحة');
        $second = $this->api($token)->postJson('/api/v1/auth/application', $form)->assertCreated()->json('data.id');

        $body = ['plan_id' => $this->plan('driver')->id, 'payment_method' => 'cash'];
        $this->flushHeaders()->actingAsType($this->admin())->postJson("/api/v1/admin/applications/$second/approve", $body)->assertStatus(422);
        $this->postJson("/api/v1/admin/applications/$second/approve", $body + ['store_id' => 2])->assertOk();

        $this->api($token)->getJson('/api/v1/driver/dashboard')->assertOk();
        $driver = Driver::withoutGlobalScopes()->where('license_no', 'LY-1')->firstOrFail();
        $this->assertSame(2, $driver->store_id);
        $this->assertNotNull($driver->current_vehicle_id);
        $this->api($token)->postJson('/api/v1/driver/shift/start')->assertSuccessful();
        $this->api($token)->postJson('/api/v1/driver/shift/end')->assertSuccessful();

        $driver->update(['subscription_ends_at' => now()->subDays(10)]);
        $this->api($token)->postJson('/api/v1/driver/shift/start')->assertStatus(402)->assertJsonPath('code', 'subscription_expired');
    }

    public function test_customer_google_account_joins_the_existing_phone_account(): void
    {
        $old = User::where('type', UserType::Customer)->whereHas('addresses')->firstOrFail();
        $token = $this->google('customer');
        $this->api($token)->getJson('/api/v1/customer/orders')->assertStatus(403)->assertJsonPath('code', 'phone_required');

        $res = $this->verifyPhone($token, $old->phone)->assertOk();
        $this->assertSame($old->id, $res->json('data.user.id'));
        $this->assertNotNull($res->json('data.token'));
        $this->api($res->json('data.token'))->getJson('/api/v1/customer/orders')->assertOk();
        $this->api($token)->getJson('/api/v1/auth/me')->assertStatus(401); // the temporary account is gone
        $this->assertSame('g-1', $old->fresh()->google_id);
    }

    public function test_google_cannot_take_over_staff_or_google_linked_accounts(): void
    {
        $owner = $this->staffOf(1, 'owner');
        $token = $this->google('store');
        $this->api($token)->postJson('/api/v1/auth/phone/request', ['phone' => $owner->phone])->assertStatus(422)->assertJsonPath('code', 'phone_taken');

        $customer = User::where('type', UserType::Customer)->firstOrFail();
        $customer->update(['google_id' => 'someone-else']);
        $token = $this->google('customer', 'g-2', 'other@gmail.com');
        $this->api($token)->postJson('/api/v1/auth/phone/request', ['phone' => $customer->phone])->assertStatus(422);
    }

    public function test_same_person_can_hold_a_customer_and_a_store_account(): void
    {
        $phone = '+218911119999';
        $this->verifyPhone($this->google('customer'), $phone)->assertOk();
        $this->verifyPhone($this->google('store'), $phone)->assertOk()->assertJsonPath('data.user.type', 'store_staff');
        $this->assertSame(2, User::where('phone', $phone)->count());
        $this->assertSame(2, User::where('google_id', 'g-1')->count());
    }

    public function test_google_is_refused_when_not_configured_or_invalid(): void
    {
        config(['services.google.client_ids' => []]);
        $this->postJson('/api/v1/auth/google', ['id_token' => 'x', 'app' => 'customer'])->assertStatus(503)->assertJsonPath('code', 'google_not_configured');

        [$private, $jwks] = $this->rsaKey();
        \Illuminate\Support\Facades\Http::fake(['www.googleapis.com/*' => \Illuminate\Support\Facades\Http::response($jwks)]);
        config(['services.google.client_ids' => ['our-client']]);
        $sign = fn (array $c) => \Firebase\JWT\JWT::encode($c + ['iss' => 'https://accounts.google.com', 'aud' => 'our-client', 'sub' => '77',
            'email' => 'Real@Gmail.com', 'email_verified' => true, 'name' => 'Real', 'exp' => time() + 600], $private, 'RS256', 'k1');
        $post = fn (string $t) => $this->postJson('/api/v1/auth/google', ['id_token' => $t, 'app' => 'customer']);

        $post($sign(['aud' => 'another-app']))->assertStatus(401);
        $post($sign(['iss' => 'https://evil.example']))->assertStatus(401);
        $post($sign(['exp' => time() - 600]))->assertStatus(401);
        $post('not-a-token')->assertStatus(401);
        $post($sign([]))->assertOk()->assertJsonPath('data.user.email', 'real@gmail.com')->assertJsonPath('data.user.onboarding', 'phone');
        // An unverified address must not be stored or matched.
        $post($sign(['sub' => '78', 'email_verified' => false]))->assertOk()->assertJsonPath('data.user.email', null);
    }

    public function test_email_codes_do_not_prove_the_phone_or_merge_accounts(): void
    {
        Mail::fake();
        config(['rabbish.otp.driver' => 'mail']);
        $old = User::where('type', UserType::Customer)->firstOrFail();
        $token = $this->google('customer');
        $this->api($token)->postJson('/api/v1/auth/phone/request', ['phone' => $old->phone])->assertStatus(422);

        $phone = '+218911110000';
        $this->api($token)->postJson('/api/v1/auth/phone/request', ['phone' => $phone])->assertOk()->assertJsonPath('data.channel', 'email')->assertJsonMissingPath('data.dev_code');
        $code = null;
        Mail::assertSent(\App\Mail\VerificationCodeMail::class, function ($m) use (&$code) {
            $code = $m->code;

            return $m->hasTo('new@gmail.com');
        });
        $this->api($token)->postJson('/api/v1/auth/phone/verify', ['phone' => $phone, 'code' => $code])->assertOk();
        $this->assertNull(User::where('phone', $phone)->firstOrFail()->phone_verified_at);
    }

    public function test_expired_store_is_hidden_and_blocked_but_finishes_its_orders(): void
    {
        $store = Store::findOrFail(1);
        $part = Part::withoutGlobalScopes()->where('store_id', 1)->where('status', 'active')->firstOrFail();
        $this->getJson("/api/v1/catalog/parts/{$part->id}")->assertOk();

        $store->update(['subscription_ends_at' => now()->subDay()]);   // inside the grace period
        $this->getJson("/api/v1/catalog/parts/{$part->id}")->assertOk();
        $store->update(['subscription_ends_at' => now()->subDays(4)]);
        $this->getJson("/api/v1/catalog/parts/{$part->id}")->assertNotFound();
        $this->getJson('/api/v1/catalog/stores/1')->assertNotFound();

        $this->actingAsType($this->staffOf(1, 'owner'));
        $this->postJson('/api/v1/store/parts', [])->assertStatus(402);
        $this->postJson('/api/v1/store/fleet/drivers', [])->assertStatus(402);
        $this->getJson('/api/v1/store/orders')->assertOk();
        $order = Order::withoutGlobalScopes()->where('store_id', 1)->where('status', 'pending')->first();
        if ($order) {
            $this->postJson("/api/v1/store/orders/{$order->id}/accept")->assertOk();
        }

        $this->actingAsType($this->admin())->postJson('/api/v1/admin/subscriptions', [
            'store_id' => 1, 'plan_id' => $this->plan('store')->id, 'payment_method' => 'bank_transfer', 'amount_paid' => 75000,
        ])->assertCreated();
        $this->getJson("/api/v1/catalog/parts/{$part->id}")->assertOk();
    }

    public function test_renewal_extends_and_cancel_ends_access(): void
    {
        $store = Store::findOrFail(1);
        $service = app(SubscriptionService::class);
        $plan = $this->plan('store');
        $store->update(['subscription_ends_at' => null]);
        $store->subscriptions()->delete();

        $a = $service->grant($store, $plan, ['payment_method' => 'cash'], $this->admin());
        $b = $service->grant($store, $plan, ['payment_method' => 'free'], $this->admin());
        $this->assertEqualsWithDelta(60, now()->diffInDays($store->fresh()->subscription_ends_at), 0.1);
        $this->assertSame(0, $b->amount_paid);
        $service->cancel($b);
        $this->assertTrue($store->fresh()->subscription_ends_at->equalTo($a->ends_at));
        $service->cancel($a);
        $this->assertFalse($store->fresh()->subscriptionValid());
    }

    public function test_plan_limits_and_reminders(): void
    {
        $store = Store::findOrFail(1);
        $sub = $store->currentSubscription();
        $sub->plan->update(['max_drivers' => 2]);
        $this->actingAsType($this->staffOf(1, 'owner'))->postJson('/api/v1/store/fleet/drivers', [
            'name' => 'x', 'phone' => '+218911234567', 'password' => 'password1', 'license_no' => 'L', 'license_expiry' => now()->addYear()->toDateString(),
        ])->assertStatus(402)->assertJsonPath('code', 'plan_limit');

        $sub->update(['ends_at' => now()->addDays(3)]);
        $store->update(['subscription_ends_at' => $sub->ends_at]);
        $service = app(SubscriptionService::class);
        $service->runDaily();
        $service->runDaily();
        $this->assertSame(1, \DB::table('notifications')->where('type', 'subscription.expiring')->where('user_id', $store->owner_user_id)->count());
        $this->travel(5)->days();
        $service->runDaily();
        $this->assertSame('expired', $sub->fresh()->status);
    }

    public function test_account_deletion_anonymises_the_customer_and_devices_follow_the_signed_in_user(): void
    {
        $a = User::where('type', UserType::Customer)->whereDoesntHave('orders')->first() ?? User::create(['type' => UserType::Customer, 'name' => 'x', 'phone' => '+218911000999']);
        $b = $this->staffOf(1, 'owner');
        $device = ['token' => 'tok', 'platform' => 'android', 'app' => 'customer'];
        $this->actingAsType($a)->postJson('/api/v1/auth/device-tokens', $device)->assertOk();
        $this->actingAsType($b)->postJson('/api/v1/auth/device-tokens', ['app' => 'store'] + $device)->assertOk();
        $this->assertDatabaseMissing('device_tokens', ['user_id' => $a->id]);

        $this->actingAsType($a)->deleteJson('/api/v1/auth/account')->assertOk()->assertJsonPath('data.deleted', true);
        $this->assertNull($a->fresh()->phone);
        $this->actingAsType($b)->deleteJson('/api/v1/auth/account')->assertOk()->assertJsonPath('data.requested', true);
        $this->assertNotNull($b->fresh()->phone);
    }

    public function test_admin_settings_are_stored_whole_and_enforced(): void
    {
        $this->actingAsType($this->admin())->putJson('/api/v1/admin/settings', [
            'payments' => ['methods' => ['cash_on_delivery', 'wallet']], 'general' => ['maintenance_mode' => true],
        ])->assertOk();
        $this->getJson('/api/v1/app-config')->assertOk()->assertJsonPath('data.payment_methods', ['cash_on_delivery', 'wallet'])->assertJsonPath('data.maintenance', true);

        $customer = User::where('type', UserType::Customer)->whereHas('addresses')->with('addresses')->firstOrFail();
        $part = Part::withoutGlobalScopes()->sellable()->whereHas('store', fn ($s) => $s->where('city', $customer->addresses[0]->city))->firstOrFail();
        $this->actingAsType($customer)->postJson('/api/v1/customer/checkout', [
            'items' => [['part_id' => $part->id, 'quantity' => 1]], 'address_id' => $customer->addresses[0]->id, 'payment_method' => 'cash_on_delivery',
        ])->assertStatus(503)->assertJsonPath('code', 'maintenance');
    }

    public function test_store_goes_live_only_with_a_subscription(): void
    {
        $this->actingAsType($this->admin());
        $plan = SubscriptionPlan::where('audience', 'store')->where('is_active', true)->firstOrFail();
        $pay = ['plan_id' => $plan->id, 'payment_method' => 'cash', 'amount_paid' => $plan->price];
        $new = fn (int $n, array $extra = []) => $this->postJson('/api/v1/admin/stores', [
            'name_ar' => "محل $n", 'name_en' => "Store $n", 'city' => 'طرابلس', 'phone' => "+21891700000$n", 'lat' => 32.9, 'lng' => 13.2,
            'owner_name' => 'مالك', 'owner_phone' => "+21891700000$n", 'owner_password' => 'a-long-test-password',
        ] + $extra);

        $id = $new(1)->assertCreated()->assertJsonPath('data.status', 'pending')->json('data.id');
        $this->postJson("/api/v1/admin/stores/$id/approve")->assertStatus(422)->assertJsonValidationErrors('plan_id');
        $this->postJson("/api/v1/admin/stores/$id/activate")->assertStatus(409);
        $this->postJson("/api/v1/admin/stores/$id/approve", $pay)->assertOk()->assertJsonPath('data.status', 'active');
        $this->assertNotNull(Store::findOrFail($id)->subscription_ends_at);
        $this->postJson("/api/v1/admin/stores/$id/suspend", ['reason' => 'x'])->assertOk();
        $this->postJson("/api/v1/admin/stores/$id/activate")->assertOk();

        // Renewed early: the old period no longer shows as ending soon.
        $expiring = fn () => $this->getJson('/api/v1/admin/subscriptions?status=expiring')->assertOk()->json('meta.expiring');
        $before = $expiring();
        Store::findOrFail($id)->currentSubscription()->update(['ends_at' => now()->addDays(3)]);
        $this->assertSame($before + 1, $expiring());
        $this->postJson('/api/v1/admin/subscriptions', ['store_id' => $id] + $pay)->assertCreated();
        $this->assertSame($before, $expiring());

        $new(2, ['activate' => true])->assertStatus(422)->assertJsonValidationErrors('plan_id');
        $live = $new(2, ['activate' => true] + $pay)->assertCreated()->json('data.id');
        $this->assertNotNull(Store::findOrFail($live)->subscription_ends_at);

        $this->putJson('/api/v1/admin/settings', ['policies' => ['returns_en' => '']])->assertOk()->assertJsonPath('data', fn ($d) => $d['policies.returns_en'] === ''); // text can be cleared
    }

    public function test_admin_signs_in_from_the_web_dashboard_only(): void
    {
        $admin = $this->admin();
        $admin->update(['password' => 'a-long-test-password']);
        foreach ([$admin->phone, $admin->email] as $login) {
            $try = fn (string $app) => $this->postJson('/api/v1/auth/login', ['login' => $login, 'password' => 'a-long-test-password', 'app' => $app]);
            $try('store')->assertStatus(422);
            $try('driver')->assertStatus(422);
            $try('customer')->assertStatus(422);
            $try('admin')->assertOk()->assertJsonPath('data.user.type', 'admin');
        }
        $this->postJson('/api/v1/auth/google', ['id_token' => 'x', 'app' => 'admin'])->assertStatus(422);

        // The other way round: app accounts never reach the dashboard API.
        foreach ([UserType::Customer, UserType::StoreStaff, UserType::Driver] as $type) {
            $this->actingAsType(User::where('type', $type)->firstOrFail())->getJson('/api/v1/admin/stores')->assertStatus(403);
        }
    }

    private function rsaKey(): array
    {
        $args = ['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA];
        foreach (array_filter([getenv('OPENSSL_CONF') ?: null, dirname(PHP_BINARY).'/extras/ssl/openssl.cnf']) as $conf) {
            if (is_file($conf)) {
                $args['config'] = $conf;
            }
        }
        $key = openssl_pkey_new($args) ?: $this->markTestSkipped('OpenSSL cannot generate a key here.');
        openssl_pkey_export($key, $pem, null, $args);
        $d = openssl_pkey_get_details($key)['rsa'];
        $b64 = fn ($v) => rtrim(strtr(base64_encode($v), '+/', '-_'), '=');

        return [$pem, ['keys' => [['kty' => 'RSA', 'alg' => 'RS256', 'use' => 'sig', 'kid' => 'k1', 'n' => $b64($d['n']), 'e' => $b64($d['e'])]]]];
    }
}
