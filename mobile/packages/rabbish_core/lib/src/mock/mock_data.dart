// Realistic Libyan sample data — mirrors backend/database/seeders.
// Money in dirhams (1 LYD = 1000).

typedef J = Map<String, dynamic>;

final List<J> mockMakes = [
  {'id': 1, 'name_en': 'Toyota', 'name_ar': 'تويوتا'},
  {'id': 2, 'name_en': 'Hyundai', 'name_ar': 'هيونداي'},
  {'id': 3, 'name_en': 'Kia', 'name_ar': 'كيا'},
  {'id': 4, 'name_en': 'Nissan', 'name_ar': 'نيسان'},
  {'id': 5, 'name_en': 'Mercedes-Benz', 'name_ar': 'مرسيدس بنز'},
  {'id': 6, 'name_en': 'Mitsubishi', 'name_ar': 'ميتسوبيشي'},
];

final List<J> mockModels = [
  {'id': 1, 'make_id': 1, 'name_en': 'Hilux', 'name_ar': 'هايلوكس', 'year_from': 2005},
  {'id': 2, 'make_id': 1, 'name_en': 'Land Cruiser', 'name_ar': 'لاند كروزر', 'year_from': 2008},
  {'id': 3, 'make_id': 1, 'name_en': 'Corolla', 'name_ar': 'كورولا', 'year_from': 2008},
  {'id': 4, 'make_id': 1, 'name_en': 'Camry', 'name_ar': 'كامري', 'year_from': 2007},
  {'id': 5, 'make_id': 2, 'name_en': 'Elantra', 'name_ar': 'النترا', 'year_from': 2011},
  {'id': 6, 'make_id': 2, 'name_en': 'Tucson', 'name_ar': 'توسان', 'year_from': 2010},
  {'id': 7, 'make_id': 2, 'name_en': 'Accent', 'name_ar': 'اكسنت', 'year_from': 2011},
  {'id': 8, 'make_id': 3, 'name_en': 'Sportage', 'name_ar': 'سبورتاج', 'year_from': 2011},
  {'id': 9, 'make_id': 3, 'name_en': 'Cerato', 'name_ar': 'سيراتو', 'year_from': 2010},
  {'id': 10, 'make_id': 4, 'name_en': 'Patrol', 'name_ar': 'باترول', 'year_from': 2010},
  {'id': 11, 'make_id': 4, 'name_en': 'Sunny', 'name_ar': 'صني', 'year_from': 2011},
  {'id': 12, 'make_id': 5, 'name_en': 'E-Class W212', 'name_ar': 'الفئة E W212', 'year_from': 2009},
  {'id': 13, 'make_id': 6, 'name_en': 'L200', 'name_ar': 'L200', 'year_from': 2006},
];

final List<J> mockEngines = [
  {'id': 1, 'vehicle_model_id': 1, 'code': '2TR-FE', 'displacement_cc': 2694, 'fuel': 'petrol'},
  {'id': 2, 'vehicle_model_id': 1, 'code': '1GD-FTV', 'displacement_cc': 2755, 'fuel': 'diesel'},
  {'id': 3, 'vehicle_model_id': 2, 'code': '1UR-FE', 'displacement_cc': 4608, 'fuel': 'petrol'},
  {'id': 4, 'vehicle_model_id': 3, 'code': '2ZR-FE', 'displacement_cc': 1798, 'fuel': 'petrol'},
  {'id': 5, 'vehicle_model_id': 5, 'code': 'G4NB', 'displacement_cc': 1797, 'fuel': 'petrol'},
  {'id': 6, 'vehicle_model_id': 6, 'code': 'G4KD', 'displacement_cc': 1998, 'fuel': 'petrol'},
  {'id': 7, 'vehicle_model_id': 8, 'code': 'D4HA', 'displacement_cc': 1995, 'fuel': 'diesel'},
  {'id': 8, 'vehicle_model_id': 10, 'code': 'VK56VD', 'displacement_cc': 5552, 'fuel': 'petrol'},
  {'id': 9, 'vehicle_model_id': 12, 'code': 'M272', 'displacement_cc': 3498, 'fuel': 'petrol'},
];

