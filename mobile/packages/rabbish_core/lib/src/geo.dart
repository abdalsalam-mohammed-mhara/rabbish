import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'config.dart';

/// Libyan cities with their centres: used for pickers and to guess the city of a point without any web service.
const libyanCities = <(String ar, String en, double lat, double lng)>[
  ('طرابلس', 'Tripoli', 32.8872, 13.1913),
  ('بنغازي', 'Benghazi', 32.1167, 20.0667),
  ('مصراتة', 'Misrata', 32.3754, 15.0925),
  ('الزاوية', 'Zawiya', 32.7571, 12.7278),
  ('زليتن', 'Zliten', 32.4674, 14.5687),
  ('الخمس', 'Khoms', 32.6486, 14.2619),
  ('غريان', 'Gharyan', 32.1722, 13.0203),
  ('صبراتة', 'Sabratha', 32.7934, 12.4885),
  ('زوارة', 'Zuwara', 32.9312, 12.0820),
  ('ترهونة', 'Tarhuna', 32.4350, 13.6332),
  ('بني وليد', 'Bani Walid', 31.7566, 13.9942),
  ('سرت', 'Sirte', 31.2089, 16.5887),
  ('أجدابيا', 'Ajdabiya', 30.7554, 20.2263),
  ('المرج', 'Al Marj', 32.4926, 20.8339),
  ('البيضاء', 'Al Bayda', 32.7627, 21.7551),
  ('درنة', 'Derna', 32.7670, 22.6367),
  ('طبرق', 'Tobruk', 32.0836, 23.9764),
  ('سبها', 'Sabha', 27.0377, 14.4283),
  ('أوباري', 'Ubari', 26.5921, 12.7805),
  ('الكفرة', 'Kufra', 24.1997, 23.2905),
];

class Geo {
  static const tripoli = LatLng(32.8872, 13.1913);
  static const _distance = Distance();

  static double km(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b) / 1000;

  static LatLng cityCenter(String ar) {
    final c = libyanCities.where((c) => c.$1 == ar).firstOrNull;
    return c == null ? tripoli : LatLng(c.$3, c.$4);
  }

  /// Arabic name of the nearest city, or null when the point is far from all of them.
  static String? nearestCity(LatLng p) {
    final best = libyanCities.map((c) => (c.$1, km(p, LatLng(c.$3, c.$4)))).reduce((a, b) => a.$2 <= b.$2 ? a : b);
    return best.$2 <= 45 ? best.$1 : null;
  }

  static bool inLibya(LatLng p) => p.latitude >= 19 && p.latitude <= 34 && p.longitude >= 9 && p.longitude <= 26;

  /// Current position after asking for permission; null when refused, switched off or too slow.
  static Future<LatLng?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 12)),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition().catchError((_) => null);
      return last == null ? null : LatLng(last.latitude, last.longitude);
    }
  }
}

class RoadRoute {
  const RoadRoute(this.points, this.km, this.minutes);
  final List<LatLng> points;
  final double km;
  final int minutes;
}

/// Road routes from an OSRM-compatible server, cached by rounded endpoints so a moving driver
/// does not cause a request on every position update.
class Routing {
  static final _cache = <String, Future<RoadRoute?>>{};

  static Future<RoadRoute?> between(LatLng from, LatLng to) {
    if (AppConfig.routingUrl.isEmpty) return Future.value(null);
    String r(double v) => v.toStringAsFixed(3); // ≈ 100 m
    final key = '${r(from.latitude)},${r(from.longitude)}>${r(to.latitude)},${r(to.longitude)}';
    if (_cache.length > 60) _cache.remove(_cache.keys.first);
    return _cache.putIfAbsent(key, () async {
      final route = await _fetch(from, to);
      if (route == null) _cache.remove(key); // try again next time
      return route;
    });
  }

  static Future<RoadRoute?> _fetch(LatLng a, LatLng b) async {
    try {
      final uri = Uri.parse('${AppConfig.routingUrl}/route/v1/driving/${a.longitude},${a.latitude};${b.longitude},${b.latitude}?overview=full&geometries=geojson');
      final res = await http.get(uri, headers: const {'User-Agent': 'RabbishApp/1.0'}).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final route = ((jsonDecode(res.body) as Map)['routes'] as List).first as Map;
      final coords = (route['geometry'] as Map)['coordinates'] as List;
      return RoadRoute(
        [for (final c in coords) LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble())],
        (route['distance'] as num) / 1000,
        ((route['duration'] as num) / 60).ceil(),
      );
    } catch (_) {
      return null;
    }
  }
}
