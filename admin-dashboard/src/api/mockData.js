// Deterministic, realistic sample data shaped exactly like the Laravel API responses.
// Used when VITE_API_URL is not set, so the dashboard is fully navigable without a backend.
// Money is in dirhams (1 LYD = 1000), same as the API.

let seed = 20261130
const rnd = () => ((seed = (seed * 1664525 + 1013904223) % 4294967296) / 4294967296)
const pick = (a) => a[Math.floor(rnd() * a.length)]
const int = (a, b) => a + Math.floor(rnd() * (b - a + 1))
const DAY = 86400000
const NOW = new Date('2026-11-30T14:20:00+02:00').getTime()
const iso = (t) => new Date(t).toISOString()

export const makes = [
  { id: 1, name_en: 'Toyota', name_ar: 'تويوتا', country: 'Japan', is_active: true, models: [['Hilux', 'هايلوكس', 'pickup', 2005], ['Land Cruiser', 'لاند كروزر', 'suv', 2008], ['Corolla', 'كورولا', 'sedan', 2008], ['Camry', 'كامري', 'sedan', 2007]] },
  { id: 2, name_en: 'Hyundai', name_ar: 'هيونداي', country: 'Korea', is_active: true, models: [['Elantra', 'النترا', 'sedan', 2011], ['Sonata', 'سوناتا', 'sedan', 2010], ['Tucson', 'توسان', 'suv', 2010], ['Accent', 'اكسنت', 'sedan', 2011]] },
  { id: 3, name_en: 'Kia', name_ar: 'كيا', country: 'Korea', is_active: true, models: [['Sportage', 'سبورتاج', 'suv', 2011], ['Cerato', 'سيراتو', 'sedan', 2010], ['Picanto', 'بيكانتو', 'hatchback', 2011]] },
  { id: 4, name_en: 'Nissan', name_ar: 'نيسان', country: 'Japan', is_active: true, models: [['Sunny', 'صني', 'sedan', 2011], ['Patrol', 'باترول', 'suv', 2010], ['Navara', 'نافارا', 'pickup', 2008]] },
  { id: 5, name_en: 'Mercedes-Benz', name_ar: 'مرسيدس بنز', country: 'Germany', is_active: true, models: [['E-Class W212', 'الفئة E W212', 'sedan', 2009], ['C-Class W204', 'الفئة C W204', 'sedan', 2007]] },
  { id: 6, name_en: 'Chevrolet', name_ar: 'شيفروليه', country: 'USA', is_active: true, models: [['Malibu', 'ماليبو', 'sedan', 2012], ['Tahoe', 'تاهو', 'suv', 2007]] },
  { id: 7, name_en: 'Mitsubishi', name_ar: 'ميتسوبيشي', country: 'Japan', is_active: true, models: [['L200', 'L200', 'pickup', 2006], ['Pajero', 'باجيرو', 'suv', 2007]] },
]
let mid = 0
export const models = makes.flatMap((m) => m.models.map(([en, ar, body, from]) => ({
  id: ++mid, make_id: m.id, make: { id: m.id, name_en: m.name_en, name_ar: m.name_ar }, name_en: en, name_ar: ar, body_type: body, year_from: from, year_to: null, engines_count: int(1, 3),
})))
makes.forEach((m) => { m.models_count = m.models.length; delete m.models })