final List<J> mockCategories = [
  {'id': 1, 'parent_id': null, 'name_ar': 'المحرك', 'name_en': 'Engine', 'icon': 'engine'},
  {'id': 2, 'parent_id': null, 'name_ar': 'ناقل الحركة', 'name_en': 'Transmission', 'icon': 'transmission'},
  {'id': 3, 'parent_id': null, 'name_ar': 'الهيكل الخارجي', 'name_en': 'Body', 'icon': 'body'},
  {'id': 4, 'parent_id': null, 'name_ar': 'الإضاءة', 'name_en': 'Lighting', 'icon': 'lighting'},
  {'id': 5, 'parent_id': null, 'name_ar': 'التعليق والتوجيه', 'name_en': 'Suspension', 'icon': 'suspension'},
  {'id': 6, 'parent_id': null, 'name_ar': 'الفرامل', 'name_en': 'Brakes', 'icon': 'brakes'},
  {'id': 7, 'parent_id': null, 'name_ar': 'الكهرباء', 'name_en': 'Electrical', 'icon': 'electrical'},
  {'id': 8, 'parent_id': null, 'name_ar': 'الداخلية', 'name_en': 'Interior', 'icon': 'interior'},
  {'id': 9, 'parent_id': null, 'name_ar': 'التكييف', 'name_en': 'A/C', 'icon': 'ac'},
  {'id': 10, 'parent_id': null, 'name_ar': 'الجنوط', 'name_en': 'Wheels', 'icon': 'wheels'},
];

final List<J> mockStores = [
  {'id': 1, 'name_ar': 'رابش الهضبة للقطع الأصلية', 'name_en': 'Al-Hadba Genuine Salvage', 'city': 'طرابلس', 'address': 'الهضبة الخضراء، بجانب جامع الهضبة', 'lat': 32.853, 'lng': 13.214, 'phone': '+218912000000', 'status': 'active', 'cancellation_window_min': 15, 'delivery_base_fee': 10000, 'delivery_per_km_fee': 1000, 'requires_delivery_photo': false},
  {'id': 2, 'name_ar': 'رابش السواني', 'name_en': 'Swani Auto Salvage', 'city': 'طرابلس', 'address': 'طريق السواني، الكيلو 9', 'lat': 32.776, 'lng': 13.127, 'phone': '+218922000000', 'status': 'active', 'cancellation_window_min': 15, 'delivery_base_fee': 10000, 'delivery_per_km_fee': 1000, 'requires_delivery_photo': false},
  {'id': 3, 'name_ar': 'رابش الكيش – بنغازي', 'name_en': 'Al-Keesh Parts Benghazi', 'city': 'بنغازي', 'address': 'منطقة الكيش، شارع دبي', 'lat': 32.096, 'lng': 20.089, 'phone': '+218942000000', 'status': 'active', 'cancellation_window_min': 20, 'delivery_base_fee': 12000, 'delivery_per_km_fee': 1000, 'requires_delivery_photo': true},
];

/// donor id, store id, model id, year, engine id, chassis, color, km, origin, damage
final List<J> mockDonors = [
  {'id': 1, 'store_id': 1, 'vehicle_model_id': 1, 'year': 2018, 'engine_id': 2, 'chassis_no': 'MR0HA3CD800712345', 'color': 'أبيض', 'mileage_km': 142000, 'origin': 'وارد الخليج', 'damage_notes': 'حادث خلفي، المقدمة سليمة'},
  {'id': 2, 'store_id': 1, 'vehicle_model_id': 2, 'year': 2016, 'engine_id': 3, 'chassis_no': 'JTMHV05J804190876', 'color': 'أسود', 'mileage_km': 98000, 'origin': 'مزاد أمريكي', 'damage_notes': 'حادث أمامي قوي'},
  {'id': 3, 'store_id': 1, 'vehicle_model_id': 5, 'year': 2019, 'engine_id': 5, 'chassis_no': 'KMHD841CAKU781234', 'color': 'رمادي', 'mileage_km': 61000, 'origin': 'مزاد كوري', 'damage_notes': 'غرق جزئي – المحرك سليم'},
  {'id': 4, 'store_id': 2, 'vehicle_model_id': 8, 'year': 2017, 'engine_id': 7, 'chassis_no': 'U5YPG81ABHL345678', 'color': 'أبيض', 'mileage_km': 115000, 'origin': 'وارد أوروبي', 'damage_notes': 'انقلاب – الهيكل متضرر'},
  {'id': 5, 'store_id': 2, 'vehicle_model_id': 12, 'year': 2012, 'engine_id': 9, 'chassis_no': 'WDD2120561A654321', 'color': 'فضي', 'mileage_km': 176000, 'origin': 'وارد ألماني', 'damage_notes': 'حريق في الصالون'},
  {'id': 6, 'store_id': 3, 'vehicle_model_id': 10, 'year': 2015, 'engine_id': 8, 'chassis_no': 'JN8AY2NY4F9123456', 'color': 'لؤلؤي', 'mileage_km': 134000, 'origin': 'وارد الخليج', 'damage_notes': 'حادث جانبي'},
];

