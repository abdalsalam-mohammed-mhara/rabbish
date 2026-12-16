import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_client.dart';
import 'config.dart';
import 'theme.dart';

/// Messages with a `notification` part are shown by the system while the app is closed; nothing to do here.
@pragma('vm:entry-point')
Future<void> _background(RemoteMessage _) async {}

/// Push notifications + the in-app inbox counter.
///
/// With a Firebase project (see [AppConfig.firebaseFor]) messages arrive even when the app is closed.
/// Without one, the inbox is checked every 25 s while the app is open and new entries are shown as
/// system notifications, so demo builds behave the same on screen.
class PushService extends ChangeNotifier with WidgetsBindingObserver {
  PushService(this.api);
  final ApiClient api;

  static const _channel = AndroidNotificationChannel('rabbish_default', 'إشعارات رابش',
      description: 'حالة الطلبات والتوصيل والحساب', importance: Importance.high);

  final _local = FlutterLocalNotificationsPlugin();
  bool _localReady = false;
  bool _firebase = false;
  bool _active = false;
  bool _inbox = false;
  String? deviceToken;
  Timer? _timer;
  final _seen = <String>{};
  bool _primed = false;

  int _unread = 0;
  int get unread => _unread;

  /// Set by each app: opens the screen a notification is about. Messages tapped earlier are delivered once it is set.
  void Function(Map<String, dynamic> data)? _onOpen;
  Map<String, dynamic>? _pendingOpen;
  set onOpen(void Function(Map<String, dynamic> data)? f) {
    _onOpen = f;
    final p = _pendingOpen;
    if (f != null && p != null) {
      _pendingOpen = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => f(p));
    }
  }

  /// Refreshes whatever depends on server state (order lists, approval status…).
  final events = StreamController<Map<String, dynamic>>.broadcast();

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    if (kIsWeb) return;
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => _open(r.payload == null ? const {} : jsonDecode(r.payload!) as Map<String, dynamic>),
      );
      await _android?.createNotificationChannel(_channel);
      _localReady = true;
    } catch (e) {
      debugPrint('[push] local notifications unavailable: $e');
    }

    final options = AppConfig.firebaseFor(api.app);
    if (options == null) return;
    try {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(_background);
      FirebaseMessaging.onMessage.listen((m) {
        _show(m.notification?.title ?? '', m.notification?.body ?? '', m.data);
        events.add(m.data);
        refreshInbox(notify: false);
      });
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _open(m.data));
      // Registration tokens are what the backend's FCM gateway sends to.
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((t) {
        deviceToken = t;
        if (_active) unawaited(_register());
      });
      _firebase = true;
      final first = await FirebaseMessaging.instance.getInitialMessage();
      if (first != null) _open(first.data);
    } catch (e) {
      debugPrint('[push] Firebase unavailable: $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Called after sign-in. [inbox] is false until a store owner or driver is approved (they have no inbox yet).
  Future<void> start({required bool inbox}) async {
    _inbox = inbox;
    if (!_active) {
      _active = true;
      _primed = false;
      _seen.clear();
      await _askPermission();
      if (_firebase) {
        try {
          // ignore: deprecated_member_use
          deviceToken = await FirebaseMessaging.instance.getToken();
          await _register();
        } catch (e) {
          debugPrint('[push] token not available: $e');
        }
      }
    }
    _timer?.cancel();
    if (inbox) {
      unawaited(refreshInbox());
      _timer = Timer.periodic(const Duration(seconds: 25), (_) => refreshInbox());
    }
  }

  void stop() {
    _active = false;
    _inbox = false;
    _timer?.cancel();
    _unread = 0;
    notifyListeners();
  }

  Future<void> _askPermission() async {
    try {
      if (_firebase) {
        await FirebaseMessaging.instance.requestPermission();
      } else if (_localReady) {
        await _android?.requestNotificationsPermission();
      }
    } catch (_) {}
  }

  Future<void> _register() async {
    if (deviceToken == null) return;
    await api.post('/auth/device-tokens', {
      'token': deviceToken,
      'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      'app': api.app,
    });
  }

  Future<void> refreshInbox({bool notify = true}) async {
    if (!_active || !_inbox) return;
    try {
      final res = await api.get('/${api.app}/notifications', query: {'per_page': 10});
      final rows = res.list;
      final unread = (res.meta['unread'] as int?) ?? rows.where((n) => n['read_at'] == null).length;
      final fresh = rows.where((n) => n['read_at'] == null && !_seen.contains('${n['id']}')).toList();
      _seen.addAll(rows.map((n) => '${n['id']}'));
      if (_primed && fresh.isNotEmpty) {
        // Firebase already showed these; otherwise show them ourselves.
        if (notify && !_firebase) {
          for (final n in fresh.take(3)) {
            unawaited(_show('${n['title']}', '${n['body'] ?? ''}', _data(n)));
          }
        }
        if (!_firebase) events.add(_data(fresh.first));
      }
      _primed = true;
      if (unread != _unread) {
        _unread = unread;
        notifyListeners();
      }
    } catch (_) {}
  }

  static Map<String, dynamic> _data(Map<String, dynamic> n) => {'type': n['type'], if (n['data'] is Map) ...(n['data'] as Map).cast<String, dynamic>()};

  Future<void> markRead(String id) async {
    try {
      await api.post('/${api.app}/notifications/$id/read');
    } catch (_) {}
    await refreshInbox(notify: false);
  }

  Future<void> _show(String title, String body, Map<String, dynamic> data) async {
    if (!_localReady) return;
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: title,
        body: body,
        payload: jsonEncode(data),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(_channel.id, _channel.name,
              channelDescription: _channel.description, importance: Importance.high, priority: Priority.high, color: RC.accent, styleInformation: BigTextStyleInformation(body)),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('[push] could not show: $e');
    }
  }

  void _open(Map<String, dynamic> data) => _onOpen == null ? _pendingOpen = data : _onOpen!(data);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshInbox(notify: false));
      events.add(const {'type': 'resumed'});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    events.close();
    super.dispose();
  }
}