const catTree = [
  ['engine', 'المحرك', 'Engine', ['محركات كاملة|Complete engines', 'رؤوس سلندر|Cylinder heads', 'تيربو|Turbochargers', 'ردياتير ومراوح|Radiators & fans']],
  ['transmission', 'ناقل الحركة', 'Transmission', ['جيربوكس أوتوماتيك|Automatic gearboxes', 'جيربوكس عادي|Manual gearboxes', 'دبل وكردان|Transfer case & driveshaft']],
  ['body', 'الهيكل الخارجي', 'Body', ['أبواب|Doors', 'كبوت وشنطة|Bonnet & boot', 'صدامات|Bumpers', 'رفارف|Fenders', 'مرايات|Mirrors']],
  ['lighting', 'الإضاءة', 'Lighting', ['فوانيس أمامية|Headlights', 'فوانيس خلفية|Tail lights', 'كشافات ضباب|Fog lights']],
  ['suspension', 'نظام التعليق', 'Suspension & steering', ['مساعدات|Shock absorbers', 'مقصات|Control arms', 'علب دركسيون|Steering racks']],
  ['brakes', 'الفرامل', 'Brakes', ['كاليبرات|Calipers', 'هوبات وطنابير|Hubs & rotors', 'ABS|ABS units']],
  ['electrical', 'الكهرباء', 'Electrical', ['كمبيوتر محرك ECU|Engine ECUs', 'دينامو|Alternators', 'سلف|Starter motors', 'شاشات ومسجلات|Screens & head units']],
  ['interior', 'الداخلية', 'Interior', ['كراسي|Seats', 'طبلون|Dashboards', 'إيرباق|Airbags']],
  ['ac', 'التكييف', 'A/C & heating', ['كمبروسر|Compressors', 'مكثفات|Condensers']],
  ['wheels', 'الجنوط والإطارات', 'Wheels & tyres', ['جنوط|Rims', 'إطارات|Tyres']],
]
let cid = 0
export const categories = []
catTree.forEach(([icon, ar, en, kids], i) => {
  const parent = { id: ++cid, parent_id: null, name_ar: ar, name_en: en, icon, sort: i, is_active: true, children_count: kids.length }
  categories.push(parent)
  kids.forEach((k, j) => { const [kar, ken] = k.split('|'); categories.push({ id: ++cid, parent_id: parent.id, name_ar: kar, name_en: ken, icon: null, sort: j, is_active: true, children_count: 0 }) })
})

export const stores = [
  { id: 1, name_ar: 'رابش الهضبة للقطع الأصلية', name_en: 'Al-Hadba Genuine Salvage', city: 'طرابلس', city_en: 'Tripoli', address: 'الهضبة الخضراء، بجانب جامع الهضبة', lat: 32.853, lng: 13.214, status: 'active', owner: { id: 2, name: 'خالد العمري', phone: '+218912000001' }, phone: '+218912000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30210', approved_at: iso(NOW - 180 * DAY), created_at: iso(NOW - 190 * DAY), weight: 1.4 },
  { id: 2, name_ar: 'رابش السواني', name_en: 'Swani Auto Salvage', city: 'طرابلس', city_en: 'Tripoli', address: 'طريق السواني، الكيلو 9', lat: 32.776, lng: 13.127, status: 'active', owner: { id: 3, name: 'سالم المهدي', phone: '+218922000001' }, phone: '+218922000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30227', approved_at: iso(NOW - 150 * DAY), created_at: iso(NOW - 160 * DAY), weight: 1.1 },
  { id: 3, name_ar: 'رابش الكيش – بنغازي', name_en: 'Al-Keesh Parts Benghazi', city: 'بنغازي', city_en: 'Benghazi', address: 'منطقة الكيش، شارع دبي', lat: 32.096, lng: 20.089, status: 'active', owner: { id: 4, name: 'عمر بوقعيقيص', phone: '+218942000001' }, phone: '+218942000000', commission_rate_bp: 450, commercial_reg_no: 'CR-30244', approved_at: iso(NOW - 120 * DAY), created_at: iso(NOW - 125 * DAY), weight: 0.9 },
  { id: 4, name_ar: 'رابش مصراتة الكبير', name_en: 'Misrata Grand Salvage', city: 'مصراتة', city_en: 'Misrata', address: 'الطريق الساحلي، المنطقة الصناعية', lat: 32.355, lng: 15.078, status: 'active', owner: { id: 5, name: 'محمود الزروق', phone: '+218932000001' }, phone: '+218932000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30261', approved_at: iso(NOW - 90 * DAY), created_at: iso(NOW - 95 * DAY), weight: 0.7 },
  { id: 5, name_ar: 'رابش البركة – سبها', name_en: 'Al-Baraka Salvage Sabha', city: 'سبها', city_en: 'Sabha', address: 'حي المنشية', lat: 27.038, lng: 14.426, status: 'suspended', suspension_reason: 'تأخر متكرر في تأكيد الطلبات', owner: { id: 6, name: 'سليمان التباوي', phone: '+218917000001' }, phone: '+218917000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30290', approved_at: iso(NOW - 70 * DAY), created_at: iso(NOW - 75 * DAY), weight: 0.2 },
  { id: 6, name_ar: 'رابش جنزور', name_en: 'Janzour Salvage Yard', city: 'طرابلس', city_en: 'Tripoli', address: 'جنزور، شارع الشهداء', lat: 32.817, lng: 13.014, status: 'pending', owner: { id: 7, name: 'نادر الككلي', phone: '+218913000001' }, phone: '+218913000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30312', approved_at: null, created_at: iso(NOW - 2 * DAY), weight: 0 },
  { id: 7, name_ar: 'رابش الزاوية للقطع اليابانية', name_en: 'Zawiya Japanese Parts', city: 'الزاوية', city_en: 'Zawiya', address: 'الطريق الساحلي، مدخل الزاوية الشرقي', lat: 32.757, lng: 12.727, status: 'pending', owner: { id: 8, name: 'فتحي الشاوش', phone: '+218925000001' }, phone: '+218925000000', commission_rate_bp: 500, commercial_reg_no: 'CR-30318', approved_at: null, created_at: iso(NOW - 1 * DAY), weight: 0 },
]

