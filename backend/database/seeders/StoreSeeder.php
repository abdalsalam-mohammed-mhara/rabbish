<?php

namespace Database\Seeders;

use App\Enums\UserType;
use App\Models\Category;
use App\Models\Engine;
use App\Models\Store;
use App\Models\User;
use App\Models\VehicleAssignment;
use App\Models\VehicleModel;
use App\Services\InventoryService;
use Illuminate\Database\Seeder;

class StoreSeeder extends Seeder
{
    public function run(InventoryService $inventory): void
    {
        $stores = [
            // name_ar, name_en, city, address, lat, lng, status, owner, phone prefix
            ['رابش الهضبة للقطع الأصلية', 'Al-Hadba Genuine Salvage', 'طرابلس', 'الهضبة الخضراء، بجانب جامع الهضبة', 32.8530, 13.2140, 'active', 'خالد العمري', '091200'],
            ['رابش السواني', 'Swani Auto Salvage', 'طرابلس', 'طريق السواني، الكيلو 9', 32.7760, 13.1270, 'active', 'سالم المهدي', '092200'],
            ['رابش الكيش – بنغازي', 'Al-Keesh Parts Benghazi', 'بنغازي', 'منطقة الكيش، شارع دبي', 32.0960, 20.0890, 'active', 'عمر بوقعيقيص', '094200'],
            ['رابش مصراتة الكبير', 'Misrata Grand Salvage', 'مصراتة', 'الطريق الساحلي، المنطقة الصناعية', 32.3550, 15.0780, 'active', 'محمود الزروق', '093200'],
            ['رابش جنزور', 'Janzour Salvage Yard', 'طرابلس', 'جنزور، شارع الشهداء', 32.8170, 13.0140, 'pending', 'نادر الككلي', '091300'],
        ];

        $partsBook = $this->partsBook();

        foreach ($stores as $s => [$ar, $en, $city, $addr, $lat, $lng, $status, $ownerName, $prefix]) {
            $owner = User::create(['name' => $ownerName, 'phone' => '+218'.substr($prefix, 1).'0001', 'password' => 'password', 'type' => UserType::StoreStaff]);
            $store = Store::create([
                'owner_user_id' => $owner->id, 'name_ar' => $ar, 'name_en' => $en, 'slug' => 'store-'.($s + 1),
                'phone' => '+218'.substr($prefix, 1).'0000', 'city' => $city, 'address' => $addr, 'lat' => $lat, 'lng' => $lng,
                'status' => $status, 'approved_at' => $status === 'active' ? now()->subMonths(6 - $s) : null,
                'commercial_reg_no' => 'CR-'.(30210 + $s * 17),
                'opening_hours' => ['sat-thu' => '08:00-20:00', 'fri' => 'closed'],
            ]);
            $store->staff()->create(['user_id' => $owner->id, 'role' => 'owner']);

            if ($status !== 'active') {
                continue;
            }

            foreach ([['manager', 'مدير المحل'], ['inventory', 'أمين المخزن'], ['sales', 'موظف المبيعات']] as $i => [$role, $title]) {
                $u = User::create(['name' => $title.' '.($s + 1), 'phone' => '+218'.substr($prefix, 1).'0'.($i + 2).'00', 'password' => 'password', 'type' => UserType::StoreStaff]);
                $store->staff()->create(['user_id' => $u->id, 'role' => $role]);
            }

            // Fleet
            $vehicles = collect([
                ['plate_no' => (5 + $s).'-'.(41230 + $s * 11), 'type' => 'pickup', 'make' => 'Toyota', 'model' => 'Hilux', 'year' => 2019, 'color' => 'أبيض', 'max_load_kg' => 1000],
                ['plate_no' => (5 + $s).'-'.(52870 + $s * 13), 'type' => 'van', 'make' => 'Hyundai', 'model' => 'H-1', 'year' => 2017, 'color' => 'فضي', 'max_load_kg' => 800],
                ['plate_no' => (5 + $s).'-'.(60115 + $s * 7), 'type' => 'car', 'make' => 'Kia', 'model' => 'Picanto', 'year' => 2020, 'color' => 'أحمر', 'max_load_kg' => 200],
            ])->map(fn ($v, $i) => $store->vehicles()->create($v + [
                'registration_expiry' => now()->addMonths(3 + $i * 4), 'insurance_expiry' => now()->addMonths(2 + $i * 5),
                'odometer_km' => 48000 + $i * 21000 + $s * 3000, 'status' => $i === 2 && $s === 1 ? 'maintenance' : 'available',
            ]));

            $driverNames = [['علي الورفلي', 'محمد الترهوني'], ['أسامة القماطي', 'فرج الشريف'], ['عبدالله المسماري', 'حسين العبيدي'], ['مصطفى السويحلي', 'إبراهيم بن عمران']][$s];
            foreach ($driverNames as $i => $name) {
                $u = User::create(['name' => $name, 'phone' => '+218'.substr($prefix, 1).'5'.$i.'00', 'password' => 'password', 'type' => UserType::Driver]);
                $vehicle = $vehicles[$i];
                $driver = $store->drivers()->create([
                    'user_id' => $u->id, 'license_no' => 'LY-'.random_int(100000, 999999), 'license_expiry' => now()->addYears(2),
                    'status' => 'available', 'current_vehicle_id' => $vehicle->id,
                    'last_lat' => $lat + (mt_rand(-80, 80) / 1000), 'last_lng' => $lng + (mt_rand(-80, 80) / 1000), 'last_seen_at' => now(),
                ]);
                VehicleAssignment::create(['store_id' => $store->id, 'driver_id' => $driver->id, 'fleet_vehicle_id' => $vehicle->id, 'assigned_by' => $owner->id, 'assigned_at' => now()->subMonths(2)]);
                $driver->shifts()->create(['store_id' => $store->id, 'fleet_vehicle_id' => $vehicle->id, 'started_at' => now()->startOfDay()->addHours(8)]);
            }

            // Donor vehicles + parts
            foreach (array_slice($partsBook, $s * 2, 3) as $book) {
                $model = VehicleModel::where('name_en', $book['model'])->firstOrFail();
                $engine = Engine::where('vehicle_model_id', $model->id)->where('code', $book['engine'])->first();
                $donor = $store->hasMany(\App\Models\DonorVehicle::class)->create([
                    'vehicle_model_id' => $model->id, 'year' => $book['year'], 'engine_id' => $engine?->id,
                    'chassis_no' => $book['vin'], 'color' => $book['color'], 'mileage_km' => $book['km'],
                    'origin' => $book['origin'], 'damage_notes' => $book['damage'], 'acquired_at' => now()->subDays(20 + $s * 9),
                ]);

                foreach ($book['parts'] as $k => [$cat, $tar, $ten, $oem, $cond, $price, $qty, $desc]) {
                    $part = $store->parts()->create([
                        'category_id' => Category::where('name_en', $cat)->value('id'),
                        'donor_vehicle_id' => $donor->id,
                        'sku' => strtoupper(substr($book['model'], 0, 3)).'-'.$donor->id.'-'.($k + 1),
                        'title_ar' => $tar, 'title_en' => $ten,
                        'description_ar' => $desc, 'description_en' => "Original part removed from a {$book['year']} {$book['model']} ({$book['km']} km).",
                        'oem_number' => $oem, 'condition' => $cond, 'price' => $price * 1000,
                        'quantity_on_hand' => 0, 'low_stock_threshold' => 1, 'warranty_days' => in_array($cat, ['Complete engines', 'Automatic gearboxes']) ? 14 : 3,
                    ]);
                    $part->compatibilities()->create([
                        'vehicle_model_id' => $model->id, 'year_from' => $book['year'] - 2, 'year_to' => $book['year'] + 3,
                        'engine_id' => in_array($cat, ['Complete engines', 'Engine ECUs', 'Turbochargers', 'Cylinder heads']) ? $engine?->id : null,
                    ]);
                    $inventory->adjust($part, 'intake', $qty, $owner->id, 'Dismantled from donor #'.$donor->id);
                }
            }
        }
    }

