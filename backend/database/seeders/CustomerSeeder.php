<?php

namespace Database\Seeders;

use App\Enums\UserType;
use App\Models\User;
use App\Models\VehicleModel;
use Illuminate\Database\Seeder;

class CustomerSeeder extends Seeder
{
    public function run(): void
    {
        $customers = [
            ['أحمد الزاوي', '+218913456789', 'طرابلس', 'حي الأندلس', 'شارع جرابة', 32.8790, 13.1350, 'Hilux', 2019],
            ['فاطمة بن سليمان', '+218924567890', 'طرابلس', 'سوق الجمعة', 'قرب مستشفى معيتيقة', 32.8930, 13.2760, 'Elantra', 2020],
            ['يوسف الفيتوري', '+218945678901', 'بنغازي', 'الفويهات', 'شارع الصين', 32.0870, 20.0600, 'Patrol', 2016],
            ['مريم الشيباني', '+218916789012', 'مصراتة', 'الزروق', 'خلف مصرف الجمهورية', 32.3760, 15.0920, 'Corolla', 2017],
            ['عبدالرحمن الككلي', '+218927890123', 'طرابلس', 'عين زارة', 'الطريق الدائري الثالث', 32.8020, 13.2400, 'Sportage', 2018],
            ['سارة المنفي', '+218948901234', 'بنغازي', 'السلماني', 'شارع جمال عبدالناصر', 32.1050, 20.0770, 'Land Cruiser', 2016],
        ];

        foreach ($customers as [$name, $phone, $city, $district, $street, $lat, $lng, $car, $year]) {
            $user = User::create(['name' => $name, 'phone' => $phone, 'type' => UserType::Customer, 'phone_verified_at' => now()]);
            $user->addresses()->create(['label' => 'المنزل', 'city' => $city, 'district' => $district, 'street' => $street, 'lat' => $lat, 'lng' => $lng, 'is_default' => true]);
            $user->addresses()->create(['label' => 'العمل', 'city' => $city, 'district' => 'وسط المدينة', 'street' => null, 'lat' => $lat + 0.01, 'lng' => $lng - 0.012]);

            $model = VehicleModel::with('engines')->where('name_en', $car)->firstOrFail();
            $user->vehicles()->create(['vehicle_model_id' => $model->id, 'year' => $year, 'engine_id' => $model->engines->first()?->id, 'nickname' => 'سيارتي', 'is_default' => true]);
        }
    }
}
