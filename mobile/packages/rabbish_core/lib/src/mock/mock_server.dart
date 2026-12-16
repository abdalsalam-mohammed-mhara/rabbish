// In-app implementation of the Rabbish API (backend/routes/api.php) used when no
// API_URL is configured. Same paths, same JSON shapes, same business rules
// (stock reservation, order/delivery state machines, store-scoped data, role permissions).
import 'dart:convert';
import 'dart:math';

import '../api_client.dart';
import 'mock_data.dart';

class _Route {
  _Route(this.method, String pattern, this.handler) : re = RegExp('^$pattern\$');
  final String method;
  final RegExp re;
  final J Function(List<String> m, Map<String, String> q, J body) handler;
}

const _rolePerms = {
  'owner': ['*'],
  'manager': ['dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view', 'orders.manage', 'deliveries.assign', 'fleet.view', 'fleet.manage', 'finance.view', 'staff.manage', 'support.reply'],
  'inventory': ['dashboard.view', 'inventory.view', 'inventory.manage', 'orders.view'],
  'sales': ['dashboard.view', 'inventory.view', 'orders.view', 'orders.manage', 'deliveries.assign', 'fleet.view', 'support.reply'],
};

class MockServer {
  MockServer._() {
    _seed();
    _routes = _buildRoutes();
  }
  static final MockServer instance = MockServer._();

  final _rnd = Random(7);
  late final List<_Route> _routes;
  String _app = 'customer';

  // Personas: customer #500, store #1 staff (role chosen at login), driver #1 of store #1.
  static const myStoreId = 1;
  static const myDriverId = 1;
  static const myCustomerId = 500;
  String storeRole = 'owner';
  final J me = {'id': 500, 'name': 'أحمد الزاوي', 'phone': '+218913456789', 'email': null, 'type': 'customer', 'locale': 'ar'};

  /// The signed-in account of each app and, for new store owners and drivers, their join request.
  final Map<String, J> _accounts = {};
  static const _code = '123456';

  final List<J> parts = [];
  final List<J> orders = [];
  final List<J> deliveries = [];
  final List<J> drivers = [];
  final List<J> vehicles = [];
  final List<J> addresses = [];
  final List<J> garage = [];
  final List<J> notifications = [];
  final List<J> tickets = [];
  final List<J> staff = [];
  final List<J> issues = [];
  final List<J> inspections = [];
  final List<J> announcements = [];
  final List<J> payments = [];
  final List<J> customers = [];
  J? shift;
  int _seq = 1000;
  int _next() => ++_seq;
  String _iso(DateTime d) => d.toUtc().toIso8601String();
  DateTime get _now => DateTime.now();

  // ───────────────────────────────────────────── entry point
  Future<J> handle(String app, String method, String path, Map<String, String> q, J body) async {
    _app = app;
    await Future<void>.delayed(Duration(milliseconds: 180 + _rnd.nextInt(220)));
    for (final r in _routes) {
      if (r.method != method) continue;
      final m = r.re.firstMatch(path);
      if (m != null) {
        final groups = [for (var i = 1; i <= m.groupCount; i++) m.group(i)!];
        return _deepCopy(r.handler(groups, q, body)) as J;
      }
    }
    throw ApiException(404, 'Mock: no route for $method $path');
  }

  dynamic _deepCopy(dynamic v) => v is Map
      ? {for (final e in v.entries) e.key as String: _deepCopy(e.value)}
      : v is List
          ? v.map(_deepCopy).toList()
          : v;

  J _ok(dynamic data, [J? meta]) => {'data': data, if (meta != null) 'meta': meta};

  J _page(List<J> rows, Map<String, String> q) {
    final per = int.tryParse(q['per_page'] ?? '') ?? 20;
    final page = int.tryParse(q['page'] ?? '') ?? 1;
    final slice = rows.skip((page - 1) * per).take(per).toList();
    return _ok(slice, {'page': page, 'per_page': per, 'total': rows.length, 'last_page': max(1, (rows.length / per).ceil())});
  }

  J get _account => _accounts[_app] ?? _fail(401, 'Unauthenticated.');

  J _token() => {'token': 'demo-$_app', 'user': _account};

  J _subscription(J plan, int days) => {'plan': plan, 'ends_at': _iso(_now.add(Duration(days: days))), 'valid': true};

  J _staffAccount(J s) {
    storeRole = s['role'] as String;
    return {
      ...(s['user'] as J), 'type': 'store_staff', 'role': storeRole, 'permissions': _rolePerms[storeRole], 'store': _store(myStoreId), 'onboarding': 'active',
      if (storeRole == 'owner') 'subscription': _subscription(mockPlans[1], 21),
    };
  }

  J _driverAccount(J d) => {...(d['user'] as J), 'type': 'driver', 'store': _store(1), 'driver': _driverJson(d), 'onboarding': 'active', 'subscription': _subscription(mockPlans[4], 12)};

  void _checkPhone(J b) {
    if (!RegExp(r'^\+2189[1-5]\d{7}$').hasMatch('${b['phone']}')) throw ApiException(422, 'Invalid phone', errors: {'phone': ['رقم الهاتف غير صحيح']});
  }

  void _checkCode(J b) {
    if (b['code'] != _code) throw ApiException(422, 'Incorrect code.', code: 'otp_invalid', errors: {'code': ['الرمز غير صحيح']});
  }

  static String _dataUri(UploadFile f) {
    final ext = f.name.split('.').last.toLowerCase();
    return 'data:image/${ext == 'jpg' ? 'jpeg' : ext};base64,${base64Encode(f.bytes)}';
  }

  List<String> _photos(dynamic v) => [for (final f in (v as List?) ?? const []) _dataUri(f as UploadFile)];

  Never _fail(int status, String msg, [String? code]) => throw ApiException(status, msg, code: code);

  void _need(String perm) {
    final p = _rolePerms[storeRole]!;
    if (!p.contains('*') && !p.contains(perm)) _fail(403, 'Missing permission: $perm');
  }

  // ───────────────────────────────────────────── json builders
  J _model(int id) {
    final m = mockModels.firstWhere((x) => x['id'] == id);
    return {...m, 'make': mockMakes.firstWhere((x) => x['id'] == m['make_id'])};
  }

  J? _engine(int? id) => id == null ? null : mockEngines.firstWhere((e) => e['id'] == id);
  J _store(int id) => mockStores.firstWhere((s) => s['id'] == id);
  J _category(int id) => mockCategories.firstWhere((c) => c['id'] == id);

  J _donor(int id) {
    final d = mockDonors.firstWhere((x) => x['id'] == id);
    return {...d, 'vehicle_model': _model(d['vehicle_model_id'] as int), 'engine': _engine(d['engine_id'] as int?)};
  }

  J _partJson(J p) => {
        ...p,
        'quantity_available': max(0, (p['quantity_on_hand'] as int) - (p['quantity_reserved'] as int)),
        'store': _store(p['store_id'] as int),
        'category': _category(p['category_id'] as int),
        'donor_vehicle': p['donor_vehicle_id'] == null ? null : _donor(p['donor_vehicle_id'] as int),
        'images': p['photos'] ?? const <J>[],
        'compatibilities': [
          for (final c in (p['compat'] as List)) {...(c as J), 'vehicle_model': _model(c['vehicle_model_id'] as int), 'engine': _engine(c['engine_id'] as int?)}
        ],
      };

