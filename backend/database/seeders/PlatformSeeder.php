<?php

namespace Database\Seeders;

use App\Enums\UserType;
use App\Models\PlatformSetting;
use App\Models\User;
use Illuminate\Database\Seeder;
use RuntimeException;

class PlatformSeeder extends Seeder
{
    public function run(): void
    {
        $password = config('rabbish.admin.password');
        if (app()->isProduction() && strlen((string) $password) < 10) {
            throw new RuntimeException('Set ADMIN_EMAIL, ADMIN_PHONE and ADMIN_PASSWORD (10+ characters) in .env before seeding production.');
        }
        User::create([
            'name' => 'إدارة منصة رابش', 'phone' => config('rabbish.admin.phone'), 'email' => config('rabbish.admin.email'),
            'password' => $password ?: 'password', 'type' => UserType::Admin,
        ]);

        $settings = [
            'delivery.max_km' => 60,
            'delivery.default_base_fee' => 10000,
            'delivery.default_per_km_fee' => 1000,
            'delivery.max_attempts' => 2,
            'commission.default_bp' => 500,
            'payments.methods' => ['cash_on_delivery'],
            'orders.reservation_minutes' => 30,
            'notifications.push_enabled' => true,
            'notifications.sms_enabled' => true,
            'general.support_phone' => '+218910000000',
            'general.maintenance_mode' => false,
            'policies.returns_ar' => 'يحق للزبون إرجاع القطعة خلال 3 أيام من الاستلام إذا لم تطابق الوصف، بشرط عدم تركيبها أو العبث بها.',
            'policies.returns_en' => 'Parts may be returned within 3 days of delivery if they do not match the listing, provided they were not installed or tampered with.',
        ];
        foreach ($settings as $key => $value) {
            PlatformSetting::create(['key' => $key, 'value' => $value]);
        }
    }
}