    private function partsBook(): array
    {
        // Each donor car with the parts harvested from it.
        // [category_en, title_ar, title_en, oem, condition, price LYD, qty, description_ar]
        return [
            ['model' => 'Hilux', 'engine' => '1GD-FTV', 'year' => 2018, 'vin' => 'MR0HA3CD800712345', 'color' => 'أبيض', 'km' => 142000, 'origin' => 'وارد الخليج', 'damage' => 'حادث خلفي، المقدمة سليمة', 'parts' => [
                ['Complete engines', 'محرك ديزل 2.8 كامل', '2.8L diesel engine – complete', '19000-0E390', 'excellent', 14500, 1, 'محرك كامل مع التيربو والحساسات، تم تشغيله قبل الفك.'],
                ['Headlights', 'فانوس أمامي يمين LED', 'Right LED headlight', '81110-0K690', 'like_new', 850, 1, 'فانوس يمين بدون خدوش أو كسور في الماسكات.'],
                ['Automatic gearboxes', 'جيربوكس أوتوماتيك 6 سرعات', '6-speed automatic gearbox', '35000-0K431', 'good', 5200, 1, 'ناقل حركة أوتوماتيك، تم فحص الزيت والنقلات.'],
                ['Engine ECUs', 'كمبيوتر محرك', 'Engine ECU', '89661-0KM60', 'excellent', 1200, 1, 'كمبيوتر المحرك الأصلي، يحتاج برمجة على الشاسيه الجديد.'],
            ]],
            ['model' => 'Land Cruiser', 'engine' => '1UR-FE', 'year' => 2016, 'vin' => 'JTMHV05J804190876', 'color' => 'أسود', 'km' => 98000, 'origin' => 'مزاد أمريكي', 'damage' => 'حادث أمامي قوي', 'parts' => [
                ['Doors', 'باب خلفي يسار', 'Rear left door', '67004-60K80', 'good', 1800, 1, 'باب كامل بالزجاج والقفل، خدش بسيط.'],
                ['Seats', 'طقم كراسي جلد', 'Leather seat set', '71072-60P10', 'excellent', 4500, 1, 'طقم كامل 3 صفوف، جلد بيج نظيف.'],
                ['Tail lights', 'فانوس خلفي يسار', 'Left tail light', '81561-60A90', 'like_new', 650, 2, 'فانوس خلفي أصلي.'],
                ['Compressors', 'كمبروسر تكييف', 'A/C compressor', '88320-60870', 'good', 1100, 1, 'كمبروسر يعمل، مجرب.'],
            ]],
            ['model' => 'Elantra', 'engine' => 'G4NB', 'year' => 2019, 'vin' => 'KMHD841CAKU781234', 'color' => 'رمادي', 'km' => 61000, 'origin' => 'مزاد كوري', 'damage' => 'غرق جزئي – المحرك سليم', 'parts' => [
                ['Complete engines', 'محرك 1.8 كامل', '1.8L Nu engine – complete', 'G4NB-2E', 'excellent', 6800, 1, 'محرك 1.8 مع المشعب والكويلات.'],
                ['Bumpers', 'صدام أمامي', 'Front bumper', '86511-F2000', 'good', 450, 2, 'صدام أمامي يحتاج دهان.'],
                ['Mirrors', 'مراية جانبية يمين كهرباء', 'Right power mirror', '87620-F2050', 'excellent', 380, 3, 'مراية بإشارة ومدفأة.'],
                ['Screens & head units', 'شاشة الوسائط', 'Infotainment screen', '96560-F2210', 'like_new', 950, 1, 'شاشة 8 بوصة مع كاميرا خلفية.'],
            ]],
            ['model' => 'Sportage', 'engine' => 'D4HA', 'year' => 2017, 'vin' => 'U5YPG81ABHL345678', 'color' => 'أبيض', 'km' => 115000, 'origin' => 'وارد أوروبي', 'damage' => 'انقلاب – الهيكل متضرر', 'parts' => [
                ['Turbochargers', 'تيربو ديزل', 'Diesel turbocharger', '28231-2F000', 'good', 1650, 1, 'تيربو بدون لعب في المروحة.'],
                ['Shock absorbers', 'مساعد أمامي يسار', 'Front left strut', '54651-D7000', 'fair', 220, 2, 'مساعد مستعمل، حالة مقبولة.'],
                ['Alternators', 'دينامو شحن', 'Alternator', '37300-2F300', 'excellent', 520, 1, 'دينامو 150 أمبير مجرب.'],
            ]],
            ['model' => 'E-Class W212', 'engine' => 'M272', 'year' => 2012, 'vin' => 'WDD2120561A654321', 'color' => 'فضي', 'km' => 176000, 'origin' => 'وارد ألماني', 'damage' => 'حريق في الصالون', 'parts' => [
                ['Automatic gearboxes', 'جيربوكس 7G-Tronic', '7G-Tronic gearbox', 'A2212701100', 'needs_inspection', 3900, 1, 'جيربوكس يحتاج فحص – بيع كما هو.'],
                ['Headlights', 'فانوس أمامي يسار زينون', 'Left xenon headlight', 'A2128200339', 'good', 1400, 1, 'فانوس زينون مع البالاست.'],
                ['Steering racks', 'علبة دركسيون', 'Steering rack', 'A2124604000', 'good', 1300, 1, 'علبة دركسيون هيدروليك.'],
            ]],
            ['model' => 'Patrol', 'engine' => 'VK56VD', 'year' => 2015, 'vin' => 'JN8AY2NY4F9123456', 'color' => 'لؤلؤي', 'km' => 134000, 'origin' => 'وارد الخليج', 'damage' => 'حادث جانبي', 'parts' => [
                ['Complete engines', 'محرك V8 5.6', '5.6L V8 engine', '10102-1LF0A', 'excellent', 17500, 1, 'محرك V8 كامل، ضغط ممتاز.'],
                ['Rims', 'طقم جنوط 20 بوصة', '20" alloy rim set', '40300-1LK2A', 'excellent', 2600, 1, 'طقم 4 جنوط أصلية بدون لحام.'],
                ['Radiators & fans', 'رديتر ماء', 'Radiator', '21410-1LB0A', 'good', 700, 1, 'رديتر نظيف بدون تسريب.'],
            ]],
            ['model' => 'Corolla', 'engine' => '2ZR-FE', 'year' => 2016, 'vin' => 'JTDBR32E160123456', 'color' => 'أزرق', 'km' => 88000, 'origin' => 'مزاد أمريكي', 'damage' => 'حادث أمامي خفيف', 'parts' => [
                ['Doors', 'باب أمامي يمين', 'Front right door', '67001-02560', 'excellent', 950, 1, 'باب كامل بالزجاج.'],
                ['Calipers', 'كاليبر أمامي يمين', 'Front right caliper', '47730-02500', 'good', 260, 2, 'كاليبر سليم.'],
                ['Starter motors', 'سلف', 'Starter motor', '28100-0T080', 'excellent', 330, 1, 'سلف أصلي مجرب.'],
            ]],
            ['model' => 'Tucson', 'engine' => 'G4KD', 'year' => 2018, 'vin' => 'KM8J33A40JU123456', 'color' => 'أحمر', 'km' => 73000, 'origin' => 'مزاد كوري', 'damage' => 'حادث خلفي', 'parts' => [
                ['Airbags', 'إيرباق المقود', 'Steering wheel airbag', '56900-D3000', 'like_new', 600, 1, 'إيرباق غير منفجر.'],
                ['Bonnet & boot', 'كبوت', 'Bonnet', '66400-D3000', 'excellent', 900, 1, 'كبوت سليم بدون معجون.'],
                ['Condensers', 'مكثف تكييف', 'A/C condenser', '97606-D3000', 'good', 420, 1, 'مكثف بدون تسريب.'],
            ]],
        ];
    }
}
