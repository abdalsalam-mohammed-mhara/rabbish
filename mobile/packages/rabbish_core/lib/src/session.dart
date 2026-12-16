import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'brand.dart';
import 'config.dart';
import 'google_auth.dart';
import 'i18n.dart';
import 'onboarding/application_form.dart';
import 'onboarding/application_status.dart';
import 'onboarding/phone_code.dart';
import 'push.dart';
import 'theme.dart';

/// Auth state for one app. Persists the token, profile and language between launches.
class Session extends ChangeNotifier {
  Session(this.api, this.push) {
    api.onUnauthorized = () => _clear();
  }
  final ApiClient api;
  final PushService push;
  Map<String, dynamic>? user;

  /// Public platform settings: support phone, policies, payment methods.
  Map<String, dynamic> config = const {};
  bool ready = false;

  bool get signedIn => api.token != null && user != null;
  String? get role => user?['role'] as String?;
  List<String> get permissions => ((user?['permissions'] as List?) ?? const []).cast<String>();
  bool can(String perm) => permissions.contains('*') || permissions.contains(perm);

  /// phone → application → pending | rejected → active. See User::onboardingStep() in the backend.
  String get step => user?['onboarding'] as String? ?? 'active';
  Map<String, dynamic>? get application => user?['application'] as Map<String, dynamic>?;
  Map<String, dynamic>? get subscription => user?['subscription'] as Map<String, dynamic>?;
  String? get supportPhone => config['support_phone'] as String?;

  String get _key => 'rabbish.${api.app}';

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (AppConfig.isDemoBuild) api.baseUrl = prefs.getString('$_key.server') ?? '';
    await push.init();
    // The sample server forgets everything when the app closes, so its sessions are not restored.
    if (!api.isMock) {
      api.token = prefs.getString('$_key.token');
      if (api.token != null) {
        try {
          user = (await api.get('/auth/me')).map;
        } on ApiException catch (e) {
          // No connection is not a reason to sign anyone out: continue with the last known profile.
          final cached = prefs.getString('$_key.user');
          if (e.status == 401 || cached == null) {
            api.token = null;
          } else {
            user = jsonDecode(cached) as Map<String, dynamic>;
          }
        }
      }
    }
    ready = true;
    unawaited(loadConfig());
    if (signedIn) unawaited(push.start(inbox: step == 'active'));
    notifyListeners();
  }

  Future<void> loadConfig() async {
    try {
      config = (await api.get('/app-config')).map;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> signIn(String token, Map<String, dynamic> u) async {
    api.token = token;
    await update(u);
    unawaited(push.start(inbox: step == 'active'));
  }

  Future<void> update(Map<String, dynamic> u) async {
    user = u;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (api.token != null) await prefs.setString('$_key.token', api.token!);
    await prefs.setString('$_key.user', jsonEncode(u));
  }

  /// Re-reads the profile: approval status, permissions, subscription.
  Future<void> refresh() async {
    if (api.token == null) return;
    final before = step;
    final fresh = (await api.get('/auth/me')).map;
    await update(fresh);
    if (before != step && step == 'active') unawaited(push.start(inbox: true));
  }

  Future<void> signOut() async {
    try {
      await api.post('/auth/logout', {if (push.deviceToken != null) 'device_token': push.deviceToken});
    } catch (_) {}
    await GoogleAuth.signOut();
    await _clear();
  }

  /// Returns false when the platform must close the account (store owners).
  Future<bool> deleteAccount() async {
    final res = (await api.delete('/auth/account')).map;
    if (res['deleted'] == true) {
      await GoogleAuth.signOut();
      await _clear();
      return true;
    }
    return false;
  }

  Future<void> _clear() async {
    push.stop();
    api.token = null;
    user = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_key.token');
    await prefs.remove('$_key.user');
  }

  /// Demo builds only: point the app at a real server without rebuilding it. Empty = sample data.
  Future<void> useServer(String url) async {
    if (!AppConfig.isDemoBuild) return;
    await _clear();
    api.baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_key.server', url);
    await loadConfig();
    notifyListeners();
  }
}

/// Bootstraps providers, theme, RTL/LTR localisation, notifications and auth gating for an app.
class RabbishApp extends StatelessWidget {
  const RabbishApp({super.key, required this.app, required this.titleKey, required this.signedOut, required this.signedIn, this.extraProviders = const []});

  final String app;
  final String titleKey;
  final WidgetBuilder signedOut;
  final WidgetBuilder signedIn;
  final List<SingleChildWidget> extraProviders;

  static late final LocaleController _locale;

  static Future<void> init() async {
    WidgetsFlutterBinding.ensureInitialized();
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
    // Libya writes 0-9, like every price and phone number in the app.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
    _locale = await LocaleController.load();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _locale),
        ChangeNotifierProvider(create: (_) => PushService(ApiClient(app: app))),
        ChangeNotifierProvider(create: (c) {
          final push = c.read<PushService>();
          return Session(push.api, push)..restore();
        }),
        ...extraProviders,
      ],
      child: Consumer2<LocaleController, Session>(
        builder: (context, l10n, session, _) {
          session.api.locale = l10n.lang;
          return MaterialApp(
            // Keyed on language so every screen rebuilds with the new strings and direction, and on the
            // account so nothing pushed by one user stays open for the next.
            key: ValueKey('${l10n.lang}-${session.signedIn}-${session.step}'),
            debugShowCheckedModeBanner: false,
            title: l10n.t(titleKey),
            theme: rabbishTheme(),
            locale: l10n.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
            home: AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: _home(session)),
          );
        },
      ),
    );
  }

  Widget _home(Session s) {
    if (!s.ready) return const BrandSplash();
    if (!s.signedIn) return Builder(builder: signedOut);
    return switch (s.step) {
      'phone' => const VerifyPhoneScreen(),
      'application' => const ApplicationFormScreen(),
      'pending' || 'rejected' => const ApplicationStatusScreen(),
      _ => Builder(builder: signedIn),
    };
  }
}

extension SessionContext on BuildContext {
  ApiClient get api => Provider.of<Session>(this, listen: false).api;
  Session get session => Provider.of<Session>(this, listen: false);
  PushService get push => Provider.of<PushService>(this, listen: false);
}
