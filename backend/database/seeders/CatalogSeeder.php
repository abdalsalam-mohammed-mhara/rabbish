<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Make;
use Illuminate\Database\Seeder;

class CatalogSeeder extends Seeder
{
    public function run(): void
    {
        // Make => [ [model_en, model_ar, body, from, to, [ [engine_code, cc, fuel, cyl] ] ] ]
        $catalog = [
            ['Toyota', 'تويوتا', 'Japan', [
                ['Hilux', 'هايلوكس', 'pickup', 2005, null, [['2TR-FE', 2694, 'petrol', 4], ['1GD-FTV', 2755, 'diesel', 4]]],
                ['Land Cruiser', 'لاند كروزر', 'suv', 2008, null, [['1VD-FTV', 4461, 'diesel', 8], ['1UR-FE', 4608, 'petrol', 8]]],
                ['Corolla', 'كورولا', 'sedan', 2008, null, [['1ZR-FE', 1598, 'petrol', 4], ['2ZR-FE', 1798, 'petrol', 4]]],
                ['Camry', 'كامري', 'sedan', 2007, null, [['2AR-FE', 2494, 'petrol', 4], ['2GR-FE', 3456, 'petrol', 6]]],
            ]],
            ['Hyundai', 'هيونداي', 'Korea', [
                ['Elantra', 'النترا', 'sedan', 2011, null, [['G4FG', 1591, 'petrol', 4], ['G4NB', 1797, 'petrol', 4]]],
                ['Sonata', 'سوناتا', 'sedan', 2010, null, [['G4KD', 1998, 'petrol', 4], ['G4KJ', 2359, 'petrol', 4]]],
                ['Tucson', 'توسان', 'suv', 2010, null, [['G4KD', 1998, 'petrol', 4], ['D4HA', 1995, 'diesel', 4]]],
                ['Accent', 'اكسنت', 'sedan', 2011, null, [['G4FC', 1396, 'petrol', 4], ['G4FA', 1591, 'petrol', 4]]],
            ]],
            ['Kia', 'كيا', 'Korea', [
                ['Sportage', 'سبورتاج', 'suv', 2011, null, [['G4KD', 1998, 'petrol', 4], ['D4HA', 1995, 'diesel', 4]]],
                ['Cerato', 'سيراتو', 'sedan', 2010, null, [['G4FG', 1591, 'petrol', 4], ['G4NA', 1999, 'petrol', 4]]],
                ['Picanto', 'بيكانتو', 'hatchback', 2011, null, [['G3LA', 998, 'petrol', 3], ['G4LA', 1248, 'petrol', 4]]],
            ]],
            ['Nissan', 'نيسان', 'Japan', [
                ['Sunny', 'صني', 'sedan', 2011, null, [['HR15DE', 1498, 'petrol', 4]]],
                ['Patrol', 'باترول', 'suv', 2010, null, [['VK56VD', 5552, 'petrol', 8], ['TB48DE', 4759, 'petrol', 6]]],
                ['Navara', 'نافارا', 'pickup', 2008, null, [['YD25DDTi', 2488, 'diesel', 4]]],
            ]],
            ['Mercedes-Benz', 'مرسيدس بنز', 'Germany', [
                ['E-Class W212', 'الفئة E W212', 'sedan', 2009, 2016, [['M271', 1796, 'petrol', 4], ['OM651', 2143, 'diesel', 4], ['M272', 3498, 'petrol', 6]]],
                ['C-Class W204', 'الفئة C W204', 'sedan', 2007, 2014, [['M271', 1796, 'petrol', 4], ['M272', 2996, 'petrol', 6]]],
            ]],
            ['Chevrolet', 'شيفروليه', 'USA', [
                ['Malibu', 'ماليبو', 'sedan', 2012, null, [['LCV', 2457, 'petrol', 4]]],
                ['Tahoe', 'تاهو', 'suv', 2007, null, [['L83', 5328, 'petrol', 8]]],
            ]],
            ['Mitsubishi', 'ميتسوبيشي', 'Japan', [
                ['L200', 'L200', 'pickup', 2006, null, [['4D56', 2477, 'diesel', 4]]],
                ['Pajero', 'باجيرو', 'suv', 2007, null, [['6G75', 3828, 'petrol', 6]]],
            ]],
        ];

        foreach ($catalog as [$en, $ar, $country, $models]) {
            $make = Make::create(['name_en' => $en, 'name_ar' => $ar, 'country' => $country]);
            foreach ($models as [$men, $mar, $body, $from, $to, $engines]) {
                $model = $make->models()->create(['name_en' => $men, 'name_ar' => $mar, 'body_type' => $body, 'year_from' => $from, 'year_to' => $to]);
                foreach ($engines as [$code, $cc, $fuel, $cyl]) {
                    $model->engines()->create(['code' => $code, 'displacement_cc' => $cc, 'fuel' => $fuel, 'cylinders' => $cyl]);
                }
            }
        }

        $tree = [
            ['engine', 'المحرك', 'Engine', [['محركات كاملة', 'Complete engines'], ['رؤوس سلندر', 'Cylinder heads'], ['تيربو', 'Turbochargers'], ['ردياتير ومراوح', 'Radiators & fans']]],
            ['transmission', 'ناقل الحركة', 'Transmission', [['جيربوكس أوتوماتيك', 'Automatic gearboxes'], ['جيربوكس عادي', 'Manual gearboxes'], ['دبل وكردان', 'Transfer case & driveshaft']]],
            ['body', 'الهيكل الخارجي', 'Body', [['أبواب', 'Doors'], ['كبوت وشنطة', 'Bonnet & boot'], ['صدامات', 'Bumpers'], ['رفارف', 'Fenders'], ['مرايات', 'Mirrors']]],
            ['lighting', 'الإضاءة', 'Lighting', [['فوانيس أمامية', 'Headlights'], ['فوانيس خلفية', 'Tail lights'], ['كشافات ضباب', 'Fog lights']]],
            ['suspension', 'نظام التعليق', 'Suspension & steering', [['مساعدات', 'Shock absorbers'], ['مقصات', 'Control arms'], ['علب دركسيون', 'Steering racks']]],
            ['brakes', 'الفرامل', 'Brakes', [['كاليبرات', 'Calipers'], ['هوبات وطنابير', 'Hubs & rotors'], ['ABS', 'ABS units']]],
            ['electrical', 'الكهرباء', 'Electrical', [['كمبيوتر محرك ECU', 'Engine ECUs'], ['دينامو', 'Alternators'], ['سلف', 'Starter motors'], ['شاشات ومسجلات', 'Screens & head units']]],
            ['interior', 'الداخلية', 'Interior', [['كراسي', 'Seats'], ['طبلون', 'Dashboards'], ['إيرباق', 'Airbags']]],
            ['ac', 'التكييف', 'A/C & heating', [['كمبروسر', 'Compressors'], ['مكثفات', 'Condensers']]],
            ['wheels', 'الجنوط والإطارات', 'Wheels & tyres', [['جنوط', 'Rims'], ['إطارات', 'Tyres']]],
        ];

        foreach ($tree as $i => [$icon, $ar, $en, $children]) {
            $parent = Category::create(['name_ar' => $ar, 'name_en' => $en, 'icon' => $icon, 'sort' => $i]);
            foreach ($children as $j => [$car, $cen]) {
                Category::create(['parent_id' => $parent->id, 'name_ar' => $car, 'name_en' => $cen, 'sort' => $j]);
            }
        }
    }
}