  J _driverJson(J d) {
    final v = vehicles.where((x) => x['id'] == d['current_vehicle_id']).firstOrNull;
    return {...d, 'vehicle': v, 'deliveries': deliveries.where((x) => x['driver_id'] == d['id'] && const ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'].contains(x['status'])).map((x) => {...x, 'order': _orderLite(x['order_id'] as int)}).toList()};
  }

  J _orderLite(int id) {
    final o = orders.firstWhere((x) => x['id'] == id);
    return {'id': o['id'], 'number': o['number'], 'address': o['address'], 'total': o['total'], 'payment_method': o['payment_method'], 'status': o['status']};
  }

  J _orderJson(J o) {
    final d = deliveries.where((x) => x['order_id'] == o['id']).lastOrNull;
    return {
      ...o,
      'store': _store(o['store_id'] as int),
      'customer': customers.firstWhere((c) => c['id'] == o['customer_id'], orElse: () => me),
      'delivery': d == null ? null : _deliveryJson(d),
    };
  }

  J _deliveryJson(J d, {bool withOrder = false}) {
    final drv = drivers.firstWhere((x) => x['id'] == d['driver_id']);
    final o = orders.firstWhere((x) => x['id'] == d['order_id']);
    return {
      ...d,
      'driver': {'id': drv['id'], 'user': drv['user'], 'status': drv['status']},
      'vehicle': vehicles.firstWhere((v) => v['id'] == d['fleet_vehicle_id']),
      if (withOrder) 'order': {...o, 'customer': customers.firstWhere((c) => c['id'] == o['customer_id'], orElse: () => me)},
      if (withOrder) 'store': _store(d['store_id'] as int),
    };
  }

  void _notify(String app, String title, String body, [String type = 'info', J data = const {}]) {
    notifications.insert(0, {'id': _next(), 'app': app, 'type': type, 'title': title, 'body': body, 'data': data, 'read_at': null, 'created_at': _iso(_now)});
  }

  // ───────────────────────────────────────────── seed
  void _seed() {
    customers.addAll([
      me,
      {'id': 501, 'name': 'فاطمة بن سليمان', 'phone': '+218924567890'},
      {'id': 502, 'name': 'منصور الحاسي', 'phone': '+218917788990'},
      {'id': 503, 'name': 'هدى الطرابلسي', 'phone': '+218925566778'},
      {'id': 504, 'name': 'نوري بالحاج', 'phone': '+218913344556'},
    ]);
    addresses.addAll([
      {'id': 1, 'label': 'المنزل', 'city': 'طرابلس', 'district': 'حي الأندلس', 'street': 'شارع جرابة', 'landmark': 'قرب صيدلية الشفاء', 'lat': 32.879, 'lng': 13.135, 'is_default': true},
      {'id': 2, 'label': 'العمل', 'city': 'طرابلس', 'district': 'وسط المدينة', 'street': 'شارع عمر المختار', 'landmark': null, 'lat': 32.889, 'lng': 13.180, 'is_default': false},
    ]);
    garage.add({'id': 1, 'vehicle_model_id': 1, 'vehicle_model': _model(1), 'year': 2019, 'engine_id': 2, 'engine': _engine(2), 'nickname': 'سيارتي', 'is_default': true});

    var pid = 0;
    for (final r in mockPartRows) {
      final donor = mockDonors.firstWhere((d) => d['id'] == r[0]);
      final year = donor['year'] as int;
      pid++;
      parts.add({
        'id': pid, 'store_id': donor['store_id'], 'category_id': r[1], 'donor_vehicle_id': r[0],
        'sku': 'RB-${donor['id']}-$pid', 'title_ar': r[2], 'title_en': r[3], 'oem_number': r[4], 'condition': r[5],
        'price': (r[6] as int) * 1000, 'quantity_on_hand': r[7], 'quantity_reserved': 0, 'low_stock_threshold': 1,
        'warranty_days': (r[6] as int) > 3000 ? 14 : 3, 'status': 'active',
        'description_ar': r[8], 'description_en': 'Original part removed from a $year ${mockModels.firstWhere((m) => m['id'] == donor['vehicle_model_id'])['name_en']} (${donor['mileage_km']} km).',
        'compat': [
          {'vehicle_model_id': donor['vehicle_model_id'], 'year_from': year - 2, 'year_to': year + 3, 'engine_id': r[9] == true ? donor['engine_id'] : null}
        ],
        'created_at': _iso(_now.subtract(Duration(days: 22 - pid))),
        'photos': <J>[],
      });
    }

    final specs = [
      ['5-41230', 'pickup', 'Toyota', 'Hilux', 2019, 'أبيض'],
      ['5-52870', 'van', 'Hyundai', 'H-1', 2017, 'فضي'],
      ['5-60115', 'car', 'Kia', 'Picanto', 2020, 'أحمر'],
      ['5-71402', 'motorcycle', 'Honda', 'CG125', 2021, 'أسود'],
    ];
    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      vehicles.add({'id': i + 1, 'store_id': 1, 'plate_no': s[0], 'type': s[1], 'make': s[2], 'model': s[3], 'year': s[4], 'color': s[5],
        'odometer_km': 48210 + i * 21340, 'registration_expiry': _iso(_now.add(Duration(days: 40 + i * 90))).substring(0, 10),
        'status': i == 3 ? 'maintenance' : (i == 0 ? 'in_use' : 'available'), 'open_issues_count': i == 3 ? 1 : 0});
    }
    final names = [['علي الورفلي', '+218912005000'], ['محمد الترهوني', '+218912005100'], ['أسامة القماطي', '+218912005200'], ['فرج الشريف', '+218912005300']];
    for (var i = 0; i < names.length; i++) {
      drivers.add({'id': i + 1, 'store_id': 1, 'user': {'id': 100 + i, 'name': names[i][0], 'phone': names[i][1], 'status': 'active'},
        'license_no': 'LY-${480120 + i * 3317}', 'status': i == 0 ? 'on_delivery' : (i == 3 ? 'off_duty' : 'available'),
        'current_vehicle_id': i < 3 ? i + 1 : null, 'last_lat': 32.853 + (i - 1.5) * 0.018, 'last_lng': 13.214 - i * 0.02,
        'last_seen_at': _iso(_now.subtract(Duration(minutes: i * 3))), 'delivered_count': 212 - i * 47});
    }
    vehicles[0]['driver'] = {'user': drivers[0]['user']};
    vehicles[1]['driver'] = {'user': drivers[1]['user']};
    vehicles[2]['driver'] = {'user': drivers[2]['user']};

    staff.addAll([
      {'id': 1, 'role': 'owner', 'user': {'id': 2, 'name': 'خالد العمري', 'phone': '+218912000001', 'status': 'active'}},
      {'id': 2, 'role': 'manager', 'user': {'id': 11, 'name': 'سامي الفيتوري', 'phone': '+218912000200', 'status': 'active'}},
      {'id': 3, 'role': 'inventory', 'user': {'id': 12, 'name': 'رضا المصراتي', 'phone': '+218912000300', 'status': 'active'}},
      {'id': 4, 'role': 'sales', 'user': {'id': 13, 'name': 'مهند الككلي', 'phone': '+218912000400', 'status': 'active'}},
    ]);

    // Orders for store #1 in every state; several belong to the customer persona.
    final plan = <List<dynamic>>[
      // [status, customerId, partId, minutesAgo, driverId?, deliveryStatus?]
      ['pending', 500, 2, 6, null, null],
      ['pending', 502, 12, 14, null, null],
      ['accepted', 503, 8, 35, null, null],
      ['preparing', 504, 11, 52, null, null],
      ['ready_for_delivery', 501, 13, 80, 2, 'assigned'],
      ['out_for_delivery', 500, 4, 95, 1, 'on_the_way'],
      ['ready_for_delivery', 502, 9, 70, 1, 'acknowledged'],
      ['delivered', 503, 7, 300, 1, 'delivered'],
      ['completed', 500, 5, 60 * 26, 2, 'delivered'],
      ['completed', 504, 6, 60 * 50, 3, 'delivered'],
      ['completed', 501, 3, 60 * 75, 1, 'delivered'],
      ['completed', 500, 10, 60 * 24 * 6, 1, 'delivered'],
      ['cancelled', 502, 1, 60 * 30, null, null],
      ['rejected', 503, 12, 60 * 98, null, null],
    ];
    for (final row in plan) {
      _seedOrder(row[0] as String, row[1] as int, row[2] as int, row[3] as int, row[4] as int?, row[5] as String?);
    }
    // A couple of orders at other stores for the customer.
    _seedOrder('accepted', 500, 14, 40, null, null);

    issues.add({'id': 1, 'fleet_vehicle_id': 4, 'vehicle': {'id': 4, 'plate_no': '5-71402'}, 'driver': {'user': drivers[3]['user']}, 'kind': 'mechanical', 'severity': 'high', 'description': 'صوت في علبة السرعة وتسريب زيت', 'status': 'open', 'created_at': _iso(_now.subtract(const Duration(hours: 20)))});
    announcements.add({'id': 1, 'title': 'تذكير بتسليم النقدية', 'body': 'يرجى تسليم المبالغ المحصلة إلى المحاسب قبل الساعة 8 مساءً يومياً.', 'author': {'name': 'خالد العمري'}, 'created_at': _iso(_now.subtract(const Duration(hours: 5)))});
    announcements.add({'id': 2, 'title': 'إغلاق طريق المطار', 'body': 'طريق المطار مغلق جزئياً اليوم، استخدموا الطريق الدائري الثالث.', 'author': {'name': 'سامي الفيتوري'}, 'created_at': _iso(_now.subtract(const Duration(minutes: 50)))});
    int orderIn(String status, [int? customer]) => orders.firstWhere((o) => o['status'] == status && o['store_id'] == 1 && (customer == null || o['customer_id'] == customer))['id'] as int;
    _notify('customer', 'طلبك في الطريق إليك', 'السائق علي الورفلي انطلق بطلبك', 'order.status', {'order_id': orderIn('out_for_delivery', 500)});
    _notify('store', 'طلب جديد', 'طلب جديد بانتظار التأكيد', 'order.new', {'order_id': orderIn('pending')});
    _notify('store', 'تنبيه مخزون', 'كمبيوتر محرك ECU — متبقي 0', 'stock.low');
    _notify('driver', 'مهمة توصيل جديدة', 'تم تعيين طلب جديد لك', 'delivery.assigned', {'delivery_id': deliveries.firstWhere((d) => d['driver_id'] == myDriverId && d['status'] == 'acknowledged')['id']});
    tickets.add({'id': 1, 'kind': 'inquiry', 'subject': parts[3]['title_ar'], 'part_id': 4, 'store_id': 1, 'store': _store(1), 'customer': customers[2], 'status': 'open', 'created_at': _iso(_now.subtract(const Duration(minutes: 38))), 'messages': <J>[
      {'id': 1, 'body': 'السلام عليكم، هل القطعة تركب على موديل 2018؟ وهل معها ضمان؟', 'sender': {'id': 502, 'name': customers[2]['name'], 'type': 'customer'}, 'created_at': _iso(_now.subtract(const Duration(minutes: 38)))},
    ]});
    tickets.add({'id': 2, 'kind': 'inquiry', 'subject': parts[1]['title_ar'], 'part_id': 2, 'store_id': 1, 'store': _store(1), 'customer': me, 'status': 'answered', 'created_at': _iso(_now.subtract(const Duration(days: 1))), 'messages': <J>[
      {'id': 2, 'body': 'هل يمكن معاينة القطعة قبل الدفع؟', 'sender': {'id': 500, 'name': me['name'], 'type': 'customer'}, 'created_at': _iso(_now.subtract(const Duration(days: 1)))},
      {'id': 3, 'body': 'أكيد، تعاينها مع السائق ثم تدفع نقداً.', 'sender': {'id': 2, 'name': 'خالد العمري', 'type': 'store_staff'}, 'created_at': _iso(_now.subtract(const Duration(hours: 23)))},
    ]});
    shift = {'id': 1, 'started_at': _iso(_now.subtract(const Duration(hours: 3, minutes: 12))), 'ended_at': null};
  }

  void _seedOrder(String status, int customerId, int partId, int minutesAgo, int? driverId, String? dStatus) {
    final p = parts.firstWhere((x) => x['id'] == partId);
    final placed = _now.subtract(Duration(minutes: minutesAgo));
    final addr = customerId == 500 ? addresses.first : {'label': 'المنزل', 'city': 'طرابلس', 'district': ['سوق الجمعة', 'عين زارة', 'قرجي', 'الدهماني'][customerId % 4], 'street': null, 'lat': 32.86 + (customerId % 5) * 0.01, 'lng': 13.16 + (customerId % 3) * 0.02};
    final cust = customers.firstWhere((c) => c['id'] == customerId);
    final fee = 14500 + (customerId % 4) * 1500;
    final id = _next();
    final steps = _stepsTo(status);
    final o = <String, dynamic>{
      'id': id, 'number': 'RB${placed.year % 100}${placed.month.toString().padLeft(2, '0')}${placed.day.toString().padLeft(2, '0')}${(id * 7919).toRadixString(36).toUpperCase().substring(0, 4)}',
      'store_id': p['store_id'], 'customer_id': customerId, 'status': status, 'payment_method': 'cash_on_delivery',
      'payment_status': const ['delivered', 'completed'].contains(status) ? 'paid' : 'unpaid',
      'subtotal': p['price'], 'delivery_fee': fee, 'delivery_distance_km': 4.5 + (customerId % 5), 'total': (p['price'] as int) + fee,
      'address': {...addr, 'name': cust['name'], 'phone': cust['phone']},
      'items': [{'part_id': p['id'], 'title_ar': p['title_ar'], 'title_en': p['title_en'], 'oem_number': p['oem_number'], 'condition': p['condition'], 'quantity': 1, 'unit_price': p['price'], 'line_total': p['price']}],
      'placed_at': _iso(placed), 'customer_note': status == 'pending' && customerId == 500 ? 'الرجاء التأكد من سلامة الماسكات' : null,
      'cancel_reason': status == 'cancelled' ? 'وجدت القطعة في مكان أقرب' : null,
      'reject_reason': status == 'rejected' ? 'القطعة محجوزة لزبون في المحل' : null,
      'history': <J>[for (var i = 0; i < steps.length; i++) {'to_status': steps[i], 'created_at': _iso(placed.add(Duration(minutes: i * min(18, max(1, minutesAgo ~/ (steps.length + 1))))))}],
    };
    orders.insert(0, o);
    if (status == 'pending') p['quantity_reserved'] = (p['quantity_reserved'] as int) + 1;
    if (driverId != null) {
      deliveries.add({
        'id': _next(), 'store_id': p['store_id'], 'order_id': id, 'driver_id': driverId, 'fleet_vehicle_id': drivers.firstWhere((d) => d['id'] == driverId)['current_vehicle_id'] ?? 1,
        'status': dStatus, 'code': '${100000 + _rnd.nextInt(899999)}', 'attempts': 1,
        'assigned_at': _iso(placed.add(const Duration(minutes: 25))),
        'picked_up_at': dStatus == 'on_the_way' || dStatus == 'delivered' ? _iso(placed.add(const Duration(minutes: 45))) : null,
        'on_the_way_at': dStatus == 'on_the_way' ? _iso(_now.subtract(const Duration(minutes: 9))) : null,
        'delivered_at': dStatus == 'delivered' ? _iso(placed.add(const Duration(minutes: 88))) : null,
        'cash_collected': dStatus == 'delivered' ? o['total'] : null,
        'events': <J>[
          for (final (i, s) in const ['assigned', 'acknowledged', 'picked_up', 'on_the_way', 'delivered'].indexed)
            if (i <= const ['assigned', 'acknowledged', 'picked_up', 'on_the_way', 'delivered'].indexOf('$dStatus'))
              {'status': s, 'created_at': _iso(s == 'on_the_way' && dStatus == 'on_the_way' ? _now.subtract(const Duration(minutes: 9)) : placed.add(Duration(minutes: const [25, 28, 45, 49, 88][i])))},
        ],
      });
      if (dStatus == 'delivered') {
        payments.add({'id': _next(), 'order_id': id, 'amount': o['total'], 'status': status == 'completed' && minutesAgo > 60 * 40 ? 'settled' : 'collected', 'collected_by_driver_id': driverId});
      }
    }
  }

  List<String> _stepsTo(String status) {
    const flow = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];
    if (status == 'cancelled' || status == 'rejected') return ['pending', status];
    return flow.sublist(0, flow.indexOf(status) + 1);
  }

