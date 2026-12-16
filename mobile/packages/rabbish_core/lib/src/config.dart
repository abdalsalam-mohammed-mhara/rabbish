import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Everything that differs between environments. Values come from ONE file at build time:
/// `flutter build apk --dart-define-from-file=../config/production.json` (see docs/SETUP.md).
/// Every value is optional: without it the matching feature switches itself off or falls back.
class AppConfig {
  /// Laravel API, e.g. https://api.rabbish.ly/api/v1. Empty = demo build with the in-app sample server.
  static const apiUrl = String.fromEnvironment('API_URL');

  /// OAuth *Web client* id of the Firebase project; its ID tokens are what the backend verifies.
  static const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  static const googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static const _fbApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _fbProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _fbSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');

  /// Map tiles. OpenStreetMap's public server suits low traffic; set a provider (MapTiler, Stadia…) for production.
  static const mapTilesUrl = String.fromEnvironment('MAP_TILES_URL', defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
  static const mapAttribution = String.fromEnvironment('MAP_ATTRIBUTION', defaultValue: 'OpenStreetMap contributors');

  /// OSRM-compatible routing server for road routes. Empty = straight line between the points.
  static const routingUrl = String.fromEnvironment('ROUTING_URL', defaultValue: 'https://router.project-osrm.org');

  static bool get isDemoBuild => apiUrl.isEmpty;
  static bool get googleReady => !kIsWeb && googleServerClientId.isNotEmpty;

  static const _android = {
    'customer': String.fromEnvironment('FIREBASE_ANDROID_APP_ID_CUSTOMER'),
    'store': String.fromEnvironment('FIREBASE_ANDROID_APP_ID_STORE'),
    'driver': String.fromEnvironment('FIREBASE_ANDROID_APP_ID_DRIVER'),
  };
  static const _ios = {
    'customer': String.fromEnvironment('FIREBASE_IOS_APP_ID_CUSTOMER'),
    'store': String.fromEnvironment('FIREBASE_IOS_APP_ID_STORE'),
    'driver': String.fromEnvironment('FIREBASE_IOS_APP_ID_DRIVER'),
  };

  /// Null when this build has no Firebase project: push falls back to checking the inbox while the app is open.
  static FirebaseOptions? firebaseFor(String app) {
    if (kIsWeb) return null;
    final id = (defaultTargetPlatform == TargetPlatform.iOS ? _ios : _android)[app] ?? '';
    if (_fbApiKey.isEmpty || _fbProjectId.isEmpty || _fbSenderId.isEmpty || id.isEmpty) return null;
    return FirebaseOptions(apiKey: _fbApiKey, appId: id, messagingSenderId: _fbSenderId, projectId: _fbProjectId);
  }
}
