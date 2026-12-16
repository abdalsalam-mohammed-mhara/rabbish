<?php

namespace Database\Seeders;

use App\Enums\UserType;
use App\Models\Store;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Services\SubscriptionService;
use Illuminate\Database\Seeder;

/** Demo only: subscriptions for the seeded stores and a few join requests waiting for review. */
class OnboardingSeeder extends Seeder
{
    public function run(SubscriptionService $subscriptions): void
    {
        $admin = User::where('type', UserType::Admin)->firstOrFail();
        $plans = SubscriptionPlan::where('audience', 'store')->orderBy('sort')->get();

        foreach (Store::where('status', 'active')->orderBy('id')->get() as $i => $store) {
            $plan = $plans[[1, 2, 1, 2][$i % 4]];
            $sub = $subscriptions->grant($store, $plan, ['payment_method' => $i % 2 ? 'bank_transfer' : 'cash'], $admin);
            // Started earlier, so the dashboard shows a mix of fresh and soon-to-end periods.
            $start = now()->subDays([25, 120, 4, 300][$i % 4]);
            $sub->update(['starts_at' => $start, 'ends_at' => $start->copy()->addDays($plan->duration_days), 'created_at' => $start]);
            $store->update(['subscription_ends_at' => $sub->ends_at]);
        }

        $applicants = [
            [UserType::StoreStaff, 'طارق الفيتوري', '+218912340001', 'pending', [
                'name_ar' => 'رابش تاجوراء', 'name_en' => 'Tajoura Salvage', 'city' => 'طرابلس', 'address' => 'تاجوراء، طريق الشط',
                'lat' => 32.8817, 'lng' => 13.3506, 'commercial_reg_no' => 'CR-30991', 'note' => 'لدينا قرابة 400 قطعة جاهزة للعرض.',
            ]],
            [UserType::StoreStaff, 'وليد بن حليم', '+218923450002', 'contacted', [
                'name_ar' => 'رابش الزاوية الحديث', 'name_en' => 'Zawiya Modern Salvage', 'city' => 'الزاوية', 'address' => 'الطريق الساحلي، قرب المصفاة',
                'lat' => 32.7571, 'lng' => 12.7278, 'commercial_reg_no' => null, 'note' => null,
            ]],
            [UserType::Driver, 'أنس المجبري', '+218944560003', 'pending', [
                'city' => 'بنغازي', 'license_no' => 'LY-774120', 'license_expiry' => now()->addYears(3)->toDateString(),
                'vehicle_type' => 'pickup', 'vehicle_make' => 'Toyota', 'vehicle_model' => 'Hilux', 'plate_no' => '8-77120', 'note' => 'متفرغ للعمل مساءً.',
            ]],
        ];
        foreach ($applicants as [$type, $name, $phone, $status, $data]) {
            $user = User::create(['type' => $type, 'name' => $name, 'phone' => $phone, 'phone_verified_at' => now()]);
            $user->applications()->create([
                'kind' => $type === UserType::Driver ? 'driver' : 'store', 'status' => $status, 'data' => ['applicant_name' => $name] + $data,
                'documents' => [], 'contacted_at' => $status === 'contacted' ? now()->subHours(5) : null,
                'admin_note' => $status === 'contacted' ? 'تم الاتصال، سيحضر صباح الأحد لدفع الاشتراك.' : null,
            ]);
        }
    }
}