  // ───────────────────────────────────────────── domain rules
  J _order(String id, {bool scoped = true}) {
    final o = orders.where((x) => '${x['id']}' == id).firstOrNull;
    if (o == null) _fail(404, 'Not found');
    if (scoped && _app == 'store' && o['store_id'] != myStoreId) _fail(404, 'Not found');
    if (scoped && _app == 'customer' && o['customer_id'] != myCustomerId) _fail(404, 'Not found');
    return o;
  }

  void _transition(J o, String to, {String? note}) {
    const allowed = {
      'pending': ['accepted', 'rejected', 'cancelled'],
      'accepted': ['preparing', 'cancelled'],
      'preparing': ['ready_for_delivery', 'cancelled'],
      'ready_for_delivery': ['out_for_delivery', 'cancelled'],
      'out_for_delivery': ['delivered', 'ready_for_delivery', 'returned'],
      'delivered': ['completed'],
    };
    final from = o['status'] as String;
    if (!(allowed[from] ?? const []).contains(to)) _fail(409, 'Cannot move from $from to $to', 'illegal_transition');
    for (final it in (o['items'] as List)) {
      final p = parts.firstWhere((x) => x['id'] == (it as J)['part_id']);
      final q = it['quantity'] as int;
      if (from == 'pending' && to == 'accepted') {
        p['quantity_reserved'] = max(0, (p['quantity_reserved'] as int) - q);
        p['quantity_on_hand'] = (p['quantity_on_hand'] as int) - q;
      } else if (from == 'pending' && (to == 'rejected' || to == 'cancelled')) {
        p['quantity_reserved'] = max(0, (p['quantity_reserved'] as int) - q);
      } else if (to == 'cancelled' || to == 'returned') {
        p['quantity_on_hand'] = (p['quantity_on_hand'] as int) + q;
      }
    }
    o['status'] = to;
    (o['history'] as List).add({'from_status': from, 'to_status': to, 'note': note, 'created_at': _iso(_now)});
    if (to == 'delivered') o['payment_status'] = 'paid';
  }