const driverNames = ['علي الورفلي', 'محمد الترهوني', 'أسامة القماطي', 'فرج الشريف', 'عبدالله المسماري', 'حسين العبيدي', 'مصطفى السويحلي', 'إبراهيم بن عمران', 'طارق الفرجاني', 'بشير المقريف', 'صلاح الدرسي', 'وليد الغرياني']
const vehicleSpecs = [['pickup', 'Toyota', 'Hilux', 'أبيض'], ['van', 'Hyundai', 'H-1', 'فضي'], ['car', 'Kia', 'Picanto', 'أحمر'], ['motorcycle', 'Honda', 'CG125', 'أسود'], ['pickup', 'Nissan', 'Navara', 'رمادي']]
export const vehicles = []
export const drivers = []
let vid = 0, did = 0
stores.filter((s) => s.status !== 'pending').forEach((s, si) => {
  const n = s.id <= 2 ? 4 : s.id === 5 ? 1 : 3
  for (let i = 0; i < n; i++) {
    const [type, make, model, color] = vehicleSpecs[(si + i) % vehicleSpecs.length]
    const status = s.id === 5 ? 'out_of_service' : i === n - 1 && s.id === 2 ? 'maintenance' : pick(['available', 'in_use', 'in_use'])
    const v = { id: ++vid, store_id: s.id, store: { id: s.id, name_ar: s.name_ar, name_en: s.name_en }, plate_no: `${5 + si}-${int(10000, 99999)}`, type, make, model, year: int(2014, 2022), color, odometer_km: int(30000, 240000), registration_expiry: iso(NOW + int(-20, 300) * DAY).slice(0, 10), status, open_issues_count: status === 'maintenance' ? 1 : rnd() < 0.15 ? 1 : 0 }
    vehicles.push(v)
    if (type === 'motorcycle' && i > 2) continue
    const dStatus = s.id === 5 ? 'suspended' : status === 'maintenance' ? 'off_duty' : status === 'in_use' ? 'on_delivery' : pick(['available', 'available', 'off_duty'])
    const d = { id: ++did, store_id: s.id, store: v.store, user: { id: 100 + did, name: driverNames[(did - 1) % driverNames.length], phone: `+21891${int(1000000, 9999999)}`, status: dStatus === 'suspended' ? 'suspended' : 'active' }, license_no: `LY-${int(100000, 999999)}`, status: dStatus, current_vehicle_id: v.id, vehicle: { id: v.id, plate_no: v.plate_no, type: v.type }, last_lat: s.lat + (rnd() - 0.5) * 0.12, last_lng: s.lng + (rnd() - 0.5) * 0.14, last_seen_at: iso(NOW - int(0, 40) * 60000), delivered_count: int(25, 260) }
    v.driver = { id: d.id, user: { name: d.user.name } }
    drivers.push(d)
  }
})

const custNames = ['أحمد الزاوي', 'فاطمة بن سليمان', 'يوسف الفيتوري', 'مريم الشيباني', 'عبدالرحمن الككلي', 'سارة المنفي', 'منصور الحاسي', 'هدى الطرابلسي', 'نوري بالحاج', 'آمنة الصويعي', 'جمال العقوري', 'ريم الجهاني', 'معاذ الغويل', 'خديجة الرياني', 'ناصر البرعصي', 'سهام القذافي', 'أنور الكوني', 'لبنى المحجوب', 'رامي الهوني', 'إيمان الشركسي']
export const customers = Array.from({ length: 64 }, (_, i) => ({
  id: 500 + i, name: custNames[i % custNames.length] + (i >= custNames.length ? ` ${Math.floor(i / custNames.length) + 1}` : ''), phone: `+2189${pick(['1', '2', '4'])}${int(1000000, 9999999)}`, email: null, type: 'customer', status: i === 17 ? 'suspended' : 'active', created_at: iso(NOW - int(1, 200) * DAY), last_login_at: iso(NOW - int(0, 30) * DAY), orders_count: 0,
}))

