import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../account_widgets.dart';
import '../brand.dart';
import '../config.dart';
import '../google_auth.dart';
import '../i18n.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

/// First screen of every app: Google first, then the app's other way in ([alternative]).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.app, required this.alternative});

  /// 'customer' | 'store' | 'driver'
  final String app;

  /// Phone code for customers; phone + password for accounts created by the admin or a store.
  final WidgetBuilder alternative;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final _gear = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  bool _busy = false;

  bool get _customer => widget.app == 'customer';

  @override
  void dispose() {
    _gear.dispose();
    super.dispose();
  }

  Future<void> _google() async {
    final api = context.api;
    String? idToken;
    if (api.isMock) {
      if (!await _demoAccount()) return;
      idToken = 'demo';
    } else {
      if (!AppConfig.googleReady) {
        toast(context, context.t('google.unavailable'));
        return;
      }
      setState(() => _busy = true);
      try {
        idToken = await GoogleAuth.idToken();
      } on GoogleSignInException catch (e) {
        debugPrint('[google] ${e.code}: ${e.description}');
        if (mounted) toast(context, context.t('google.failed'));
      }
    }
    if (!mounted) return;
    if (idToken == null) return setState(() => _busy = false);
    setState(() => _busy = true);
    await guarded(context, () async {
      final res = (await api.post('/auth/google', {'id_token': idToken, 'app': widget.app, 'device_name': '${widget.app}-app'})).map;
      if (mounted) await context.session.signIn(res['token'] as String, res['user'] as Map<String, dynamic>);
    });
    if (mounted) setState(() => _busy = false);
  }

  /// The sample server has no Google; say so instead of showing a fake Google screen.
  Future<bool> _demoAccount() async =>
      await showModalBottomSheet<bool>(
        context: context,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [const GoogleLogo(size: 22), const SizedBox(width: 10), Text(c.t('google.demoTitle'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))]),
              const SizedBox(height: 10),
              Text(c.t('google.demoBody'), style: const TextStyle(color: RC.text2, height: 1.6)),
              const SizedBox(height: 18),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t('google.demoNew'))),
            ]),
          ),
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: RC.ink800,
        body: LayoutBuilder(
          // Scrolls on small phones and with large text, fills the screen otherwise.
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(children: [
                  Expanded(
                    child: GearBackdrop(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(26, 6, 26, 32),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              if (AppConfig.isDemoBuild) IconButton(tooltip: context.t('server.title'), icon: const Icon(Icons.dns_outlined, color: RC.ink300, size: 20), onPressed: () => showServerDialog(context)),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: context.i18n.toggle,
                                icon: const Icon(Icons.translate_rounded, size: 18),
                                label: Text(context.i18n.isAr ? 'English' : 'العربية'),
                                style: TextButton.styleFrom(foregroundColor: RC.ink200),
                              ),
                            ]),
                            const Spacer(),
                            const SizedBox(height: 24),
                            AnimatedBuilder(animation: _gear, builder: (_, __) => BrandMark(size: 68, turn: _gear.value, background: RC.ink700)),
                            const SizedBox(height: 26),
                            Text(context.t('welcome.${widget.app}'), style: const TextStyle(color: Colors.white, fontSize: 33, fontWeight: FontWeight.w700, height: 1.3)),
                            const SizedBox(height: 12),
                            Text(context.t('welcome.${widget.app}Sub'), style: const TextStyle(color: RC.ink200, fontSize: 15.5, height: 1.65)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(color: RC.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          GoogleButton(label: context.t('welcome.google'), busy: _busy, onPressed: _google),
                          if (!_customer) ...[
                            const SizedBox(height: 10),
                            Text(context.t('welcome.approval'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: RC.text2, height: 1.55)),
                          ],
                          const SizedBox(height: 14),
                          Row(children: [
                            const Expanded(child: Divider()),
                            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(context.t('welcome.or'), style: const TextStyle(color: RC.text3, fontSize: 13))),
                            const Expanded(child: Divider()),
                          ]),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: widget.alternative)),
                            icon: Icon(_customer ? Icons.phone_iphone_rounded : Icons.lock_outline_rounded, size: 19),
                            label: Text(context.t(_customer ? 'welcome.phone' : 'welcome.password')),
                          ),
                          TextButton(
                            onPressed: () => showPolicies(context),
                            style: TextButton.styleFrom(foregroundColor: RC.text3, textStyle: const TextStyle(fontFamily: RC.font, package: 'rabbish_core', fontSize: 12.5)),
                            child: Text(context.t('welcome.terms'), textAlign: TextAlign.center),
                          ),
                          if (context.api.isMock) const Center(child: DemoBanner()),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