  // ───────────────────────────────────────────── routes
  List<_Route> _buildRoutes() => [
        // Auth
        _Route('POST', r'/auth/otp/request', (m, q, b) {
          _checkPhone(b);
          return _ok({'sent': true, 'is_new': b['phone'] != me['phone'], 'ttl': 300, 'length': 6, 'dev_code': _code});
        }),
        _Route('POST', r'/auth/otp/verify', (m, q, b) {
          _checkCode(b);
          if ('${b['name'] ?? ''}'.isNotEmpty) me['name'] = b['name'];
          me['phone'] = b['phone'];
          _accounts[_app] = me..['onboarding'] = 'active';
          return _ok(_token());
        }),
        _Route('POST', r'/auth/google', (m, q, b) {
          // A brand-new person, so the whole sign-up can be tried.
          final J fresh = {'name': _app == 'customer' ? me['name'] : 'طارق الشريف', 'email': 'demo@gmail.example', 'phone': null, 'google_linked': true, 'onboarding': 'phone'};
          _accounts[_app] = _app == 'customer' ? (me..addAll(fresh)) : {'id': _next(), 'type': _app == 'store' ? 'store_staff' : 'driver', ...fresh};
          return _ok(_token());
        }),
        _Route('POST', r'/auth/phone/request', (m, q, b) {
          _checkPhone(b);
          return _ok({'sent': true, 'ttl': 300, 'length': 6, 'channel': 'sms', 'dev_code': _code});
        }),
        _Route('POST', r'/auth/phone/verify', (m, q, b) {
          _checkCode(b);
          _account['phone'] = b['phone'];
          _account['onboarding'] = _app == 'customer' ? 'active' : 'application';
          return _ok({'token': null, 'user': _account});
        }),
        _Route('GET', r'/auth/me', (m, q, b) => _ok(_account)),
        _Route('POST', r'/auth/application', (m, q, b) {
          final docs = (b['documents'] as List?) ?? const [];
          final J data = {...b}..removeWhere((k, _) => k == 'documents' || k == 'plan_id');
          _account['name'] = b['applicant_name'];
          _account['onboarding'] = 'pending';
          _account['application'] = {
            'id': _next(), 'status': 'pending', 'data': data, 'plan': mockPlans.where((p) => p['id'] == b['plan_id']).firstOrNull,
            'document_names': [for (final d in docs) (d as UploadFile).name], 'contacted_at': null, 'rejection_reason': null, 'created_at': _iso(_now),
          };
          return _ok(_account['application']);
        }),
        // Not part of the real API: plays the admin's part in the demo. The new account takes over store #1 or
        // driver #1, so the app opens with sample orders, parts and deliveries.
        _Route('POST', r'/demo/approve', (m, q, b) {
          final app = _account['application'] as J? ?? _fail(409, 'No application');
          final data = app['data'] as J;
          final plan = app['plan'] as J? ?? mockPlans[_app == 'store' ? 1 : 4];
          final J persona = _app == 'store' ? staff.first : drivers.first;
          (persona['user'] as J).addAll({'name': _account['name'], 'phone': _account['phone']});
          if (_app == 'store') {
            _store(myStoreId).addAll({'name_ar': data['name_ar'], 'name_en': data['name_en'] ?? data['name_ar'], 'city': data['city'], 'address': data['address'], 'lat': data['lat'], 'lng': data['lng']});
          } else {
            persona['license_no'] = data['license_no'];
          }
          _accounts[_app] = {
            ...(_app == 'store' ? _staffAccount(persona) : _driverAccount(persona)),
            'email': _account['email'], 'google_linked': true,
            'subscription': _subscription(plan, plan['duration_days'] as int),
          };
          _notify(_app, 'تم تفعيل حسابك', 'باقة ${plan['name_ar']} – أهلاً بك في رابش', 'application.approved');
          return _ok(_account);
        }),
        _Route('POST', r'/auth/login', (m, q, b) {
          if (b['password'] != 'password') throw ApiException(422, 'Invalid credentials', errors: {'login': ['بيانات الدخول غير صحيحة']});
          final rows = _app == 'driver' ? drivers : staff;
          final persona = rows.where((x) => (x['user'] as J)['phone'] == b['login']).firstOrNull ?? rows.first;
          _accounts[_app] = _app == 'driver' ? _driverAccount(persona) : _staffAccount(persona);
          return _ok(_token());
        }),
        _Route('POST', r'/auth/logout', (m, q, b) {
          _accounts.remove(_app);
          return _ok({'logged_out': true});
        }),
        _Route('DELETE', r'/auth/account', (m, q, b) {
          final owner = _app == 'store' && storeRole == 'owner' && _account['onboarding'] == 'active';
          if (!owner) _accounts.remove(_app);
          return _ok({'deleted': !owner, 'requested': owner});
        }),
        _Route('GET', r'/app-config', (m, q, b) => _ok(mockAppConfig)),
        _Route('GET', r'/plans', (m, q, b) => _ok(mockPlans.where((p) => p['audience'] == q['audience']).toList())),
        _Route('POST', r'/auth/device-tokens', (m, q, b) => _ok({'registered': true})),

        // Catalog
        _Route('GET', r'/catalog/makes', (m, q, b) => _ok(mockMakes)),
        _Route('GET', r'/catalog/makes/(\d+)/models', (m, q, b) => _ok(mockModels.where((x) => '${x['make_id']}' == m[0]).toList())),
        _Route('GET', r'/catalog/models/(\d+)/engines', (m, q, b) => _ok(mockEngines.where((x) => '${x['vehicle_model_id']}' == m[0]).toList())),
        _Route('GET', r'/catalog/categories', (m, q, b) => _ok(mockCategories)),
        _Route('GET', r'/catalog/parts', (m, q, b) {
          Iterable<J> rows = parts.where((p) => p['status'] == 'active');
          final term = (q['q'] ?? '').trim().toLowerCase();
          if (term.isNotEmpty) {
            final t = term.replaceAll(RegExp(r'[\s-]'), '');
            rows = rows.where((p) => '${p['title_ar']} ${p['title_en']}'.toLowerCase().contains(term) || '${p['oem_number']}'.toLowerCase().replaceAll('-', '').contains(t));
          }
          if (q['category_id'] != null) rows = rows.where((p) => '${p['category_id']}' == q['category_id']);
          if (q['store_id'] != null) rows = rows.where((p) => '${p['store_id']}' == q['store_id']);
          if (q['model_id'] != null) {
            final year = int.tryParse(q['year'] ?? '');
            rows = rows.where((p) => (p['compat'] as List).any((c) => '${c['vehicle_model_id']}' == q['model_id'] && (year == null || (year >= (c['year_from'] as int) && year <= (c['year_to'] as int)))));
          }
          if (q['condition'] != null) {
            final c = q['condition']!.split(',');
            rows = rows.where((p) => c.contains(p['condition']));
          }
          if (q['max_price'] != null) rows = rows.where((p) => (p['price'] as int) <= int.parse(q['max_price']!));
          if (q['in_stock'] != '0') rows = rows.where((p) => (p['quantity_on_hand'] as int) > (p['quantity_reserved'] as int));
          final list = rows.map(_partJson).toList();
          switch (q['sort']) {
            case 'price_asc':
              list.sort((a, b) => (a['price'] as int).compareTo(b['price'] as int));
            case 'price_desc':
              list.sort((a, b) => (b['price'] as int).compareTo(a['price'] as int));
            default:
              list.sort((a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String));
          }
          return _page(list, q);
        }),
        _Route('GET', r'/catalog/stores', (m, q, b) {
          final term = (q['q'] ?? '').trim().toLowerCase();
          final rows = [
            for (final s in mockStores)
              if ((q['city'] == null || s['city'] == q['city']) && '${s['name_ar']} ${s['name_en']}'.toLowerCase().contains(term))
                {...s, 'parts_count': parts.where((p) => p['store_id'] == s['id'] && p['status'] == 'active').length},
          ];
          final lat = double.tryParse(q['lat'] ?? ''), lng = double.tryParse(q['lng'] ?? '');
          if (lat != null && lng != null) {
            double far(J s) => _haversine(lat, lng, s['lat'] as double, s['lng'] as double);
            rows.sort((a, b) => far(a).compareTo(far(b)));
          }
          return _page(rows, q);
        }),
        _Route('GET', r'/catalog/stores/(\d+)', (m, q, b) {
          final id = int.parse(m[0]);
          return _ok(_store(id), {'parts_count': parts.where((p) => p['store_id'] == id && p['status'] == 'active').length});
        }),
        _Route('GET', r'/catalog/parts/(\d+)', (m, q, b) {
          final p = parts.where((x) => '${x['id']}' == m[0]).firstOrNull ?? _fail(404, 'Not found');
          final similar = parts.where((x) => x['id'] != p['id'] && x['category_id'] == p['category_id'] && x['status'] == 'active').take(6).map(_partJson).toList();
          return _ok(_partJson(p), {'similar': similar});
        }),

        // Customer
        _Route('GET', r'/customer/profile', (m, q, b) => _ok({...me, 'addresses': addresses, 'vehicles': garage})),
        _Route('PUT', r'/customer/profile', (m, q, b) { me.addAll(b); return _ok(me); }),
        _Route('GET', r'/customer/addresses', (m, q, b) => _ok(addresses)),
        _Route('POST', r'/customer/addresses', (m, q, b) {
          final a = {...b, 'id': _next(), 'is_default': addresses.isEmpty || b['is_default'] == true};
          if (a['is_default'] == true) { for (final x in addresses) { x['is_default'] = false; } }
          addresses.add(a);
          return _ok(a);
        }),
        _Route('PUT', r'/customer/addresses/(\d+)', (m, q, b) {
          final a = addresses.where((x) => '${x['id']}' == m[0]).firstOrNull ?? _fail(404, 'Not found');
          if (b['is_default'] == true) { for (final x in addresses) { x['is_default'] = false; } }
          a.addAll(b);
          return _ok(a);
        }),
        _Route('DELETE', r'/customer/addresses/(\d+)', (m, q, b) { addresses.removeWhere((x) => '${x['id']}' == m[0]); return _ok({'deleted': true}); }),
        _Route('GET', r'/customer/vehicles', (m, q, b) => _ok(garage)),
        _Route('POST', r'/customer/vehicles', (m, q, b) {
          final v = {'id': _next(), 'vehicle_model_id': b['vehicle_model_id'], 'vehicle_model': _model(b['vehicle_model_id'] as int), 'year': b['year'], 'engine_id': b['engine_id'], 'engine': _engine(b['engine_id'] as int?), 'is_default': garage.isEmpty || b['is_default'] == true};
          if (v['is_default'] == true) { for (final x in garage) { x['is_default'] = false; } }
          garage.add(v);
          return _ok(v);
        }),
        _Route('PUT', r'/customer/vehicles/(\d+)', (m, q, b) {
          if (b['is_default'] == true) { for (final x in garage) { x['is_default'] = '${x['id']}' == m[0]; } }
          return _ok(garage.firstWhere((x) => '${x['id']}' == m[0]));
        }),
        _Route('DELETE', r'/customer/vehicles/(\d+)', (m, q, b) { garage.removeWhere((x) => '${x['id']}' == m[0]); return _ok({'deleted': true}); }),
        _Route('POST', r'/customer/cart/quote', (m, q, b) => _ok(_quote(b))),
        _Route('POST', r'/customer/checkout', (m, q, b) {
          final quote = _quote(b);
          final created = <J>[];
          for (final g in (quote['groups'] as List)) {
            for (final l in (g['lines'] as List)) {
              if (l['ok'] != true) _fail(409, 'Insufficient stock for ${l['title_en']}', 'insufficient_stock');
            }
          }
          final addr = addresses.firstWhere((a) => a['id'] == b['address_id']);
          for (final g in (quote['groups'] as List)) {
            final id = _next();
            final o = <String, dynamic>{
              'id': id, 'number': 'RB${_now.year % 100}${_now.month.toString().padLeft(2, '0')}${_now.day.toString().padLeft(2, '0')}${(id * 7919).toRadixString(36).toUpperCase().substring(0, 4)}',
              'store_id': g['store']['id'], 'customer_id': myCustomerId, 'status': 'pending', 'payment_method': b['payment_method'], 'payment_status': 'unpaid',
              'subtotal': g['subtotal'], 'delivery_fee': g['delivery_fee'], 'delivery_distance_km': g['distance_km'], 'total': g['total'],
              'address': {...addr, 'name': me['name'], 'phone': me['phone']}, 'customer_note': b['note'],
              'items': [for (final l in (g['lines'] as List)) {'part_id': l['part_id'], 'title_ar': l['title_ar'], 'title_en': l['title_en'], 'quantity': l['quantity'], 'unit_price': l['unit_price'], 'line_total': l['line_total']}],
              'placed_at': _iso(_now), 'history': <J>[{'to_status': 'pending', 'created_at': _iso(_now)}],
            };
            for (final l in (g['lines'] as List)) {
              final p = parts.firstWhere((x) => x['id'] == l['part_id']);
              p['quantity_reserved'] = (p['quantity_reserved'] as int) + (l['quantity'] as int);
            }
            orders.insert(0, o);
            created.add(o);
            _notify('store', 'طلب جديد ${o['number']}', 'بانتظار التأكيد', 'order.new', {'order_id': id});
          }
          return _ok({'id': _next(), 'grand_total': quote['grand_total'], 'orders': created.map(_orderJson).toList()});
        }),
        _Route('GET', r'/customer/orders', (m, q, b) {
          final mine = orders.where((o) => o['customer_id'] == myCustomerId);
          const done = ['completed', 'cancelled', 'rejected', 'returned', 'delivered'];
          final rows = (q['scope'] == 'past' ? mine.where((o) => done.contains(o['status'])) : mine.where((o) => !done.contains(o['status']))).map(_orderJson).toList();
          return _page(rows, q);
        }),
        _Route('GET', r'/customer/orders/(\d+)', (m, q, b) {
          final o = _order(m[0]);
          final d = deliveries.where((x) => x['order_id'] == o['id']).lastOrNull;
          final open = d != null && !const ['delivered', 'failed', 'cancelled'].contains(d['status']);
          final canCancel = o['status'] == 'pending' || (o['status'] == 'accepted');
          return _ok(_orderJson(o), {'can_cancel': canCancel, 'delivery_code': open ? d['code'] : null});
        }),
        _Route('POST', r'/customer/orders/(\d+)/cancel', (m, q, b) {
          final o = _order(m[0]);
          if (!const ['pending', 'accepted'].contains(o['status'])) _fail(409, 'This order can no longer be cancelled.');
          o['cancel_reason'] = b['reason'];
          _transition(o, 'cancelled', note: b['reason'] as String?);
          _notify('store', 'إلغاء طلب ${o['number']}', '${b['reason']}', 'order.cancelled', {'order_id': o['id']});
          return _ok(_orderJson(o));
        }),
        _Route('GET', r'/customer/orders/(\d+)/tracking', (m, q, b) {
          final o = _order(m[0]);
          final d = deliveries.where((x) => x['order_id'] == o['id']).lastOrNull;
          if (d == null || !const ['picked_up', 'on_the_way'].contains(d['status'])) return _ok({'available': false, 'status': d?['status']});
          final pos = _simulatedPosition(d, o);
          final drv = drivers.firstWhere((x) => x['id'] == d['driver_id']);
          return _ok({
            'available': true, 'status': d['status'], 'driver': drv['user'], 'vehicle': vehicles.firstWhere((v) => v['id'] == d['fleet_vehicle_id']),
            'position': {'lat': pos[0], 'lng': pos[1], 'at': _iso(_now)}, 'origin': {'lat': _store(o['store_id'] as int)['lat'], 'lng': _store(o['store_id'] as int)['lng']},
            'destination': {'lat': (o['address'] as J)['lat'], 'lng': (o['address'] as J)['lng']}, 'eta_minutes': max(2, (pos[2] * 14).round()),
          });
        }),
        _Route('GET', r'/(customer|store)/tickets', (m, q, b) => _page(tickets.where(_myTicket).toList(), q)),
        _Route('GET', r'/(customer|store)/tickets/(\d+)', (m, q, b) => _ok(_ticket(m[1]))),
        _Route('POST', r'/(customer|store)/tickets/(\d+)/messages', (m, q, b) {
          final t = _ticket(m[1]);
          final msg = {'id': _next(), 'body': b['body'], 'sender': _sender, 'created_at': _iso(_now)};
          (t['messages'] as List).add(msg);
          t['status'] = _app == 'store' ? 'answered' : 'open';
          _notify(_app == 'store' ? 'customer' : 'store', _app == 'store' ? 'رد من المحل' : 'رسالة جديدة من زبون', '${t['subject']}', _app == 'store' ? 'ticket.reply' : 'ticket.new', {'ticket_id': t['id']});
          return _ok(msg);
        }),
        _Route('POST', r'/customer/tickets', (m, q, b) {
          final storeId = b['order_id'] != null ? _order('${b['order_id']}')['store_id'] : parts.where((p) => p['id'] == b['part_id']).firstOrNull?['store_id'] ?? b['store_id'];
          final t = {'id': _next(), ...b, 'store_id': storeId, 'store': storeId == null ? null : _store(storeId as int), 'customer': me, 'status': 'open', 'created_at': _iso(_now), 'messages': <J>[{'id': _next(), 'body': b['body'], 'sender': _sender, 'created_at': _iso(_now)}]};
          tickets.insert(0, t);
          if (storeId == myStoreId) _notify('store', 'استفسار جديد', '${b['subject']}', 'ticket.new', {'ticket_id': t['id']});
          return _ok(t);
        }),
        _Route('GET', r'/(customer|driver|store)/notifications', (m, q, b) {
          final mine = notifications.where((n) => n['app'] == _app).toList();
          final res = _page(mine, q);
          (res['meta'] as J)['unread'] = mine.where((n) => n['read_at'] == null).length;
          return res;
        }),
        _Route('POST', r'/(?:customer|driver|store)/notifications/(\w+)/read', (m, q, b) {
          for (final n in notifications.where((n) => n['app'] == _app && (m[0] == 'all' || '${n['id']}' == m[0]))) {
            n['read_at'] ??= _iso(_now);
          }
          return _ok({'read': true});
        }),

        // Store (scoped to store #1, permission-checked)
        _Route('GET', r'/store/dashboard', (m, q, b) {
          _need('dashboard.view');
          final mine = orders.where((o) => o['store_id'] == myStoreId).toList();
          final today = DateTime(_now.year, _now.month, _now.day);
          const sold = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];
          bool isToday(J o) => DateTime.parse(o['placed_at'] as String).toLocal().isAfter(today);
          int c(List<String> s) => mine.where((o) => s.contains(o['status'])).length;
          final perms = _rolePerms[storeRole]!;
          bool can(String p) => perms.contains('*') || perms.contains(p);
          final days = <J>[];
          for (var i = 6; i >= 0; i--) {
            final d = today.subtract(Duration(days: i));
            final rev = mine.where((o) => sold.contains(o['status']) && DateTime.parse(o['placed_at'] as String).toLocal().difference(d).inHours.between(0, 23)).fold<int>(0, (a, o) => a + (o['subtotal'] as int));
            days.add({'day': d.toIso8601String().substring(0, 10), 'revenue': rev + [1820, 2410, 960, 3150, 2780, 1430, 0][6 - i] * 1000});
          }
          return _ok({
            'today': {'sales': mine.where((o) => isToday(o) && sold.contains(o['status'])).fold<int>(0, (a, o) => a + (o['subtotal'] as int)), 'orders': mine.where(isToday).length},
            'orders': {'total': mine.length, 'pending': c(['pending']), 'in_progress': c(['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery']), 'completed': c(['completed', 'delivered']), 'cancelled': c(['cancelled', 'rejected'])},
            'revenue_7d': can('finance.view') ? days : null,
            'inventory': {
              'active_parts': parts.where((p) => p['store_id'] == myStoreId && p['status'] == 'active').length,
              'low_stock': parts.where((p) => p['store_id'] == myStoreId && p['status'] == 'active' && (p['quantity_on_hand'] as int) - (p['quantity_reserved'] as int) <= (p['low_stock_threshold'] as int)).map(_partJson).take(5).toList(),
            },
            'fleet': can('fleet.view') ? {
              'vehicles': {for (final s in ['available', 'in_use', 'maintenance', 'out_of_service']) s: vehicles.where((v) => v['status'] == s).length},
              'drivers': {for (final s in ['available', 'on_delivery', 'off_duty']) s: drivers.where((v) => v['status'] == s).length},
            } : null,
            'deliveries': can('fleet.view') ? {
              'active': deliveries.where((d) => const ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'].contains(d['status'])).length,
              'delivered_today': deliveries.where((d) => d['status'] == 'delivered' && d['delivered_at'] != null && DateTime.parse(d['delivered_at'] as String).toLocal().isAfter(today)).length + 3,
              'failed_today': deliveries.where((d) => d['status'] == 'failed').length,
              'avg_minutes': 47,
            } : null,
          });
        }),
        _Route('GET', r'/store/parts', (m, q, b) {
          _need('inventory.view');
          Iterable<J> rows = parts.where((p) => p['store_id'] == myStoreId);
          rows = q['status'] != null ? rows.where((p) => p['status'] == q['status']) : rows.where((p) => p['status'] != 'archived');
          final t = (q['q'] ?? '').toLowerCase();
          if (t.isNotEmpty) rows = rows.where((p) => '${p['title_ar']} ${p['title_en']} ${p['oem_number']} ${p['sku']}'.toLowerCase().contains(t));
          if (q['low_stock'] == '1') rows = rows.where((p) => (p['quantity_on_hand'] as int) - (p['quantity_reserved'] as int) <= (p['low_stock_threshold'] as int));
          return _page(rows.map(_partJson).toList().reversed.toList(), q);
        }),
        _Route('GET', r'/store/parts/(\d+)', (m, q, b) {
          _need('inventory.view');
          return _ok(_partJson(_myPart(m[0])));
        }),
        _Route('POST', r'/store/parts', (m, q, b) {
          _need('inventory.manage');
          final p = <String, dynamic>{...b, 'id': parts.length + 1, 'store_id': myStoreId, 'quantity_on_hand': b['quantity'] ?? 1, 'quantity_reserved': 0, 'low_stock_threshold': 1, 'warranty_days': b['warranty_days'] ?? 3, 'status': 'active', 'created_at': _iso(_now), 'compat': b['compatibilities'] ?? []};
          p.remove('compatibilities');
          parts.add(p);
          return _ok(_partJson(p));
        }),
        _Route('PUT', r'/store/parts/(\d+)', (m, q, b) {
          _need('inventory.manage');
          final p = _myPart(m[0]);
          final data = {...b}..remove('quantity');
          if (data.containsKey('compatibilities')) p['compat'] = data.remove('compatibilities');
          p.addAll(data);
          return _ok(_partJson(p));
        }),
        _Route('POST', r'/store/parts/(\d+)/images', (m, q, b) {
          _need('inventory.manage');
          final p = _myPart(m[0]);
          final photos = (p['photos'] as List<J>?) ?? <J>[];
          photos.addAll([for (final url in _photos(b['images'])) {'id': _next(), 'url': url}]);
          p['photos'] = photos;
          return _ok(photos);
        }),
        _Route('DELETE', r'/store/parts/(\d+)/images/(\d+)', (m, q, b) {
          _need('inventory.manage');
          final photos = (_myPart(m[0])['photos'] as List<J>?) ?? <J>[];
          photos.removeWhere((i) => '${i['id']}' == m[1]);
          return _ok(photos);
        }),
        _Route('POST', r'/store/parts/(\d+)/archive', (m, q, b) {
          _need('inventory.manage');
          final p = _myPart(m[0]);
          if ((p['quantity_reserved'] as int) > 0) _fail(409, 'Part is reserved by open orders.');
          p['status'] = 'archived';
          return _ok(_partJson(p));
        }),
        _Route('POST', r'/store/parts/(\d+)/stock', (m, q, b) {
          _need('inventory.manage');
          final p = _myPart(m[0]);
          final qty = (b['quantity'] as num).toInt();
          final delta = b['type'] == 'write_off' ? -qty.abs() : qty;
          final next = (p['quantity_on_hand'] as int) + delta;
          if (next < (p['quantity_reserved'] as int)) _fail(422, 'Cannot reduce stock below the quantity reserved by open orders.', 'below_reserved');
          p['quantity_on_hand'] = next;
          return _ok(_partJson(p));
        }),
        _Route('GET', r'/store/donor-vehicles', (m, q, b) {
          _need('inventory.view');
          return _ok(mockDonors.where((d) => d['store_id'] == myStoreId).map((d) => {..._donor(d['id'] as int), 'parts_count': parts.where((p) => p['donor_vehicle_id'] == d['id']).length}).toList());
        }),
        _Route('POST', r'/store/donor-vehicles', (m, q, b) {
          _need('inventory.manage');
          final d = {...b, 'id': mockDonors.length + 1, 'store_id': myStoreId};
          mockDonors.add(d);
          return _ok(_donor(d['id'] as int));
        }),
        _Route('GET', r'/store/orders', (m, q, b) {
          _need('orders.view');
          Iterable<J> rows = orders.where((o) => o['store_id'] == myStoreId);
          if (q['status'] != null) {
            final s = q['status']!.split(',');
            rows = rows.where((o) => s.contains(o['status']));
          }
          return _page(rows.map(_orderJson).toList(), q);
        }),
        _Route('GET', r'/store/orders/(\d+)', (m, q, b) {
          _need('orders.view');
          final o = _order(m[0]);
          final json = _orderJson(o);
          json['items'] = [
            for (final it in (o['items'] as List)) {...(it as J), 'part': _partJson(parts.firstWhere((p) => p['id'] == it['part_id']))}
          ];
          return _ok(json);
        }),
        for (final action in ['accept', 'reject', 'prepare', 'ready', 'complete', 'cancel'])
          _Route('POST', '/store/orders/(\\d+)/$action', (m, q, b) {
            _need('orders.manage');
            final o = _order(m[0]);
            final to = const {'accept': 'accepted', 'reject': 'rejected', 'prepare': 'preparing', 'ready': 'ready_for_delivery', 'complete': 'completed', 'cancel': 'cancelled'}[action]!;
            if (action == 'reject') o['reject_reason'] = b['reason'];
            if (action == 'cancel') o['cancel_reason'] = b['reason'];
            _transition(o, to, note: b['reason'] as String?);
            return _ok(_orderJson(o));
          }),
        _Route('POST', r'/store/orders/(\d+)/delivery', (m, q, b) {
          _need('deliveries.assign');
          final o = _order(m[0]);
          if (!const ['accepted', 'preparing', 'ready_for_delivery'].contains(o['status'])) _fail(409, 'Order must be accepted before a delivery can be assigned.', 'order_not_ready');
          final existing = deliveries.where((d) => d['order_id'] == o['id'] && !const ['delivered', 'failed', 'cancelled'].contains(d['status'])).firstOrNull;
          final drv = drivers.where((d) => '${d['id']}' == '${b['driver_id']}' && d['store_id'] == myStoreId).firstOrNull ?? _fail(404, 'Not found');
          if (drv['status'] == 'off_duty' || drv['status'] == 'suspended') _fail(409, 'Driver is not on duty.', 'driver_unavailable');
          final vid = b['fleet_vehicle_id'] ?? drv['current_vehicle_id'];
          if (vid == null) _fail(422, 'Driver has no assigned vehicle; choose one.');
          if (existing != null) {
            existing['driver_id'] = drv['id'];
            existing['fleet_vehicle_id'] = vid;
            existing['status'] = 'assigned';
          } else {
            deliveries.add({'id': _next(), 'store_id': myStoreId, 'order_id': o['id'], 'driver_id': drv['id'], 'fleet_vehicle_id': vid, 'status': 'assigned', 'code': '${100000 + _rnd.nextInt(899999)}', 'attempts': 1, 'assigned_at': _iso(_now), 'events': <J>[{'status': 'assigned', 'created_at': _iso(_now)}]});
          }
          _notify('driver', 'مهمة توصيل جديدة', '${o['number']} — ${(o['address'] as J)['district']}', 'delivery.assigned', {'delivery_id': (existing ?? deliveries.last)['id']});
          return _ok(_orderJson(o));
        }),
        _Route('GET', r'/store/fleet/live', (m, q, b) { _need('fleet.view'); _tickDrivers(); return _ok(drivers.where((d) => const ['available', 'on_delivery'].contains(d['status'])).map(_driverJson).toList()); }),
        _Route('GET', r'/store/fleet/vehicles', (m, q, b) { _need('fleet.view'); return _ok(vehicles); }),
        _Route('GET', r'/store/fleet/drivers', (m, q, b) { _need('fleet.view'); return _ok(drivers.map(_driverJson).toList()); }),
        _Route('GET', r'/store/fleet/issues', (m, q, b) { _need('fleet.view'); return _page(issues, q); }),
        _Route('GET', r'/store/fleet/deliveries', (m, q, b) { _need('fleet.view'); return _page(deliveries.reversed.map((d) => _deliveryJson(d, withOrder: true)).toList(), q); }),
        _Route('POST', r'/store/fleet/vehicles', (m, q, b) {
          _need('fleet.manage');
          if (vehicles.any((v) => v['plate_no'] == b['plate_no'])) throw ApiException(422, 'Plate exists', errors: {'plate_no': ['رقم اللوحة مسجل مسبقاً']});
          final v = {...b, 'id': vehicles.length + 1, 'store_id': myStoreId, 'status': 'available', 'odometer_km': b['odometer_km'] ?? 0, 'open_issues_count': 0};
          vehicles.add(v);
          return _ok(v);
        }),
        _Route('POST', r'/store/fleet/drivers', (m, q, b) {
          _need('fleet.manage');
          final d = {'id': drivers.length + 1, 'store_id': myStoreId, 'user': {'id': _next(), 'name': b['name'], 'phone': b['phone'], 'status': 'active'}, 'license_no': b['license_no'], 'status': 'off_duty', 'current_vehicle_id': b['fleet_vehicle_id'], 'delivered_count': 0, 'last_lat': 32.853, 'last_lng': 13.214, 'last_seen_at': null};
          drivers.add(d);
          return _ok(_driverJson(d));
        }),
        _Route('POST', r'/store/fleet/drivers/(\d+)/assign-vehicle', (m, q, b) {
          _need('fleet.manage');
          final d = drivers.firstWhere((x) => '${x['id']}' == m[0]);
          for (final x in drivers) {
            if (x['current_vehicle_id'] == b['fleet_vehicle_id']) x['current_vehicle_id'] = null;
          }
          d['current_vehicle_id'] = b['fleet_vehicle_id'];
          for (final v in vehicles) {
            if (v['id'] == b['fleet_vehicle_id']) v['driver'] = {'user': d['user']};
          }
          return _ok(_driverJson(d));
        }),
        _Route('PUT', r'/store/fleet/issues/(\d+)', (m, q, b) {
          _need('fleet.manage');
          final i = issues.firstWhere((x) => '${x['id']}' == m[0]);
          i['status'] = b['status'];
          if (b['vehicle_status'] != null) vehicles.firstWhere((v) => v['id'] == i['fleet_vehicle_id'])['status'] = b['vehicle_status'];
          return _ok(i);
        }),
        _Route('POST', r'/store/announcements', (m, q, b) {
          _need('fleet.manage');
          final a = {'id': _next(), ...b, 'author': {'name': 'خالد العمري'}, 'created_at': _iso(_now)};
          announcements.insert(0, a);
          _notify('driver', '${b['title']}', '${b['body']}', 'announcement');
          return _ok(a);
        }),
        _Route('GET', r'/store/finance/summary', (m, q, b) {
          _need('finance.view');
          const sold = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];
          final mine = orders.where((o) => o['store_id'] == myStoreId && sold.contains(o['status']));
          final gross = mine.fold<int>(0, (a, o) => a + (o['subtotal'] as int)) + 248600000;
          final fees = mine.fold<int>(0, (a, o) => a + (o['delivery_fee'] as int)) + 6120000;
          final commission = (gross * 0.05).round();
          return _ok({'orders': mine.length + 382, 'gross_sales': gross, 'delivery_fees': fees, 'commission': commission, 'net_revenue': gross - commission + fees,
            'unpaid': orders.where((o) => o['store_id'] == myStoreId && sold.contains(o['status']) && o['payment_status'] == 'unpaid').fold<int>(0, (a, o) => a + (o['total'] as int))});
        }),
        _Route('GET', r'/store/finance/cash', (m, q, b) {
          _need('finance.view');
          final byDriver = <int, J>{};
          for (final p in payments.where((p) => p['status'] == 'collected')) {
            final id = p['collected_by_driver_id'] as int;
            final row = byDriver.putIfAbsent(id, () => {'collected_by_driver_id': id, 'amount': 0, 'orders': 0, 'driver': {'user': drivers.firstWhere((d) => d['id'] == id)['user']}});
            row['amount'] = (row['amount'] as int) + (p['amount'] as int);
            row['orders'] = (row['orders'] as int) + 1;
          }
          return _ok(byDriver.values.toList());
        }),
        _Route('POST', r'/store/finance/cash/driver/(\d+)/settle', (m, q, b) {
          _need('finance.view');
          for (final p in payments) {
            if ('${p['collected_by_driver_id']}' == m[0] && p['status'] == 'collected') p['status'] = 'settled';
          }
          return _ok({'settled': true});
        }),
        _Route('GET', r'/store/staff', (m, q, b) { _need('staff.manage'); return _ok(staff); }),
        _Route('POST', r'/store/staff', (m, q, b) {
          _need('staff.manage');
          final s = {'id': _next(), 'role': b['role'], 'user': {'id': _next(), 'name': b['name'], 'phone': b['phone'], 'status': 'active'}};
          staff.add(s);
          return _ok(s);
        }),
        _Route('DELETE', r'/store/staff/(\d+)', (m, q, b) {
          _need('staff.manage');
          staff.removeWhere((s) => '${s['id']}' == m[0] && s['role'] != 'owner');
          return _ok({'removed': true});
        }),
        _Route('GET', r'/store/settings', (m, q, b) => _ok(_store(myStoreId))),
        _Route('PUT', r'/store/settings', (m, q, b) {
          _need('store.settings');
          return _ok(_store(myStoreId)..addAll(b));
        }),