export const staff = []
stores.forEach((s) => {
  staff.push({ id: s.owner.id, name: s.owner.name, phone: s.owner.phone, type: 'store_staff', status: 'active', staff: { role: 'owner', store: { id: s.id, name_ar: s.name_ar, name_en: s.name_en } }, created_at: s.created_at, last_login_at: iso(NOW - int(0, 5) * DAY) })
  if (s.status === 'active') {
    [['manager', 'مدير المحل'], ['inventory', 'أمين المخزن'], ['sales', 'موظف المبيعات']].forEach(([role, title], i) =>
      staff.push({ id: 300 + s.id * 10 + i, name: `${title} – ${s.name_ar.split(' ')[1]}`, phone: `+21891${int(1000000, 9999999)}`, type: 'store_staff', status: 'active', staff: { role, store: { id: s.id, name_ar: s.name_ar, name_en: s.name_en } }, created_at: s.created_at, last_login_at: iso(NOW - int(0, 9) * DAY) }))
  }
})

const partTitles = [['محرك ديزل 2.8 كامل', '2.8L diesel engine', 14500], ['فانوس أمامي يمين LED', 'Right LED headlight', 850], ['جيربوكس أوتوماتيك', 'Automatic gearbox', 5200], ['كمبيوتر محرك', 'Engine ECU', 1200], ['باب خلفي يسار', 'Rear left door', 1800], ['طقم كراسي جلد', 'Leather seat set', 4500], ['فانوس خلفي يسار', 'Left tail light', 650], ['كمبروسر تكييف', 'A/C compressor', 1100], ['صدام أمامي', 'Front bumper', 450], ['مراية جانبية يمين', 'Right power mirror', 380], ['شاشة الوسائط', 'Infotainment screen', 950], ['تيربو ديزل', 'Diesel turbocharger', 1650], ['مساعد أمامي يسار', 'Front left strut', 220], ['دينامو شحن', 'Alternator', 520], ['علبة دركسيون', 'Steering rack', 1300], ['طقم جنوط 20 بوصة', '20" rim set', 2600], ['رديتر ماء', 'Radiator', 700], ['إيرباق المقود', 'Steering airbag', 600], ['كبوت', 'Bonnet', 900], ['سلف', 'Starter motor', 330]]
const FLOW = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed']
export const orders = []
const activeStores = stores.filter((s) => s.weight > 0)
let oid = 0
for (let day = 179; day >= 0; day--) {
  const growth = 0.55 + (179 - day) / 179 * 0.9
  const dow = new Date(NOW - day * DAY).getDay()
  const perDay = Math.round((dow === 5 ? 2 : 6) * growth + rnd() * 3)
  for (let k = 0; k < perDay; k++) {
    const store = (() => { let r = rnd() * activeStores.reduce((a, s) => a + s.weight, 0); for (const s of activeStores) { r -= s.weight; if (r <= 0) return s } return activeStores[0] })()
    if (store.id === 5 && day < 20) continue
    const cust = customers[int(0, customers.length - 1)]
    const nItems = rnd() < 0.8 ? 1 : 2
    const items = Array.from({ length: nItems }, () => { const [tar, ten, price] = pick(partTitles); const p = Math.round(price * (0.85 + rnd() * 0.3)) * 1000; return { title_ar: tar, title_en: ten, quantity: 1, unit_price: p, line_total: p } })
    const subtotal = items.reduce((a, i) => a + i.line_total, 0)
    const km = Math.round((2 + rnd() * 22) * 10) / 10
    const delivery_fee = Math.ceil((10000 + km * 1000) / 500) * 500
    let status
    if (day > 1) status = rnd() < 0.07 ? 'cancelled' : rnd() < 0.05 ? 'rejected' : rnd() < 0.02 ? 'returned' : 'completed'
    else if (day === 1) status = pick(['completed', 'delivered', 'delivered', 'cancelled'])
    else status = pick(['pending', 'pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'out_for_delivery', 'delivered'])
    const placed = NOW - day * DAY - int(0, 10 * 60) * 60000 - (day === 0 ? 0 : int(0, 4) * 3600000)
    const storeDrivers = drivers.filter((d) => d.store_id === store.id)
    const hasDelivery = FLOW.indexOf(status) >= 4 || status === 'returned' || (status === 'ready_for_delivery' && rnd() < 0.5)
    const driver = hasDelivery && storeDrivers.length ? pick(storeDrivers) : null
    const o = {
      id: ++oid, number: `RB${new Date(placed).toISOString().slice(2, 10).replace(/-/g, '')}${(oid * 7919).toString(36).toUpperCase().slice(-4).padStart(4, 'X')}`,
      store_id: store.id, store: { id: store.id, name_ar: store.name_ar, name_en: store.name_en }, customer_id: cust.id, customer: { id: cust.id, name: cust.name, phone: cust.phone },
      status, payment_method: 'cash_on_delivery', payment_status: ['delivered', 'completed'].includes(status) ? 'paid' : 'unpaid',
      subtotal, delivery_fee, delivery_distance_km: km, commission_amount: Math.floor(subtotal * store.commission_rate_bp / 10000), total: subtotal + delivery_fee,
      address: { label: 'المنزل', city: store.city, district: pick(['حي الأندلس', 'سوق الجمعة', 'عين زارة', 'قرجي', 'الدهماني', 'بن عاشور', 'الفويهات', 'الزروق', 'المدينة']), lat: store.lat + (rnd() - 0.5) * 0.1, lng: store.lng + (rnd() - 0.5) * 0.12, name: cust.name, phone: cust.phone },
      items, placed_at: iso(placed),
      delivery: driver ? { id: oid, status: { out_for_delivery: pick(['picked_up', 'on_the_way', 'on_the_way']), ready_for_delivery: pick(['assigned', 'acknowledged']), returned: 'failed' }[status] ?? 'delivered', driver_id: driver.id, driver: { id: driver.id, user: { name: driver.user.name, phone: driver.user.phone } }, vehicle: driver.vehicle, assigned_at: iso(placed + int(20, 90) * 60000) } : null,
      cancel_reason: status === 'cancelled' ? pick(['وجدت القطعة في مكان أقرب', 'طلب بالخطأ', 'تأخر المحل في الرد']) : null,
      reject_reason: status === 'rejected' ? pick(['القطعة محجوزة لزبون في المحل', 'تبين وجود عيب في القطعة']) : null,
    }
    if (o.delivery?.status === 'delivered') o.delivery.delivered_at = iso(placed + int(70, 240) * 60000)
    cust.orders_count++
    orders.push(o)
  }
}
orders.reverse()

export function orderHistory(o) {
  const t0 = new Date(o.placed_at).getTime()
  const steps = [['pending', 0]]
  if (o.status === 'rejected') steps.push(['rejected', 14])
  else if (o.status === 'cancelled') steps.push(['cancelled', 9])
  else {
    const reach = o.status === 'returned' ? 4 : FLOW.indexOf(o.status)
    const gaps = [0, 11, 25, 48, 70, 125, 1440]
    for (let i = 1; i <= reach; i++) steps.push([FLOW[i], gaps[i]])
    if (o.status === 'returned') steps.push(['returned', 180])
  }
  return steps.map(([to, m], i) => ({ id: i, from_status: i ? steps[i - 1][0] : null, to_status: to, created_at: iso(t0 + m * 60000) }))
}

export const settings = {
  'delivery.max_km': 60, 'delivery.default_base_fee': 10000, 'delivery.default_per_km_fee': 1000, 'delivery.max_attempts': 2,
  'commission.default_bp': 500, 'payments.methods': ['cash_on_delivery'], 'orders.reservation_minutes': 30,
  'notifications.push_enabled': true, 'notifications.sms_enabled': true,
  'general.support_phone': '+218910000000', 'general.maintenance_mode': false,
  'policies.returns_ar': 'يحق للزبون إرجاع القطعة خلال 3 أيام من الاستلام إذا لم تطابق الوصف، بشرط عدم تركيبها أو العبث بها.',
  'policies.returns_en': 'Parts may be returned within 3 days of delivery if they do not match the listing, provided they were not installed or tampered with.',
}

export const partsCount = { 1: 412, 2: 268, 3: 197, 4: 143, 5: 38, 6: 0, 7: 0 }
export const NOW_TS = NOW

// ── Join requests, plans, subscriptions ─────────────────────────────────────
const at = (days) => new Date(Date.now() + days * DAY).toISOString()
export const plans = [
  ['store', 'الأساسية', 'Basic', 'للمحلات التي تبدأ البيع عبر التطبيق', 'For stores starting to sell online', 75, 30, 150, 2],
  ['store', 'الاحترافية', 'Professional', 'مخزون أكبر وأسطول توصيل خاص', 'Larger inventory with your own fleet', 150, 30, 1000, 10],
  ['store', 'السنوية المفتوحة', 'Unlimited yearly', 'بدون حدود، وتوفير شهرين', 'No limits, two months free', 1500, 365, null, null],
  ['driver', 'تجربة مجانية', 'Free trial', 'أسبوعان للتجربة', 'Two weeks to try it out', 0, 14, null, null],
  ['driver', 'شهرية', 'Monthly', 'اشتراك سائق لمدة شهر', 'One month driver subscription', 30, 30, null, null],
  ['driver', 'ربع سنوية', 'Quarterly', 'ثلاثة أشهر بسعر أوفر', 'Three months at a better price', 80, 90, null, null],
].map(([audience, name_ar, name_en, description_ar, description_en, price, duration_days, max_parts, max_drivers], i) => (
  { id: i + 1, audience, name_ar, name_en, description_ar, description_en, price: price * 1000, duration_days, max_parts, max_drivers, is_active: true, sort: i }))

export const subscriptions = [[1, 2, -25], [2, 3, -120], [3, 2, -4], [4, 3, -300]].map(([store_id, plan_id, start], i) => {
  const plan = plans.find((p) => p.id === plan_id)
  return { id: i + 1, plan_id, store_id, driver_id: null, starts_at: at(start), ends_at: at(start + plan.duration_days), status: 'active', amount_paid: plan.price, payment_method: i % 2 ? 'bank_transfer' : 'cash', created_at: at(start) }
})

const applicant = (id, name, phone, email) => ({ id, name, phone, email, phone_verified_at: at(-1) })
export const applications = [
  { id: 1, kind: 'store', status: 'pending', user: applicant(801, 'طارق الفيتوري', '+218912340001', 'tarek@example.com'), plan_id: 2, document_names: ['السجل التجاري.jpg', 'البطاقة الشخصية.jpg'], created_at: at(-0.1),
    data: { applicant_name: 'طارق الفيتوري', name_ar: 'رابش تاجوراء', name_en: 'Tajoura Salvage', city: 'طرابلس', address: 'تاجوراء، طريق الشط', lat: 32.8817, lng: 13.3506, commercial_reg_no: 'CR-30991', note: 'لدينا قرابة 400 قطعة جاهزة للعرض.' } },
  { id: 2, kind: 'store', status: 'contacted', user: applicant(802, 'وليد بن حليم', '+218923450002', 'walid@example.com'), plan_id: 1, document_names: [], contacted_at: at(-0.2), admin_note: 'تم الاتصال، سيحضر صباح الأحد لدفع الاشتراك.', created_at: at(-1.3),
    data: { applicant_name: 'وليد بن حليم', name_ar: 'رابش الزاوية الحديث', name_en: 'Zawiya Modern Salvage', city: 'الزاوية', address: 'الطريق الساحلي، قرب المصفاة', lat: 32.7571, lng: 12.7278, commercial_reg_no: null, note: null } },
  { id: 3, kind: 'driver', status: 'pending', user: applicant(803, 'أنس المجبري', '+218944560003', 'anas@example.com'), plan_id: 4, document_names: ['رخصة القيادة.jpg'], created_at: at(-0.5),
    data: { applicant_name: 'أنس المجبري', city: 'بنغازي', license_no: 'LY-774120', license_expiry: at(1000), vehicle_type: 'pickup', vehicle_make: 'Toyota', vehicle_model: 'Hilux', plate_no: '8-77120', note: 'متفرغ للعمل مساءً.' } },
  { id: 4, kind: 'driver', status: 'rejected', user: applicant(804, 'سفيان العماري', '+218915670004', 'sofian@example.com'), plan_id: null, document_names: [], rejection_reason: 'رخصة القيادة منتهية', reviewed_at: at(-3), reviewer: { id: 1, name: 'إدارة منصة رابش' }, created_at: at(-5),
    data: { applicant_name: 'سفيان العماري', city: 'طرابلس', license_no: 'LY-110233', license_expiry: at(-20), note: null } },
]
export const notifications = applications.filter((a) => a.status === 'pending').map((a) => ({
  id: `n${a.id}`, type: 'application.new', title: a.kind === 'store' ? 'طلب انضمام محل جديد' : 'طلب انضمام سائق جديد', body: `${a.data.name_ar || a.user.name} — \u2066${a.user.phone}\u2069`, data: { application_id: a.id }, read_at: null, created_at: a.created_at,
}))
