// Typed views over the Laravel API JSON (see backend/app/Http/Controllers).

typedef Json = Map<String, dynamic>;

DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
int _int(dynamic v) => v is int ? v : (v is num ? v.round() : int.tryParse('$v') ?? 0);
double _dbl(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class StoreRef {
  StoreRef(this.json);
  final Json json;
  int get id => _int(json['id']);
  String name(String lang) => (json['name_$lang'] ?? json['name_ar'] ?? '').toString();
  String get city => (json['city'] ?? '').toString();
  String? get phone => json['phone'] as String?;
  double? get lat => json['lat'] == null ? null : _dbl(json['lat']);
  double? get lng => json['lng'] == null ? null : _dbl(json['lng']);
}

class VehicleModelRef {
  VehicleModelRef(this.json);
  final Json json;
  int get id => _int(json['id']);
  String name(String lang) => (json['name_$lang'] ?? json['name_en'] ?? '').toString();
  String makeName(String lang) => ((json['make'] as Json?)?['name_$lang'] ?? (json['make'] as Json?)?['name_en'] ?? '').toString();
}

class Compatibility {
  Compatibility(this.json);
  final Json json;
  VehicleModelRef get model => VehicleModelRef(json['vehicle_model'] as Json);
  int get yearFrom => _int(json['year_from']);
  int get yearTo => _int(json['year_to']);
  String? get engineCode => (json['engine'] as Json?)?['code'] as String?;
  bool fits(int modelId, int year) => model.id == modelId && year >= yearFrom && year <= yearTo;
}

class DonorVehicle {
  DonorVehicle(this.json);
  final Json json;
  int get id => _int(json['id']);
  VehicleModelRef get model => VehicleModelRef(json['vehicle_model'] as Json);
  int get year => _int(json['year']);
  String? get chassisNo => json['chassis_no'] as String?;
  String? get color => json['color'] as String?;
  int? get mileageKm => json['mileage_km'] == null ? null : _int(json['mileage_km']);
  String? get origin => json['origin'] as String?;
  String? get damageNotes => json['damage_notes'] as String?;
  String? get engineCode => (json['engine'] as Json?)?['code'] as String?;
  String label(String lang) => '${model.makeName(lang)} ${model.name(lang)} $year';
}

class Part {
  Part(this.json);
  final Json json;
  int get id => _int(json['id']);
  int get storeId => _int(json['store_id']);
  String title(String lang) => (json['title_$lang'] ?? json['title_ar'] ?? '').toString();
  String? description(String lang) => json['description_$lang'] as String?;
  String get sku => (json['sku'] ?? '').toString();
  String? get oem => json['oem_number'] as String?;
  String get condition => (json['condition'] ?? 'good').toString();
  String get status => (json['status'] ?? 'active').toString();
  int get price => _int(json['price']);
  int get onHand => _int(json['quantity_on_hand']);
  int get reserved => _int(json['quantity_reserved']);
  int get available => json['quantity_available'] != null ? _int(json['quantity_available']) : (onHand > reserved ? onHand - reserved : 0);
  int get lowStockThreshold => _int(json['low_stock_threshold'] ?? 1);
  int get warrantyDays => _int(json['warranty_days']);
  int? get categoryId => json['category_id'] == null ? null : _int(json['category_id']);
  bool get isLowStock => available <= lowStockThreshold;
  List<String> get images => ((json['images'] as List?) ?? const []).map((i) => ((i as Json)['url'] ?? i['path']).toString()).toList();
  List<({int id, String url})> get imageRefs => [
        for (final i in (json['images'] as List?) ?? const [])
          if ((i as Json)['id'] != null) (id: _int(i['id']), url: '${i['url']}'),
      ];
  String? get thumb => images.isEmpty ? null : images.first;
  StoreRef? get store => json['store'] == null ? null : StoreRef(json['store'] as Json);
  DonorVehicle? get donor => json['donor_vehicle'] == null ? null : DonorVehicle(json['donor_vehicle'] as Json);
  List<Compatibility> get compatibilities => ((json['compatibilities'] as List?) ?? const []).map((c) => Compatibility(c as Json)).toList();
  String? get categoryIconKey {
    final c = json['category'] as Json?;
    return (c?['icon'] ?? (c?['parent'] as Json?)?['icon']) as String?;
  }

  String categoryName(String lang) => ((json['category'] as Json?)?['name_$lang'] ?? '').toString();
}

class OrderItem {
  OrderItem(this.json);
  final Json json;
  int get partId => _int(json['part_id']);
  String title(String lang) => (json['title_$lang'] ?? json['title_ar'] ?? '').toString();
  String? get oem => json['oem_number'] as String?;
  int get quantity => _int(json['quantity']);
  int get unitPrice => _int(json['unit_price']);
  int get lineTotal => _int(json['line_total']);
}

class StatusEvent {
  StatusEvent(this.json);
  final Json json;
  String get to => (json['to_status'] ?? json['status']).toString();
  String? get note => json['note'] as String?;
  DateTime get at => _dt(json['created_at']) ?? DateTime.now();
}

class Order {
  Order(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get number => (json['number'] ?? '').toString();
  String get status => (json['status'] ?? 'pending').toString();
  String get paymentMethod => (json['payment_method'] ?? 'cash_on_delivery').toString();
  String get paymentStatus => (json['payment_status'] ?? 'unpaid').toString();
  int get subtotal => _int(json['subtotal']);
  int get deliveryFee => _int(json['delivery_fee']);
  int get total => _int(json['total']);
  double get distanceKm => _dbl(json['delivery_distance_km']);
  DateTime get placedAt => _dt(json['placed_at']) ?? DateTime.now();
  String? get customerNote => json['customer_note'] as String?;
  String? get reason => (json['cancel_reason'] ?? json['reject_reason']) as String?;
  Json get address => (json['address'] as Json?) ?? const {};
  String get addressLine => [address['district'], address['street'], address['city']].where((s) => s != null && '$s'.isNotEmpty).join('، ');
  double get lat => _dbl(address['lat']);
  double get lng => _dbl(address['lng']);
  StoreRef get store => StoreRef((json['store'] as Json?) ?? {'id': json['store_id']});
  Json? get customer => json['customer'] as Json?;
  List<OrderItem> get items => ((json['items'] as List?) ?? const []).map((i) => OrderItem(i as Json)).toList();
  List<StatusEvent> get history => ((json['history'] as List?) ?? const []).map((h) => StatusEvent(h as Json)).toList();
  Delivery? get delivery => json['delivery'] == null ? null : Delivery(json['delivery'] as Json);
  bool get isActive => !const ['completed', 'cancelled', 'rejected', 'returned', 'delivered'].contains(status);
}

class FleetVehicle {
  FleetVehicle(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get plate => (json['plate_no'] ?? '').toString();
  String get type => (json['type'] ?? 'car').toString();
  String get make => (json['make'] ?? '').toString();
  String get model => (json['model'] ?? '').toString();
  int? get year => json['year'] == null ? null : _int(json['year']);
  String? get color => json['color'] as String?;
  String get status => (json['status'] ?? 'available').toString();
  int get odometer => _int(json['odometer_km']);
  DateTime? get registrationExpiry => _dt(json['registration_expiry']);
  String? get driverName => ((json['driver'] as Json?)?['user'] as Json?)?['name'] as String?;
  int get openIssues => _int(json['open_issues_count']);
}

class Driver {
  Driver(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get name => ((json['user'] as Json?)?['name'] ?? '').toString();
  String get phone => ((json['user'] as Json?)?['phone'] ?? '').toString();
  String get status => (json['status'] ?? 'off_duty').toString();
  String? get licenseNo => json['license_no'] as String?;
  FleetVehicle? get vehicle => json['vehicle'] == null ? null : FleetVehicle(json['vehicle'] as Json);
  int? get currentVehicleId => json['current_vehicle_id'] == null ? null : _int(json['current_vehicle_id']);
  double? get lat => json['last_lat'] == null ? null : _dbl(json['last_lat']);
  double? get lng => json['last_lng'] == null ? null : _dbl(json['last_lng']);
  DateTime? get lastSeen => _dt(json['last_seen_at']);
  int get deliveredCount => _int(json['delivered_count']);
  List<Delivery> get activeDeliveries => ((json['deliveries'] as List?) ?? const []).map((d) => Delivery(d as Json)).toList();
}

class Delivery {
  Delivery(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get status => (json['status'] ?? 'assigned').toString();
  int get attempts => _int(json['attempts'] ?? 1);
  DateTime? get assignedAt => _dt(json['assigned_at']);
  DateTime? get deliveredAt => _dt(json['delivered_at']);
  Order? get order => json['order'] == null ? null : Order(json['order'] as Json);
  Driver? get driver => json['driver'] == null ? null : Driver(json['driver'] as Json);
  FleetVehicle? get vehicle => json['vehicle'] == null ? null : FleetVehicle(json['vehicle'] as Json);
  StoreRef? get store => json['store'] == null ? null : StoreRef(json['store'] as Json);
  List<StatusEvent> get events => ((json['events'] as List?) ?? const []).map((e) => StatusEvent(e as Json)).toList();
  int? get cashCollected => json['cash_collected'] == null ? null : _int(json['cash_collected']);
  bool get isOpen => !const ['delivered', 'failed', 'cancelled'].contains(status);
}

class Address {
  Address(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get label => (json['label'] ?? '').toString();
  String get city => (json['city'] ?? '').toString();
  String? get district => json['district'] as String?;
  double? get lat => json['lat'] == null ? null : _dbl(json['lat']);
  double? get lng => json['lng'] == null ? null : _dbl(json['lng']);
  String get line => [json['district'], json['street'], json['city']].where((s) => s != null && '$s'.isNotEmpty).join('، ');
  bool get isDefault => json['is_default'] == true;
}

class GarageVehicle {
  GarageVehicle(this.json);
  final Json json;
  int get id => _int(json['id']);
  VehicleModelRef get model => VehicleModelRef(json['vehicle_model'] as Json);
  int get year => _int(json['year']);
  String? get engineCode => (json['engine'] as Json?)?['code'] as String?;
  bool get isDefault => json['is_default'] == true;
  String label(String lang) => '${model.makeName(lang)} ${model.name(lang)} $year';
}

class AppNotification {
  AppNotification(this.json);
  final Json json;
  int get id => _int(json['id']);
  String get type => (json['type'] ?? '').toString();
  String get title => (json['title'] ?? '').toString();
  String get body => (json['body'] ?? '').toString();
  bool get read => json['read_at'] != null;
  Json get data => json['data'] is Map ? (json['data'] as Map).cast<String, dynamic>() : const {};
  DateTime get at => _dt(json['created_at']) ?? DateTime.now();
}