        // Driver (persona: driver #1 — only their own deliveries, no order pool)
        _Route('GET', r'/driver/dashboard', (m, q, b) {
          final d = drivers.firstWhere((x) => x['id'] == myDriverId);
          final mine = deliveries.where((x) => x['driver_id'] == myDriverId);
          final worked = shift == null ? 0 : _now.difference(DateTime.parse(shift!['started_at'] as String)).inMinutes;
          return _ok({
            'driver': {..._driverJson(d), 'store': _store(myStoreId)},
            'subscription': _account['subscription'],
            'shift': shift != null && shift!['ended_at'] == null ? shift : null,
            'worked_minutes_today': worked,
            'active': mine.where((x) => !const ['delivered', 'failed', 'cancelled'].contains(x['status'])).map((x) => {...x, 'order': _orderLite(x['order_id'] as int)}).toList(),
            'stats': {
              'delivered_today': mine.where((x) => x['status'] == 'delivered').length,
              'failed_today': mine.where((x) => x['status'] == 'failed').length,
              'delivered_total': d['delivered_count'],
              'cash_on_hand': payments.where((p) => p['collected_by_driver_id'] == myDriverId && p['status'] == 'collected').fold<int>(0, (a, p) => a + (p['amount'] as int)),
            },
          });
        }),
        _Route('POST', r'/driver/shift/start', (m, q, b) {
          if (shift != null && shift!['ended_at'] == null) _fail(409, 'Shift already started.');
          shift = {'id': _next(), 'started_at': _iso(_now), 'ended_at': null};
          drivers.firstWhere((x) => x['id'] == myDriverId)['status'] = 'available';
          return _ok(shift);
        }),
        _Route('POST', r'/driver/shift/end', (m, q, b) {
          if (deliveries.any((x) => x['driver_id'] == myDriverId && const ['picked_up', 'on_the_way'].contains(x['status']))) _fail(409, 'Finish your active delivery first.');
          shift?['ended_at'] = _iso(_now);
          drivers.firstWhere((x) => x['id'] == myDriverId)['status'] = 'off_duty';
          return _ok(shift);
        }),
        _Route('GET', r'/driver/deliveries', (m, q, b) {
          final mine = deliveries.where((x) => x['driver_id'] == myDriverId);
          final hist = q['scope'] == 'history';
          final rows = mine.where((x) => hist == const ['delivered', 'failed', 'cancelled'].contains(x['status'])).map((x) => {...x, 'order': _orderLite(x['order_id'] as int)}).toList().reversed.toList();
          return _page(rows, q);
        }),
        _Route('GET', r'/driver/deliveries/(\d+)', (m, q, b) => _ok({..._deliveryJson(_myDelivery(m[0]), withOrder: true), 'demo_code': _myDelivery(m[0])['code']})),
        _Route('POST', r'/driver/deliveries/(\d+)/acknowledge', (m, q, b) => _ok(_driverMove(m[0], 'acknowledged', b))),
        _Route('POST', r'/driver/deliveries/(\d+)/status', (m, q, b) => _ok(_driverMove(m[0], b['status'] as String, b))),
        _Route('POST', r'/driver/deliveries/(\d+)/complete', (m, q, b) {
          final d = _myDelivery(m[0]);
          if (d['status'] != 'on_the_way') _fail(409, 'Cannot move from ${d['status']} to delivered', 'illegal_transition');
          final okCode = b['code'] != null && '${b['code']}'.trim() == d['code'];
          if (!okCode && !(b['proof_photo'] is List && (b['proof_photo'] as List).isNotEmpty && '${b['notes'] ?? ''}'.isNotEmpty)) _fail(422, 'رمز التأكيد غير صحيح. أدخل رمز الزبون أو أرفق صورة مع ملاحظة.', 'invalid_code');
          final o = orders.firstWhere((x) => x['id'] == d['order_id']);
          d['status'] = 'delivered';
          d['delivered_at'] = _iso(_now);
          d['cash_collected'] = b['cash_collected'] == null ? o['total'] : num.parse('${b['cash_collected']}').toInt();
          d['proof_photo'] = _photos(b['proof_photo']).firstOrNull;
          (d['events'] as List).add({'status': 'delivered', 'note': okCode ? 'code verified' : 'proof photo', 'created_at': _iso(_now)});
          _transition(o, 'delivered');
          payments.add({'id': _next(), 'order_id': o['id'], 'amount': d['cash_collected'], 'status': 'collected', 'collected_by_driver_id': myDriverId});
          final drv = drivers.firstWhere((x) => x['id'] == myDriverId);
          drv['delivered_count'] = (drv['delivered_count'] as int) + 1;
          if (!deliveries.any((x) => x['driver_id'] == myDriverId && const ['picked_up', 'on_the_way'].contains(x['status']))) drv['status'] = 'available';
          _notify('customer', 'تم تسليم طلبك', '${o['number']}', 'order.status', {'order_id': o['id']});
          _notify('store', 'تم التسليم', '${o['number']}', 'delivery.completed', {'order_id': o['id']});
          return _ok(_deliveryJson(d, withOrder: true));
        }),
        _Route('POST', r'/driver/deliveries/(\d+)/fail', (m, q, b) {
          final d = _myDelivery(m[0]);
          if (!const ['picked_up', 'on_the_way'].contains(d['status'])) _fail(409, 'Cannot move from ${d['status']} to failed', 'illegal_transition');
          d['status'] = 'failed';
          d['failed_reason'] = b['reason'];
          (d['events'] as List).add({'status': 'failed', 'note': '${b['reason']}: ${b['note'] ?? ''}', 'created_at': _iso(_now)});
          final o = orders.firstWhere((x) => x['id'] == d['order_id']);
          _transition(o, (d['attempts'] as int) < 2 ? 'ready_for_delivery' : 'returned', note: b['reason'] as String?);
          drivers.firstWhere((x) => x['id'] == myDriverId)['status'] = 'available';
          _notify('store', 'تعذر التسليم', '${o['number']} — ${b['reason']}', 'delivery.failed', {'order_id': o['id']});
          return _ok(_deliveryJson(d, withOrder: true));
        }),
        _Route('POST', r'/driver/location', (m, q, b) {
          final active = deliveries.any((x) => x['driver_id'] == myDriverId && const ['picked_up', 'on_the_way'].contains(x['status']));
          if (!active) _fail(403, 'Location is only shared during an active delivery.', 'no_active_delivery');
          final d = drivers.firstWhere((x) => x['id'] == myDriverId);
          d['last_lat'] = b['lat'];
          d['last_lng'] = b['lng'];
          d['last_seen_at'] = _iso(_now);
          return _ok({'recorded': true, 'next_in': 15});
        }),
        _Route('GET', r'/driver/vehicle', (m, q, b) {
          final d = drivers.firstWhere((x) => x['id'] == myDriverId);
          final v = vehicles.where((x) => x['id'] == d['current_vehicle_id']).firstOrNull ?? _fail(404, 'No vehicle assigned.');
          return _ok({...v, 'inspections': inspections.take(5).toList(), 'issues': issues.where((i) => i['fleet_vehicle_id'] == v['id'] && i['status'] != 'resolved').toList()});
        }),
        _Route('POST', r'/driver/vehicle/inspections', (m, q, b) {
          final i = {'id': _next(), ...b, 'photos': _photos(b['photos']), 'created_at': _iso(_now)};
          inspections.insert(0, i);
          return _ok(i);
        }),
        _Route('POST', r'/driver/vehicle/issues', (m, q, b) {
          final d = drivers.firstWhere((x) => x['id'] == myDriverId);
          final v = vehicles.firstWhere((x) => x['id'] == d['current_vehicle_id']);
          final i = {'id': _next(), ...b, 'photos': _photos(b['photos']), 'fleet_vehicle_id': v['id'], 'vehicle': {'id': v['id'], 'plate_no': v['plate_no']}, 'driver': {'user': d['user']}, 'status': 'open', 'created_at': _iso(_now)};
          issues.insert(0, i);
          if (b['severity'] == 'high') v['status'] = 'maintenance';
          v['open_issues_count'] = (v['open_issues_count'] as int? ?? 0) + 1;
          _notify('store', 'بلاغ عطل — ${v['plate_no']}', '${b['description']}', 'vehicle.issue');
          return _ok(i);
        }),
        _Route('GET', r'/driver/announcements', (m, q, b) => _ok(announcements)),
      ];

  J _myPart(String id) => parts.where((p) => '${p['id']}' == id && p['store_id'] == myStoreId).firstOrNull ?? _fail(404, 'Not found');

  J get _sender => {'id': _account['id'], 'name': _account['name'], 'type': _account['type']};

  bool _myTicket(J t) => _app == 'store' ? t['store_id'] == myStoreId : (t['customer'] as J)['id'] == myCustomerId;

  J _ticket(String id) => tickets.where((t) => '${t['id']}' == id && _myTicket(t)).firstOrNull ?? _fail(404, 'Not found');

  J _myDelivery(String id) => deliveries.where((d) => '${d['id']}' == id && d['driver_id'] == myDriverId).firstOrNull ?? _fail(404, 'Not found');

  J _driverMove(String id, String to, J b) {
    final d = _myDelivery(id);
    const allowed = {
      'assigned': ['acknowledged'],
      'acknowledged': ['preparing', 'picked_up'],
      'preparing': ['picked_up'],
      'picked_up': ['on_the_way'],
    };
    if (!(allowed[d['status']] ?? const []).contains(to)) _fail(409, 'Cannot move from ${d['status']} to $to', 'illegal_transition');
    d['status'] = to;
    (d['events'] as List).add({'status': to, 'note': b['note'], 'created_at': _iso(_now)});
    final o = orders.firstWhere((x) => x['id'] == d['order_id']);
    if (to == 'picked_up') {
      d['picked_up_at'] = _iso(_now);
      for (final s in ['preparing', 'ready_for_delivery']) {
        if (o['status'] == 'accepted' && s == 'preparing' || o['status'] == 'preparing' && s == 'ready_for_delivery') _transition(o, s);
      }
      _transition(o, 'out_for_delivery');
      drivers.firstWhere((x) => x['id'] == myDriverId)['status'] = 'on_delivery';
    }
    if (to == 'on_the_way') d['on_the_way_at'] = _iso(_now);
    _notify('store', 'تحديث توصيل ${o['number']}', const {'acknowledged': 'أكد السائق استلام المهمة', 'picked_up': 'استلم السائق الطلب', 'on_the_way': 'السائق في الطريق إلى الزبون'}[to] ?? '', 'delivery.status', {'order_id': o['id']});
    return _deliveryJson(d, withOrder: true);
  }

  J _quote(J b) {
    final items = ((b['items'] as List?) ?? const []).cast<J>();
    if (items.isEmpty) _fail(422, 'Cart is empty.', 'empty_cart');
    final addr = addresses.where((a) => a['id'] == b['address_id']).firstOrNull ?? addresses.first;
    final byStore = <int, List<J>>{};
    for (final it in items) {
      final p = parts.firstWhere((x) => x['id'] == it['part_id']);
      byStore.putIfAbsent(p['store_id'] as int, () => []).add({'part': p, 'qty': it['quantity']});
    }
    final groups = <J>[];
    byStore.forEach((sid, lines) {
      final s = _store(sid);
      final km = double.parse((_haversine(s['lat'] as double, s['lng'] as double, (addr['lat'] as num).toDouble(), (addr['lng'] as num).toDouble()) * 1.3).toStringAsFixed(1));
      final fee = (((s['delivery_base_fee'] as int) + km * (s['delivery_per_km_fee'] as int)) / 500).ceil() * 500;
      final ls = [
        for (final l in lines)
          {
            'part_id': l['part']['id'], 'title_ar': l['part']['title_ar'], 'title_en': l['part']['title_en'], 'unit_price': l['part']['price'], 'quantity': l['qty'],
            'line_total': (l['part']['price'] as int) * (l['qty'] as int),
            'available': (l['part']['quantity_on_hand'] as int) - (l['part']['quantity_reserved'] as int),
            'ok': (l['part']['quantity_on_hand'] as int) - (l['part']['quantity_reserved'] as int) >= (l['qty'] as int),
          }
      ];
      final sub = ls.fold<int>(0, (a, l) => a + (l['line_total'] as int));
      groups.add({'store': s, 'lines': ls, 'subtotal': sub, 'delivery_fee': fee, 'distance_km': km, 'total': sub + fee});
    });
    final subtotal = groups.fold<int>(0, (a, g) => a + (g['subtotal'] as int));
    final delivery = groups.fold<int>(0, (a, g) => a + (g['delivery_fee'] as int));
    return {'groups': groups, 'subtotal': subtotal, 'delivery_total': delivery, 'grand_total': subtotal + delivery};
  }

  /// [lat, lng, remainingFraction] — the vehicle glides from the store to the customer over ~14 minutes.
  List<double> _simulatedPosition(J d, J o) {
    final s = _store(o['store_id'] as int);
    final a = o['address'] as J;
    final started = DateTime.parse((d['on_the_way_at'] ?? d['picked_up_at'] ?? _iso(_now)) as String);
    final f = (_now.difference(started).inSeconds / (14 * 60)).clamp(0.05, 0.95);
    final lat = (s['lat'] as double) + ((a['lat'] as num).toDouble() - (s['lat'] as double)) * f;
    final lng = (s['lng'] as double) + ((a['lng'] as num).toDouble() - (s['lng'] as double)) * f;
    return [lat, lng, 1 - f];
  }

  void _tickDrivers() {
    for (final d in drivers.where((x) => x['status'] == 'on_delivery')) {
      d['last_lat'] = (d['last_lat'] as num).toDouble() + (_rnd.nextDouble() - 0.5) * 0.003;
      d['last_lng'] = (d['last_lng'] as num).toDouble() + (_rnd.nextDouble() - 0.5) * 0.003;
      d['last_seen_at'] = _iso(_now);
    }
  }

  double _haversine(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final h = pow(sin(dLat / 2), 2) + cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(dLng / 2), 2);
    return r * 2 * atan2(sqrt(h), sqrt(1 - h));
  }
}

extension on int {
  bool between(int a, int b) => this >= a && this <= b;
}
