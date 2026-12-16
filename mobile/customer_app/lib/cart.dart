import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:rabbish_core/rabbish_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CartLine {
  CartLine(this.part, this.qty);
  final Part part;
  int qty;
  int get total => part.price * qty;
}

/// Multi-store cart, kept between launches. Checkout splits it into one order per store (server side),
/// and the server re-checks prices and stock, so a stale line can never be ordered by mistake.
class CartController extends ChangeNotifier {
  CartController() {
    _restore();
  }

  static const _key = 'rabbish.customer.cart';
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => _lines.values.toList();
  int get count => _lines.values.fold(0, (a, l) => a + l.qty);
  int get subtotal => _lines.values.fold(0, (a, l) => a + l.total);
  int qtyOf(int partId) => _lines[partId]?.qty ?? 0;

  Future<void> _restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null || _lines.isNotEmpty) return;
      for (final l in (jsonDecode(raw) as List).cast<Map<String, dynamic>>()) {
        final p = Part(l['part'] as Map<String, dynamic>);
        _lines[p.id] = CartLine(p, l['qty'] as int);
      }
      notifyListeners();
    } catch (_) {} // a cart saved by an older version is simply dropped
  }

  void _changed() {
    notifyListeners();
    final data = jsonEncode([for (final l in _lines.values) {'part': l.part.json, 'qty': l.qty}]);
    SharedPreferences.getInstance().then((p) => p.setString(_key, data));
  }

  /// Lines grouped by store id, preserving insertion order.
  Map<int, List<CartLine>> get byStore {
    final m = <int, List<CartLine>>{};
    for (final l in _lines.values) {
      m.putIfAbsent(l.part.storeId, () => []).add(l);
    }
    return m;
  }

  /// Returns false when the requested quantity exceeds available stock.
  bool add(Part p, [int qty = 1]) {
    final next = qtyOf(p.id) + qty;
    if (next > p.available) return false;
    _lines[p.id] = CartLine(p, next);
    _changed();
    return true;
  }

  void setQty(int partId, int qty) {
    final l = _lines[partId];
    if (l == null) return;
    if (qty <= 0) {
      _lines.remove(partId);
    } else {
      l.qty = qty.clamp(1, l.part.available < 1 ? 1 : l.part.available);
    }
    _changed();
  }

  void clear() {
    _lines.clear();
    _changed();
  }

  List<Map<String, dynamic>> toPayload() => [for (final l in _lines.values) {'part_id': l.part.id, 'quantity': l.qty}];
}
