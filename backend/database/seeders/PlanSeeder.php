<?php

namespace Database\Seeders;

use App\Models\SubscriptionPlan;
use Illuminate\Database\Seeder;

/** Starting plans. Prices are placeholders: the admin edits them from the dashboard → Plans. */
class PlanSeeder extends Seeder
{
    public function run(): void
    {
        $plans = [
            // audience, ar, en, description ar, description en, price LYD, days, max parts, max drivers
            ['store', 'الأساسية', 'Basic', 'للمحلات التي تبدأ البيع عبر التطبيق', 'For stores starting to sell online', 75, 30, 150, 2],
            ['store', 'الاحترافية', 'Professional', 'مخزون أكبر وأسطول توصيل خاص', 'Larger inventory with your own fleet', 150, 30, 1000, 10],
            ['store', 'السنوية المفتوحة', 'Unlimited yearly', 'بدون حدود، وتوفير شهرين', 'No limits, two months free', 1500, 365, null, null],
            ['driver', 'تجربة مجانية', 'Free trial', 'أسبوعان للتجربة', 'Two weeks to try it out', 0, 14, null, null],
            ['driver', 'شهرية', 'Monthly', 'اشتراك سائق لمدة شهر', 'One month driver subscription', 30, 30, null, null],
            ['driver', 'ربع سنوية', 'Quarterly', 'ثلاثة أشهر بسعر أوفر', 'Three months at a better price', 80, 90, null, null],
        ];
        foreach ($plans as $i => [$aud, $ar, $en, $dar, $den, $price, $days, $parts, $drivers]) {
            SubscriptionPlan::firstOrCreate(['audience' => $aud, 'name_en' => $en], [
                'name_ar' => $ar, 'description_ar' => $dar, 'description_en' => $den, 'price' => $price * 1000,
                'duration_days' => $days, 'max_parts' => $parts, 'max_drivers' => $drivers, 'sort' => $i,
            ]);
        }
    }
}
