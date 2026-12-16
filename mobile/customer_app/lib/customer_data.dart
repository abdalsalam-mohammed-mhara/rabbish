import 'package:flutter/foundation.dart';
import 'package:rabbish_core/rabbish_core.dart';

/// Addresses and cars of the signed-in customer. Home, search, part pages and checkout all depend on them,
/// so they are loaded once and reloaded after every change.
class CustomerData extends ChangeNotifier {
  CustomerData(this._api);
  final ApiClient _api;

  List<Address> addresses = const [];
  List<GarageVehicle> cars = const [];

  Address? get address => addresses.where((a) => a.isDefault).firstOrNull ?? addresses.firstOrNull;
  GarageVehicle? get car => cars.where((c) => c.isDefault).firstOrNull ?? cars.firstOrNull;

  Future<void> load() async {
    final r = await Future.wait([_api.get('/customer/addresses'), _api.get('/customer/vehicles')]);
    addresses = r[0].list.map(Address.new).toList();
    cars = r[1].list.map(GarageVehicle.new).toList();
    notifyListeners();
  }
}