/// [donorId, categoryId, title_ar, title_en, oem, condition, priceLYD, qty, desc_ar, engineSpecific]
final List<List<dynamic>> mockPartRows = [
  [1, 1, 'محرك ديزل 2.8 كامل', '2.8L diesel engine – complete', '19000-0E390', 'excellent', 14500, 1, 'محرك كامل مع التيربو والحساسات، تم تشغيله قبل الفك.', true],
  [1, 4, 'فانوس أمامي يمين LED', 'Right LED headlight', '81110-0K690', 'like_new', 850, 2, 'فانوس يمين بدون خدوش أو كسور في الماسكات.', false],
  [1, 2, 'جيربوكس أوتوماتيك 6 سرعات', '6-speed automatic gearbox', '35000-0K431', 'good', 5200, 1, 'ناقل حركة أوتوماتيك، تم فحص الزيت والنقلات.', false],
  [1, 7, 'كمبيوتر محرك ECU', 'Engine ECU', '89661-0KM60', 'excellent', 1200, 1, 'كمبيوتر المحرك الأصلي، يحتاج برمجة على الشاسيه الجديد.', true],
  [1, 3, 'صدام خلفي مع الحساسات', 'Rear bumper with sensors', '52159-0K932', 'fair', 600, 1, 'صدام خلفي به خدوش، الحساسات تعمل.', false],
  [2, 3, 'باب خلفي يسار', 'Rear left door', '67004-60K80', 'good', 1800, 1, 'باب كامل بالزجاج والقفل، خدش بسيط.', false],
  [2, 8, 'طقم كراسي جلد', 'Leather seat set', '71072-60P10', 'excellent', 4500, 1, 'طقم كامل 3 صفوف، جلد بيج نظيف.', false],
  [2, 4, 'فانوس خلفي يسار', 'Left tail light', '81561-60A90', 'like_new', 650, 2, 'فانوس خلفي أصلي.', false],
  [2, 9, 'كمبروسر تكييف', 'A/C compressor', '88320-60870', 'good', 1100, 1, 'كمبروسر يعمل، مجرب.', false],
  [3, 1, 'محرك 1.8 كامل', '1.8L Nu engine – complete', 'G4NB-2E', 'excellent', 6800, 1, 'محرك 1.8 مع المشعب والكويلات.', true],
  [3, 3, 'صدام أمامي', 'Front bumper', '86511-F2000', 'good', 450, 2, 'صدام أمامي يحتاج دهان.', false],
  [3, 3, 'مراية جانبية يمين كهرباء', 'Right power mirror', '87620-F2050', 'excellent', 380, 3, 'مراية بإشارة ومدفأة.', false],
  [3, 7, 'شاشة الوسائط 8 بوصة', '8" infotainment screen', '96560-F2210', 'like_new', 950, 1, 'شاشة 8 بوصة مع كاميرا خلفية.', false],
  [4, 1, 'تيربو ديزل', 'Diesel turbocharger', '28231-2F000', 'good', 1650, 1, 'تيربو بدون لعب في المروحة.', true],
  [4, 5, 'مساعد أمامي يسار', 'Front left strut', '54651-D7000', 'fair', 220, 2, 'مساعد مستعمل، حالة مقبولة.', false],
  [4, 7, 'دينامو شحن 150 أمبير', 'Alternator 150A', '37300-2F300', 'excellent', 520, 1, 'دينامو مجرب.', false],
  [5, 2, 'جيربوكس 7G-Tronic', '7G-Tronic gearbox', 'A2212701100', 'needs_inspection', 3900, 1, 'جيربوكس يحتاج فحص – بيع كما هو.', false],
  [5, 4, 'فانوس أمامي يسار زينون', 'Left xenon headlight', 'A2128200339', 'good', 1400, 1, 'فانوس زينون مع البالاست.', false],
  [5, 5, 'علبة دركسيون', 'Steering rack', 'A2124604000', 'good', 1300, 1, 'علبة دركسيون هيدروليك.', false],
  [6, 1, 'محرك V8 5.6', '5.6L V8 engine', '10102-1LF0A', 'excellent', 17500, 1, 'محرك V8 كامل، ضغط ممتاز.', true],
  [6, 10, 'طقم جنوط 20 بوصة', '20" alloy rim set', '40300-1LK2A', 'excellent', 2600, 1, 'طقم 4 جنوط أصلية بدون لحام.', false],
  [6, 6, 'كاليبر أمامي يمين', 'Front right caliper', '41001-1LA0A', 'good', 420, 2, 'كاليبر سليم.', false],
];

