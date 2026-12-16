import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rabbish_core/rabbish_core.dart';

/// Shares the driver's position ONLY while a delivery is picked up / on the way.
/// Starts when the driver taps "picked up", stops on delivered / failed.
/// The API rejects positions when no delivery is active, so this can never track off-duty drivers.
///
/// On Android the stream runs as a foreground service with a visible notification, so the customer still sees
/// the driver move while another app (usually the navigation app) is on screen.
class LocationTracker extends ChangeNotifier {
  StreamSubscription<Position>? _gps;
  Timer? _demo;
  DateTime _sentAt = DateTime(2000);
  int? deliveryId;

  /// Last known position, shown on the delivery map.
  LatLng? position;

  /// The phone's location is off or not allowed: the customer cannot follow the delivery.
  bool blocked = false;

  bool get active => _gps != null || _demo != null;

  /// [from]/[to] are only used by demo builds, which drive the road between them.
  Future<void> start(ApiClient api, int forDelivery, {required String title, required String text, LatLng? from, LatLng? to}) async {
    deliveryId = forDelivery;
    if (active) return;
    if (api.isMock) return _startDemo(api, from, to);
    if (!await _allowed()) {
      blocked = true;
      notifyListeners();
      return;
    }
    blocked = false;
    _gps = Geolocator.getPositionStream(locationSettings: _settings(title, text)).listen((p) {
      position = LatLng(p.latitude, p.longitude);
      notifyListeners();
      _send(api, position!, speed: p.speed * 3.6, heading: p.heading);
    }, onError: (Object _) {
      // Location was switched off during the delivery.
      _gps?.cancel();
      _gps = null;
      blocked = true;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Opens the right settings page when the system no longer shows its own question.
  Future<void> openSettings() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  void stop() {
    _gps?.cancel();
    _demo?.cancel();
    _gps = null;
    _demo = null;
    deliveryId = null;
    position = null;
    blocked = false;
    notifyListeners();
  }

  static Future<bool> _allowed() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }

  static LocationSettings _settings(String title, String text) => switch (defaultTargetPlatform) {
        TargetPlatform.android when !kIsWeb => AndroidSettings(
            accuracy: LocationAccuracy.high,
            intervalDuration: const Duration(seconds: 8),
            foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: title,
              notificationText: text,
              notificationChannelName: 'Delivery location',
              notificationIcon: const AndroidResource(name: 'ic_notification'),
              enableWakeLock: true,
              setOngoing: true,
            ),
          ),
        TargetPlatform.iOS when !kIsWeb => AppleSettings(
            accuracy: LocationAccuracy.high,
            activityType: ActivityType.automotiveNavigation,
            distanceFilter: 15,
            showBackgroundLocationIndicator: true,
          ),
        _ => const LocationSettings(accuracy: LocationAccuracy.high),
      };

  /// At most one position every 8 seconds (the API allows 12 a minute).
  Future<void> _send(ApiClient api, LatLng p, {double speed = 0, double heading = 0}) async {
    final now = DateTime.now();
    if (now.difference(_sentAt) < const Duration(seconds: 8)) return;
    _sentAt = now;
    try {
      await api.post('/driver/location', {
        'lat': p.latitude, 'lng': p.longitude,
        'speed': speed.isFinite && speed > 0 ? speed : 0,
        'heading': heading.isFinite && heading >= 0 ? heading.round() % 360 : 0,
      });
    } on ApiException catch (e) {
      // The store closed or reassigned the task: stop sharing. Anything else (no signal) is retried by the next position.
      if (e.code == 'no_active_delivery') stop();
    }
  }

  Future<void> _startDemo(ApiClient api, LatLng? from, LatLng? to) async {
    if (from == null || to == null) return;
    _demo = Timer(Duration.zero, () {});
    final road = (await Routing.between(from, to))?.points ?? [for (var i = 0; i <= 30; i++) LatLng(from.latitude + (to.latitude - from.latitude) * i / 30, from.longitude + (to.longitude - from.longitude) * i / 30)];
    if (_demo == null) return; // stopped while the road was loading
    var i = 0;
    void step() {
      position = road[i.clamp(0, road.length - 1)];
      i += (road.length / 60).ceil();
      notifyListeners();
      _send(api, position!, speed: 38);
    }

    step();
    _demo = Timer.periodic(const Duration(seconds: 2), (_) => step());
  }

  @override
  void dispose() {
    _gps?.cancel();
    _demo?.cancel();
    super.dispose();
  }
}