// Same plans as backend/database/seeders/PlanSeeder.php.
final List<J> mockPlans = [
  {'id': 1, 'audience': 'store', 'name_ar': 'الأساسية', 'name_en': 'Basic', 'description_ar': 'للمحلات التي تبدأ البيع عبر التطبيق', 'description_en': 'For stores starting to sell online', 'price': 75000, 'duration_days': 30, 'max_parts': 150, 'max_drivers': 2},
  {'id': 2, 'audience': 'store', 'name_ar': 'الاحترافية', 'name_en': 'Professional', 'description_ar': 'مخزون أكبر وأسطول توصيل خاص', 'description_en': 'Larger inventory with your own fleet', 'price': 150000, 'duration_days': 30, 'max_parts': 1000, 'max_drivers': 10},
  {'id': 3, 'audience': 'store', 'name_ar': 'السنوية المفتوحة', 'name_en': 'Unlimited yearly', 'description_ar': 'بدون حدود، وتوفير شهرين', 'description_en': 'No limits, two months free', 'price': 1500000, 'duration_days': 365, 'max_parts': null, 'max_drivers': null},
  {'id': 4, 'audience': 'driver', 'name_ar': 'تجربة مجانية', 'name_en': 'Free trial', 'description_ar': 'أسبوعان للتجربة', 'description_en': 'Two weeks to try it out', 'price': 0, 'duration_days': 14, 'max_parts': null, 'max_drivers': null},
  {'id': 5, 'audience': 'driver', 'name_ar': 'شهرية', 'name_en': 'Monthly', 'description_ar': 'اشتراك سائق لمدة شهر', 'description_en': 'One month driver subscription', 'price': 30000, 'duration_days': 30, 'max_parts': null, 'max_drivers': null},
  {'id': 6, 'audience': 'driver', 'name_ar': 'ربع سنوية', 'name_en': 'Quarterly', 'description_ar': 'ثلاثة أشهر بسعر أوفر', 'description_en': 'Three months at a better price', 'price': 80000, 'duration_days': 90, 'max_parts': null, 'max_drivers': null},
];

final J mockAppConfig = {
  'support_phone': '+218910000000', 'maintenance': false, 'payment_methods': ['cash_on_delivery'], 'google_sign_in': false,
  'returns_ar': 'يمكن إرجاع القطعة خلال مدة الضمان المكتوبة في صفحتها إذا كانت غير مطابقة للوصف أو لا تعمل، بشرط عدم تركيبها بطريقة خاطئة.',
  'returns_en': 'A part can be returned within the warranty shown on its page if it does not match the description or does not work, unless it was damaged by incorrect fitting.',
  'terms_ar': 'رابش منصة تربط الزبائن بمحلات القطع المستعملة. المحل مسؤول عن صحة وصف القطعة وحالتها، والدفع نقداً عند الاستلام بعد المعاينة.',
  'terms_en': 'Rabbish connects customers with salvage stores. The store is responsible for describing each part accurately. Payment is cash on delivery after inspection.',
};
